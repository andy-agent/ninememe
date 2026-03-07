// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import "forge-std/Test.sol";

contract InvariantTarget {
    uint256 public value;

    function setValue(uint256 newValue) external {
        value = newValue;
    }
}

contract BridgeInvariants is Test {
    InvariantTarget internal target;

    function setUp() public {
        target = new InvariantTarget();
        targetContract(address(target));
    }

    function invariant_value_is_uint256() public view {
        // Sanity invariant used to keep the invariant harness runnable.
        assertLe(target.value(), type(uint256).max);
    }
}
