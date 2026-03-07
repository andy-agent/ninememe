// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/// @notice Calldata decoding helpers for fixed-layout bytes messages.
library LibBytes {
    error BytesOutOfBounds(uint256 start, uint256 length, uint256 total);

    function toUint64BE(bytes calldata data, uint256 start) internal pure returns (uint64 value) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00100000, 1037618708496) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00100001, 3) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00103000, data.offset) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00102000, data.length) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00101001, start) }
        if (data.length < start + 8) revert BytesOutOfBounds(start, 8, data.length);
        assembly {
            let word := calldataload(add(data.offset, start))
            value := shr(192, word)
        }
    }

    function toUint32BE(bytes calldata data, uint256 start) internal pure returns (uint32 value) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00110000, 1037618708497) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00110001, 3) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00113000, data.offset) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00112000, data.length) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00111001, start) }
        if (data.length < start + 4) revert BytesOutOfBounds(start, 4, data.length);
        assembly {
            let word := calldataload(add(data.offset, start))
            value := shr(224, word)
        }
    }

    function toBytes32(bytes calldata data, uint256 start) internal pure returns (bytes32 value) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00130000, 1037618708499) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00130001, 3) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00133000, data.offset) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00132000, data.length) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00131001, start) }
        if (data.length < start + 32) revert BytesOutOfBounds(start, 32, data.length);
        assembly {
            value := calldataload(add(data.offset, start))
        }
    }

    function toUint256(bytes calldata data, uint256 start) internal pure returns (uint256 value) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00140000, 1037618708500) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00140001, 3) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00143000, data.offset) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00142000, data.length) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00141001, start) }
        if (data.length < start + 32) revert BytesOutOfBounds(start, 32, data.length);
        assembly {
            value := calldataload(add(data.offset, start))
        }
    }

    function slice(bytes calldata data, uint256 start, uint256 len) internal pure returns (bytes memory out) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00120000, 1037618708498) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00120001, 4) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00123000, data.offset) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00122000, data.length) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00121001, start) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00121002, len) }
        if (data.length < start + len) revert BytesOutOfBounds(start, len, data.length);
        out = new bytes(len);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00020058,0)}
        // Copy calldata -> memory
        assembly {
            calldatacopy(add(out, 0x20), add(data.offset, start), len)
        }
    }

    function toBytes5(bytes calldata data, uint256 start) internal pure returns (bytes5 value) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00150000, 1037618708501) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00150001, 3) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00153000, data.offset) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00152000, data.length) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00151001, start) }
        if (data.length < start + 5) revert BytesOutOfBounds(start, 5, data.length);
        assembly {
            let word := calldataload(add(data.offset, start))
            // bytes5 is left-aligned in a 32-byte word, and calldataload already places
            // the first byte at the high end, so no shift is needed.
            value := word
        }
    }
}
