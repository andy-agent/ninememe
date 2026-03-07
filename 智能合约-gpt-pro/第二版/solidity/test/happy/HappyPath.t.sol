// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';
import {LibAppStorage} from '../../src/libraries/LibAppStorage.sol';

contract HappyPathTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_happy_submit_finalize_claim() public {
        uint64 transferNonce = 1;
        bytes32 senderLeaf = bytes32(uint256(uint160(address(0x2222))));
        bytes32 recipientLeaf = _recipientBytes32(address(0x3333));
        uint256 amt = 1 ether;

        bytes32 leaf = keccak256(abi.encodePacked(transferNonce, senderLeaf, recipientLeaf, amt));
        bytes32 root = _rootForLeafIndex0(leaf);
        bytes32[] memory proof = _proofForIndex0();

        uint64 batchNonce = 42;
        uint32 sourceChain = 100;
        uint32 destChain = uint32(block.chainid);
        bytes32 batchSender = bytes32(uint256(0xBEEF));
        bytes32 batchRecipient = _recipientBytes32(address(bridgeVault));
        uint256 total = amt;
        uint64 ts = uint64(block.timestamp);

        bytes memory msgBytes = _buildBatchMessage(batchNonce, sourceChain, destChain, batchSender, batchRecipient, total, root, ts, _validSignature(), _bitmap3of5());

        BridgeCoreFacet(address(diamond)).submitBatch(msgBytes);

        // finalize after window
        vm.warp(block.timestamp + 14400 + 1);
        BridgeCoreFacet(address(diamond)).finalizeBatch(sourceChain, batchNonce);

        assertEq(BridgeCoreFacet(address(diamond)).getTotalObligation(), amt, 'obligation not set');

        // claim
        uint256 balBefore = address(0x3333).balance;
        BridgeCoreFacet(address(diamond)).claim(sourceChain, batchNonce, transferNonce, senderLeaf, recipientLeaf, amt, proof, 0);
        assertEq(address(0x3333).balance, balBefore + amt, 'recipient not paid');

        assertEq(BridgeCoreFacet(address(diamond)).getTotalObligation(), 0, 'obligation not cleared');

        // double claim should revert
        vm.expectRevert();
        BridgeCoreFacet(address(diamond)).claim(sourceChain, batchNonce, transferNonce, senderLeaf, recipientLeaf, amt, proof, 0);

        // batch claimed total should equal amount
        LibAppStorage.Batch memory b = BridgeCoreFacet(address(diamond)).getBatch(sourceChain, batchNonce);
        assertEq(b.claimedTotal, amt, 'claimedTotal mismatch');
        assertTrue(b.status == LibAppStorage.BatchStatus.Finalized, 'status mismatch');
    }
}
