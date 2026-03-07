// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';
import {GovernanceFacet} from '../../src/facets/GovernanceFacet.sol';

contract InsufficientStakeAttackTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_submit_with_insufficient_stake_reverts() public {
        // Raise minimum stake to 100 ETH (relayers only have 50 staked)
        vm.startPrank(address(upgradeController));
        GovernanceFacet(address(diamond)).setParams(3, 14400, 600, 100 ether);
        vm.stopPrank();

        bytes32 leaf = keccak256(abi.encodePacked(uint64(1), bytes32(uint256(1)), bytes32(uint256(2)), uint256(1 ether)));
        bytes32 root = _rootForLeafIndex0(leaf);

        uint64 batchNonce = 3;
        uint32 sourceChain = 100;
        uint32 destChain = uint32(block.chainid);
        bytes32 batchSender = bytes32(uint256(0xBEEF));
        bytes32 batchRecipient = _recipientBytes32(address(bridgeVault));
        uint256 total = 1 ether;
        uint64 ts = uint64(block.timestamp);

        bytes memory msgBytes = _buildBatchMessage(batchNonce, sourceChain, destChain, batchSender, batchRecipient, total, root, ts, _validSignature(), _bitmap3of5());

        vm.expectRevert();
        BridgeCoreFacet(address(diamond)).submitBatch(msgBytes);
    }
}
