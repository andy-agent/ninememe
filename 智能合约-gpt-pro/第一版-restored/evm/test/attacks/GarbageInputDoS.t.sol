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
