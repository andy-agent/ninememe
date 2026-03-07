// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {IBridgeVault} from '../interfaces/IBridgeVault.sol';
import {ReentrancyGuard} from 'solmate/utils/ReentrancyGuard.sol';

/// @notice Vault holding user funds for CrossGov bridge payouts.
/// @dev Funds are strictly separated from protocol funds (TreasuryVault).
contract BridgeVault is IBridgeVault, ReentrancyGuard {
    uint64 public constant OPERATOR_CHANGE_DELAY = 1 days;

    address public override operator;
    address public pendingOperator;
    uint64 public pendingOperatorEta;

    event OperatorChangeScheduled(address indexed currentOperator, address indexed pendingOperator, uint64 eta);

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
        require(newOperator != operator, 'operator=same');

        pendingOperator = newOperator;
        pendingOperatorEta = uint64(block.timestamp + OPERATOR_CHANGE_DELAY);
        emit OperatorChangeScheduled(operator, newOperator, pendingOperatorEta);
    }

    function acceptOperator() external {
        require(msg.sender == pendingOperator, 'NOT_PENDING_OPERATOR');
        require(pendingOperatorEta != 0, 'NO_PENDING_OPERATOR');
        require(block.timestamp >= pendingOperatorEta, 'OPERATOR_CHANGE_DELAY');

        address old = operator;
        operator = pendingOperator;
        pendingOperator = address(0);
        pendingOperatorEta = 0;
        emit OperatorUpdated(old, operator);
    }

    function deposit(address from) external payable override onlyOperator {
        emit Deposited(from, msg.value);
    }

    function withdraw(address payable to, uint256 amount, uint256 gasLimit) external override onlyOperator nonReentrant returns (bool success) {
        require(to != address(0), 'to=0');
        require(gasLimit <= 100_000, 'GAS_LIMIT_TOO_HIGH');
        (success, ) = to.call{value: amount, gas: gasLimit}('');
        emit Withdrawn(to, amount, success);
    }

    receive() external payable {
        // allow direct top-ups
        emit Deposited(msg.sender, msg.value);
    }
}
