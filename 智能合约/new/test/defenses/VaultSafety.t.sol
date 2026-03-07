// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';

contract VaultSafetyTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_defense_bridge_vault_zero_recipient_reverts() public {
        vm.startPrank(address(diamond));
        vm.expectRevert(bytes('to=0'));
        bridgeVault.withdraw(payable(address(0)), 1 ether, 100_000);
        vm.stopPrank();
    }

    function test_defense_treasury_vault_zero_recipient_reverts() public {
        vm.startPrank(address(diamond));
        vm.expectRevert(bytes('to=0'));
        treasuryVault.withdraw(payable(address(0)), 1 ether, 100_000);
        vm.stopPrank();
    }
}
