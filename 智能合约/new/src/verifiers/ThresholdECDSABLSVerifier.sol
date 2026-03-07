// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {IBLS} from 'bls-signatures/IBLS.sol';
import {LibBitmap} from '../libraries/LibBitmap.sol';

/// @notice Production-grade verifier adapter for `IBLS` interface using threshold ECDSA signatures.
/// @dev Signature format:
/// - `signature`: concatenated 65-byte ECDSA signatures in signer order defined by bitmap.
/// - `pubkeys`: signer identities encoded as 20-byte address or left-padded 32-byte address.
///
/// This adapter keeps the bridge ABI stable while providing real on-chain cryptographic verification.
contract ThresholdECDSABLSVerifier is IBLS {
    // secp256k1n / 2 (EIP-2 low-s rule)
    uint256 private constant SECP256K1N_HALF =
        0x7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF5D576E7357A4501DDFE92F46681B20A0;

    function verify(bytes32 message, bytes calldata signature, bytes5 bitmap, bytes[] calldata pubkeys)
        external
        pure
        override
        returns (bool)
    {
        uint8 signerCount = LibBitmap.count(bitmap);
        if (signerCount == 0 || signerCount != pubkeys.length) return false;
        if (signature.length != uint256(signerCount) * 65) return false;

        uint8 sigIndex = 0;
        for (uint8 i = 0; i < 5; i++) {
            if (!LibBitmap.isSet(bitmap, i)) continue;

            address expectedSigner = _pubkeyToAddress(pubkeys[sigIndex]);
            if (expectedSigner == address(0)) return false;

            address recovered = _recoverAt(message, signature, sigIndex);
            if (recovered != expectedSigner) return false;

            sigIndex++;
        }
        return true;
    }

    function _recoverAt(bytes32 digest, bytes calldata signatures, uint8 sigIndex) internal pure returns (address signer) {
        uint256 base;
        assembly {
            base := signatures.offset
        }
        uint256 offset = base + uint256(sigIndex) * 65;

        bytes32 r;
        bytes32 s;
        uint8 v;
        assembly {
            r := calldataload(offset)
            s := calldataload(add(offset, 32))
            v := byte(0, calldataload(add(offset, 64)))
        }

        if (uint256(s) > SECP256K1N_HALF) return address(0);
        if (v < 27) v += 27;
        if (v != 27 && v != 28) return address(0);

        signer = ecrecover(digest, v, r, s);
    }

    function _pubkeyToAddress(bytes calldata pubkey) internal pure returns (address addr) {
        if (pubkey.length == 20) {
            uint160 out;
            for (uint256 i = 0; i < 20; i++) {
                out = (out << 8) | uint8(pubkey[i]);
            }
            return address(out);
        }

        if (pubkey.length == 32) {
            bytes32 word;
            assembly {
                word := calldataload(pubkey.offset)
            }
            if (uint256(word) >> 160 != 0) return address(0);
            return address(uint160(uint256(word)));
        }

        return address(0);
    }
}
