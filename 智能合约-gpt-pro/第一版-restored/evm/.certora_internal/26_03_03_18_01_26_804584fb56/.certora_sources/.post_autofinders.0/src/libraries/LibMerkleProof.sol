// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {LibErrors} from "./LibErrors.sol";

library LibMerkleProof {
    bytes32 internal constant EMPTY_LEAF = keccak256(bytes("0"));

    function leafHash(uint64 nonce, bytes32 sender32, bytes32 recipient32, uint256 amount) internal pure returns (bytes32) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000b0000, 1037618708491) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000b0001, 4) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000b1000, nonce) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000b1001, sender32) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000b1002, recipient32) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000b1003, amount) }
        return keccak256(abi.encodePacked(nonce, sender32, recipient32, amount));
    }

    function verifyHeight10(
        bytes32 root,
        bytes32 leaf,
        bytes32[10] calldata proof,
        uint256 index
    ) internal pure returns (bool) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000c0000, 1037618708492) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000c0001, 4) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000c1000, root) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000c1001, leaf) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000c7002, proof)mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000c1003, index) }
        if (index >= 1024) revert LibErrors.InvalidMerkleProof();
        bytes32 h = leaf;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000046,h)}

        for (uint8 i = 0; i < 10; i++) {
            bytes32 sibling = proof[i];assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000047,sibling)}
            if (((index >> i) & 1) == 0) {
                h = keccak256(abi.encodePacked(h, sibling));
            } else {
                h = keccak256(abi.encodePacked(sibling, h));assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000048,h)}
            }
        }
        return h == root;
    }
}
