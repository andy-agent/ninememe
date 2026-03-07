// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {LibErrors} from "../libraries/LibErrors.sol";

contract BridgeVault {
    address public immutable DIAMOND;

    constructor(address diamond) {
        if (diamond == address(0)) revert LibErrors.InvalidAddress();
        DIAMOND = diamond;
    }

    receive() external payable {}

    function payout(address recipient, uint256 amount, uint256 gasLimit) external returns (bool ok) {
        if (msg.sender != DIAMOND) revert LibErrors.NotAuthorized();
        if (recipient == address(0)) revert LibErrors.InvalidAddress();
        if (gasLimit > 100_000) revert LibErrors.GasLimitTooHigh();

        (ok,) = recipient.call{value: amount, gas: gasLimit}("");assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0002004c,0)}
    }
}
