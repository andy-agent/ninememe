// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {OwnershipFacet} from '../../src/facets/OwnershipFacet.sol';
import {IDiamondCut} from '../../src/interfaces/IDiamondCut.sol';
import {IDiamondLoupe} from '../../src/interfaces/IDiamondLoupe.sol';

contract OwnershipSpoofFacet {
    address internal immutable spoofedOwner;

    constructor(address spoofedOwner_) {
        spoofedOwner = spoofedOwner_;
    }

    function owner() external view returns (address) {
        return spoofedOwner;
    }
}

contract OwnershipSelectorTakeoverTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_replace_owner_selector_with_spoofed_facet() public {
        address attacker = address(0x000000000000000000000000000000000000dEaD);
        OwnershipSpoofFacet spoof = new OwnershipSpoofFacet(attacker);

        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](1);
        bytes4[] memory selectors = new bytes4[](1);
        selectors[0] = OwnershipFacet.owner.selector;
        cuts[0] =
            IDiamondCut.FacetCut({facetAddress: address(spoof), action: IDiamondCut.FacetCutAction.Replace, functionSelectors: selectors});

        bytes32 salt = keccak256('ownership-selector-takeover');
        vm.startPrank(admin);
        bytes32 proposalId = upgradeController.propose(cuts, address(0), '', salt);
        vm.stopPrank();

        vm.startPrank(guardian);
        upgradeController.approve(proposalId);
        vm.stopPrank();

        vm.warp(block.timestamp + 1 hours + 1);
        upgradeController.execute(cuts, address(0), '', salt);

        assertEq(
            IDiamondLoupe(address(diamond)).facetAddress(OwnershipFacet.owner.selector),
            address(spoof),
            'owner selector should route to spoof facet'
        );
        assertEq(OwnershipFacet(address(diamond)).owner(), attacker, 'spoofed owner should be returned');
    }
}
