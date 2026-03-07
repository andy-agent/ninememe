// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

// Minimal Foundry test base without forge-std dependency.

interface Vm {
    function warp(uint256) external;
    function deal(address who, uint256 newBalance) external;
    function prank(address) external;
    function startPrank(address) external;
    function stopPrank() external;
    function envString(string calldata) external returns (string memory);
    function envUint(string calldata) external returns (uint256);
    function expectRevert(bytes calldata) external;
    function expectRevert(bytes4) external;
    function expectRevert() external;
}

abstract contract TestBase {
    // Foundry cheatcode address.
    Vm internal constant vm = Vm(address(uint160(uint256(keccak256('hevm cheat code')))));

    event log(string);
    event log_named_uint(string key, uint256 val);
    event log_named_address(string key, address val);
    event log_named_bytes32(string key, bytes32 val);

    function assertTrue(bool ok, string memory err) internal {
        if (!ok) revert(err);
    }

    function assertEq(uint256 a, uint256 b, string memory err) internal {
        if (a != b) revert(err);
    }

    function assertEq(address a, address b, string memory err) internal {
        if (a != b) revert(err);
    }

    function assertEq(bytes32 a, bytes32 b, string memory err) internal {
        if (a != b) revert(err);
    }

    function assertEq(bytes4 a, bytes4 b, string memory err) internal {
        if (a != b) revert(err);
    }

    function assertEq(bool a, bool b, string memory err) internal {
        if (a != b) revert(err);
    }

    function assertFalse(bool ok, string memory err) internal {
        if (ok) revert(err);
    }

    function _revertSelector(bytes memory data) internal pure returns (bytes4 sel) {
        if (data.length < 4) return bytes4(0);
        assembly {
            sel := mload(add(data, 32))
        }
    }
}
