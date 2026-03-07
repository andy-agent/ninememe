// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

library LibBitmap {
    error InvalidBitmapByte(uint8 index, uint8 value);

    function count(bytes5 bitmap) internal pure returns (uint8 c) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00270000, 1037618708519) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00270001, 1) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00271000, bitmap) }
        unchecked {
            for (uint8 i = 0; i < 5; i++) {
                uint8 v = uint8(bitmap[i]);
                // Strict: only allow 0 or 1 to reduce ambiguity.
                if (v > 1) revert InvalidBitmapByte(i, v);
                if (v == 1) c++;
            }
        }
    }

    function isSet(bytes5 bitmap, uint8 index) internal pure returns (bool) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00280000, 1037618708520) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00280001, 2) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00281000, bitmap) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00281001, index) }
        require(index < 5, 'BITMAP_OOB');
        return uint8(bitmap[index]) == 1;
    }
}
