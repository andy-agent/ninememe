// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {TestBase} from '../utils/TestBase.sol';
import {GovernanceFacet} from '../../src/facets/GovernanceFacet.sol';

contract GovernanceInitGuardsTest is TestBase {
    function _relayers() internal pure returns (address[5] memory r) {
        r = [address(0x1001), address(0x1002), address(0x1003), address(0x1004), address(0x1005)];
    }

    function _pubkeys() internal pure returns (bytes[] memory p) {
        p = new bytes[](5);
        for (uint256 i; i < 5; i++) {
            p[i] = abi.encodePacked(bytes32(i + 1));
        }
    }

    function test_defense_init_reverts_when_upgrade_controller_is_zero() public {
        GovernanceFacet gov = new GovernanceFacet();

        vm.expectRevert(abi.encodeWithSelector(GovernanceFacet.InvalidUpgradeController.selector, address(0)));
        gov.initCrossGov(
            address(0xA11CE),
            address(0xB0B),
            _relayers(),
            _pubkeys(),
            address(0x1234),
            address(0x5678),
            address(0),
            address(0x1111),
            address(0x2222)
        );
    }

    function test_defense_init_accepts_non_zero_upgrade_controller() public {
        GovernanceFacet gov = new GovernanceFacet();

        address controller = address(0xCC2A);
        gov.initCrossGov(
            address(0xA11CE),
            address(0xB0B),
            _relayers(),
            _pubkeys(),
            address(0x1234),
            address(0x5678),
            controller,
            address(0x1111),
            address(0x2222)
        );

        assertEq(gov.getUpgradeController(), controller, 'controller not set after init');
    }
}
