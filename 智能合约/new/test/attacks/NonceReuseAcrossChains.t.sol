// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';

contract NonceReuseAcrossChainsTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function _submitAndFinalize(
        uint32 sourceChain,
        uint64 batchNonce,
        uint64 transferNonce,
        bytes32 senderLeaf,
        bytes32 recipientLeaf,
        uint256 amount
    ) internal {
        bytes32 leaf = keccak256(abi.encodePacked(transferNonce, senderLeaf, recipientLeaf, amount));
        bytes32 root = _rootForLeafIndex0(leaf);
        bytes memory msgBytes = _buildBatchMessage(
            batchNonce,
            sourceChain,
            uint32(block.chainid),
            bytes32(uint256(0xBEEF)),
            _recipientBytes32(address(bridgeVault)),
            amount,
            root,
            uint64(block.timestamp),
            _validSignature(),
            _bitmap3of5()
        );
        BridgeCoreFacet(address(diamond)).submitBatch(msgBytes);
        vm.warp(block.timestamp + 14400 + 1);
        BridgeCoreFacet(address(diamond)).finalizeBatch(sourceChain, batchNonce);
    }

    function test_attack_nonce_reuse_same_source_chain_reverts_and_cross_chain_isolated() public {
        uint64 transferNonce = 7001;
        uint256 amount = 1 ether;
        bytes32 recipientLeaf = _recipientBytes32(address(0x3333));
        bytes32[] memory proof = _proofForIndex0();

        // source=100, first claim succeeds
        bytes32 senderA = bytes32(uint256(uint160(address(0x1111))));
        _submitAndFinalize(100, 9001, transferNonce, senderA, recipientLeaf, amount);
        BridgeCoreFacet(address(diamond)).claim(100, 9001, transferNonce, senderA, recipientLeaf, amount, proof, 0);

        // source=101, same transfer nonce but different source chain should remain isolated
        bytes32 senderB = bytes32(uint256(uint160(address(0x2222))));
        _submitAndFinalize(101, 9002, transferNonce, senderB, recipientLeaf, amount);
        BridgeCoreFacet(address(diamond)).claim(101, 9002, transferNonce, senderB, recipientLeaf, amount, proof, 0);

        // source=100 again with same transfer nonce should be rejected (nonceUsed keyed by sourceChain+nonce)
        bytes32 senderC = bytes32(uint256(uint160(address(0x4444))));
        _submitAndFinalize(100, 9003, transferNonce, senderC, recipientLeaf, amount);
        vm.expectRevert();
        BridgeCoreFacet(address(diamond)).claim(100, 9003, transferNonce, senderC, recipientLeaf, amount, proof, 0);
    }
}
