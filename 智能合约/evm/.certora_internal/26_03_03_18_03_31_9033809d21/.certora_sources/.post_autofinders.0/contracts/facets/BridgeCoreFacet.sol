// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import { LibAppStorage } from "../libraries/LibAppStorage.sol";
import { LibBridgeMessage } from "../libraries/LibBridgeMessage.sol";

contract BridgeCoreFacet {
    error BridgePaused();
    error BridgeSafeModeEnabled();
    error ZeroRecipient();
    error NonceAlreadyProcessed(uint64 nonce);
    error PayloadHashMismatch();
    error InsufficientSignatures(uint8 provided, uint8 required);
    error InvalidSignerBitmap();
    error InvalidDestinationChain(uint32 expected, uint32 provided);
    error TimestampOutOfRange(uint64 timestamp, uint256 currentTimestamp);
    error GasPriceTooHigh(uint256 maxAllowed, uint256 provided);
    error ExternalCallFailed();
    error ReentrancyDetected();

    event MessageProcessed(
        uint64 indexed nonce,
        uint32 indexed sourceChain,
        uint32 indexed destChain,
        address recipient,
        uint256 amount,
        bytes32 payloadHash,
        bytes5 signerBitmap,
        uint256 executedAt
    );

    function processMessage(bytes calldata message, bytes calldata payload) external returns (bytes memory returnData) {
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00010001,0)}

        if (s.paused) {
            revert BridgePaused();
        }
        if (s.safeMode) {
            revert BridgeSafeModeEnabled();
        }

        if (s.reentrancyStatus == LibAppStorage.REENTRANCY_ENTERED) {
            revert ReentrancyDetected();
        }
        s.reentrancyStatus = LibAppStorage.REENTRANCY_ENTERED;uint256 certora_local6 = s.reentrancyStatus;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000006,certora_local6)}

        if (s.maxExecutionGasPrice > 0 && tx.gasprice > s.maxExecutionGasPrice) {
            revert GasPriceTooHigh(s.maxExecutionGasPrice, tx.gasprice);
        }

        LibBridgeMessage.DecodedMessage memory decoded = LibBridgeMessage.decode(message);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00010002,0)}

        if (decoded.destChain != s.localChainId) {
            revert InvalidDestinationChain(s.localChainId, decoded.destChain);
        }

        if (
            decoded.timestamp + s.maxClockSkewPast < block.timestamp
                || decoded.timestamp > block.timestamp + s.maxClockSkewFuture
        ) {
            revert TimestampOutOfRange(decoded.timestamp, block.timestamp);
        }

        uint8 signerCount = LibBridgeMessage.bitCount(decoded.bitmap);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000003,signerCount)}
        if (signerCount < s.signatureThreshold) {
            revert InsufficientSignatures(signerCount, s.signatureThreshold);
        }

        for (uint8 i = 0; i < 5; ++i) {
            if (LibBridgeMessage.bitSet(decoded.bitmap, i)) {
                address relayer = s.relayers[i];
                if (relayer == address(0) || !LibAppStorage.hasRole(LibAppStorage.RELAYER_ROLE, relayer)) {
                    revert InvalidSignerBitmap();
                }
            }
        }

        address recipient = LibBridgeMessage.toEvmAddress(decoded.recipient);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000004,recipient)}
        if (recipient == address(0)) {
            revert ZeroRecipient();
        }

        if (s.processedNonces[decoded.nonce]) {
            revert NonceAlreadyProcessed(decoded.nonce);
        }

        if (decoded.payloadHash != keccak256(payload)) {
            revert PayloadHashMismatch();
        }

        s.processedNonces[decoded.nonce] = true;bool certora_local7 = s.processedNonces[decoded.nonce];assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000007,certora_local7)}

        (bool ok, bytes memory data) = recipient.call{ gas: 100_000 }(payload);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00010005,0)}
        if (!ok) {
            revert ExternalCallFailed();
        }

        s.reentrancyStatus = LibAppStorage.REENTRANCY_NOT_ENTERED;uint256 certora_local8 = s.reentrancyStatus;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000008,certora_local8)}

        emit MessageProcessed(
            decoded.nonce,
            decoded.sourceChain,
            decoded.destChain,
            recipient,
            decoded.amount,
            decoded.payloadHash,
            decoded.bitmap,
            block.timestamp
        );

        return data;
    }

    function isNonceProcessed(uint64 nonce) external view returns (bool) {
        return LibAppStorage.appStorage().processedNonces[nonce];
    }

    function messageLength() external pure returns (uint256) {
        return LibBridgeMessage.MESSAGE_LENGTH;
    }
}
