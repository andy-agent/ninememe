// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';
import {GovernanceFacet} from '../../src/facets/GovernanceFacet.sol';
import {LibAppStorage} from '../../src/libraries/LibAppStorage.sol';

contract StateBloatBatchSpamTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_zero_minimum_stake_allows_batch_spam_state_growth() public {
        vm.startPrank(address(upgradeController));
        GovernanceFacet(address(diamond)).setParams(3, 60, 600, 0);
        vm.stopPrank();

        uint32 sourceChain = 100;
        uint32 destChain = uint32(block.chainid);
        bytes32 batchSender = bytes32(uint256(0xBEEF));
        bytes32 batchRecipient = _recipientBytes32(address(bridgeVault));

        for (uint64 i = 1; i <= 30; i++) {
            bytes32 leaf = keccak256(abi.encodePacked(i, bytes32(uint256(i + 1)), bytes32(uint256(i + 2)), uint256(1)));
            bytes32 root = _rootForLeafIndex0(leaf);
            bytes memory msgBytes = _buildBatchMessage(
                i,
                sourceChain,
                destChain,
                batchSender,
                batchRecipient,
                1,
                root,
                uint64(block.timestamp),
                _validSignature(),
                _bitmap3of5()
            );
            BridgeCoreFacet(address(diamond)).submitBatch(msgBytes);
        }

        LibAppStorage.Batch memory lastBatch = BridgeCoreFacet(address(diamond)).getBatch(sourceChain, 30);
        assertTrue(lastBatch.status == LibAppStorage.BatchStatus.Pending, 'spammed batches should remain pending in storage');
    }
}
