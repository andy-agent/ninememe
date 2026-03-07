// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

/// @notice 可替换 BLS verifier：生产环境可由 bls-signatures 实现合约提供
interface IBLSVerifier {
    /// @dev pubkeysPacked = 5 * 48 bytes (compressed G1)
    /// bitmap = bytes5, index 0..4 LSB-first
    function verify(
        bytes32 messageHash,
        bytes calldata signature96,
        bytes calldata pubkeysPacked,
        bytes5 bitmap
    ) external view returns (bool);
}
