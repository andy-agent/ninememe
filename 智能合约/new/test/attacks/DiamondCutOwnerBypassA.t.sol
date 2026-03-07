// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {OnchainForkBase} from '../utils/OnchainForkBase.sol';

contract DiamondCutOwnerBypassATest is OnchainForkBase {
    function test_fork_a_owner_can_directly_call_diamond_cut() public {
        (bool ok,) = _diamondCutCall(DIAMOND_A, OWNER_A);
        assertTrue(ok, 'A owner must pass direct diamondCut in current deployment');
    }

    function test_fork_a_upgrade_controller_selector_absent() public {
        address facet = _facet(DIAMOND_A, SEL_GET_UPGRADE_CONTROLLER);
        assertEq(facet, address(0), 'A should not expose getUpgradeController selector');
    }
}
