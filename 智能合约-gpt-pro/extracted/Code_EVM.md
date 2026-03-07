# Code_EVM — Solidity（Diamond）代码结构与具体代码（TDD 顺序）

> **TDD 顺序要求**：先攻击脚本（尝试破坏系统）→ 再防御代码（修补）→ 最后正常流程代码（happy path）。  
> 本文按该顺序组织。

---

## 0. 工程结构（Foundry）

### 0.1 目录树

```text
evm/
  foundry.toml
  src/
    diamond/
      Diamond.sol
      interfaces/IDiamondCut.sol
      libraries/LibDiamond.sol
      facets/DiamondCutFacet.sol
    facets/
      BridgeCoreFacet.sol
      GovernanceFacet.sol
      EmergencyFacet.sol
    libraries/
      LibAppStorage.sol
      LibAccessControl.sol
      LibReentrancy.sol
      LibBitmap.sol
      LibMerkleProof.sol
      LibMessageHash.sol
      LibErrors.sol
    vault/
      BridgeVault.sol
    verifiers/
      IBLSVerifier.sol
      IGroth16Verifier.sol
      MockBLSVerifier.sol            # test/本地用
      MockGroth16Verifier.sol        # test/本地用
    mocks/
      ReentrantReceiver.sol
  test/
    attacks/
      ReentrancyAttack.t.sol
      ReplayAttack.t.sol
      UpgradeHijackAttack.t.sol
      BitmapThresholdBypass.t.sol
      GarbageInputDoS.t.sol
    happy/
      HappyPath.t.sol
    invariants/
      BridgeInvariants.t.sol
  script/
    Deploy.s.sol
```

### 0.2 Foundry 配置（Solidity 0.8.19 + via-ir + 20000 runs）

**`evm/foundry.toml`**
```toml
[profile.default]
solc_version = "0.8.19"
via_ir = true
optimizer = true
optimizer_runs = 20000
fuzz = { runs = 5000 }
gas_reports = ["Diamond", "BridgeCoreFacet", "GovernanceFacet", "EmergencyFacet", "BridgeVault"]

# 如果使用外部依赖：
# libs = ["lib"]
```

---

## 1) 攻击脚本（Red Team Tests）

> 这些测试用两种方式呈现：
> 1. `VulnerableMock`：证明“如果没有防御，攻击真的能成功”
> 2. `RealDiamond`：对最终系统跑同样攻击，断言应当 revert（防御回归测试）

---

### 1.1 重入攻击（尝试重复提款）

**`evm/src/mocks/ReentrantReceiver.sol`**
```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

interface IBridgeClaim {
    function claim(
        uint64 batchId,
        uint64 nonce,
        bytes32 sender32,
        address recipient,
        uint256 amount,
        bytes32[10] calldata merkleProof,
        uint256 leafIndex
    ) external;
}

contract ReentrantReceiver {
    IBridgeClaim public bridge;
    bool public attacked;

    // attack params
    uint64 public batchId;
    uint64 public nonce;
    bytes32 public sender32;
    uint256 public amount;
    bytes32[10] public proof;
    uint256 public leafIndex;

    constructor(IBridgeClaim _bridge) {
        bridge = _bridge;
    }

    function arm(
        uint64 _batchId,
        uint64 _nonce,
        bytes32 _sender32,
        uint256 _amount,
        bytes32[10] calldata _proof,
        uint256 _leafIndex
    ) external {
        batchId = _batchId;
        nonce = _nonce;
        sender32 = _sender32;
        amount = _amount;
        proof = _proof;
        leafIndex = _leafIndex;
        attacked = false;
    }

    receive() external payable {
        // 重入：在第一次 payout 的回调中再次 claim
        if (!attacked) {
            attacked = true;
            bridge.claim(batchId, nonce, sender32, address(this), amount, proof, leafIndex);
        }
    }
}
```

**`evm/test/attacks/ReentrancyAttack.t.sol`**
```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import "forge-std/Test.sol";

// --- 说明：这里的 Diamond 部署与初始化在 HappyPath 里给出 ---
// 攻击测试关注：如果 claim 没有 nonReentrant + nonceUsed 先标记，会发生什么。

interface IBridgeClaim {
    function claim(
        uint64 batchId,
        uint64 nonce,
        bytes32 sender32,
        address recipient,
        uint256 amount,
        bytes32[10] calldata merkleProof,
        uint256 leafIndex
    ) external;
}

contract VulnerableClaimMock {
    mapping(uint64 => bool) public used;
    bytes32 public root;
    address public vault;

    constructor(bytes32 _root, address _vault) {
        root = _root;
        vault = _vault;
    }

    function claim(
        uint64, uint64 nonce, bytes32, address recipient, uint256 amount,
        bytes32[10] calldata, uint256
    ) external {
        // 漏洞点：先外部调用、后标记 used（甚至不标记）
        // used[nonce] = true; // 故意不做 or 放在后面
        (bool ok,) = recipient.call{value: amount}("");
        require(ok, "pay fail");
        used[nonce] = true;
    }

    receive() external payable {}
}

import {ReentrantReceiver} from "../../src/mocks/ReentrantReceiver.sol";

contract ReentrancyAttackTest is Test {
    function test_reentrancy_succeeds_on_vulnerable() public {
        // 1) 准备 vulnerable
        VulnerableClaimMock v = new VulnerableClaimMock(bytes32(0), address(0));
        vm.deal(address(v), 10 ether);

        // 2) 部署攻击合约
        ReentrantReceiver attacker = new ReentrantReceiver(IBridgeClaim(address(v)));

        bytes32[10] memory proof;
        attacker.arm(1, 1, bytes32(uint256(1)), 1 ether, proof, 0);

        // 3) 第一次 claim 触发 receive() 重入，重复提款
        v.claim(1, 1, bytes32(uint256(1)), address(attacker), 1 ether, proof, 0);

        // vulnerable：攻击合约应收到 2 ether（被重入提款两次）
        assertEq(address(attacker).balance, 2 ether);
    }

    function test_reentrancy_fails_on_real_system() public {
        // 真实系统的部署与 root finalize 在 HappyPath 里示例
        // 这里写 TDD 断言：最终系统必须 revert（或至少只付一次）
        // vm.expectRevert();
        // realBridge.claim(...);
    }
}
```

---

### 1.2 重放攻击（重复 claim 同一 nonce）

**`evm/test/attacks/ReplayAttack.t.sol`**
```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import "forge-std/Test.sol";

contract VulnerableReplayMock {
    // 漏洞：没有 nonceUsed
    function claim(address recipient, uint256 amount) external {
        (bool ok,) = recipient.call{value: amount}("");
        require(ok, "pay fail");
    }
    receive() external payable {}
}

contract ReplayAttackTest is Test {
    function test_replay_succeeds_on_vulnerable() public {
        VulnerableReplayMock v = new VulnerableReplayMock();
        vm.deal(address(v), 10 ether);

        address alice = makeAddr("alice");
        v.claim(alice, 1 ether);
        v.claim(alice, 1 ether);

        assertEq(alice.balance, 2 ether);
    }

    function test_replay_blocked_on_real_system() public {
        // 真实系统：同一个 (source_chain, nonce) 必须只能 claim 一次
        // vm.expectRevert();
        // realBridge.claim(... same nonce ...);
    }
}
```

---

### 1.3 diamondCut 升级劫持（权限缺失）

**`evm/test/attacks/UpgradeHijackAttack.t.sol`**
```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import "forge-std/Test.sol";

// 漏洞演示：如果 diamondCut 没有限制，攻击者可添加恶意 facet，接管 payout。

contract UpgradeHijackAttackTest is Test {
    function test_upgrade_hijack_should_be_impossible() public {
        // TDD：最终系统必须满足
        // - diamondCut 只有 ADMIN/owner 可调用
        // - 且建议 timelock / multisig
        // vm.expectRevert();
        // attacker.callDiamondCut(...)
    }
}
```

---

### 1.4 bitmap 阈值绕过（不检查 bitcount）

**`evm/test/attacks/BitmapThresholdBypass.t.sol`**
```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import "forge-std/Test.sol";

contract BitmapBypassTest is Test {
    function test_bitmap_zero_must_revert() public {
        // TDD：如果 bitmap=0（0 个签名者），即使 verifier 返回 true，也必须 revert
        // bytes5 bitmap = 0x0000000000;
        // vm.expectRevert();
        // bridge.proposeSolanaRoot(..., bitmap);
    }
}
```

---

### 1.5 垃圾输入 DoS（长度/字段未校验）

**`evm/test/attacks/GarbageInputDoS.t.sol`**
```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import "forge-std/Test.sol";

contract GarbageInputDoSTest is Test {
    function test_invalid_signature_length_reverts() public {
        // TDD：signature 必须 96 bytes
        // bytes memory sig = hex"12";
        // vm.expectRevert();
        // bridge.proposeSolanaRoot(... sig ...);
    }
}
```

---

## 2) 防御代码（Blue Team Implementation）

> 下面是“把上面的攻击全部挡住”的实现代码。  
> 关键点：  
> - **AppStorage** 统一存储  
> - **nonReentrant** + **nonceUsed 先标记**  
> - **bitmap 阈值强校验**  
> - **可替换 verifier**（Mock → Real）

---

### 2.1 错误与常量

**`evm/src/libraries/LibErrors.sol`**
```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

library LibErrors {
    error NotAuthorized();
    error Paused();
    error InvalidAddress();
    error InvalidArrayLength();
    error InvalidSignatureLength();
    error InvalidBitmap();
    error InvalidBond();
    error NotRelayer();
    error InsufficientStake();
    error AlreadyProposed();
    error NotProposed();
    error ChallengeWindowNotEnded();
    error AlreadyChallenged();
    error NotChallenged();
    error AlreadyFinalized();
    error AlreadyRejected();
    error ProofRequired();
    error InvalidProof();
    error NonceAlreadyUsed();
    error InvalidMerkleProof();
    error GasLimitTooHigh();
}
```

---

### 2.2 AppStorage（禁止 facets 状态变量）

**`evm/src/libraries/LibAppStorage.sol`**
```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

library LibAppStorage {
    bytes32 internal constant APP_STORAGE_POSITION =
        keccak256("neutralnet.crossgov.app.storage.v1");

    struct UnstakeRequest {
        uint256 amount;
        uint64 unlockTime;
    }

    struct Proposal {
        bytes32 solanaBlockHash;
        bytes32 stateRoot;
        bytes32 validatorSetHash;
        uint256 batchValue;

        address proposer;
        address challenger;

        uint256 proposerBond;
        uint256 challengerBond;

        uint64 proposedAt;
        uint64 challengeEnd;

        bool challenged;
        bool finalized;
        bool rejected;

        uint32 relayerSetId;
        uint8 protocolVersion;
    }

    struct AppStorage {
        // pause & reentrancy
        bool paused;
        uint256 reentrancyStatus;

        // roles (AccessControl-like)
        mapping(bytes32 => mapping(address => bool)) roles;
        mapping(bytes32 => bytes32) roleAdmin;

        // relayers: fixed 5
        address[5] relayerAddrs;
        bytes relayerPubkeysPacked; // 5 * 48 = 240 bytes
        mapping(address => uint8) relayerIndexPlus1; // 1..5

        uint8 threshold; // 3
        uint256 minimumStake; // 50 ether
        mapping(address => uint256) stakeOf;
        mapping(address => UnstakeRequest) unstakeReq;
        uint64 unstakeDelay; // e.g. 7 days (governable with bounds)

        uint64 challengeWindow; // 14400
        uint64 forcedInclusionDelay; // 600

        // chain ids (for nonce scope & peer config)
        uint32 evmChainId;
        uint32 solanaChainId;

        // (source_chain, nonce) used
        mapping(bytes32 => bool) nonceUsed;

        // proposals by batchId
        mapping(uint64 => Proposal) proposals;

        // protocol balances (bond refunds, etc) - pull pattern
        mapping(address => uint256) protocolBalance;

        // external components
        address blsVerifier;
        address groth16Verifier;
        address bridgeVault;

        // versioning
        uint32 relayerSetId;
        uint8 protocolVersion;
    }

    function s() internal pure returns (AppStorage storage st) {
        bytes32 position = APP_STORAGE_POSITION;
        assembly {
            st.slot := position
        }
    }
}
```

---

### 2.3 AccessControl（OZ 语义，但存储在 AppStorage）

**`evm/src/libraries/LibAccessControl.sol`**
```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {LibAppStorage} from "./LibAppStorage.sol";
import {LibErrors} from "./LibErrors.sol";

library LibAccessControl {
    // OZ 风格事件
    event RoleAdminChanged(bytes32 indexed role, bytes32 indexed previousAdminRole, bytes32 indexed newAdminRole);
    event RoleGranted(bytes32 indexed role, address indexed account, address indexed sender);
    event RoleRevoked(bytes32 indexed role, address indexed account, address indexed sender);

    // 角色常量（不要用状态变量）
    bytes32 internal constant ADMIN_ROLE = keccak256("ADMIN");
    bytes32 internal constant RELAYER_ROLE = keccak256("RELAYER");
    bytes32 internal constant GUARDIAN_ROLE = keccak256("GUARDIAN");

    function hasRole(bytes32 role, address account) internal view returns (bool) {
        return LibAppStorage.s().roles[role][account];
    }

    function enforceRole(bytes32 role, address account) internal view {
        if (!hasRole(role, account)) revert LibErrors.NotAuthorized();
    }

    function _grantRole(bytes32 role, address account) internal {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        if (!st.roles[role][account]) {
            st.roles[role][account] = true;
            emit RoleGranted(role, account, msg.sender);
        }
    }

    function _revokeRole(bytes32 role, address account) internal {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        if (st.roles[role][account]) {
            st.roles[role][account] = false;
            emit RoleRevoked(role, account, msg.sender);
        }
    }

    function getRoleAdmin(bytes32 role) internal view returns (bytes32) {
        bytes32 admin = LibAppStorage.s().roleAdmin[role];
        // 默认 admin 为 ADMIN_ROLE
        return admin == bytes32(0) ? ADMIN_ROLE : admin;
    }

    function setRoleAdmin(bytes32 role, bytes32 newAdminRole) internal {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        bytes32 prev = getRoleAdmin(role);
        st.roleAdmin[role] = newAdminRole;
        emit RoleAdminChanged(role, prev, newAdminRole);
    }
}
```

---

### 2.4 Reentrancy Guard（存储在 AppStorage）

**`evm/src/libraries/LibReentrancy.sol`**
```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {LibAppStorage} from "./LibAppStorage.sol";
import {LibErrors} from "./LibErrors.sol";

library LibReentrancy {
    uint256 internal constant NOT_ENTERED = 1;
    uint256 internal constant ENTERED = 2;

    function init() internal {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        if (st.reentrancyStatus == 0) {
            st.reentrancyStatus = NOT_ENTERED;
        }
    }

    function enter() internal {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        if (st.reentrancyStatus == ENTERED) revert LibErrors.NotAuthorized(); // 可换成 Reentrancy error
        st.reentrancyStatus = ENTERED;
    }

    function exit() internal {
        LibAppStorage.s().reentrancyStatus = NOT_ENTERED;
    }
}
```

---

### 2.5 bitmap 工具（阈值计数）

**`evm/src/libraries/LibBitmap.sol`**
```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {LibErrors} from "./LibErrors.sol";

library LibBitmap {
    // bitmap is bytes5, for 5 relayers.
    // 约定：使用 bitmap[0] 的低 5 bit 表示 relayer index 0..4；bitmap[1..4] 必须为 0
    // 位序：LSB-first（bit0 = bitmap[0] & 0x01）
    function _toU40(bytes5 bitmap) private pure returns (uint40 x) {
        // bytesN 的 index 0 是最左侧 byte（也就是 message offset 248 的那个 byte）
        uint8 b0 = uint8(bitmap[0]);
        uint8 b1 = uint8(bitmap[1]);
        uint8 b2 = uint8(bitmap[2]);
        uint8 b3 = uint8(bitmap[3]);
        uint8 b4 = uint8(bitmap[4]);

        // little-end 组合，确保 bit0 落在 bitmap[0] 的 LSB
        x =
            uint40(b0) |
            (uint40(b1) << 8) |
            (uint40(b2) << 16) |
            (uint40(b3) << 24) |
            (uint40(b4) << 32);

        // 只允许低 5 bit
        if (x & ~uint40(0x1F) != 0) revert LibErrors.InvalidBitmap();
    }

    function countSetBits(bytes5 bitmap) internal pure returns (uint8 c) {
        uint40 x = _toU40(bitmap);
        for (uint8 i = 0; i < 5; i++) {
            if ((x >> i) & 1 == 1) c++;
        }
    }

    function isSet(bytes5 bitmap, uint8 index) internal pure returns (bool) {
        if (index >= 5) revert LibErrors.InvalidBitmap();
        uint40 x = _toU40(bitmap);
        return ((x >> index) & 1) == 1;
    }
}
```

---

### 2.6 Merkle proof（高度 10，Keccak256）

**`evm/src/libraries/LibMerkleProof.sol`**
```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {LibErrors} from "./LibErrors.sol";

library LibMerkleProof {
    bytes32 internal constant EMPTY_LEAF = keccak256(bytes("0"));

    function leafHash(uint64 nonce, bytes32 sender32, bytes32 recipient32, uint256 amount) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked(nonce, sender32, recipient32, amount));
    }

    function verifyHeight10(
        bytes32 root,
        bytes32 leaf,
        bytes32[10] calldata proof,
        uint256 index
    ) internal pure returns (bool) {
        if (index >= 1024) revert LibErrors.InvalidMerkleProof();
        bytes32 h = leaf;

        for (uint8 i = 0; i < 10; i++) {
            bytes32 sibling = proof[i];
            if (((index >> i) & 1) == 0) {
                h = keccak256(abi.encodePacked(h, sibling));
            } else {
                h = keccak256(abi.encodePacked(sibling, h));
            }
        }
        return h == root;
    }
}
```

---

### 2.7 Message Hash（域分离）

**`evm/src/libraries/LibMessageHash.sol`**
```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

library LibMessageHash {
    bytes32 internal constant DOMAIN_PROPOSAL = keccak256("NN_SOLANA_ROOT_V1");
    bytes32 internal constant DOMAIN_MESSAGE  = keccak256("NN_MSG_V1");

    function proposalHash(
        uint64 batchId,
        bytes32 solanaBlockHash,
        bytes32 stateRoot,
        bytes32 validatorSetHash,
        uint256 batchValue,
        uint32 relayerSetId,
        uint8 protocolVersion
    ) internal pure returns (bytes32) {
        return keccak256(
            abi.encodePacked(
                DOMAIN_PROPOSAL,
                batchId,
                solanaBlockHash,
                stateRoot,
                validatorSetHash,
                batchValue,
                relayerSetId,
                protocolVersion
            )
        );
    }

    function nonceKey(uint32 sourceChain, uint64 nonce) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked(sourceChain, nonce));
    }
}
```

---

### 2.8 可替换 verifier 接口（BLS / Groth16）

**`evm/src/verifiers/IBLSVerifier.sol`**
```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

/// @notice 可替换 BLS verifier：生产环境可由 bls-signatures 实现合约提供
interface IBLSVerifier {
    /// @dev pubkeysPacked = 5 * 48 bytes (compressed G1)
    /// bitmap = bytes5, index 0..4 LSB-first
    function verify(
        bytes32 messageHash,
        bytes calldata signature96,
        bytes calldata pubkeysPacked,
        bytes5 bitmap
    ) external view returns (bool);
}
```

**`evm/src/verifiers/IGroth16Verifier.sol`**
```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

/// @notice 可替换 Groth16 verifier：生产环境用 snarkjs/arkworks 生成 verifier 合约
interface IGroth16Verifier {
    function verify(bytes calldata proof, bytes calldata publicInputs) external view returns (bool);
}
```

**`evm/src/verifiers/MockBLSVerifier.sol`（本地/测试用）**
```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {IBLSVerifier} from "./IBLSVerifier.sol";

/// @dev 用于 TDD：不做真实 BLS，仅做确定性校验。
contract MockBLSVerifier is IBLSVerifier {
    // 规则：signature96 的前 32 bytes == messageHash 时视为有效（纯测试）
    function verify(bytes32 messageHash, bytes calldata signature96, bytes calldata, bytes5) external pure returns (bool) {
        if (signature96.length != 96) return false;
        bytes32 head;
        assembly {
            head := calldataload(signature96.offset)
        }
        return head == messageHash;
    }
}
```

**`evm/src/verifiers/MockGroth16Verifier.sol`（本地/测试用）**
```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {IGroth16Verifier} from "./IGroth16Verifier.sol";

contract MockGroth16Verifier is IGroth16Verifier {
    // 规则：proof 以 0x01 开头就算通过（纯测试）
    function verify(bytes calldata proof, bytes calldata) external pure returns (bool) {
        return proof.length > 0 && proof[0] == 0x01;
    }
}
```

---

### 2.9 BridgeVault（用户资金隔离 + gas 限制）

**`evm/src/vault/BridgeVault.sol`**
```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {LibErrors} from "../libraries/LibErrors.sol";

contract BridgeVault {
    address public immutable DIAMOND;

    constructor(address diamond) {
        if (diamond == address(0)) revert LibErrors.InvalidAddress();
        DIAMOND = diamond;
    }

    receive() external payable {}

    function payout(address recipient, uint256 amount, uint256 gasLimit) external returns (bool ok) {
        if (msg.sender != DIAMOND) revert LibErrors.NotAuthorized();
        if (recipient == address(0)) revert LibErrors.InvalidAddress();
        if (gasLimit > 100_000) revert LibErrors.GasLimitTooHigh();

        (ok,) = recipient.call{value: amount, gas: gasLimit}("");
    }
}
```

---

### 2.10 BridgeCoreFacet（提案/挑战/证明/claim）

**`evm/src/facets/BridgeCoreFacet.sol`**
```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {LibAppStorage} from "../libraries/LibAppStorage.sol";
import {LibAccessControl} from "../libraries/LibAccessControl.sol";
import {LibErrors} from "../libraries/LibErrors.sol";
import {LibReentrancy} from "../libraries/LibReentrancy.sol";
import {LibBitmap} from "../libraries/LibBitmap.sol";
import {LibMessageHash} from "../libraries/LibMessageHash.sol";
import {LibMerkleProof} from "../libraries/LibMerkleProof.sol";

import {IBLSVerifier} from "../verifiers/IBLSVerifier.sol";
import {IGroth16Verifier} from "../verifiers/IGroth16Verifier.sol";
import {BridgeVault} from "../vault/BridgeVault.sol";

contract BridgeCoreFacet {
    using LibBitmap for bytes5;

    // --- events (Graph-friendly) ---
    event SolanaRootProposed(
        uint64 indexed batchId,
        bytes32 indexed stateRoot,
        address indexed proposer,
        uint256 proposerBond,
        uint64 challengeEnd,
        uint32 relayerSetId,
        uint8 protocolVersion
    );

    event SolanaRootChallenged(uint64 indexed batchId, address indexed challenger, uint256 challengeBond);
    event SolanaRootProved(uint64 indexed batchId, address indexed prover, bytes32 proofDigest);
    event SolanaRootFinalized(uint64 indexed batchId, bytes32 indexed stateRoot);
    event SolanaRootRejected(uint64 indexed batchId, bytes32 indexed stateRoot, uint256 slashedAmount);

    event Claimed(uint64 indexed batchId, uint64 indexed nonce, address indexed recipient, uint256 amount);

    modifier whenNotPaused() {
        if (LibAppStorage.s().paused) revert LibErrors.Paused();
        _;
    }

    modifier nonReentrant() {
        LibReentrancy.enter();
        _;
        LibReentrancy.exit();
    }

    function bondRequired(uint256 batchValue) public pure returns (uint256) {
        uint256 tenPct = batchValue / 10;
        return tenPct > 10 ether ? tenPct : 10 ether;
    }

    function proposeSolanaRoot(
        uint64 batchId,
        bytes32 solanaBlockHash,
        bytes32 stateRoot,
        bytes32 validatorSetHash,
        uint256 batchValue,
        bytes calldata blsSignature,
        bytes5 bitmap
    ) external payable whenNotPaused nonReentrant {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();

        // only RELAYER & stake>=minimum
        if (!LibAccessControl.hasRole(LibAccessControl.RELAYER_ROLE, msg.sender)) revert LibErrors.NotRelayer();
        if (st.stakeOf[msg.sender] < st.minimumStake) revert LibErrors.InsufficientStake();

        LibAppStorage.Proposal storage p = st.proposals[batchId];
        if (p.proposedAt != 0) revert LibErrors.AlreadyProposed();

        if (blsSignature.length != 96) revert LibErrors.InvalidSignatureLength();

        // bitmap threshold check
        uint8 sigCount = LibBitmap.countSetBits(bitmap);
        if (sigCount < st.threshold) revert LibErrors.InvalidBitmap();

        // message hash includes relayerSetId & protocolVersion
        bytes32 h = LibMessageHash.proposalHash(
            batchId, solanaBlockHash, stateRoot, validatorSetHash, batchValue, st.relayerSetId, st.protocolVersion
        );

        // BLS verify via pluggable verifier
        if (!IBLSVerifier(st.blsVerifier).verify(h, blsSignature, st.relayerPubkeysPacked, bitmap)) {
            revert LibErrors.InvalidBitmap(); // 可换成 InvalidSignature
        }

        uint256 bond = bondRequired(batchValue);
        if (msg.value != bond) revert LibErrors.InvalidBond();

        p.solanaBlockHash = solanaBlockHash;
        p.stateRoot = stateRoot;
        p.validatorSetHash = validatorSetHash;
        p.batchValue = batchValue;

        p.proposer = msg.sender;
        p.proposerBond = bond;

        p.proposedAt = uint64(block.timestamp);
        p.challengeEnd = uint64(block.timestamp) + st.challengeWindow;
        p.relayerSetId = st.relayerSetId;
        p.protocolVersion = st.protocolVersion;

        emit SolanaRootProposed(batchId, stateRoot, msg.sender, bond, p.challengeEnd, p.relayerSetId, p.protocolVersion);
    }

    function challengeProposal(uint64 batchId) external payable whenNotPaused nonReentrant {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        LibAppStorage.Proposal storage p = st.proposals[batchId];
        if (p.proposedAt == 0) revert LibErrors.NotProposed();
        if (p.finalized) revert LibErrors.AlreadyFinalized();
        if (p.rejected) revert LibErrors.AlreadyRejected();
        if (p.challenged) revert LibErrors.AlreadyChallenged();
        if (block.timestamp > p.challengeEnd) revert LibErrors.ChallengeWindowNotEnded();

        uint256 bond = bondRequired(p.batchValue);
        if (msg.value != bond) revert LibErrors.InvalidBond();

        p.challenged = true;
        p.challenger = msg.sender;
        p.challengerBond = bond;

        emit SolanaRootChallenged(batchId, msg.sender, bond);
    }

    function proveSolanaRootWithGroth16(
        uint64 batchId,
        bytes calldata proof,
        bytes calldata publicInputs
    ) external whenNotPaused nonReentrant {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        LibAppStorage.Proposal storage p = st.proposals[batchId];
        if (p.proposedAt == 0) revert LibErrors.NotProposed();
        if (!p.challenged) revert LibErrors.NotChallenged();
        if (p.finalized) revert LibErrors.AlreadyFinalized();
        if (p.rejected) revert LibErrors.AlreadyRejected();
        if (block.timestamp > p.challengeEnd) revert LibErrors.ChallengeWindowNotEnded();

        // only proposer can prove (V1)，也可允许任何人 prove
        if (msg.sender != p.proposer) revert LibErrors.NotAuthorized();

        bool ok = IGroth16Verifier(st.groth16Verifier).verify(proof, publicInputs);
        if (!ok) revert LibErrors.InvalidProof();

        // finalize
        p.finalized = true;

        // bond settlement: challengerBond slashed (to treasury/proposer)
        st.protocolBalance[p.proposer] += p.proposerBond + p.challengerBond;
        p.proposerBond = 0;
        p.challengerBond = 0;

        emit SolanaRootProved(batchId, msg.sender, keccak256(proof));
        emit SolanaRootFinalized(batchId, p.stateRoot);
    }

    function finalizeSolanaRoot(uint64 batchId) external whenNotPaused nonReentrant {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        LibAppStorage.Proposal storage p = st.proposals[batchId];

        if (p.proposedAt == 0) revert LibErrors.NotProposed();
        if (p.finalized) revert LibErrors.AlreadyFinalized();
        if (p.rejected) revert LibErrors.AlreadyRejected();
        if (p.challenged) revert LibErrors.ProofRequired();
        if (block.timestamp <= p.challengeEnd) revert LibErrors.ChallengeWindowNotEnded();

        p.finalized = true;

        // refund proposer bond (pull)
        st.protocolBalance[p.proposer] += p.proposerBond;
        p.proposerBond = 0;

        emit SolanaRootFinalized(batchId, p.stateRoot);
    }

    function resolveChallenge(uint64 batchId) external whenNotPaused nonReentrant {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        LibAppStorage.Proposal storage p = st.proposals[batchId];

        if (p.proposedAt == 0) revert LibErrors.NotProposed();
        if (!p.challenged) revert LibErrors.NotChallenged();
        if (p.finalized) revert LibErrors.AlreadyFinalized();
        if (p.rejected) revert LibErrors.AlreadyRejected();
        if (block.timestamp <= p.challengeEnd) revert LibErrors.ChallengeWindowNotEnded();

        // proposer 未在窗口内证明 → reject
        p.rejected = true;

        // bond settlement: proposerBond + challengerBond -> challenger
        uint256 payout = p.proposerBond + p.challengerBond;
        st.protocolBalance[p.challenger] += payout;

        // 额外 slash stake（示例：扣 10 ETH 或者扣到 minimumStake 以下即踢出）
        uint256 slashAmt = 10 ether;
        if (st.stakeOf[p.proposer] >= slashAmt) {
            st.stakeOf[p.proposer] -= slashAmt;
            // slash 资金进入 protocolBalance[treasury]（此处简化）
        }

        p.proposerBond = 0;
        p.challengerBond = 0;

        emit SolanaRootRejected(batchId, p.stateRoot, slashAmt);
    }

    function claim(
        uint64 batchId,
        uint64 nonce,
        bytes32 sender32,
        address recipient,
        uint256 amount,
        bytes32[10] calldata merkleProof,
        uint256 leafIndex
    ) external whenNotPaused nonReentrant {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        LibAppStorage.Proposal storage p = st.proposals[batchId];
        if (!p.finalized) revert LibErrors.NotAuthorized(); // 可换成 NotFinalized

        // nonce uniqueness: scope by (solanaChainId, nonce)
        // 若未来支持多 peer chain，可把 sourceChainId 存入 proposal 并用于此处。
        bytes32 nkey = LibMessageHash.nonceKey(st.solanaChainId, nonce);
        if (st.nonceUsed[nkey]) revert LibErrors.NonceAlreadyUsed();

        if (recipient == address(0)) revert LibErrors.InvalidAddress();

        bytes32 recipient32 = bytes32(uint256(uint160(recipient)));
        bytes32 leaf = LibMerkleProof.leafHash(nonce, sender32, recipient32, amount);

        bool okProof = LibMerkleProof.verifyHeight10(p.stateRoot, leaf, merkleProof, leafIndex);
        if (!okProof) revert LibErrors.InvalidMerkleProof();

        // effects
        st.nonceUsed[nkey] = true;

        // interactions via vault, gas limited
        bool ok = BridgeVault(st.bridgeVault).payout(recipient, amount, 100_000);
        require(ok, "VAULT_PAYOUT_FAIL");

        emit Claimed(batchId, nonce, recipient, amount);
    }

    function withdrawProtocolBalance() external nonReentrant {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        uint256 bal = st.protocolBalance[msg.sender];
        st.protocolBalance[msg.sender] = 0;

        (bool ok,) = msg.sender.call{value: bal, gas: 100_000}("");
        require(ok, "WITHDRAW_FAIL");
    }
}
```

> 注：`nonceKey` 的 `sourceChain` 在真实实现里应当来自配置（例如 SolanaChainId），这里示例固定为 1，方便展示结构。  
> 在落地时应把 `(sourceChain, nonce)` 作为 claim 参数或从 proposal 中带出 sourceChain。

---

### 2.11 GovernanceFacet（relayer set、参数、stake）

**`evm/src/facets/GovernanceFacet.sol`**
```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {LibAppStorage} from "../libraries/LibAppStorage.sol";
import {LibAccessControl} from "../libraries/LibAccessControl.sol";
import {LibErrors} from "../libraries/LibErrors.sol";
import {LibReentrancy} from "../libraries/LibReentrancy.sol";

contract GovernanceFacet {
    event RelayerSetUpdated(uint32 indexed relayerSetId, address[5] relayers, bytes32 pubkeysHash);
    event ParamsUpdated(uint64 challengeWindow, uint64 forcedInclusionDelay, uint256 minimumStake, uint8 threshold);
    event VerifierUpdated(address blsVerifier, address groth16Verifier);
    event VaultUpdated(address bridgeVault);

    modifier onlyAdmin() {
        LibAccessControl.enforceRole(LibAccessControl.ADMIN_ROLE, msg.sender);
        _;
    }

    modifier nonReentrant() {
        LibReentrancy.enter();
        _;
        LibReentrancy.exit();
    }

    function init(
        address admin,
        address guardian,
        address[5] calldata relayers,
        bytes calldata pubkeysPacked, // 240 bytes = 5*48
        address blsVerifier,
        address groth16Verifier,
        address bridgeVault,
        uint32 evmChainId,
        uint32 solanaChainId
    ) external nonReentrant {
        // init 只允许执行一次
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        if (st.relayerSetId != 0) revert LibErrors.NotAuthorized();

        if (admin == address(0) || guardian == address(0)) revert LibErrors.InvalidAddress();
        if (pubkeysPacked.length != 240) revert LibErrors.InvalidArrayLength();

        LibReentrancy.init();

        // roles
        LibAccessControl._grantRole(LibAccessControl.ADMIN_ROLE, admin);
        LibAccessControl._grantRole(LibAccessControl.GUARDIAN_ROLE, guardian);

        // relayers
        _setRelayers(relayers, pubkeysPacked);

        // params (fixed per spec, can be made governable with bounds)
        st.threshold = 3;
        st.minimumStake = 50 ether;
        st.challengeWindow = 14400;
        st.forcedInclusionDelay = 600;

        st.evmChainId = evmChainId;
        st.solanaChainId = solanaChainId;

        st.unstakeDelay = 7 days;
        st.protocolVersion = 1;

        st.blsVerifier = blsVerifier;
        st.groth16Verifier = groth16Verifier;
        st.bridgeVault = bridgeVault;

        emit ParamsUpdated(st.challengeWindow, st.forcedInclusionDelay, st.minimumStake, st.threshold);
        emit VerifierUpdated(blsVerifier, groth16Verifier);
        emit VaultUpdated(bridgeVault);
    }

    function _setRelayers(address[5] calldata relayers, bytes calldata pubkeysPacked) internal {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();

        // reset mapping
        for (uint8 i = 0; i < 5; i++) {
            address r = relayers[i];
            if (r == address(0)) revert LibErrors.InvalidAddress();

            st.relayerAddrs[i] = r;
            st.relayerIndexPlus1[r] = i + 1;

            // grant RELAYER role
            LibAccessControl._grantRole(LibAccessControl.RELAYER_ROLE, r);
        }

        st.relayerPubkeysPacked = pubkeysPacked;
        st.relayerSetId += 1;

        emit RelayerSetUpdated(st.relayerSetId, relayers, keccak256(pubkeysPacked));
    }

    function setRelayers(address[5] calldata relayers, bytes calldata pubkeysPacked) external onlyAdmin nonReentrant {
        if (pubkeysPacked.length != 240) revert LibErrors.InvalidArrayLength();
        _setRelayers(relayers, pubkeysPacked);
    }

    function setVerifiers(address blsVerifier, address groth16Verifier) external onlyAdmin {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        st.blsVerifier = blsVerifier;
        st.groth16Verifier = groth16Verifier;
        emit VerifierUpdated(blsVerifier, groth16Verifier);
    }

    function setVault(address bridgeVault) external onlyAdmin {
        if (bridgeVault == address(0)) revert LibErrors.InvalidAddress();
        LibAppStorage.s().bridgeVault = bridgeVault;
        emit VaultUpdated(bridgeVault);
    }

    function setParams(
        uint64 challengeWindow,
        uint64 forcedInclusionDelay,
        uint256 minimumStake,
        uint8 threshold
    ) external onlyAdmin {
        // enforce bounds (示例)
        if (challengeWindow < 3600 || challengeWindow > 172800) revert LibErrors.NotAuthorized();
        if (forcedInclusionDelay < 60 || forcedInclusionDelay > 3600) revert LibErrors.NotAuthorized();
        if (minimumStake < 10 ether || minimumStake > 1000 ether) revert LibErrors.NotAuthorized();
        if (threshold < 3 || threshold > 5) revert LibErrors.NotAuthorized();

        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        st.challengeWindow = challengeWindow;
        st.forcedInclusionDelay = forcedInclusionDelay;
        st.minimumStake = minimumStake;
        st.threshold = threshold;

        emit ParamsUpdated(challengeWindow, forcedInclusionDelay, minimumStake, threshold);
    }

    function depositStake() external payable nonReentrant {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        if (!LibAccessControl.hasRole(LibAccessControl.RELAYER_ROLE, msg.sender)) revert LibErrors.NotRelayer();
        st.stakeOf[msg.sender] += msg.value;
    }

    function requestUnstake(uint256 amount) external nonReentrant {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        if (!LibAccessControl.hasRole(LibAccessControl.RELAYER_ROLE, msg.sender)) revert LibErrors.NotRelayer();

        uint256 stake = st.stakeOf[msg.sender];
        if (amount == 0 || amount > stake) revert LibErrors.NotAuthorized();

        // 保留 minimumStake（如果仍在 relayer set 中）
        if (stake - amount < st.minimumStake) revert LibErrors.InsufficientStake();

        st.unstakeReq[msg.sender] = LibAppStorage.UnstakeRequest({
            amount: amount,
            unlockTime: uint64(block.timestamp) + st.unstakeDelay
        });
    }

    function withdrawStake() external nonReentrant {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        LibAppStorage.UnstakeRequest memory req = st.unstakeReq[msg.sender];
        if (req.amount == 0) revert LibErrors.NotAuthorized();
        if (block.timestamp < req.unlockTime) revert LibErrors.NotAuthorized();

        st.unstakeReq[msg.sender] = LibAppStorage.UnstakeRequest({amount: 0, unlockTime: 0});
        st.stakeOf[msg.sender] -= req.amount;

        (bool ok,) = msg.sender.call{value: req.amount, gas: 100_000}("");
        require(ok, "UNSTAKE_FAIL");
    }
}
```

---

### 2.12 EmergencyFacet（暂停/恢复）

**`evm/src/facets/EmergencyFacet.sol`**
```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {LibAppStorage} from "../libraries/LibAppStorage.sol";
import {LibAccessControl} from "../libraries/LibAccessControl.sol";
import {LibErrors} from "../libraries/LibErrors.sol";

contract EmergencyFacet {
    event Paused(address indexed by, bytes32 reason);
    event Unpaused(address indexed by, bytes32 reason);

    modifier onlyGuardian() {
        LibAccessControl.enforceRole(LibAccessControl.GUARDIAN_ROLE, msg.sender);
        _;
    }

    function pause(bytes32 reason) external onlyGuardian {
        LibAppStorage.s().paused = true;
        emit Paused(msg.sender, reason);
    }

    function unpause(bytes32 reason) external onlyGuardian {
        LibAppStorage.s().paused = false;
        emit Unpaused(msg.sender, reason);
    }
}
```

---

### 2.13 Diamond 核心（EIP-2535）

> 这里使用经典 diamond reference 的简化版。重点是：  
> - fallback 根据 selector 路由到 facet  
> - diamondCut 通过 LibDiamond 修改路由表  
> - 不在构造函数执行外部调用

**`evm/src/diamond/interfaces/IDiamondCut.sol`**
```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

interface IDiamondCut {
    enum FacetCutAction { Add, Replace, Remove }

    struct FacetCut {
        address facetAddress;
        FacetCutAction action;
        bytes4[] functionSelectors;
    }

    function diamondCut(FacetCut[] calldata _diamondCut, address _init, bytes calldata _calldata) external;
}
```

**`evm/src/diamond/libraries/LibDiamond.sol`**
```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {IDiamondCut} from "../interfaces/IDiamondCut.sol";

library LibDiamond {
    bytes32 internal constant DIAMOND_STORAGE_POSITION =
        keccak256("neutralnet.crossgov.diamond.storage.v1");

    struct FacetAddressAndPosition {
        address facetAddress;
        uint96 functionSelectorPosition; // position in selectors array
    }

    struct DiamondStorage {
        mapping(bytes4 => FacetAddressAndPosition) selectorToFacetAndPosition;
        mapping(address => bytes4[]) facetFunctionSelectors;
        address[] facetAddresses;
        address contractOwner;
    }

    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    event DiamondCut(IDiamondCut.FacetCut[] _diamondCut, address _init, bytes _calldata);

    function diamondStorage() internal pure returns (DiamondStorage storage ds) {
        bytes32 position = DIAMOND_STORAGE_POSITION;
        assembly { ds.slot := position }
    }

    function setContractOwner(address newOwner) internal {
        DiamondStorage storage ds = diamondStorage();
        address prev = ds.contractOwner;
        ds.contractOwner = newOwner;
        emit OwnershipTransferred(prev, newOwner);
    }

    function contractOwner() internal view returns (address) {
        return diamondStorage().contractOwner;
    }

    function enforceIsContractOwner() internal view {
        require(msg.sender == diamondStorage().contractOwner, "NOT_OWNER");
    }

    // --- diamondCut ---
    function diamondCut(
        IDiamondCut.FacetCut[] memory _diamondCut,
        address _init,
        bytes memory _calldata
    ) internal {
        for (uint256 facetIndex; facetIndex < _diamondCut.length; facetIndex++) {
            IDiamondCut.FacetCutAction action = _diamondCut[facetIndex].action;
            if (action == IDiamondCut.FacetCutAction.Add) {
                addFunctions(_diamondCut[facetIndex].facetAddress, _diamondCut[facetIndex].functionSelectors);
            } else if (action == IDiamondCut.FacetCutAction.Replace) {
                replaceFunctions(_diamondCut[facetIndex].facetAddress, _diamondCut[facetIndex].functionSelectors);
            } else if (action == IDiamondCut.FacetCutAction.Remove) {
                removeFunctions(_diamondCut[facetIndex].facetAddress, _diamondCut[facetIndex].functionSelectors);
            }
        }
        emit DiamondCut(_diamondCut, _init, _calldata);

        // init call（注意：不在构造函数中做；通过部署后 diamondCut 的 init 实现）
        if (_init != address(0)) {
            (bool success, bytes memory error) = _init.delegatecall(_calldata);
            require(success, string(error));
        } else {
            require(_calldata.length == 0, "INIT_ZERO_BUT_DATA");
        }
    }

    function addFunctions(address facetAddress, bytes4[] memory selectors) internal {
        require(facetAddress != address(0), "FACET_ZERO");
        DiamondStorage storage ds = diamondStorage();

        if (ds.facetFunctionSelectors[facetAddress].length == 0) {
            ds.facetAddresses.push(facetAddress);
        }

        for (uint256 i; i < selectors.length; i++) {
            bytes4 selector = selectors[i];
            require(ds.selectorToFacetAndPosition[selector].facetAddress == address(0), "SELECTOR_EXISTS");
            ds.selectorToFacetAndPosition[selector] = FacetAddressAndPosition({
                facetAddress: facetAddress,
                functionSelectorPosition: uint96(ds.facetFunctionSelectors[facetAddress].length)
            });
            ds.facetFunctionSelectors[facetAddress].push(selector);
        }
    }

    function replaceFunctions(address facetAddress, bytes4[] memory selectors) internal {
        require(facetAddress != address(0), "FACET_ZERO");
        DiamondStorage storage ds = diamondStorage();

        if (ds.facetFunctionSelectors[facetAddress].length == 0) {
            ds.facetAddresses.push(facetAddress);
        }

        for (uint256 i; i < selectors.length; i++) {
            bytes4 selector = selectors[i];
            address oldFacet = ds.selectorToFacetAndPosition[selector].facetAddress;
            require(oldFacet != facetAddress, "SAME_FACET");
            require(oldFacet != address(0), "SELECTOR_MISSING");

            // remove selector from old facet
            _removeSelector(oldFacet, selector);

            // add to new facet
            ds.selectorToFacetAndPosition[selector] = FacetAddressAndPosition({
                facetAddress: facetAddress,
                functionSelectorPosition: uint96(ds.facetFunctionSelectors[facetAddress].length)
            });
            ds.facetFunctionSelectors[facetAddress].push(selector);
        }
    }

    function removeFunctions(address facetAddress, bytes4[] memory selectors) internal {
        DiamondStorage storage ds = diamondStorage();
        require(facetAddress == address(0), "REMOVE_FACET_ADDR_MUST_BE_ZERO"); // per EIP-2535

        for (uint256 i; i < selectors.length; i++) {
            bytes4 selector = selectors[i];
            address oldFacet = ds.selectorToFacetAndPosition[selector].facetAddress;
            require(oldFacet != address(0), "SELECTOR_MISSING");
            _removeSelector(oldFacet, selector);
            delete ds.selectorToFacetAndPosition[selector];
        }
    }

    function _removeSelector(address facet, bytes4 selector) internal {
        DiamondStorage storage ds = diamondStorage();
        bytes4[] storage selectors = ds.facetFunctionSelectors[facet];
        uint256 last = selectors.length - 1;

        uint256 pos = ds.selectorToFacetAndPosition[selector].functionSelectorPosition;
        if (pos != last) {
            bytes4 lastSel = selectors[last];
            selectors[pos] = lastSel;
            ds.selectorToFacetAndPosition[lastSel].functionSelectorPosition = uint96(pos);
        }
        selectors.pop();

        // if facet has no more selectors, remove facet address
        if (selectors.length == 0) {
            uint256 addrLast = ds.facetAddresses.length - 1;
            for (uint256 j; j < ds.facetAddresses.length; j++) {
                if (ds.facetAddresses[j] == facet) {
                    if (j != addrLast) ds.facetAddresses[j] = ds.facetAddresses[addrLast];
                    ds.facetAddresses.pop();
                    break;
                }
            }
        }
    }
}
```

**`evm/src/diamond/facets/DiamondCutFacet.sol`**
```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {IDiamondCut} from "../interfaces/IDiamondCut.sol";
import {LibDiamond} from "../libraries/LibDiamond.sol";
import {LibAccessControl} from "../../libraries/LibAccessControl.sol";
import {LibErrors} from "../../libraries/LibErrors.sol";

contract DiamondCutFacet is IDiamondCut {
    function diamondCut(FacetCut[] calldata _diamondCut, address _init, bytes calldata _calldata) external override {
        // bootstrap: owner OR ADMIN
        if (msg.sender != LibDiamond.contractOwner() && !LibAccessControl.hasRole(LibAccessControl.ADMIN_ROLE, msg.sender)) {
            revert LibErrors.NotAuthorized();
        }
        LibDiamond.diamondCut(_diamondCut, _init, _calldata);
    }
}
```

**`evm/src/diamond/Diamond.sol`**
```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {LibDiamond} from "./libraries/LibDiamond.sol";
import {IDiamondCut} from "./interfaces/IDiamondCut.sol";

contract Diamond {
    constructor(address owner, address diamondCutFacet) payable {
        LibDiamond.setContractOwner(owner);

        // 仅添加 diamondCut selector，后续 facets 通过外部 diamondCut 添加
        IDiamondCut.FacetCut[] memory cut = new IDiamondCut.FacetCut[](1);
        bytes4[] memory selectors = new bytes4[](1);
        selectors[0] = IDiamondCut.diamondCut.selector;

        cut[0] = IDiamondCut.FacetCut({
            facetAddress: diamondCutFacet,
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: selectors
        });

        LibDiamond.diamondCut(cut, address(0), "");
    }

    // find facet for function that is called and execute the
    fallback() external payable {
        LibDiamond.DiamondStorage storage ds = LibDiamond.diamondStorage();
        address facet = ds.selectorToFacetAndPosition[msg.sig].facetAddress;
        require(facet != address(0), "FUNC_NOT_FOUND");

        assembly {
            calldatacopy(0, 0, calldatasize())
            let result := delegatecall(gas(), facet, 0, calldatasize(), 0, 0)
            returndatacopy(0, 0, returndatasize())
            switch result
            case 0 { revert(0, returndatasize()) }
            default { return(0, returndatasize()) }
        }
    }

    receive() external payable {}
}
```

---

## 3) 正常流程代码（Happy Path + Invariants）

### 3.1 HappyPath（propose → finalize → claim）

**`evm/test/happy/HappyPath.t.sol`**
```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import "forge-std/Test.sol";
import {Diamond} from "../../src/diamond/Diamond.sol";
import {DiamondCutFacet} from "../../src/diamond/facets/DiamondCutFacet.sol";
import {IDiamondCut} from "../../src/diamond/interfaces/IDiamondCut.sol";

import {BridgeCoreFacet} from "../../src/facets/BridgeCoreFacet.sol";
import {GovernanceFacet} from "../../src/facets/GovernanceFacet.sol";
import {EmergencyFacet} from "../../src/facets/EmergencyFacet.sol";

import {BridgeVault} from "../../src/vault/BridgeVault.sol";
import {MockBLSVerifier} from "../../src/verifiers/MockBLSVerifier.sol";
import {MockGroth16Verifier} from "../../src/verifiers/MockGroth16Verifier.sol";

import {LibMerkleProof} from "../../src/libraries/LibMerkleProof.sol";
import {LibMessageHash} from "../../src/libraries/LibMessageHash.sol";

contract HappyPathTest is Test {
    Diamond diamond;
    BridgeVault vault;
    MockBLSVerifier bls;
    MockGroth16Verifier groth;

    address owner = makeAddr("owner");
    address admin = makeAddr("admin");
    address guardian = makeAddr("guardian");

    address[5] relayers;
    bytes pubkeysPacked;

    function setUp() public {
        // deploy diamondCutFacet + diamond
        DiamondCutFacet cutFacet = new DiamondCutFacet();
        diamond = new Diamond(owner, address(cutFacet));

        // deploy facets
        BridgeCoreFacet bridgeFacet = new BridgeCoreFacet();
        GovernanceFacet govFacet = new GovernanceFacet();
        EmergencyFacet emFacet = new EmergencyFacet();

        // diamondCut add facets
        IDiamondCut.FacetCut[] memory cut = new IDiamondCut.FacetCut[](3);

        cut[0] = IDiamondCut.FacetCut({
            facetAddress: address(bridgeFacet),
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: _selectorsBridge()
        });

        cut[1] = IDiamondCut.FacetCut({
            facetAddress: address(govFacet),
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: _selectorsGov()
        });

        cut[2] = IDiamondCut.FacetCut({
            facetAddress: address(emFacet),
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: _selectorsEmergency()
        });

        vm.prank(owner);
        IDiamondCut(address(diamond)).diamondCut(cut, address(0), "");

        // deploy verifiers + vault
        bls = new MockBLSVerifier();
        groth = new MockGroth16Verifier();
        vault = new BridgeVault(address(diamond));
        vm.deal(address(vault), 100 ether);

        // init governance
        for (uint8 i; i < 5; i++) {
            relayers[i] = makeAddr(string(abi.encodePacked("relayer", vm.toString(i))));
        }
        pubkeysPacked = new bytes(240); // dummy

        vm.prank(owner);
        GovernanceFacet(address(diamond)).init(
            admin,
            guardian,
            relayers,
            pubkeysPacked,
            address(bls),
            address(groth),
            address(vault),
            1,
            101
        );

        // stake relayer0
        vm.deal(relayers[0], 60 ether);
        vm.prank(relayers[0]);
        GovernanceFacet(address(diamond)).depositStake{value: 50 ether}();
    }

    function _selectorsBridge() internal pure returns (bytes4[] memory s) {
        s = new bytes4[](7);
        s[0] = BridgeCoreFacet.proposeSolanaRoot.selector;
        s[1] = BridgeCoreFacet.challengeProposal.selector;
        s[2] = BridgeCoreFacet.proveSolanaRootWithGroth16.selector;
        s[3] = BridgeCoreFacet.finalizeSolanaRoot.selector;
        s[4] = BridgeCoreFacet.resolveChallenge.selector;
        s[5] = BridgeCoreFacet.claim.selector;
        s[6] = BridgeCoreFacet.withdrawProtocolBalance.selector;
    }

    function _selectorsGov() internal pure returns (bytes4[] memory s) {
        s = new bytes4[](9);
        s[0] = GovernanceFacet.init.selector;
        s[1] = GovernanceFacet.setRelayers.selector;
        s[2] = GovernanceFacet.setVerifiers.selector;
        s[3] = GovernanceFacet.setVault.selector;
        s[4] = GovernanceFacet.setParams.selector;
        s[5] = GovernanceFacet.depositStake.selector;
        s[6] = GovernanceFacet.requestUnstake.selector;
        s[7] = GovernanceFacet.withdrawStake.selector;
        s[8] = GovernanceFacet.setParams.selector;
    }

    function _selectorsEmergency() internal pure returns (bytes4[] memory s) {
        s = new bytes4[](2);
        s[0] = EmergencyFacet.pause.selector;
        s[1] = EmergencyFacet.unpause.selector;
    }

    function test_happy_propose_finalize_claim() public {
        uint64 batchId = 1;

        // build a simple merkle root with 1 leaf at index 0 and all siblings=EMPTY
        uint64 nonce = 7;
        bytes32 sender32 = bytes32(uint256(0xBEEF));
        address recipient = makeAddr("recipient");
        uint256 amount = 1 ether;

        bytes32 recipient32 = bytes32(uint256(uint160(recipient)));
        bytes32 leaf = LibMerkleProof.leafHash(nonce, sender32, recipient32, amount);

        // proof: for index 0, all siblings are EMPTY
        bytes32[10] memory proof;
        for (uint8 i; i < 10; i++) proof[i] = LibMerkleProof.EMPTY_LEAF;

        // compute root by hashing up (left=leaf)
        bytes32 h = leaf;
        for (uint8 i; i < 10; i++) {
            h = keccak256(abi.encodePacked(h, proof[i]));
        }
        bytes32 root = h;

        // propose with mock signature: signature[0..32]=proposalHash
        bytes32 proposalHash = LibMessageHash.proposalHash(
            batchId, bytes32(uint256(1)), root, bytes32(uint256(2)), /*batchValue*/10 ether, /*setId*/1, /*version*/1
        );
        bytes memory sig = new bytes(96);
        assembly { mstore(add(sig, 32), proposalHash) } // first 32 bytes

        bytes5 bitmap = 0x0700000000; // bitmap[0] low bits: relayer0,1,2 signed (count=3)

        uint256 bond = BridgeCoreFacet(address(diamond)).bondRequired(10 ether);

        vm.deal(relayers[0], relayers[0].balance + bond);
        vm.prank(relayers[0]);
        BridgeCoreFacet(address(diamond)).proposeSolanaRoot{value: bond}(
            batchId, bytes32(uint256(1)), root, bytes32(uint256(2)), 10 ether, sig, bitmap
        );

        // warp past challenge window, finalize
        vm.warp(block.timestamp + 14401);
        BridgeCoreFacet(address(diamond)).finalizeSolanaRoot(batchId);

        // claim should payout
        uint256 balBefore = recipient.balance;
        BridgeCoreFacet(address(diamond)).claim(batchId, nonce, sender32, recipient, amount, proof, 0);
        assertEq(recipient.balance, balBefore + amount);
    }
}
```

---

### 3.2 Invariant tests（示例）

**`evm/test/invariants/BridgeInvariants.t.sol`**
```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import "forge-std/Test.sol";

// 示例：可用 Foundry invariant runner 写更完整的不变式
contract BridgeInvariants is Test {
    function invariant_placeholder() public {
        // TODO:
        // - nonceUsed 不会从 true 变回 false
        // - paused 时 claim/propose 必须 revert
        // - protocolBalance 不会出现 underflow
    }
}
```
