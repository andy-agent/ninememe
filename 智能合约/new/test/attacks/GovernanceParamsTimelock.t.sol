// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {GovernanceFacet} from '../../src/facets/GovernanceFacet.sol';

/// @notice Tests that setParams/setRelayers require timelock (upgradeController)
contract GovernanceParamsTimelockTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    /// @notice F-08: ADMIN_ROLE direct call to setParams must revert
    function test_attack_admin_direct_setParams_reverts() public {
        // admin has ADMIN_ROLE but should NOT be able to directly call setParams
        vm.startPrank(admin);
        
        // Expect revert: OnlyUpgradeController
        vm.expectRevert(
            abi.encodeWithSelector(
                GovernanceFacet.OnlyUpgradeController.selector, 
                admin, 
                address(upgradeController)
            )
        );
        GovernanceFacet(address(diamond)).setParams(3, 3600, 600, 100 ether);
        
        vm.stopPrank();
    }

    /// @notice F-09: ADMIN_ROLE direct call to setRelayers must revert
    function test_attack_admin_direct_setRelayers_reverts() public {
        address[5] memory newRelayers = [
            address(0xA1),
            address(0xA2),
            address(0xA3),
            address(0xA4),
            address(0xA5)
        ];
        
        bytes[] memory pubkeys = new bytes[](5);
        for (uint i = 0; i < 5; i++) {
            pubkeys[i] = hex"1234567890abcdef"; // minimal valid pubkey
        }

        vm.startPrank(admin);
        
        // Expect revert: OnlyUpgradeController
        vm.expectRevert(
            abi.encodeWithSelector(
                GovernanceFacet.OnlyUpgradeController.selector,
                admin,
                address(upgradeController)
            )
        );
        GovernanceFacet(address(diamond)).setRelayers(newRelayers, pubkeys);
        
        vm.stopPrank();
    }

    /// @notice F-10: Random address calling setParams must revert
    function test_attack_random_setParams_reverts() public {
        address random = address(0xDEADBEEF);
        
        vm.startPrank(random);
        
        vm.expectRevert(
            abi.encodeWithSelector(
                GovernanceFacet.OnlyUpgradeController.selector,
                random,
                address(upgradeController)
            )
        );
        GovernanceFacet(address(diamond)).setParams(3, 3600, 600, 100 ether);
        
        vm.stopPrank();
    }

    /// @notice F-11: Random address calling setRelayers must revert
    function test_attack_random_setRelayers_reverts() public {
        address random = address(0xDEADBEEF);
        address[5] memory newRelayers = [
            address(0xB1),
            address(0xB2),
            address(0xB3),
            address(0xB4),
            address(0xB5)
        ];
        
        bytes[] memory pubkeys = new bytes[](5);
        for (uint i = 0; i < 5; i++) {
            pubkeys[i] = hex"1234567890abcdef";
        }

        vm.startPrank(random);
        
        vm.expectRevert(
            abi.encodeWithSelector(
                GovernanceFacet.OnlyUpgradeController.selector,
                random,
                address(upgradeController)
            )
        );
        GovernanceFacet(address(diamond)).setRelayers(newRelayers, pubkeys);
        
        vm.stopPrank();
    }

    /// @notice Defense: upgradeController (timelock) CAN call setParams
    function test_defense_timelock_can_setParams() public {
        // Simulate timelock calling setParams
        vm.startPrank(address(upgradeController));
        
        // This should succeed
        GovernanceFacet(address(diamond)).setParams(4, 7200, 300, 75 ether);
        
        vm.stopPrank();
        
        // Verify params were updated
        (uint8 threshold, uint64 challengeWindow, uint64 forcedInclusionDelay, uint256 minimumStake) =
            GovernanceFacet(address(diamond)).getParams();
        assertEq(threshold, 4, 'threshold mismatch');
        assertEq(challengeWindow, 7200, 'challengeWindow mismatch');
        assertEq(forcedInclusionDelay, 300, 'forcedInclusionDelay mismatch');
        assertEq(minimumStake, 75 ether, 'minimumStake mismatch');
    }

    /// @notice Defense: upgradeController (timelock) CAN call setRelayers
    function test_defense_timelock_can_setRelayers() public {
        address[5] memory newRelayers = [
            address(0xC1),
            address(0xC2),
            address(0xC3),
            address(0xC4),
            address(0xC5)
        ];
        
        bytes[] memory pubkeys = new bytes[](5);
        for (uint i = 0; i < 5; i++) {
            pubkeys[i] = hex"abcdef1234567890";
        }

        // Simulate timelock calling setRelayers
        vm.startPrank(address(upgradeController));
        
        // This should succeed
        GovernanceFacet(address(diamond)).setRelayers(newRelayers, pubkeys);
        
        vm.stopPrank();
        
        // Verify relayers were updated
        (address[5] memory storedRelayers, ) = GovernanceFacet(address(diamond)).getRelayers();
        for (uint i = 0; i < 5; i++) {
            assertEq(storedRelayers[i], newRelayers[i], 'relayer mismatch');
        }
    }
}
