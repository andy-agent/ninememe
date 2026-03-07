// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {IDiamondCut} from '../../src/interfaces/IDiamondCut.sol';

contract TimelockEarlyExecuteTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_execute_before_min_delay_reverts() public {
        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](0);
        bytes32 salt = keccak256('early-execute');

        vm.startPrank(admin);
        bytes32 proposalId = upgradeController.propose(cuts, address(0), '', salt);
        vm.stopPrank();

        vm.startPrank(guardian);
        upgradeController.approve(proposalId);
        vm.stopPrank();

        vm.expectRevert();
        upgradeController.execute(cuts, address(0), '', salt);
    }
}
