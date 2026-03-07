// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {IBLS} from 'bls-signatures/IBLS.sol';
import {LibAppStorage} from './LibAppStorage.sol';
import {LibBitmap} from './LibBitmap.sol';

library LibBLS {
    error BLSVerifierNotSet();
    error InvalidSignature();

    function verifyThreshold(bytes32 digest, bytes memory signature, bytes5 bitmap) internal view {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00260000, 1037618708518) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00260001, 3) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00261000, digest) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00261001, signature) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00261002, bitmap) }
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        address verifier = s.blsVerifier;
        if (verifier == address(0)) revert BLSVerifierNotSet();

        uint8 signerCount = LibBitmap.count(bitmap);
        require(signerCount >= s.signatureThreshold, 'BLS:THRESHOLD');

        // Build pubkey list for selected signers.
        bytes[] memory pubkeys = new bytes[](signerCount);
        uint256 j = 0;
        for (uint8 i = 0; i < 5; i++) {
            if (LibBitmap.isSet(bitmap, i)) {
                pubkeys[j] = s.blsPubkeys[i];
                j++;
            }
        }

        bool ok = IBLS(verifier).verify(digest, signature, bitmap, pubkeys);
        if (!ok) revert InvalidSignature();
    }
}
