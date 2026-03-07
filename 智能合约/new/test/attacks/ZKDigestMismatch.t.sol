// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';

contract ZKDigestMismatchTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_zk_digest_input_mismatch_reverts() public {
        uint64 batchNonce = 9502;
        uint32 sourceChain = 100;
        uint32 destChain = uint32(block.chainid);
        bytes32 sender = bytes32(uint256(0xBEEF));
        bytes32 recipient = _recipientBytes32(address(bridgeVault));
        uint256 amount = 1 ether;
        uint64 timestamp = uint64(block.timestamp);

        bytes32 leaf = keccak256(abi.encodePacked(uint64(2), bytes32(uint256(3)), bytes32(uint256(4)), amount));
        bytes32 root = _rootForLeafIndex0(leaf);
        bytes memory msgBytes = _buildBatchMessage(
            batchNonce, sourceChain, destChain, sender, recipient, amount, root, timestamp, _validSignature(), _bitmap3of5()
        );
        bytes32[] memory publicInputs =
            _buildZkPublicInputs(batchNonce, sourceChain, destChain, sender, recipient, amount, root, timestamp);
        publicInputs[1] = bytes32(uint256(0xBADC0DE));

        vm.expectRevert();
        BridgeCoreFacet(address(diamond)).submitBatchWithZK(msgBytes, hex'1235', publicInputs);
    }
}
