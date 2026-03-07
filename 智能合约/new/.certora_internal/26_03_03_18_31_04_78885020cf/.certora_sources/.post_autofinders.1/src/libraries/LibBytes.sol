// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/// @notice Calldata decoding helpers for fixed-layout bytes messages.
library LibBytes {
    error BytesOutOfBounds(uint256 start, uint256 length, uint256 total);

    function toUint64BE(bytes calldata data, uint256 start) internal pure returns (uint64 value) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00290000, 1037618708521) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00290001, 3) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00293000, data.offset) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00292000, data.length) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00291001, start) }
        if (data.length < start + 8) revert BytesOutOfBounds(start, 8, data.length);
        assembly {
            let word := calldataload(add(data.offset, start))
            value := shr(192, word)
        }
    }

    function toUint32BE(bytes calldata data, uint256 start) internal pure returns (uint32 value) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff002a0000, 1037618708522) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff002a0001, 3) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff002a3000, data.offset) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff002a2000, data.length) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff002a1001, start) }
        if (data.length < start + 4) revert BytesOutOfBounds(start, 4, data.length);
        assembly {
            let word := calldataload(add(data.offset, start))
            value := shr(224, word)
        }
    }

    function toBytes32(bytes calldata data, uint256 start) internal pure returns (bytes32 value) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff002c0000, 1037618708524) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff002c0001, 3) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff002c3000, data.offset) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff002c2000, data.length) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff002c1001, start) }
        if (data.length < start + 32) revert BytesOutOfBounds(start, 32, data.length);
        assembly {
            value := calldataload(add(data.offset, start))
        }
    }

    function toUint256(bytes calldata data, uint256 start) internal pure returns (uint256 value) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff002d0000, 1037618708525) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff002d0001, 3) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff002d3000, data.offset) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff002d2000, data.length) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff002d1001, start) }
        if (data.length < start + 32) revert BytesOutOfBounds(start, 32, data.length);
        assembly {
            value := calldataload(add(data.offset, start))
        }
    }

    function slice(bytes calldata data, uint256 start, uint256 len) internal pure returns (bytes memory out) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff002b0000, 1037618708523) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff002b0001, 4) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff002b3000, data.offset) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff002b2000, data.length) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff002b1001, start) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff002b1002, len) }
        if (data.length < start + len) revert BytesOutOfBounds(start, len, data.length);
        out = new bytes(len);
        // Copy calldata -> memory
        assembly {
            calldatacopy(add(out, 0x20), add(data.offset, start), len)
        }
    }

    function toBytes5(bytes calldata data, uint256 start) internal pure returns (bytes5 value) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff002e0000, 1037618708526) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff002e0001, 3) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff002e3000, data.offset) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff002e2000, data.length) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff002e1001, start) }
        if (data.length < start + 5) revert BytesOutOfBounds(start, 5, data.length);
        assembly {
            let word := calldataload(add(data.offset, start))
            // bytes5 is left-aligned in a 32-byte word, and calldataload already places
            // the first byte at the high end, so no shift is needed.
            value := word
        }
    }
}
