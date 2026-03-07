// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {ThresholdECDSABLSVerifier} from '../../src/verifiers/ThresholdECDSABLSVerifier.sol';
import {TestBase} from '../utils/TestBase.sol';

contract BLSEmptySignatureTest is TestBase {
    function test_attack_empty_signature_is_rejected() public {
        ThresholdECDSABLSVerifier verifier = new ThresholdECDSABLSVerifier();

        bytes[] memory pubkeys = new bytes[](1);
        pubkeys[0] = abi.encodePacked(address(0x1234));

        bytes memory emptySig = new bytes(0);
        bool ok = verifier.verify(bytes32(uint256(1)), emptySig, bytes5(0x0100000000), pubkeys);
        assertFalse(ok, 'empty signature must fail verification');
    }
}
