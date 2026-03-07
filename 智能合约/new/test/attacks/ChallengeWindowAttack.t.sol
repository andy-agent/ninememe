// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';

contract ChallengeWindowAttackTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_challenge_after_window_reverts() public {
        bytes32 leaf = keccak256(abi.encodePacked(uint64(1), bytes32(uint256(1)), bytes32(uint256(2)), uint256(1 ether)));
        bytes32 root = _rootForLeafIndex0(leaf);

        uint64 batchNonce = 10;
        uint32 sourceChain = 100;
        uint32 destChain = uint32(block.chainid);
        bytes32 batchSender = bytes32(uint256(0xBEEF));
        bytes32 batchRecipient = _recipientBytes32(address(bridgeVault));
        uint256 total = 1 ether;
        uint64 ts = uint64(block.timestamp);

        bytes memory msgBytes = _buildBatchMessage(batchNonce, sourceChain, destChain, batchSender, batchRecipient, total, root, ts, _validSignature(), _bitmap3of5());
        BridgeCoreFacet(address(diamond)).submitBatch(msgBytes);

        // Warp beyond challenge window
        vm.warp(block.timestamp + 14400 + 1);

        // Challenge should revert
        vm.deal(address(0xCA11), 100 ether);
        vm.startPrank(address(0xCA11));
        vm.expectRevert();
        BridgeCoreFacet(address(diamond)).challengeBatch{value: 10 ether}(sourceChain, batchNonce);
        vm.stopPrank();

        // Finalize should succeed
        BridgeCoreFacet(address(diamond)).finalizeBatch(sourceChain, batchNonce);
    }
}
