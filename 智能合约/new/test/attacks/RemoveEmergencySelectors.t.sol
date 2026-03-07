// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {EmergencyFacet} from '../../src/facets/EmergencyFacet.sol';
import {IDiamondCut} from '../../src/interfaces/IDiamondCut.sol';
import {IDiamondLoupe} from '../../src/interfaces/IDiamondLoupe.sol';

contract RemoveEmergencySelectorsTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_remove_emergency_selectors_disables_pause_controls() public {
        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](1);
        bytes4[] memory selectors = new bytes4[](2);
        selectors[0] = EmergencyFacet.emergencyPause.selector;
        selectors[1] = EmergencyFacet.emergencyUnpause.selector;
        cuts[0] =
            IDiamondCut.FacetCut({facetAddress: address(0), action: IDiamondCut.FacetCutAction.Remove, functionSelectors: selectors});

        bytes32 salt = keccak256('remove-emergency-selectors');
        vm.startPrank(admin);
        bytes32 proposalId = upgradeController.propose(cuts, address(0), '', salt);
        vm.stopPrank();

        vm.startPrank(guardian);
        upgradeController.approve(proposalId);
        vm.stopPrank();

        vm.warp(block.timestamp + 1 hours + 1);
        upgradeController.execute(cuts, address(0), '', salt);

        assertEq(
            IDiamondLoupe(address(diamond)).facetAddress(EmergencyFacet.emergencyPause.selector),
            address(0),
            'emergencyPause should be removed'
        );
        assertEq(
            IDiamondLoupe(address(diamond)).facetAddress(EmergencyFacet.emergencyUnpause.selector),
            address(0),
            'emergencyUnpause should be removed'
        );
    }
}
