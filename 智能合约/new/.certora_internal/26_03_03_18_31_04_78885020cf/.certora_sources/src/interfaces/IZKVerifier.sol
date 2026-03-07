// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/// @notice Interface for an optional Groth16 verifier (e.g., Solana header proof verifier).
interface IZKVerifier {
    /// @dev Returns true if proof is valid for the given public inputs.
    function verify(bytes calldata proof, bytes32[] calldata publicInputs) external view returns (bool);
}
