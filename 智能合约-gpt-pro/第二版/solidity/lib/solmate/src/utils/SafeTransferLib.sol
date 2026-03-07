// SPDX-License-Identifier: MIT
// Solmate (https://github.com/transmissions11/solmate)
// NOTE: Minimal subset.

pragma solidity ^0.8.19;

library SafeTransferLib {
    function safeTransferETH(address to, uint256 amount) internal {
        bool success;
        assembly {
            success := call(gas(), to, amount, 0, 0, 0, 0)
        }
        require(success, 'ETH_TRANSFER_FAILED');
    }
}
