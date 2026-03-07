// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {TestBase} from '../utils/TestBase.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';

contract InvariantRoundingTest is TestBase {
    BridgeCoreFacet private facet;

    function setUp() public {
        facet = new BridgeCoreFacet();
    }

    function test_invariant_compute_bond_rounding_and_monotonic(uint256 x, uint256 y) public {
        uint256 bx = facet.computeBond(x);
        uint256 by = facet.computeBond(y);

        assertTrue(bx >= 10 ether, 'bond(x) < 10 ETH');
        assertTrue(by >= 10 ether, 'bond(y) < 10 ETH');

        uint256 xTenth = x / 10;
        if (xTenth > 10 ether) {
            assertEq(bx, xTenth, 'bond(x) should equal x/10');
        } else {
            assertEq(bx, 10 ether, 'bond(x) should equal 10 ETH floor');
        }

        if (x <= y) {
            assertTrue(bx <= by, 'bond should be monotonic non-decreasing');
        }
    }
}
