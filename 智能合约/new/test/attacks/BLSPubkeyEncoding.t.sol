// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {ThresholdECDSABLSVerifier} from '../../src/verifiers/ThresholdECDSABLSVerifier.sol';
import {TestBase} from '../utils/TestBase.sol';

contract BLSPubkeyEncodingTest is TestBase {
    function test_attack_invalid_pubkey_encoding_is_rejected() public {
        ThresholdECDSABLSVerifier verifier = new ThresholdECDSABLSVerifier();

        bytes memory sig = new bytes(65);
        sig[64] = 0x1B;

        bytes[] memory pubkeys = new bytes[](1);
        // invalid length 21 bytes; verifier accepts only 20 or 32
        pubkeys[0] = hex'0102030405060708090A0B0C0D0E0F101112131415';

        bool ok = verifier.verify(bytes32(uint256(1)), sig, bytes5(0x0100000000), pubkeys);
        assertFalse(ok, 'invalid pubkey encoding must fail');
    }
}
