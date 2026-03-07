// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {TestBase} from '../utils/TestBase.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';

contract BondFuzzTest is TestBase {
    BridgeCoreFacet private facet;

    function setUp() public {
        facet = new BridgeCoreFacet();
    }

    function test_fuzz_computeBond(uint256 batchValue) public {
        uint256 bond = facet.computeBond(batchValue);
        assertTrue(bond >= 10 ether, 'bond < 10 ETH');
        assertTrue(bond >= batchValue / 10, 'bond < 10%');

        uint256 tenth = batchValue / 10;
        if (tenth > 10 ether) {
            assertEq(bond, tenth, 'bond should equal 10%');
        } else {
            assertEq(bond, 10 ether, 'bond should equal 10 ETH');
        }
    }
}
