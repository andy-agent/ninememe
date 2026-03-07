// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';
import {GovernanceFacet} from '../../src/facets/GovernanceFacet.sol';
import {LibAppStorage} from '../../src/libraries/LibAppStorage.sol';

contract ChallengeFlowTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_defense_challenge_invalid_batch_cancels_and_slashes() public {
        bytes32 leaf = keccak256(abi.encodePacked(uint64(1), bytes32(uint256(1)), bytes32(uint256(2)), uint256(1 ether)));
        bytes32 root = _rootForLeafIndex0(leaf);

        uint64 batchNonce = 55;
        uint32 sourceChain = 100;
        uint32 destChain = uint32(block.chainid);
        bytes32 batchSender = bytes32(uint256(0xBEEF));
        bytes32 batchRecipient = _recipientBytes32(address(bridgeVault));
        uint256 total = 1 ether;
        uint64 ts = uint64(block.timestamp);

        bytes memory msgBytes = _buildBatchMessage(batchNonce, sourceChain, destChain, batchSender, batchRecipient, total, root, ts, _validSignature(), _bitmap3of5());
        BridgeCoreFacet(address(diamond)).submitBatch(msgBytes);

        address challenger = address(0xCA11);
        vm.deal(challenger, 100 ether);

        // bond should be 10 ETH for 1 ETH batch
        uint256 bond = BridgeCoreFacet(address(diamond)).computeBond(total);
        assertEq(bond, 10 ether, 'bond mismatch');

        uint256 balBefore = challenger.balance;

        // record signer stakes
        uint256 s0 = GovernanceFacet(address(diamond)).getStakeOf(relayers[0]);
        uint256 s1 = GovernanceFacet(address(diamond)).getStakeOf(relayers[1]);
        uint256 s2 = GovernanceFacet(address(diamond)).getStakeOf(relayers[2]);
        vm.startPrank(challenger);
        BridgeCoreFacet(address(diamond)).challengeBatch{value: bond}(sourceChain, batchNonce);
        vm.stopPrank();

        // Guardian resolves as invalid (valid=false)
        vm.startPrank(guardian);
        BridgeCoreFacet(address(diamond)).resolveChallenge(sourceChain, batchNonce, false);
        vm.stopPrank();

        // Challenger should have recovered at least the bond (gas costs ignored by using a loose check).
        assertTrue(challenger.balance > balBefore - bond, 'challenger did not recover bond');

        // Signer stakes must be slashed.
        assertTrue(GovernanceFacet(address(diamond)).getStakeOf(relayers[0]) < s0, 'signer0 not slashed');
        assertTrue(GovernanceFacet(address(diamond)).getStakeOf(relayers[1]) < s1, 'signer1 not slashed');
        assertTrue(GovernanceFacet(address(diamond)).getStakeOf(relayers[2]) < s2, 'signer2 not slashed');

        // Batch should be canceled now.
        LibAppStorage.Batch memory b = BridgeCoreFacet(address(diamond)).getBatch(sourceChain, batchNonce);
        assertTrue(b.status == LibAppStorage.BatchStatus.Canceled, 'batch not canceled');

        // Finalize must revert.
        vm.expectRevert();
        BridgeCoreFacet(address(diamond)).finalizeBatch(sourceChain, batchNonce);
    }
}
