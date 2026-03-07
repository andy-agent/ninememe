// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';

contract InvariantVaultAccountingTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_invariant_bridge_vault_balance_always_covers_total_obligation() public {
        uint256 amount = 3 ether;
        bytes32 recipient = _recipientBytes32(address(0x3333));
        bytes32 leaf = keccak256(abi.encodePacked(uint64(1), bytes32(uint256(1)), recipient, amount));

        BridgeCoreFacet(address(diamond)).submitBatch(
            _buildBatchMessage(7201, 100, uint32(block.chainid), bytes32(uint256(0xBEEF)), _recipientBytes32(address(bridgeVault)), amount, _rootForLeafIndex0(leaf), uint64(block.timestamp), _validSignature(), _bitmap3of5())
        );

        vm.warp(block.timestamp + 14400 + 1);
        BridgeCoreFacet(address(diamond)).finalizeBatch(100, 7201);

        uint256 obligationBefore = BridgeCoreFacet(address(diamond)).getTotalObligation();
        uint256 bridgeBalBefore = address(bridgeVault).balance;
        assertTrue(bridgeBalBefore >= obligationBefore, 'vault under-collateralized before claim');

        BridgeCoreFacet(address(diamond)).claim(100, 7201, 1, bytes32(uint256(1)), recipient, amount, _proofForIndex0(), 0);

        uint256 obligationAfter = BridgeCoreFacet(address(diamond)).getTotalObligation();
        uint256 bridgeBalAfter = address(bridgeVault).balance;
        assertTrue(bridgeBalAfter >= obligationAfter, 'vault under-collateralized after claim');
    }
}
