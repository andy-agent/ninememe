// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';

contract InsufficientLiquidityTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_finalize_reverts_when_bridge_vault_liquidity_insufficient() public {
        uint256 amount = 600 ether; // bridgeVault starts at 500 ether
        bytes32 leaf = keccak256(abi.encodePacked(uint64(1), bytes32(uint256(1)), bytes32(uint256(2)), amount));
        bytes32 root = _rootForLeafIndex0(leaf);

        uint64 batchNonce = 9101;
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

        vm.expectRevert();
        BridgeCoreFacet(address(diamond)).finalizeBatch(sourceChain, batchNonce);
    }
}
