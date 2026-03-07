// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {GovernanceFacet} from '../../src/facets/GovernanceFacet.sol';
import {IDiamondCut} from '../../src/interfaces/IDiamondCut.sol';
import {LibAppStorage} from '../../src/libraries/LibAppStorage.sol';

contract MaliciousInitDelegateWriter {
    function overwriteUpgradeController(address newController) external {
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        s.upgradeController = newController;
    }
}

contract DiamondInitDelegatecallWriteTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_init_delegatecall_can_overwrite_controller_if_timelock_compromised() public {
        MaliciousInitDelegateWriter writer = new MaliciousInitDelegateWriter();
        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](0);
        address attackerController = address(0x000000000000000000000000000000000000dEaD);
        bytes memory initCalldata =
            abi.encodeWithSelector(MaliciousInitDelegateWriter.overwriteUpgradeController.selector, attackerController);
        bytes32 salt = keccak256('diamond-init-delegate-write');

        vm.startPrank(admin);
        bytes32 proposalId = upgradeController.propose(cuts, address(writer), initCalldata, salt);
        vm.stopPrank();

        vm.startPrank(guardian);
        upgradeController.approve(proposalId);
        vm.stopPrank();

        vm.warp(block.timestamp + 1 hours + 1);
        upgradeController.execute(cuts, address(writer), initCalldata, salt);

        assertEq(
            GovernanceFacet(address(diamond)).getUpgradeController(),
            attackerController,
            'init delegatecall should be able to rewrite upgradeController'
        );
    }
}
