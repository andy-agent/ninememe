// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {OnchainForkBase, IGovernanceLite} from '../utils/OnchainForkBase.sol';

contract RoleEscalationTest is OnchainForkBase {
    function _grantAdmin(address diamond, address caller) internal returns (bool ok, bytes memory data) {
        vm.deal(caller, 1 ether);
        vm.prank(caller);
        (ok, data) =
            diamond.call(abi.encodeWithSelector(IGovernanceLite.grantRole.selector, ADMIN_ROLE, RANDOM_ATTACKER));
    }

    function _revokeAdmin(address diamond, address caller) internal returns (bool ok, bytes memory data) {
        vm.deal(caller, 1 ether);
        vm.prank(caller);
        (ok, data) =
            diamond.call(abi.encodeWithSelector(IGovernanceLite.revokeRole.selector, ADMIN_ROLE, OWNER_A));
    }

    function test_fork_non_admin_cannot_grant_or_revoke_roles_a() public {
        (bool okGrant, bytes memory errGrant) = _grantAdmin(DIAMOND_A, RANDOM_ATTACKER);
        assertFalse(okGrant, 'A random cannot grant admin role');
        assertTrue(_revertSelector(errGrant) == ERR_ACCESS_CONTROL, 'A grantRole must hit access control');

        (bool okRevoke, bytes memory errRevoke) = _revokeAdmin(DIAMOND_A, RANDOM_ATTACKER);
        assertFalse(okRevoke, 'A random cannot revoke admin role');
        assertTrue(_revertSelector(errRevoke) == ERR_ACCESS_CONTROL, 'A revokeRole must hit access control');
    }

    function test_fork_non_admin_cannot_grant_or_revoke_roles_b() public {
        (bool okGrant, bytes memory errGrant) = _grantAdmin(DIAMOND_B, RANDOM_ATTACKER);
        assertFalse(okGrant, 'B random cannot grant admin role');
        assertTrue(_revertSelector(errGrant) == ERR_ACCESS_CONTROL, 'B grantRole must hit access control');

        (bool okRevoke, bytes memory errRevoke) = _revokeAdmin(DIAMOND_B, RANDOM_ATTACKER);
        assertFalse(okRevoke, 'B random cannot revoke admin role');
        assertTrue(_revertSelector(errRevoke) == ERR_ACCESS_CONTROL, 'B revokeRole must hit access control');
    }
}
