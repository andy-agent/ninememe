// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {LibErrors} from "./LibErrors.sol";

library LibMerkleProof {
    bytes32 internal constant EMPTY_LEAF = keccak256(bytes("0"));

    function leafHash(uint64 nonce, bytes32 sender32, bytes32 recipient32, uint256 amount) internal pure returns (bytes32) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001d0000, 1037618708509) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001d0001, 4) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001d0005, 585) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001d6003, amount) }
        return keccak256(abi.encodePacked(nonce, sender32, recipient32, amount));
    }

    function verifyHeight10(
        bytes32 root,
        bytes32 leaf,
        bytes32[10] calldata proof,
        uint256 index
    ) internal pure returns (bool) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001e0000, 1037618708510) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001e0001, 4) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001e0005, 609) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001e6003, index) }
        if (index >= 1024) revert LibErrors.InvalidMerkleProof();
        bytes32 h = leaf;

        for (uint8 i = 0; i < 10; i++) {
            bytes32 sibling = proof[i];
            if (((index >> i) & 1) == 0) {
                h = keccak256(abi.encodePacked(h, sibling));
            } else {
                h = keccak256(abi.encodePacked(sibling, h));
            }
        }
        return h == root;
    }
}
