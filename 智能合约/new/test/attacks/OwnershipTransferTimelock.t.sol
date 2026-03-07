// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {OwnershipFacet} from '../../src/facets/OwnershipFacet.sol';

contract OwnershipTransferTimelockTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_owner_direct_transfer_ownership_reverts_after_init() public {
        address newOwner = address(0xCAFE);

        vm.startPrank(admin);
        vm.expectRevert(
            abi.encodeWithSelector(OwnershipFacet.OnlyUpgradeController.selector, admin, address(upgradeController))
        );
        OwnershipFacet(address(diamond)).transferOwnership(newOwner);
        vm.stopPrank();
    }

    function test_defense_upgrade_controller_can_transfer_ownership() public {
        address newOwner = address(0xCAFE);

        vm.startPrank(address(upgradeController));
        OwnershipFacet(address(diamond)).transferOwnership(newOwner);
        vm.stopPrank();

        assertEq(OwnershipFacet(address(diamond)).owner(), newOwner, 'owner not updated by controller');
    }
}
