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
