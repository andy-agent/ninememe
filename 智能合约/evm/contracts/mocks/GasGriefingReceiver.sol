// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

contract GasGriefingReceiver {
    fallback() external payable {
        uint256 x = 1;
        while (gasleft() > 500) {
            x = x * 3 + 7;
        }
        require(x == 0, "force revert");
    }
}
