// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

/// @notice 可替换 Groth16 verifier：生产环境用 snarkjs/arkworks 生成 verifier 合约
interface IGroth16Verifier {
    function verify(bytes calldata proof, bytes calldata publicInputs) external view returns (bool);
}
