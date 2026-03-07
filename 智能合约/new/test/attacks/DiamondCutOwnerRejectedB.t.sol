// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {OnchainForkBase} from '../utils/OnchainForkBase.sol';

contract DiamondCutOwnerRejectedBTest is OnchainForkBase {
    function test_fork_b_owner_rejected_without_upgrade_controller() public {
        (bool ok, bytes memory err) = _diamondCutCall(DIAMOND_B, OWNER_B);
        assertFalse(ok, 'B owner should not pass direct diamondCut');
        assertTrue(_revertSelector(err) == ERR_NOT_UPGRADE_CONTROLLER, 'B owner should hit NotUpgradeController');
    }

    function test_fork_b_upgrade_controller_selector_present() public {
        address facet = _facet(DIAMOND_B, SEL_GET_UPGRADE_CONTROLLER);
        assertTrue(facet != address(0), 'B must expose getUpgradeController selector');
    }
}
