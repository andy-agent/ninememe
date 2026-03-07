// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';

contract MEVClaimContentionTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_claim_contention_only_first_claim_succeeds() public {
        uint64 transferNonce = 1;
        bytes32 senderLeaf = bytes32(uint256(uint160(address(0x2222))));
        bytes32 recipientLeaf = _recipientBytes32(address(0x3333));
        uint256 amount = 1 ether;
        bytes32 leaf = keccak256(abi.encodePacked(transferNonce, senderLeaf, recipientLeaf, amount));
        bytes32 root = _rootForLeafIndex0(leaf);

        uint32 sourceChain = 100;
        uint64 batchNonce = 9401;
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

        bytes32[] memory proof = _proofForIndex0();
        BridgeCoreFacet(address(diamond)).claim(
            sourceChain, batchNonce, transferNonce, senderLeaf, recipientLeaf, amount, proof, 0
        );

        vm.startPrank(address(0xAAAA));
        vm.expectRevert();
        BridgeCoreFacet(address(diamond)).claim(
            sourceChain, batchNonce, transferNonce, senderLeaf, recipientLeaf, amount, proof, 0
        );
        vm.stopPrank();
    }
}
