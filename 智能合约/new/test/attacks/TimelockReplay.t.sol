// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {IDiamondCut} from '../../src/interfaces/IDiamondCut.sol';

contract TimelockReplayTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_double_approve_and_double_execute_are_blocked() public {
        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](0);
        bytes32 salt = keccak256('timelock-replay');

        vm.startPrank(admin);
        bytes32 proposalId = upgradeController.propose(cuts, address(0), '', salt);
        vm.expectRevert();
        upgradeController.approve(proposalId);
        vm.stopPrank();

        vm.startPrank(guardian);
        upgradeController.approve(proposalId);
        vm.stopPrank();

        vm.warp(block.timestamp + 1 hours + 1);
        upgradeController.execute(cuts, address(0), '', salt);

        vm.expectRevert();
        upgradeController.execute(cuts, address(0), '', salt);
    }
}
