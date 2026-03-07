// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';

contract RecipientZeroBypassTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_zero_recipient_reverts_on_claim() public {
        uint64 transferNonce = 2;
        bytes32 senderLeaf = bytes32(uint256(uint160(address(0x2222))));
        bytes32 zeroRecipient = bytes32(0);
        uint256 amount = 1 ether;

        bytes32 leaf = keccak256(abi.encodePacked(transferNonce, senderLeaf, zeroRecipient, amount));
        bytes32 root = _rootForLeafIndex0(leaf);

        uint64 batchNonce = 9002;
        uint32 sourceChain = 100;
        uint32 destChain = uint32(block.chainid);
        bytes32 batchSender = bytes32(uint256(0xBEEF));
        bytes32 batchRecipient = _recipientBytes32(address(bridgeVault));
        uint64 ts = uint64(block.timestamp);

        bytes memory msgBytes = _buildBatchMessage(
            batchNonce,
            sourceChain,
            destChain,
            batchSender,
            batchRecipient,
            amount,
            root,
            ts,
            _validSignature(),
            _bitmap3of5()
        );

        BridgeCoreFacet(address(diamond)).submitBatch(msgBytes);
        vm.warp(block.timestamp + 14400 + 1);
        BridgeCoreFacet(address(diamond)).finalizeBatch(sourceChain, batchNonce);

        vm.expectRevert();
        BridgeCoreFacet(address(diamond)).claim(
            sourceChain,
            batchNonce,
            transferNonce,
            senderLeaf,
            zeroRecipient,
            amount,
            _proofForIndex0(),
            0
        );
    }
}
