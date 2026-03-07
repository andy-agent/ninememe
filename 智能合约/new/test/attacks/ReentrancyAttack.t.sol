// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';

contract ReentrantRecipient {
    BridgeCoreFacet public bridge;

    uint32 public sourceChain;
    uint64 public batchNonce;
    uint64 public nonce;
    bytes32 public sender;
    bytes32 public recipient;
    uint256 public amount;
    bytes32[] public proof;
    uint16 public index;

    bool public attempted;

    constructor(address diamond) {
        bridge = BridgeCoreFacet(diamond);
    }

    function setClaimParams(
        uint32 _sourceChain,
        uint64 _batchNonce,
        uint64 _nonce,
        bytes32 _sender,
        bytes32 _recipient,
        uint256 _amount,
        bytes32[] calldata _proof,
        uint16 _index
    ) external {
        sourceChain = _sourceChain;
        batchNonce = _batchNonce;
        nonce = _nonce;
        sender = _sender;
        recipient = _recipient;
        amount = _amount;
        index = _index;

        delete proof;
        for (uint256 i; i < _proof.length; i++) {
            proof.push(_proof[i]);
        }
    }

    receive() external payable {
        // Attempt reentrancy once.
        if (!attempted) {
            attempted = true;
            try bridge.claim(sourceChain, batchNonce, nonce, sender, recipient, amount, proof, index) {
                // should never succeed
                revert('reentrancy succeeded');
            } catch {
                // swallow
            }
        }
    }
}

contract ReentrancyAttackTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_reentrancy_on_claim_fails_to_doubleSpend() public {
        // Build a single-leaf tree at index 0.
        uint64 transferNonce = 1;
        bytes32 senderLeaf = bytes32(uint256(uint160(address(0x1111))));

        // Recipient is attacker contract.
        ReentrantRecipient attacker = new ReentrantRecipient(address(diamond));
        bytes32 recipientLeaf = _recipientBytes32(address(attacker));
        uint256 amt = 1 ether;

        bytes32 leaf = keccak256(abi.encodePacked(transferNonce, senderLeaf, recipientLeaf, amt));
        bytes32 root = _rootForLeafIndex0(leaf);
        bytes32[] memory proof = _proofForIndex0();

        // Submit & finalize batch via ZK path.
        uint64 batchNonce = 777;
        uint32 sourceChain = 100;
        uint32 destChain = uint32(block.chainid);
        bytes32 batchSender = bytes32(uint256(0xBEEF));
        bytes32 batchRecipient = _recipientBytes32(address(bridgeVault));
        uint256 total = amt;
        uint64 ts = uint64(block.timestamp);

        bytes memory msgBytes = _buildBatchMessage(
            batchNonce,
            sourceChain,
            destChain,
            batchSender,
            batchRecipient,
            total,
            root,
            ts,
            _validSignature(),
            _bitmap3of5()
        );

        bytes32[] memory publicInputs =
            _buildZkPublicInputs(batchNonce, sourceChain, destChain, batchSender, batchRecipient, total, root, ts);
        BridgeCoreFacet(address(diamond)).submitBatchWithZK(msgBytes, hex"99", publicInputs);

        // Set attacker reentrancy params
        attacker.setClaimParams(sourceChain, batchNonce, transferNonce, senderLeaf, recipientLeaf, amt, proof, 0);

        // Claim once; reentrancy attempt should be blocked.
        BridgeCoreFacet(address(diamond)).claim(sourceChain, batchNonce, transferNonce, senderLeaf, recipientLeaf, amt, proof, 0);

        assertTrue(attacker.attempted(), 'attacker did not attempt');
        assertEq(address(attacker).balance, amt, 'attacker got more than once');

        // Second claim must revert.
        vm.expectRevert();
        BridgeCoreFacet(address(diamond)).claim(sourceChain, batchNonce, transferNonce, senderLeaf, recipientLeaf, amt, proof, 0);
    }
}
