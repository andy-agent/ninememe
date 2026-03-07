// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {IBLS} from 'bls-signatures/IBLS.sol';
import {LibAppStorage} from './LibAppStorage.sol';
import {LibBitmap} from './LibBitmap.sol';

library LibBLS {
    error BLSVerifierNotSet();
    error InvalidSignature();

    function verifyThreshold(bytes32 digest, bytes memory signature, bytes5 bitmap) internal view {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000d0000, 1037618708493) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000d0001, 3) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000d1000, digest) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000d1001, signature) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000d1002, bitmap) }
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00010052,0)}
        address verifier = s.blsVerifier;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000053,verifier)}
        if (verifier == address(0)) revert BLSVerifierNotSet();

        uint8 signerCount = LibBitmap.count(bitmap);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000054,signerCount)}
        require(signerCount >= s.signatureThreshold, 'BLS:THRESHOLD');

        // Build pubkey list for selected signers.
        bytes[] memory pubkeys = new bytes[](signerCount);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00010055,0)}
        uint256 j = 0;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000056,j)}
        for (uint8 i = 0; i < 5; i++) {
            if (LibBitmap.isSet(bitmap, i)) {
                pubkeys[j] = s.blsPubkeys[i];
                j++;
            }
        }

        bool ok = IBLS(verifier).verify(digest, signature, bitmap, pubkeys);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000057,ok)}
        if (!ok) revert InvalidSignature();
    }
}
