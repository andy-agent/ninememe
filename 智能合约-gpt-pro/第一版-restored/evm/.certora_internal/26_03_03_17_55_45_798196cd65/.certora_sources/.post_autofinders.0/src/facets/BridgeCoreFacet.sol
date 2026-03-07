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

    function bondRequired(uint256 batchValue) public pure returns (uint256) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00000000, 1037618708480) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00000001, 1) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00000005, 1) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00006000, batchValue) }
        uint256 tenPct = batchValue / 10;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000001,tenPct)}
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
        LibAppStorage.AppStorage storage st = LibAppStorage.s();assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00010002,0)}

        // only RELAYER & stake>=minimum
        if (!LibAccessControl.hasRole(LibAccessControl.RELAYER_ROLE, msg.sender)) revert LibErrors.NotRelayer();
        if (st.stakeOf[msg.sender] < st.minimumStake) revert LibErrors.InsufficientStake();

        LibAppStorage.Proposal storage p = st.proposals[batchId];assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00010003,0)}
        if (p.proposedAt != 0) revert LibErrors.AlreadyProposed();

        if (blsSignature.length != 96) revert LibErrors.InvalidSignatureLength();

        // bitmap threshold check
        uint8 sigCount = LibBitmap.countSetBits(bitmap);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000004,sigCount)}
        if (sigCount < st.threshold) revert LibErrors.InvalidBitmap();

        // message hash includes relayerSetId & protocolVersion
        bytes32 h = LibMessageHash.proposalHash(
            batchId, solanaBlockHash, stateRoot, validatorSetHash, batchValue, st.relayerSetId, st.protocolVersion
        );assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000005,h)}

        // BLS verify via pluggable verifier
        if (!IBLSVerifier(st.blsVerifier).verify(h, blsSignature, st.relayerPubkeysPacked, bitmap)) {
            revert LibErrors.InvalidBitmap(); // 可换成 InvalidSignature
        }

        uint256 bond = bondRequired(batchValue);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000006,bond)}
        if (msg.value != bond) revert LibErrors.InvalidBond();

        p.solanaBlockHash = solanaBlockHash;bytes32 certora_local29 = p.solanaBlockHash;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000001d,certora_local29)}
        p.stateRoot = stateRoot;bytes32 certora_local30 = p.stateRoot;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000001e,certora_local30)}
        p.validatorSetHash = validatorSetHash;bytes32 certora_local31 = p.validatorSetHash;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000001f,certora_local31)}
        p.batchValue = batchValue;uint256 certora_local32 = p.batchValue;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000020,certora_local32)}

        p.proposer = msg.sender;address certora_local33 = p.proposer;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000021,certora_local33)}
        p.proposerBond = bond;uint256 certora_local34 = p.proposerBond;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000022,certora_local34)}

        p.proposedAt = uint64(block.timestamp);uint64 certora_local35 = p.proposedAt;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000023,certora_local35)}
        p.challengeEnd = uint64(block.timestamp) + st.challengeWindow;uint64 certora_local36 = p.challengeEnd;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000024,certora_local36)}
        p.relayerSetId = st.relayerSetId;uint32 certora_local37 = p.relayerSetId;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000025,certora_local37)}
        p.protocolVersion = st.protocolVersion;uint8 certora_local38 = p.protocolVersion;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000026,certora_local38)}

        emit SolanaRootProposed(batchId, stateRoot, msg.sender, bond, p.challengeEnd, p.relayerSetId, p.protocolVersion);
    }

    function challengeProposal(uint64 batchId) external payable whenNotPaused nonReentrant {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00010007,0)}
        LibAppStorage.Proposal storage p = st.proposals[batchId];assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00010008,0)}
        if (p.proposedAt == 0) revert LibErrors.NotProposed();
        if (p.finalized) revert LibErrors.AlreadyFinalized();
        if (p.rejected) revert LibErrors.AlreadyRejected();
        if (p.challenged) revert LibErrors.AlreadyChallenged();
        if (block.timestamp > p.challengeEnd) revert LibErrors.ChallengeWindowNotEnded();

        uint256 bond = bondRequired(p.batchValue);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000009,bond)}
        if (msg.value != bond) revert LibErrors.InvalidBond();

        p.challenged = true;bool certora_local39 = p.challenged;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000027,certora_local39)}
        p.challenger = msg.sender;address certora_local40 = p.challenger;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000028,certora_local40)}
        p.challengerBond = bond;uint256 certora_local41 = p.challengerBond;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000029,certora_local41)}

        emit SolanaRootChallenged(batchId, msg.sender, bond);
    }

    function proveSolanaRootWithGroth16(
        uint64 batchId,
        bytes calldata proof,
        bytes calldata publicInputs
    ) external whenNotPaused nonReentrant {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0001000a,0)}
        LibAppStorage.Proposal storage p = st.proposals[batchId];assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0001000b,0)}
        if (p.proposedAt == 0) revert LibErrors.NotProposed();
        if (!p.challenged) revert LibErrors.NotChallenged();
        if (p.finalized) revert LibErrors.AlreadyFinalized();
        if (p.rejected) revert LibErrors.AlreadyRejected();
        if (block.timestamp > p.challengeEnd) revert LibErrors.ChallengeWindowNotEnded();

        // only proposer can prove (V1)，也可允许任何人 prove
        if (msg.sender != p.proposer) revert LibErrors.NotAuthorized();

        bool ok = IGroth16Verifier(st.groth16Verifier).verify(proof, publicInputs);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000000c,ok)}
        if (!ok) revert LibErrors.InvalidProof();

        // finalize
        p.finalized = true;bool certora_local42 = p.finalized;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000002a,certora_local42)}

        // bond settlement: challengerBond slashed (to treasury/proposer)
        st.protocolBalance[p.proposer] += p.proposerBond + p.challengerBond;uint256 certora_local43 = st.protocolBalance[p.proposer];assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000002b,certora_local43)}
        p.proposerBond = 0;uint256 certora_local44 = p.proposerBond;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000002c,certora_local44)}
        p.challengerBond = 0;uint256 certora_local45 = p.challengerBond;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000002d,certora_local45)}

        emit SolanaRootProved(batchId, msg.sender, keccak256(proof));
        emit SolanaRootFinalized(batchId, p.stateRoot);
    }

    function finalizeSolanaRoot(uint64 batchId) external whenNotPaused nonReentrant {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0001000d,0)}
        LibAppStorage.Proposal storage p = st.proposals[batchId];assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0001000e,0)}

        if (p.proposedAt == 0) revert LibErrors.NotProposed();
        if (p.finalized) revert LibErrors.AlreadyFinalized();
        if (p.rejected) revert LibErrors.AlreadyRejected();
        if (p.challenged) revert LibErrors.ProofRequired();
        if (block.timestamp <= p.challengeEnd) revert LibErrors.ChallengeWindowNotEnded();

        p.finalized = true;bool certora_local46 = p.finalized;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000002e,certora_local46)}

        // refund proposer bond (pull)
        st.protocolBalance[p.proposer] += p.proposerBond;uint256 certora_local47 = st.protocolBalance[p.proposer];assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000002f,certora_local47)}
        p.proposerBond = 0;uint256 certora_local48 = p.proposerBond;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000030,certora_local48)}

        emit SolanaRootFinalized(batchId, p.stateRoot);
    }

    function resolveChallenge(uint64 batchId) external whenNotPaused nonReentrant {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0001000f,0)}
        LibAppStorage.Proposal storage p = st.proposals[batchId];assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00010010,0)}

        if (p.proposedAt == 0) revert LibErrors.NotProposed();
        if (!p.challenged) revert LibErrors.NotChallenged();
        if (p.finalized) revert LibErrors.AlreadyFinalized();
        if (p.rejected) revert LibErrors.AlreadyRejected();
        if (block.timestamp <= p.challengeEnd) revert LibErrors.ChallengeWindowNotEnded();

        // proposer 未在窗口内证明 → reject
        p.rejected = true;bool certora_local49 = p.rejected;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000031,certora_local49)}

        // bond settlement: proposerBond + challengerBond -> challenger
        uint256 payout = p.proposerBond + p.challengerBond;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000011,payout)}
        st.protocolBalance[p.challenger] += payout;uint256 certora_local50 = st.protocolBalance[p.challenger];assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000032,certora_local50)}

        // 额外 slash stake（示例：扣 10 ETH 或者扣到 minimumStake 以下即踢出）
        uint256 slashAmt = 10 ether;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000012,slashAmt)}
        if (st.stakeOf[p.proposer] >= slashAmt) {
            st.stakeOf[p.proposer] -= slashAmt;
            // slash 资金进入 protocolBalance[treasury]（此处简化）
        }

        p.proposerBond = 0;uint256 certora_local51 = p.proposerBond;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000033,certora_local51)}
        p.challengerBond = 0;uint256 certora_local52 = p.challengerBond;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000034,certora_local52)}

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
        LibAppStorage.AppStorage storage st = LibAppStorage.s();assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00010013,0)}
        LibAppStorage.Proposal storage p = st.proposals[batchId];assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00010014,0)}
        if (!p.finalized) revert LibErrors.NotAuthorized(); // 可换成 NotFinalized

        // nonce uniqueness: scope by (solanaChainId, nonce)
        // 若未来支持多 peer chain，可把 sourceChainId 存入 proposal 并用于此处。
        bytes32 nkey = LibMessageHash.nonceKey(st.solanaChainId, nonce);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000015,nkey)}
        if (st.nonceUsed[nkey]) revert LibErrors.NonceAlreadyUsed();

        if (recipient == address(0)) revert LibErrors.InvalidAddress();

        bytes32 recipient32 = bytes32(uint256(uint160(recipient)));assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000016,recipient32)}
        bytes32 leaf = LibMerkleProof.leafHash(nonce, sender32, recipient32, amount);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000017,leaf)}

        bool okProof = LibMerkleProof.verifyHeight10(p.stateRoot, leaf, merkleProof, leafIndex);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000018,okProof)}
        if (!okProof) revert LibErrors.InvalidMerkleProof();

        // effects
        st.nonceUsed[nkey] = true;bool certora_local53 = st.nonceUsed[nkey];assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000035,certora_local53)}

        // interactions via vault, gas limited
        bool ok = BridgeVault(payable(st.bridgeVault)).payout(recipient, amount, 100_000);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000019,ok)}
        require(ok, "VAULT_PAYOUT_FAIL");

        emit Claimed(batchId, nonce, recipient, amount);
    }

    function withdrawProtocolBalance() external nonReentrant {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0001001a,0)}
        uint256 bal = st.protocolBalance[msg.sender];assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000001b,bal)}
        st.protocolBalance[msg.sender] = 0;uint256 certora_local54 = st.protocolBalance[msg.sender];assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000036,certora_local54)}

        (bool ok,) = msg.sender.call{value: bal, gas: 100_000}("");assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0001001c,0)}
        require(ok, "WITHDRAW_FAIL");
    }
}
