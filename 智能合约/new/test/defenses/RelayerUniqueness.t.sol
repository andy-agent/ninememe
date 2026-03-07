// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {GovernanceFacet} from '../../src/facets/GovernanceFacet.sol';

contract RelayerUniquenessTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_defense_duplicate_relayer_config_reverts() public {
        address[5] memory dupRelayers = [relayers[0], relayers[0], relayers[2], relayers[3], relayers[4]];
        bytes[] memory pubkeys = new bytes[](5);
        for (uint256 i; i < 5; i++) {
            pubkeys[i] = abi.encodePacked(bytes32(uint256(i + 200)));
        }

        vm.startPrank(address(upgradeController));
        vm.expectRevert();
        GovernanceFacet(address(diamond)).setRelayers(dupRelayers, pubkeys);
        vm.stopPrank();
    }
}
