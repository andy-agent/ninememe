// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {GovernanceFacet} from '../../src/facets/GovernanceFacet.sol';
import {LibAppStorage} from '../../src/libraries/LibAppStorage.sol';

/// @notice Ensure role-management control plane cannot bypass timelock through grantRole/revokeRole.
contract GovernanceRoleTimelockTest is DeployCrossGov {
    bytes32 private constant CUSTOM_ROLE = keccak256('CUSTOM_ROLE');

    function setUp() public {
        _deploy();
    }

    function test_attack_admin_direct_grant_control_role_reverts() public {
        address candidate = address(0xCAFE);
        vm.startPrank(admin);
        vm.expectRevert(
            abi.encodeWithSelector(GovernanceFacet.OnlyUpgradeController.selector, admin, address(upgradeController))
        );
        GovernanceFacet(address(diamond)).grantRole(LibAppStorage.GUARDIAN_ROLE, candidate);
        vm.stopPrank();
    }

    function test_attack_admin_direct_revoke_control_role_reverts() public {
        vm.startPrank(admin);
        vm.expectRevert(
            abi.encodeWithSelector(GovernanceFacet.OnlyUpgradeController.selector, admin, address(upgradeController))
        );
        GovernanceFacet(address(diamond)).revokeRole(LibAppStorage.RELAYER_ROLE, relayers[0]);
        vm.stopPrank();
    }

    function test_defense_timelock_can_grant_and_revoke_control_role() public {
        address candidate = address(0xBEEF);

        vm.startPrank(address(upgradeController));
        GovernanceFacet(address(diamond)).grantRole(LibAppStorage.GUARDIAN_ROLE, candidate);
        vm.stopPrank();
        assertTrue(
            GovernanceFacet(address(diamond)).hasRole(LibAppStorage.GUARDIAN_ROLE, candidate),
            'guardian role grant failed'
        );

        vm.startPrank(address(upgradeController));
        GovernanceFacet(address(diamond)).revokeRole(LibAppStorage.GUARDIAN_ROLE, candidate);
        vm.stopPrank();
        assertFalse(
            GovernanceFacet(address(diamond)).hasRole(LibAppStorage.GUARDIAN_ROLE, candidate),
            'guardian role revoke failed'
        );
    }

    function test_defense_admin_can_manage_non_control_role() public {
        address candidate = address(0xD00D);

        vm.startPrank(admin);
        GovernanceFacet(address(diamond)).grantRole(CUSTOM_ROLE, candidate);
        vm.stopPrank();
        assertTrue(GovernanceFacet(address(diamond)).hasRole(CUSTOM_ROLE, candidate), 'custom role grant failed');

        vm.startPrank(admin);
        GovernanceFacet(address(diamond)).revokeRole(CUSTOM_ROLE, candidate);
        vm.stopPrank();
        assertFalse(GovernanceFacet(address(diamond)).hasRole(CUSTOM_ROLE, candidate), 'custom role revoke failed');
    }
}
