// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

interface IBridgeCore {
    function processMessage(bytes calldata message, bytes calldata payload) external returns (bytes memory returnData);
}

contract ReentrancyAttacker {
    address public immutable bridge;
    bytes public attackMessage;
    bytes public attackPayload;
    uint256 public reentryAttempts;

    constructor(address bridge_) {
        bridge = bridge_;
    }

    function arm(bytes calldata message, bytes calldata payload) external {
        attackMessage = message;
        attackPayload = payload;
    }

    fallback() external payable {
        reentryAttempts += 1;
        (bool ok,) = bridge.call(abi.encodeWithSelector(IBridgeCore.processMessage.selector, attackMessage, attackPayload));
        ok;
    }
}
