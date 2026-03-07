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
