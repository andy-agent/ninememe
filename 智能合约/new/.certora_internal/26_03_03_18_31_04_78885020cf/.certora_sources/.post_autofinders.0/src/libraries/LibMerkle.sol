// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

library LibMerkle {
    // Empty leaf definition per spec.
    bytes32 internal constant EMPTY_LEAF = keccak256('0');

    error InvalidProofLength(uint256 got, uint256 want);

    /// @notice Verify a Merkle proof for a fixed-height (10) tree.
    /// @param root Expected Merkle root.
    /// @param leaf Leaf hash.
    /// @param proof Sibling hashes from leaf level upwards. Must be length 10.
    /// @param index Leaf index (0..1023).
    function verify(bytes32 root, bytes32 leaf, bytes32[] calldata proof, uint16 index) internal pure returns (bool) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00160000, 1037618708502) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00160001, 5) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00161000, root) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00161001, leaf) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00163002, proof.offset) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00162002, proof.length) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00161003, index) }
        if (proof.length != 10) revert InvalidProofLength(proof.length, 10);

        bytes32 computed = leaf;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000005a,computed)}
        uint256 idx = uint256(index);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000005b,idx)}
        for (uint256 i = 0; i < 10; i++) {
            bytes32 sibling = proof[i];assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000005c,sibling)}
            if (idx & 1 == 0) {
                computed = keccak256(abi.encodePacked(computed, sibling));
            } else {
                computed = keccak256(abi.encodePacked(sibling, computed));assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000005e,computed)}
            }
            idx >>= 1;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000005d,idx)}
        }
        return computed == root;
    }
}
