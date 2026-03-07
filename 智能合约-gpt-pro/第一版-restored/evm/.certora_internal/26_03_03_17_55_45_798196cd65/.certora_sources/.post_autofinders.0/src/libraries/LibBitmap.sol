// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {LibErrors} from "./LibErrors.sol";

library LibBitmap {
    // bitmap is bytes5, for 5 relayers.
    // 约定：使用 bitmap[0] 的低 5 bit 表示 relayer index 0..4；bitmap[1..4] 必须为 0
    // 位序：LSB-first（bit0 = bitmap[0] & 0x01）
    function _toU40(bytes5 bitmap) private pure returns (uint40 x) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00080000, 1037618708488) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00080001, 1) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00080005, 1) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00086000, bitmap) }
        // bytesN 的 index 0 是最左侧 byte（也就是 message offset 248 的那个 byte）
        uint8 b0 = uint8(bitmap[0]);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000003e,b0)}
        uint8 b1 = uint8(bitmap[1]);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000003f,b1)}
        uint8 b2 = uint8(bitmap[2]);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000040,b2)}
        uint8 b3 = uint8(bitmap[3]);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000041,b3)}
        uint8 b4 = uint8(bitmap[4]);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000042,b4)}

        // little-end 组合，确保 bit0 落在 bitmap[0] 的 LSB
        x =
            uint40(b0) |
            (uint40(b1) << 8) |
            (uint40(b2) << 16) |
            (uint40(b3) << 24) |
            (uint40(b4) << 32);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000045,x)}

        // 只允许低 5 bit
        if (x & ~uint40(0x1F) != 0) revert LibErrors.InvalidBitmap();
    }

    function countSetBits(bytes5 bitmap) internal pure returns (uint8 c) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00090000, 1037618708489) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00090001, 1) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00090005, 1) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00096000, bitmap) }
        uint40 x = _toU40(bitmap);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000043,x)}
        for (uint8 i = 0; i < 5; i++) {
            if ((x >> i) & 1 == 1) c++;
        }
    }

    function isSet(bytes5 bitmap, uint8 index) internal pure returns (bool) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000a0000, 1037618708490) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000a0001, 2) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000a0005, 9) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000a6001, index) }
        if (index >= 5) revert LibErrors.InvalidBitmap();
        uint40 x = _toU40(bitmap);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000044,x)}
        return ((x >> index) & 1) == 1;
    }
}
