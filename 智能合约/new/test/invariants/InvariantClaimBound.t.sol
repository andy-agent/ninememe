// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';
import {LibAppStorage} from '../../src/libraries/LibAppStorage.sol';

contract InvariantClaimBoundTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_invariant_claimed_total_never_exceeds_batch_total() public {
        uint64 nonce = 1;
        bytes32 senderLeaf = bytes32(uint256(uint160(address(0x1111))));
        bytes32 recipientLeaf = _recipientBytes32(address(0x3333));
        uint256 amount = 1 ether;
        bytes32 leaf = keccak256(abi.encodePacked(nonce, senderLeaf, recipientLeaf, amount));
        bytes32 root = _rootForLeafIndex0(leaf);

        bytes memory msgBytes = _buildBatchMessage(
            7001,
            100,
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
        BridgeCoreFacet(address(diamond)).finalizeBatch(100, 7001);
        BridgeCoreFacet(address(diamond)).claim(100, 7001, nonce, senderLeaf, recipientLeaf, amount, _proofForIndex0(), 0);

        LibAppStorage.Batch memory b = BridgeCoreFacet(address(diamond)).getBatch(100, 7001);
        assertTrue(b.claimedTotal <= b.totalValue, 'claimedTotal > totalValue');
    }
}
