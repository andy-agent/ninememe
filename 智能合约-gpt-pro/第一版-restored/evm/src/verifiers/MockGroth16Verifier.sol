// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {IGroth16Verifier} from "./IGroth16Verifier.sol";

contract MockGroth16Verifier is IGroth16Verifier {
    // 规则：proof 以 0x01 开头就算通过（纯测试）
    function verify(bytes calldata proof, bytes calldata) external pure returns (bool) {
        return proof.length > 0 && proof[0] == 0x01;
    }
}
