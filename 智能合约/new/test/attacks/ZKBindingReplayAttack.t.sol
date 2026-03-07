// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';

contract ZKBindingReplayAttackTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_zk_domain_mismatch_reverts() public {
        uint64 batchNonce = 9901;
        uint32 sourceChain = 100;
        uint32 destChain = uint32(block.chainid);
        bytes32 sender = bytes32(uint256(0xBEEF));
        bytes32 recipient = _recipientBytes32(address(bridgeVault));
        uint256 amount = 1 ether;
        uint64 timestamp = uint64(block.timestamp);

        bytes32 leaf = keccak256(abi.encodePacked(uint64(1), bytes32(uint256(1)), bytes32(uint256(2)), amount));
        bytes32 root = _rootForLeafIndex0(leaf);
        bytes memory msgBytes =
            _buildBatchMessage(batchNonce, sourceChain, destChain, sender, recipient, amount, root, timestamp, _validSignature(), _bitmap3of5());

        bytes32[] memory publicInputs =
            _buildZkPublicInputs(batchNonce, sourceChain, destChain, sender, recipient, amount, root, timestamp);
        publicInputs[0] = bytes32(uint256(0xDEAD)); // wrong domain separator

        vm.expectRevert();
        BridgeCoreFacet(address(diamond)).submitBatchWithZK(msgBytes, hex'99AA', publicInputs);
    }

    function test_attack_zk_proof_replay_reverts() public {
        uint32 sourceChain = 100;
        uint32 destChain = uint32(block.chainid);
        bytes32 sender = bytes32(uint256(0xBEEF));
        bytes32 recipient = _recipientBytes32(address(bridgeVault));
        bytes memory proof = hex'99AABB';

        // First batch uses proof and succeeds.
        uint64 nonce1 = 10001;
        uint256 amount1 = 1 ether;
        uint64 ts1 = uint64(block.timestamp);
        bytes32 leaf1 = keccak256(abi.encodePacked(uint64(1), bytes32(uint256(1)), bytes32(uint256(2)), amount1));
        bytes32 root1 = _rootForLeafIndex0(leaf1);
        bytes memory msg1 =
            _buildBatchMessage(nonce1, sourceChain, destChain, sender, recipient, amount1, root1, ts1, _validSignature(), _bitmap3of5());
        bytes32[] memory pi1 = _buildZkPublicInputs(nonce1, sourceChain, destChain, sender, recipient, amount1, root1, ts1);
        BridgeCoreFacet(address(diamond)).submitBatchWithZK(msg1, proof, pi1);

        // Second batch reuses same proof but with different message/context.
        uint64 nonce2 = 10002;
        uint256 amount2 = 2 ether;
        uint64 ts2 = uint64(block.timestamp + 1);
        bytes32 leaf2 = keccak256(abi.encodePacked(uint64(2), bytes32(uint256(3)), bytes32(uint256(4)), amount2));
        bytes32 root2 = _rootForLeafIndex0(leaf2);
        bytes memory msg2 =
            _buildBatchMessage(nonce2, sourceChain, destChain, sender, recipient, amount2, root2, ts2, _validSignature(), _bitmap3of5());
        bytes32[] memory pi2 = _buildZkPublicInputs(nonce2, sourceChain, destChain, sender, recipient, amount2, root2, ts2);

        vm.expectRevert();
        BridgeCoreFacet(address(diamond)).submitBatchWithZK(msg2, proof, pi2);
    }
}
