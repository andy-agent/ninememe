// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';

contract GovernanceNoControllerSetterTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_defense_set_upgrade_controller_selector_not_exposed() public {
        bytes memory data = abi.encodeWithSignature('setUpgradeController(address)', address(0xBEEF));

        vm.prank(admin);
        (bool ok, ) = address(diamond).call(data);

        assertFalse(ok, 'setUpgradeController selector should not exist');
    }
}
