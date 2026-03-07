// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';

contract InvariantObligationTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_invariant_total_obligation_tracks_finalized_minus_claimed() public {
        uint256 amount1 = 1 ether;
        uint256 amount2 = 2 ether;

        bytes32 leaf1 = keccak256(abi.encodePacked(uint64(1), bytes32(uint256(1)), _recipientBytes32(address(0x1111)), amount1));
        bytes32 leaf2 = keccak256(abi.encodePacked(uint64(2), bytes32(uint256(2)), _recipientBytes32(address(0x2222)), amount2));

        BridgeCoreFacet(address(diamond)).submitBatch(
            _buildBatchMessage(7101, 100, uint32(block.chainid), bytes32(uint256(0xBEEF)), _recipientBytes32(address(bridgeVault)), amount1, _rootForLeafIndex0(leaf1), uint64(block.timestamp), _validSignature(), _bitmap3of5())
        );
        BridgeCoreFacet(address(diamond)).submitBatch(
            _buildBatchMessage(7102, 100, uint32(block.chainid), bytes32(uint256(0xBEEF)), _recipientBytes32(address(bridgeVault)), amount2, _rootForLeafIndex0(leaf2), uint64(block.timestamp), _validSignature(), _bitmap3of5())
        );

        vm.warp(block.timestamp + 14400 + 1);
        BridgeCoreFacet(address(diamond)).finalizeBatch(100, 7101);
        BridgeCoreFacet(address(diamond)).finalizeBatch(100, 7102);

        assertEq(BridgeCoreFacet(address(diamond)).getTotalObligation(), amount1 + amount2, 'obligation after finalize mismatch');

        BridgeCoreFacet(address(diamond)).claim(
            100,
            7101,
            1,
            bytes32(uint256(1)),
            _recipientBytes32(address(0x1111)),
            amount1,
            _proofForIndex0(),
            0
        );

        assertEq(BridgeCoreFacet(address(diamond)).getTotalObligation(), amount2, 'obligation after claim mismatch');
    }
}
