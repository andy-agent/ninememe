// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

interface IBridgeVault {
    event OperatorUpdated(address indexed oldOperator, address indexed newOperator);
    event Deposited(address indexed from, uint256 amount);
    event Withdrawn(address indexed to, uint256 amount, bool success);

    function operator() external view returns (address);
    function setOperator(address newOperator) external;

    function deposit(address from) external payable;

    /// @notice Withdraw ETH to recipient with a fixed gas limit.
    /// @dev MUST revert only on operator auth; otherwise should return (success).
    function withdraw(address payable to, uint256 amount, uint256 gasLimit) external returns (bool success);
}
