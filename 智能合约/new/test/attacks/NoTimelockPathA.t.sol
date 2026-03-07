// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {OnchainForkBase} from '../utils/OnchainForkBase.sol';

contract NoTimelockPathATest is OnchainForkBase {
    function test_fork_a_has_no_upgrade_controller_surface() public {
        (bool ok, bytes memory data) = _callSelector(DIAMOND_A, SEL_GET_UPGRADE_CONTROLLER);
        assertFalse(ok, 'A should not expose upgrade controller getter');
        assertTrue(data.length > 0, 'A should return non-empty revert payload');
    }

    function test_fork_a_owner_path_differs_from_b_owner_path() public {
        (bool okA,) = _diamondCutCall(DIAMOND_A, OWNER_A);
        (bool okB,) = _diamondCutCall(DIAMOND_B, OWNER_B);

        assertTrue(okA, 'A owner path currently allows direct diamondCut');
        assertFalse(okB, 'B owner path should be blocked by controller gate');
    }
}
