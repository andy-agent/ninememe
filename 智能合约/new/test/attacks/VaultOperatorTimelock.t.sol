// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {BridgeVault} from '../../src/vaults/BridgeVault.sol';
import {TreasuryVault} from '../../src/vaults/TreasuryVault.sol';

contract VaultOperatorTimelockTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_non_operator_cannot_schedule_operator_change() public {
        vm.startPrank(address(0xDEAD));
        vm.expectRevert(bytes('ONLY_OPERATOR'));
        bridgeVault.setOperator(address(0x1111));
        vm.stopPrank();
    }

    function test_defense_bridge_vault_operator_rotation_requires_delay_and_accept() public {
        address newOperator = address(0x1111);

        vm.startPrank(address(diamond));
        bridgeVault.setOperator(newOperator);
        vm.stopPrank();

        assertEq(bridgeVault.operator(), address(diamond), 'operator changed without delay');
        assertEq(bridgeVault.pendingOperator(), newOperator, 'pending operator not set');

        vm.startPrank(newOperator);
        vm.expectRevert(bytes('OPERATOR_CHANGE_DELAY'));
        bridgeVault.acceptOperator();
        vm.stopPrank();

        vm.warp(block.timestamp + bridgeVault.OPERATOR_CHANGE_DELAY() + 1);
        vm.startPrank(newOperator);
        bridgeVault.acceptOperator();
        vm.stopPrank();

        assertEq(bridgeVault.operator(), newOperator, 'bridge operator not accepted');
        assertEq(bridgeVault.pendingOperator(), address(0), 'pending operator not cleared');
    }

    function test_defense_treasury_vault_operator_rotation_requires_delay_and_accept() public {
        address newOperator = address(0x2222);

        vm.startPrank(address(diamond));
        treasuryVault.setOperator(newOperator);
        vm.stopPrank();

        assertEq(treasuryVault.operator(), address(diamond), 'treasury operator changed without delay');
        assertEq(treasuryVault.pendingOperator(), newOperator, 'treasury pending operator not set');

        vm.warp(block.timestamp + treasuryVault.OPERATOR_CHANGE_DELAY() + 1);
        vm.startPrank(newOperator);
        treasuryVault.acceptOperator();
        vm.stopPrank();

        assertEq(treasuryVault.operator(), newOperator, 'treasury operator not accepted');
        assertEq(treasuryVault.pendingOperator(), address(0), 'treasury pending operator not cleared');
    }
}
