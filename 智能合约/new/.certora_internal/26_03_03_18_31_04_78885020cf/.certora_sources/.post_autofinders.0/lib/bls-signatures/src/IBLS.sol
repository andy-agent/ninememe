// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/// @notice Minimal BLS verifier interface used by CrossGov.
/// @dev Production implementation should verify BLS12-381 aggregate signatures.
interface IBLS {
    /// @param message Digest to verify.
    /// @param signature 96-byte G2 signature.
    /// @param bitmap Signer bitmap (5 bytes).
    /// @param pubkeys Selected signer pubkeys (order corresponds to bitmap bits).
    function verify(bytes32 message, bytes calldata signature, bytes5 bitmap, bytes[] calldata pubkeys) external view returns (bool);
}
