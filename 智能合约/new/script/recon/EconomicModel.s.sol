// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {ReconBase} from './ReconBase.s.sol';

contract EconomicModel is ReconBase {
    event EconomicEstimate(uint256 batchValue, uint256 bond, uint256 gasCostWei, int256 netPnlWei);

    function run() external {
        // Lightweight deterministic model for reporting reproducible baseline estimates.
        _emitEstimate(1 ether, 300_000, 2 gwei);
        _emitEstimate(10 ether, 450_000, 2 gwei);
        _emitEstimate(100 ether, 700_000, 2 gwei);
    }

    function _emitEstimate(uint256 batchValue, uint256 gasUsed, uint256 gasPriceWei) internal {
        uint256 bond = _computeBond(batchValue);
        uint256 gasCost = gasUsed * gasPriceWei;
        int256 net = int256(bond) - int256(gasCost);
        emit EconomicEstimate(batchValue, bond, gasCost, net);
    }

    function _computeBond(uint256 batchValue) internal pure returns (uint256) {
        uint256 tenEth = 10 ether;
        uint256 tenth = batchValue / 10;
        return tenth > tenEth ? tenth : tenEth;
    }
}
