// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

library LibBitmap {
    error InvalidBitmapByte(uint8 index, uint8 value);

    function count(bytes5 bitmap) internal pure returns (uint8 c) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000e0000, 1037618708494) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000e0001, 1) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000e1000, bitmap) }
        unchecked {
            for (uint8 i = 0; i < 5; i++) {
                uint8 v = uint8(bitmap[i]);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000058,v)}
                // Strict: only allow 0 or 1 to reduce ambiguity.
                if (v > 1) revert InvalidBitmapByte(i, v);
                if (v == 1) c++;
            }
        }
    }

    function isSet(bytes5 bitmap, uint8 index) internal pure returns (bool) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000f0000, 1037618708495) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000f0001, 2) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000f1000, bitmap) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000f1001, index) }
        require(index < 5, 'BITMAP_OOB');
        return uint8(bitmap[index]) == 1;
    }
}
