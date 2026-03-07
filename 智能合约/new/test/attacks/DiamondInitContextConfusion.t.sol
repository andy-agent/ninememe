// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {IDiamondCut} from '../../src/interfaces/IDiamondCut.sol';

contract InitContextProbe {
    error InitContext(address sender, address self);

    function probe() external {
        revert InitContext(msg.sender, address(this));
    }
}

contract DiamondInitContextConfusionTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_init_delegatecall_context_is_not_init_contract() public {
        InitContextProbe probe = new InitContextProbe();
        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](0);
        bytes memory initCalldata = abi.encodeWithSelector(InitContextProbe.probe.selector);
        bytes32 salt = keccak256('init-context-probe');

        vm.startPrank(admin);
        bytes32 proposalId = upgradeController.propose(cuts, address(probe), initCalldata, salt);
        vm.stopPrank();

        vm.startPrank(guardian);
        upgradeController.approve(proposalId);
        vm.stopPrank();

        vm.warp(block.timestamp + 1 hours + 1);

        vm.expectRevert(
            abi.encodeWithSelector(InitContextProbe.InitContext.selector, address(upgradeController), address(diamond))
        );
        upgradeController.execute(cuts, address(probe), initCalldata, salt);
    }
}
