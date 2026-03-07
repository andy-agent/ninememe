// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {ThresholdECDSABLSVerifier} from '../../src/verifiers/ThresholdECDSABLSVerifier.sol';
import {TestBase} from '../utils/TestBase.sol';

contract BLSMalleabilityTest is TestBase {
    function test_attack_high_s_signature_is_rejected() public {
        ThresholdECDSABLSVerifier verifier = new ThresholdECDSABLSVerifier();

        bytes memory sig = new bytes(65);
        // r = 1
        sig[31] = 0x01;
        // s = max uint256 (definitely above secp256k1n/2)
        for (uint256 i = 32; i < 64; i++) {
            sig[i] = 0xFF;
        }
        // v = 27
        sig[64] = 0x1B;

        bytes[] memory pubkeys = new bytes[](1);
        pubkeys[0] = abi.encodePacked(address(0x1234));

        bool ok = verifier.verify(bytes32(uint256(1)), sig, bytes5(0x0100000000), pubkeys);
        assertFalse(ok, 'high-s signature should be rejected');
    }
}
