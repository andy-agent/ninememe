// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';
import {GovernanceFacet} from '../../src/facets/GovernanceFacet.sol';

contract FutureTimestampAttackTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_future_timestamp_submission_reverts() public {
        (,, uint64 futureDrift,) = GovernanceFacet(address(diamond)).getParams();

        uint64 batchNonce = 7001;
        uint32 sourceChain = 100;
        uint32 destChain = uint32(block.chainid);
        bytes32 batchSender = bytes32(uint256(0xBEEF));
        bytes32 batchRecipient = _recipientBytes32(address(bridgeVault));
        uint256 total = 1 ether;
        uint64 ts = uint64(block.timestamp + uint256(futureDrift) + 1);

        bytes32 leaf = keccak256(abi.encodePacked(uint64(1), bytes32(uint256(1)), bytes32(uint256(uint160(address(0xCAFE)))), total));
        bytes32 root = _rootForLeafIndex0(leaf);

        bytes memory msgBytes = _buildBatchMessage(batchNonce, sourceChain, destChain, batchSender, batchRecipient, total, root, ts, _validSignature(), _bitmap3of5());

        vm.expectRevert();
        BridgeCoreFacet(address(diamond)).submitBatch(msgBytes);
    }
}
