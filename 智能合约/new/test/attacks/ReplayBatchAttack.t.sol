// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';

contract ReplayBatchAttackTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_replay_batch_submission_reverts() public {
        // Simple single-leaf root.
        bytes32 leaf = keccak256(abi.encodePacked(uint64(1), bytes32(uint256(1)), bytes32(uint256(2)), uint256(1 ether)));
        bytes32 root = _rootForLeafIndex0(leaf);

        uint64 batchNonce = 1;
        uint32 sourceChain = 100;
        uint32 destChain = uint32(block.chainid);
        bytes32 batchSender = bytes32(uint256(0xBEEF));
        bytes32 batchRecipient = _recipientBytes32(address(bridgeVault));
        uint256 total = 1 ether;
        uint64 ts = uint64(block.timestamp);

        bytes memory msgBytes = _buildBatchMessage(batchNonce, sourceChain, destChain, batchSender, batchRecipient, total, root, ts, _validSignature(), _bitmap3of5());

        BridgeCoreFacet(address(diamond)).submitBatch(msgBytes);

        // Replay (same nonce) should revert.
        vm.expectRevert();
        BridgeCoreFacet(address(diamond)).submitBatch(msgBytes);

        // Replay with different root but same nonce should also revert.
        bytes32 root2 = keccak256(abi.encodePacked(root, bytes32(uint256(123))));
        bytes memory msgBytes2 = _buildBatchMessage(batchNonce, sourceChain, destChain, batchSender, batchRecipient, total, root2, ts, _validSignature(), _bitmap3of5());
        vm.expectRevert();
        BridgeCoreFacet(address(diamond)).submitBatch(msgBytes2);
    }
}
