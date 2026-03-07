// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';

contract MEVFinalizeChallengeRaceTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_challenge_front_run_blocks_finalize_after_deadline() public {
        uint32 sourceChain = 100;
        uint64 batchNonce = 9301;
        bytes32 leaf = keccak256(abi.encodePacked(uint64(1), bytes32(uint256(1)), bytes32(uint256(2)), uint256(1 ether)));
        bytes32 root = _rootForLeafIndex0(leaf);

        bytes memory msgBytes = _buildBatchMessage(
            batchNonce,
            sourceChain,
            uint32(block.chainid),
            bytes32(uint256(0xBEEF)),
            _recipientBytes32(address(bridgeVault)),
            1 ether,
            root,
            uint64(block.timestamp),
            _validSignature(),
            _bitmap3of5()
        );
        BridgeCoreFacet(address(diamond)).submitBatch(msgBytes);

        vm.warp(block.timestamp + 60 - 1);
        vm.deal(address(0xCA11), 20 ether);
        vm.startPrank(address(0xCA11));
        BridgeCoreFacet(address(diamond)).challengeBatch{value: 10 ether}(sourceChain, batchNonce);
        vm.stopPrank();

        vm.warp(block.timestamp + 2);
        vm.expectRevert();
        BridgeCoreFacet(address(diamond)).finalizeBatch(sourceChain, batchNonce);
    }
}
