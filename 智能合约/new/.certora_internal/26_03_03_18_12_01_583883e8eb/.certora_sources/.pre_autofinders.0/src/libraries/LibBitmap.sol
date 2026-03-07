// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

library LibBitmap {
    error InvalidBitmapByte(uint8 index, uint8 value);

    function count(bytes5 bitmap) internal pure returns (uint8 c) {
        unchecked {
            for (uint8 i = 0; i < 5; i++) {
                uint8 v = uint8(bitmap[i]);
                // Strict: only allow 0 or 1 to reduce ambiguity.
                if (v > 1) revert InvalidBitmapByte(i, v);
                if (v == 1) c++;
            }
        }
    }

    function isSet(bytes5 bitmap, uint8 index) internal pure returns (bool) {
        require(index < 5, 'BITMAP_OOB');
        return uint8(bitmap[index]) == 1;
    }
}
