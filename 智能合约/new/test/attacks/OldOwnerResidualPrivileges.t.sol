// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {OwnershipFacet} from '../../src/facets/OwnershipFacet.sol';
import {IDiamondCut} from '../../src/interfaces/IDiamondCut.sol';
import {DiamondCutFacet} from '../../src/facets/DiamondCutFacet.sol';

contract OldOwnerResidualPrivilegesTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_old_owner_cannot_transfer_or_cut_after_controller_gate() public {
        address newOwner = address(0xCAFE);

        vm.startPrank(address(upgradeController));
        OwnershipFacet(address(diamond)).transferOwnership(newOwner);
        vm.stopPrank();

        vm.startPrank(admin);
        vm.expectRevert(
            abi.encodeWithSelector(OwnershipFacet.OnlyUpgradeController.selector, admin, address(upgradeController))
        );
        OwnershipFacet(address(diamond)).transferOwnership(address(0xBEEF));

        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](0);
        vm.expectRevert(
            abi.encodeWithSelector(DiamondCutFacet.NotUpgradeController.selector, admin, address(upgradeController))
        );
        IDiamondCut(address(diamond)).diamondCut(cuts, address(0), '');
        vm.stopPrank();

        assertEq(OwnershipFacet(address(diamond)).owner(), newOwner, 'owner should remain newOwner');
    }
}
