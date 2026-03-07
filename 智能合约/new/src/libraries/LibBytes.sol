// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/// @notice Calldata decoding helpers for fixed-layout bytes messages.
library LibBytes {
    error BytesOutOfBounds(uint256 start, uint256 length, uint256 total);

    function toUint64BE(bytes calldata data, uint256 start) internal pure returns (uint64 value) {
        if (data.length < start + 8) revert BytesOutOfBounds(start, 8, data.length);
        assembly {
            let word := calldataload(add(data.offset, start))
            value := shr(192, word)
        }
    }

    function toUint32BE(bytes calldata data, uint256 start) internal pure returns (uint32 value) {
        if (data.length < start + 4) revert BytesOutOfBounds(start, 4, data.length);
        assembly {
            let word := calldataload(add(data.offset, start))
            value := shr(224, word)
        }
    }

    function toBytes32(bytes calldata data, uint256 start) internal pure returns (bytes32 value) {
        if (data.length < start + 32) revert BytesOutOfBounds(start, 32, data.length);
        assembly {
            value := calldataload(add(data.offset, start))
        }
    }

    function toUint256(bytes calldata data, uint256 start) internal pure returns (uint256 value) {
        if (data.length < start + 32) revert BytesOutOfBounds(start, 32, data.length);
        assembly {
            value := calldataload(add(data.offset, start))
        }
    }

    function slice(bytes calldata data, uint256 start, uint256 len) internal pure returns (bytes memory out) {
        if (data.length < start + len) revert BytesOutOfBounds(start, len, data.length);
        out = new bytes(len);
        // Copy calldata -> memory
        assembly {
            calldatacopy(add(out, 0x20), add(data.offset, start), len)
        }
    }

    function toBytes5(bytes calldata data, uint256 start) internal pure returns (bytes5 value) {
        if (data.length < start + 5) revert BytesOutOfBounds(start, 5, data.length);
        assembly {
            let word := calldataload(add(data.offset, start))
            // bytes5 is left-aligned in a 32-byte word, and calldataload already places
            // the first byte at the high end, so no shift is needed.
            value := word
        }
    }
}
