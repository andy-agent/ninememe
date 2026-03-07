// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {IDiamondLoupe} from '../../src/interfaces/IDiamondLoupe.sol';

contract LoupeUnknownSelectorTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_defense_unknown_selector_resolves_to_zero_address() public {
        address facet = IDiamondLoupe(address(diamond)).facetAddress(bytes4(keccak256('nonexistentSelector()')));
        assertEq(facet, address(0), 'unknown selector should map to zero facet');
    }
}
