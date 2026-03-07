// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {OnchainForkBase} from '../utils/OnchainForkBase.sol';

contract UpgradeControllerPresenceDiffTest is OnchainForkBase {
    function test_fork_get_upgrade_controller_differs_ab() public {
        (bool okA, bytes memory dataA) = _callSelector(DIAMOND_A, SEL_GET_UPGRADE_CONTROLLER);
        (bool okB, bytes memory dataB) = _callSelector(DIAMOND_B, SEL_GET_UPGRADE_CONTROLLER);

        assertFalse(okA, 'A should not support getUpgradeController()');
        assertTrue(okB, 'B should support getUpgradeController()');

        address controllerB = _decodeAddress(dataB);
        assertEq(controllerB, 0xCC2a9005BeDcCA59D52cf2D01623a718DB1135aB, 'B upgrade controller mismatch');

        // Avoid unused warning while preserving revert payload evidence.
        assertTrue(dataA.length > 0, 'A revert payload should be non-empty');
    }
}
