// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

contract PayloadReceiver {
    event PayloadReceived(bytes payload, uint256 value, address caller);

    bytes public lastPayload;
    uint256 public calls;

    fallback() external payable {
        lastPayload = msg.data;
        calls += 1;
        emit PayloadReceived(msg.data, msg.value, msg.sender);
    }
}
