// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {IDiamondCut} from '../../src/interfaces/IDiamondCut.sol';

contract TimelockPayloadMismatchTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_timelock_payload_tamper_is_blocked() public {
        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](0);
        bytes32 salt = keccak256('payload-mismatch');

        vm.startPrank(admin);
        bytes32 proposalId = upgradeController.propose(cuts, address(0), '', salt);
        vm.stopPrank();

        vm.startPrank(guardian);
        upgradeController.approve(proposalId);
        vm.stopPrank();

        vm.warp(block.timestamp + 1 hours + 1);

        // Tamper with init payload while keeping same salt to emulate payload-mismatch execution attempt.
        vm.expectRevert();
        upgradeController.execute(cuts, address(this), abi.encodePacked(uint256(123)), salt);
    }
}
