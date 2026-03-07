// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';

contract GasGriefMessageSizeTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_oversized_message_is_rejected_early() public {
        bytes memory oversized = new bytes(10_000);
        vm.expectRevert();
        BridgeCoreFacet(address(diamond)).submitBatch(oversized);
    }
}
