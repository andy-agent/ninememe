// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {BridgeCoreFacet} from "../../src/facets/BridgeCoreFacet.sol";

contract BondEchidna {
    BridgeCoreFacet internal core;
    uint256 private x;
    uint256 private y;

    constructor() {
        core = new BridgeCoreFacet();
    }

    function setX(uint256 value) external {
        x = value;
    }

    function setY(uint256 value) external {
        y = value;
    }

    function echidna_bond_min() external view returns (bool) {
        return core.computeBond(x) >= 10 ether;
    }

    function echidna_bond_clamped() external view returns (bool) {
        uint256 b = core.computeBond(y);
        uint256 oneTenth = y / 10;
        if (oneTenth > 10 ether) {
            return b == oneTenth;
        }
        return b == 10 ether;
    }

    function echidna_bond_monotonic() external view returns (bool) {
        if (x <= y) {
            return core.computeBond(x) <= core.computeBond(y);
        }
        return true;
    }
}
