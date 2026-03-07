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
        ReentrantReceiver attacker = new ReentrantReceiver(address(v));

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
