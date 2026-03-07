// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {IDiamondCut} from '../../src/interfaces/IDiamondCut.sol';

contract TimelockThresholdBypassTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_execute_without_threshold_approvals_reverts() public {
        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](0);
        bytes32 salt = keccak256('threshold-bypass');

        vm.startPrank(admin);
        upgradeController.propose(cuts, address(0), '', salt);
        vm.stopPrank();

        vm.warp(block.timestamp + 1 hours + 1);

        vm.expectRevert();
        upgradeController.execute(cuts, address(0), '', salt);
    }
}
