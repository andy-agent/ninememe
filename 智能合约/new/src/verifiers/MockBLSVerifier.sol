// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {IBLS} from 'bls-signatures/IBLS.sol';

/// @notice Mock BLS verifier for tests.
/// @dev Rules:
///  - signature must be 96 bytes.
///  - signature[0] == 0x42 means "valid".
contract MockBLSVerifier is IBLS {
    function verify(bytes32, bytes calldata signature, bytes5, bytes[] calldata pubkeys) external pure override returns (bool) {
        if (signature.length != 96) return false;
        if (signature[0] != 0x42) return false;
        // require non-empty pubkeys for all signers
        for (uint256 i = 0; i < pubkeys.length; i++) {
            if (pubkeys[i].length == 0) return false;
        }
        return true;
    }
}
