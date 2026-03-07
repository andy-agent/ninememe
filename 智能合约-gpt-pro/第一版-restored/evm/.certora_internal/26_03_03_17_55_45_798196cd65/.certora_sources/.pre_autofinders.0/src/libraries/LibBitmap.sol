// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {LibErrors} from "./LibErrors.sol";

library LibBitmap {
    // bitmap is bytes5, for 5 relayers.
    // 约定：使用 bitmap[0] 的低 5 bit 表示 relayer index 0..4；bitmap[1..4] 必须为 0
    // 位序：LSB-first（bit0 = bitmap[0] & 0x01）
    function _toU40(bytes5 bitmap) private pure returns (uint40 x) {
        // bytesN 的 index 0 是最左侧 byte（也就是 message offset 248 的那个 byte）
        uint8 b0 = uint8(bitmap[0]);
        uint8 b1 = uint8(bitmap[1]);
        uint8 b2 = uint8(bitmap[2]);
        uint8 b3 = uint8(bitmap[3]);
        uint8 b4 = uint8(bitmap[4]);

        // little-end 组合，确保 bit0 落在 bitmap[0] 的 LSB
        x =
            uint40(b0) |
            (uint40(b1) << 8) |
            (uint40(b2) << 16) |
            (uint40(b3) << 24) |
            (uint40(b4) << 32);

        // 只允许低 5 bit
        if (x & ~uint40(0x1F) != 0) revert LibErrors.InvalidBitmap();
    }

    function countSetBits(bytes5 bitmap) internal pure returns (uint8 c) {
        uint40 x = _toU40(bitmap);
        for (uint8 i = 0; i < 5; i++) {
            if ((x >> i) & 1 == 1) c++;
        }
    }

    function isSet(bytes5 bitmap, uint8 index) internal pure returns (bool) {
        if (index >= 5) revert LibErrors.InvalidBitmap();
        uint40 x = _toU40(bitmap);
        return ((x >> index) & 1) == 1;
    }
}
