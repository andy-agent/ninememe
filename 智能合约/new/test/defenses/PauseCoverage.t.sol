// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {EmergencyFacet} from '../../src/facets/EmergencyFacet.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';

contract PauseCoverageTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_defense_pause_blocks_submit_challenge_finalize_claim() public {
        // Prepare one pending batch first.
        bytes32 leaf = keccak256(abi.encodePacked(uint64(1), bytes32(uint256(1)), bytes32(uint256(2)), uint256(1 ether)));
        bytes32 root = _rootForLeafIndex0(leaf);
        bytes memory msgBytes = _buildBatchMessage(
            3001,
            100,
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

        vm.startPrank(guardian);
        EmergencyFacet(address(diamond)).emergencyPause();
        vm.stopPrank();

        vm.expectRevert();
        BridgeCoreFacet(address(diamond)).submitBatch(msgBytes);

        vm.expectRevert();
        BridgeCoreFacet(address(diamond)).submitBatchWithZK(msgBytes, hex'99', _buildZkPublicInputs(
            3001,
            100,
            uint32(block.chainid),
            bytes32(uint256(0xBEEF)),
            _recipientBytes32(address(bridgeVault)),
            1 ether,
            root,
            uint64(block.timestamp)
        ));

        vm.deal(address(0xCA11), 100 ether);
        vm.startPrank(address(0xCA11));
        vm.expectRevert();
        BridgeCoreFacet(address(diamond)).challengeBatch{value: 10 ether}(100, 3001);
        vm.stopPrank();

        vm.expectRevert();
        BridgeCoreFacet(address(diamond)).finalizeBatch(100, 3001);

        vm.expectRevert();
        BridgeCoreFacet(address(diamond)).claim(
            100,
            3001,
            1,
            bytes32(uint256(1)),
            bytes32(uint256(2)),
            1 ether,
            _proofForIndex0(),
            0
        );
    }
}
