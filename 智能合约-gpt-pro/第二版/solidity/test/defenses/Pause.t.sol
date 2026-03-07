// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {EmergencyFacet} from '../../src/facets/EmergencyFacet.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';

contract PauseTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_defense_pause_blocks_core_actions() public {
        // Pause
        vm.startPrank(guardian);
        EmergencyFacet(address(diamond)).emergencyPause();
        vm.stopPrank();

        bytes32 leaf = keccak256(abi.encodePacked(uint64(1), bytes32(uint256(1)), bytes32(uint256(2)), uint256(1 ether)));
        bytes32 root = _rootForLeafIndex0(leaf);

        uint64 batchNonce = 1;
        uint32 sourceChain = 100;
        uint32 destChain = uint32(block.chainid);
        bytes32 batchSender = bytes32(uint256(0xBEEF));
        bytes32 batchRecipient = _recipientBytes32(address(bridgeVault));
        uint256 total = 1 ether;
        uint64 ts = uint64(block.timestamp);

        bytes memory msgBytes = _buildBatchMessage(batchNonce, sourceChain, destChain, batchSender, batchRecipient, total, root, ts, _validSignature(), _bitmap3of5());

        vm.expectRevert();
        BridgeCoreFacet(address(diamond)).submitBatch(msgBytes);

        // Unpause
        vm.startPrank(guardian);
        EmergencyFacet(address(diamond)).emergencyUnpause();
        vm.stopPrank();

        BridgeCoreFacet(address(diamond)).submitBatch(msgBytes);
    }
}
