// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {IZKVerifier} from '../interfaces/IZKVerifier.sol';

/// @notice Mock ZK verifier.
/// @dev Returns true if proof starts with 0x99.
contract MockZKVerifier is IZKVerifier {
    function verify(bytes calldata proof, bytes32[] calldata) external pure override returns (bool) {
        return proof.length > 0 && proof[0] == 0x99;
    }
}
