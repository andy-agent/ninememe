// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';
import {GovernanceFacet} from '../../src/facets/GovernanceFacet.sol';

contract ZeroStakeSpamTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_minimum_stake_zero_enables_low_cost_batch_spam() public {
        vm.startPrank(address(upgradeController));
        GovernanceFacet(address(diamond)).setParams(3, 14400, 600, 0);
        vm.stopPrank();

        for (uint64 i = 1; i <= 3; i++) {
            bytes32 leaf = keccak256(abi.encodePacked(uint64(i), bytes32(uint256(i)), bytes32(uint256(i + 1)), uint256(1 ether)));
            bytes32 root = _rootForLeafIndex0(leaf);
            bytes memory msgBytes = _buildBatchMessage(
                9200 + i,
                100,
                uint32(block.chainid),
                bytes32(uint256(0xBEEF)),
                _recipientBytes32(address(bridgeVault)),
                1 ether,
                root,
                uint64(block.timestamp + i),
                _validSignature(),
                _bitmap3of5()
            );

            BridgeCoreFacet(address(diamond)).submitBatch(msgBytes);
            assertTrue(BridgeCoreFacet(address(diamond)).getBatch(100, 9200 + i).batchNonce == 9200 + i, 'batch not recorded');
        }
    }
}
