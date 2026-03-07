// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {IBridgeVault} from '../interfaces/IBridgeVault.sol';
import {ReentrancyGuard} from 'solmate/utils/ReentrancyGuard.sol';

/// @notice Vault holding user funds for CrossGov bridge payouts.
/// @dev Funds are strictly separated from protocol funds (TreasuryVault).
contract BridgeVault is IBridgeVault, ReentrancyGuard {
    address public override operator;

    modifier onlyOperator() {
        require(msg.sender == operator, 'ONLY_OPERATOR');
        _;
    }

    constructor(address operator_) {
        require(operator_ != address(0), 'operator=0');
        operator = operator_;
        emit OperatorUpdated(address(0), operator_);
    }

    function setOperator(address newOperator) external override onlyOperator {
        require(newOperator != address(0), 'operator=0');
        emit OperatorUpdated(operator, newOperator);
        operator = newOperator;
    }

    function deposit(address from) external payable override onlyOperator {
        emit Deposited(from, msg.value);
    }

    function withdraw(address payable to, uint256 amount, uint256 gasLimit) external override onlyOperator nonReentrant returns (bool success) {
        require(gasLimit <= 100_000, 'GAS_LIMIT_TOO_HIGH');
        (success, ) = to.call{value: amount, gas: gasLimit}('');
        emit Withdrawn(to, amount, success);
    }

    receive() external payable {
        // allow direct top-ups
        emit Deposited(msg.sender, msg.value);
    }
}
