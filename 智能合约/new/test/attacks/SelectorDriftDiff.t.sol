// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {OnchainForkBase} from '../utils/OnchainForkBase.sol';

contract SelectorDriftDiffTest is OnchainForkBase {
    function test_fork_governance_init_selector_drift_ab() public {
        address oldInitOnA = _facet(DIAMOND_A, SEL_INIT_OLD);
        address oldInitOnB = _facet(DIAMOND_B, SEL_INIT_OLD);
        address newInitOnA = _facet(DIAMOND_A, SEL_INIT_NEW);
        address newInitOnB = _facet(DIAMOND_B, SEL_INIT_NEW);

        assertTrue(oldInitOnA != address(0), 'A should expose old init selector');
        assertEq(oldInitOnB, address(0), 'B should not expose old init selector');

        assertEq(newInitOnA, address(0), 'A should not expose new init selector');
        assertTrue(newInitOnB != address(0), 'B should expose new init selector');
    }

    function test_fork_owner_addresses_match_expected() public {
        assertEq(_owner(DIAMOND_A), OWNER_A, 'A owner mismatch');
        assertEq(_owner(DIAMOND_B), OWNER_B, 'B owner mismatch');
    }
}
