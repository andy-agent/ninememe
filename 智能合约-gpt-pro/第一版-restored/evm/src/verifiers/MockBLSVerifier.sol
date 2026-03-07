// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {IBLSVerifier} from "./IBLSVerifier.sol";

/// @dev 用于 TDD：不做真实 BLS，仅做确定性校验。
contract MockBLSVerifier is IBLSVerifier {
    // 规则：signature96 的前 32 bytes == messageHash 时视为有效（纯测试）
    function verify(bytes32 messageHash, bytes calldata signature96, bytes calldata, bytes5) external pure returns (bool) {
        if (signature96.length != 96) return false;
        bytes32 head;
        assembly {
            head := calldataload(signature96.offset)
        }
        return head == messageHash;
    }
}
