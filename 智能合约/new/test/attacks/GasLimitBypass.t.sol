// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';

contract GasLimitBypassTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_bridge_vault_withdraw_gas_limit_above_cap_reverts() public {
        vm.startPrank(address(diamond));
        vm.expectRevert(bytes('GAS_LIMIT_TOO_HIGH'));
        bridgeVault.withdraw(payable(address(0x1234)), 1, 100_001);
        vm.stopPrank();
    }

    function test_attack_treasury_vault_withdraw_gas_limit_above_cap_reverts() public {
        vm.startPrank(address(diamond));
        vm.expectRevert(bytes('GAS_LIMIT_TOO_HIGH'));
        treasuryVault.withdraw(payable(address(0x1234)), 1, 100_001);
        vm.stopPrank();
    }
}
