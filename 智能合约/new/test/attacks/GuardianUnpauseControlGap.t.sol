// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {EmergencyFacet} from '../../src/facets/EmergencyFacet.sol';

contract GuardianUnpauseControlGapTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_guardian_can_pause_and_immediately_unpause_without_delay() public {
        vm.startPrank(guardian);
        EmergencyFacet(address(diamond)).emergencyPause();
        assertTrue(EmergencyFacet(address(diamond)).paused(), 'pause should be active');

        // Risk evidence: same guardian can immediately unpause, no separation/no delay.
        EmergencyFacet(address(diamond)).emergencyUnpause();
        vm.stopPrank();

        assertFalse(EmergencyFacet(address(diamond)).paused(), 'guardian can remove pause immediately');
    }
}
