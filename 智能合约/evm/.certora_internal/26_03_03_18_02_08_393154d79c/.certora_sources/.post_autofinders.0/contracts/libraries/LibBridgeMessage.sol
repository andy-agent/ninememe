// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

library LibBridgeMessage {
    uint256 internal constant MESSAGE_LENGTH = 253;

    error InvalidMessageLength(uint256 actualLength);
    error RecipientNotEvmCompatible();

    struct DecodedMessage {
        uint64 nonce;
        uint32 sourceChain;
        uint32 destChain;
        bytes32 sender;
        bytes32 recipient;
        uint256 amount;
        bytes32 payloadHash;
        uint64 timestamp;
        bytes5 bitmap;
    }

    function decode(bytes calldata message) internal pure returns (DecodedMessage memory m) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00050000, 1037618708485) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00050001, 2) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00053000, message.offset) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00052000, message.length) }
        if (message.length != MESSAGE_LENGTH) {
            revert InvalidMessageLength(message.length);
        }

        m.nonce = _readUint64(message, 0);uint64 certora_local14 = m.nonce;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000000e,certora_local14)}
        m.sourceChain = _readUint32(message, 8);uint32 certora_local15 = m.sourceChain;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000000f,certora_local15)}
        m.destChain = _readUint32(message, 12);uint32 certora_local16 = m.destChain;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000010,certora_local16)}

        m.sender = _readBytes32(message, 16);bytes32 certora_local17 = m.sender;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000011,certora_local17)}
        m.recipient = _readBytes32(message, 48);bytes32 certora_local18 = m.recipient;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000012,certora_local18)}
        m.amount = uint256(_readBytes32(message, 80));uint256 certora_local19 = m.amount;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000013,certora_local19)}
        m.payloadHash = _readBytes32(message, 112);bytes32 certora_local20 = m.payloadHash;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000014,certora_local20)}

        m.timestamp = _readUint64(message, 144);uint64 certora_local21 = m.timestamp;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000015,certora_local21)}

        bytes32 bitmapWord;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000000c,bitmapWord)}
        assembly {
            bitmapWord := calldataload(add(message.offset, 248))
        }
        m.bitmap = bytes5(bitmapWord);bytes5 certora_local22 = m.bitmap;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000016,certora_local22)}
    }

    function toEvmAddress(bytes32 recipient) internal pure returns (address) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00060000, 1037618708486) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00060001, 1) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00061000, recipient) }
        if (uint96(uint256(recipient >> 160)) != 0) {
            revert RecipientNotEvmCompatible();
        }
        return address(uint160(uint256(recipient)));
    }

    function bitCount(bytes5 bitmap) internal pure returns (uint8 count) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00080000, 1037618708488) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00080001, 1) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00081000, bitmap) }
        uint40 value = uint40(bitmap);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000000d,value)}
        while (value != 0) {
            count += uint8(value & 1);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000017,count)}
            value >>= 1;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000018,value)}
        }
    }

    function bitSet(bytes5 bitmap, uint8 index) internal pure returns (bool) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00090000, 1037618708489) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00090001, 2) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00091000, bitmap) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00091001, index) }
        return (uint40(bitmap) & (uint40(1) << index)) != 0;
    }

    function _readUint64(bytes calldata data, uint256 start) private pure returns (uint64 value) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00070000, 1037618708487) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00070001, 3) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00073000, data.offset) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00072000, data.length) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00071001, start) }
        for (uint256 i = 0; i < 8; ++i) {
            value = (value << 8) | uint64(uint8(data[start + i]));assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000019,value)}
        }
    }

    function _readUint32(bytes calldata data, uint256 start) private pure returns (uint32 value) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000a0000, 1037618708490) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000a0001, 3) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000a3000, data.offset) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000a2000, data.length) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000a1001, start) }
        for (uint256 i = 0; i < 4; ++i) {
            value = (value << 8) | uint32(uint8(data[start + i]));assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000001a,value)}
        }
    }

    function _readBytes32(bytes calldata data, uint256 start) private pure returns (bytes32 value) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000b0000, 1037618708491) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000b0001, 3) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000b3000, data.offset) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000b2000, data.length) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000b1001, start) }
        assembly {
            value := calldataload(add(data.offset, start))
        }
    }
}
