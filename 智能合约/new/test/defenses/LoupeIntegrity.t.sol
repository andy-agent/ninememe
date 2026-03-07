// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';
import {GovernanceFacet} from '../../src/facets/GovernanceFacet.sol';
import {EmergencyFacet} from '../../src/facets/EmergencyFacet.sol';
import {IDiamondCut} from '../../src/interfaces/IDiamondCut.sol';
import {IDiamondLoupe} from '../../src/interfaces/IDiamondLoupe.sol';

contract LoupeIntegrityTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_defense_loupe_routes_critical_selectors_to_expected_facets() public {
        IDiamondLoupe loupe = IDiamondLoupe(address(diamond));

        assertEq(
            loupe.facetAddress(BridgeCoreFacet.submitBatchWithZK.selector),
            address(bridge),
            'submitBatchWithZK route mismatch'
        );
        assertEq(
            loupe.facetAddress(GovernanceFacet.getVaults.selector),
            address(gov),
            'getVaults route mismatch'
        );
        assertEq(
            loupe.facetAddress(EmergencyFacet.emergencyPause.selector),
            address(emergency),
            'emergencyPause route mismatch'
        );
        assertTrue(
            loupe.facetAddress(IDiamondCut.diamondCut.selector) != address(0),
            'diamondCut selector missing'
        );
        assertEq(
            loupe.facetAddress(bytes4(keccak256('doesNotExist()'))),
            address(0),
            'unknown selector must resolve to zero'
        );
    }
}
