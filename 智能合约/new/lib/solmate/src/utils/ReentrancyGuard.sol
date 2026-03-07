// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity >=0.8.0;

/// @notice Gas optimized reentrancy guard.
/// @author Solmate
abstract contract ReentrancyGuard {
    uint256 private locked = 1;

    modifier nonReentrant() virtual {
        require(locked == 1, 'REENTRANCY');
        locked = 2;
        _;
        locked = 1;
    }
}
