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

    function decode(bytes calldata message) internal pure returns (DecodedMessage memory m) {
        if (message.length != MESSAGE_LENGTH) {
            revert InvalidMessageLength(message.length);
        }

        m.nonce = _readUint64(message, 0);
        m.sourceChain = _readUint32(message, 8);
        m.destChain = _readUint32(message, 12);

        m.sender = _readBytes32(message, 16);
        m.recipient = _readBytes32(message, 48);
        m.amount = uint256(_readBytes32(message, 80));
        m.payloadHash = _readBytes32(message, 112);

        m.timestamp = _readUint64(message, 144);

        bytes32 bitmapWord;
        assembly {
            bitmapWord := calldataload(add(message.offset, 248))
        }
        m.bitmap = bytes5(bitmapWord);
    }

    function toEvmAddress(bytes32 recipient) internal pure returns (address) {
        if (uint96(uint256(recipient >> 160)) != 0) {
            revert RecipientNotEvmCompatible();
        }
        return address(uint160(uint256(recipient)));
    }

    function bitCount(bytes5 bitmap) internal pure returns (uint8 count) {
        uint40 value = uint40(bitmap);
        while (value != 0) {
            count += uint8(value & 1);
            value >>= 1;
        }
    }

    function bitSet(bytes5 bitmap, uint8 index) internal pure returns (bool) {
        return (uint40(bitmap) & (uint40(1) << index)) != 0;
    }

    function _readUint64(bytes calldata data, uint256 start) private pure returns (uint64 value) {
        for (uint256 i = 0; i < 8; ++i) {
            value = (value << 8) | uint64(uint8(data[start + i]));
        }
    }

    function _readUint32(bytes calldata data, uint256 start) private pure returns (uint32 value) {
        for (uint256 i = 0; i < 4; ++i) {
            value = (value << 8) | uint32(uint8(data[start + i]));
        }
    }

    function _readBytes32(bytes calldata data, uint256 start) private pure returns (bytes32 value) {
        assembly {
            value := calldataload(add(data.offset, start))
        }
    }
}
