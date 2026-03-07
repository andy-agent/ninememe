// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {GovernanceFacet} from '../../src/facets/GovernanceFacet.sol';

contract ParamsBoundsTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_defense_threshold_bounds_enforced() public {
        vm.startPrank(address(upgradeController));
        vm.expectRevert(bytes('bad threshold'));
        GovernanceFacet(address(diamond)).setParams(0, 14400, 600, 1 ether);

        vm.expectRevert(bytes('bad threshold'));
        GovernanceFacet(address(diamond)).setParams(6, 14400, 600, 1 ether);
        vm.stopPrank();
    }

    function test_defense_challenge_window_and_delay_bounds_enforced() public {
        vm.startPrank(address(upgradeController));
        vm.expectRevert(bytes('window too small'));
        GovernanceFacet(address(diamond)).setParams(3, 59, 600, 1 ether);

        vm.expectRevert(bytes('delay too large'));
        GovernanceFacet(address(diamond)).setParams(3, 60, uint64(1 days + 1), 1 ether);
        vm.stopPrank();
    }
}
