// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {LibAppStorage} from "./LibAppStorage.sol";
import {LibErrors} from "./LibErrors.sol";

library LibAccessControl {
    // OZ 风格事件
    event RoleAdminChanged(bytes32 indexed role, bytes32 indexed previousAdminRole, bytes32 indexed newAdminRole);
    event RoleGranted(bytes32 indexed role, address indexed account, address indexed sender);
    event RoleRevoked(bytes32 indexed role, address indexed account, address indexed sender);

    // 角色常量（不要用状态变量）
    bytes32 internal constant ADMIN_ROLE = keccak256("ADMIN");
    bytes32 internal constant RELAYER_ROLE = keccak256("RELAYER");
    bytes32 internal constant GUARDIAN_ROLE = keccak256("GUARDIAN");

    function hasRole(bytes32 role, address account) internal view returns (bool) {
        return LibAppStorage.s().roles[role][account];
    }

    function enforceRole(bytes32 role, address account) internal view {
        if (!hasRole(role, account)) revert LibErrors.NotAuthorized();
    }

    function _grantRole(bytes32 role, address account) internal {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        if (!st.roles[role][account]) {
            st.roles[role][account] = true;
            emit RoleGranted(role, account, msg.sender);
        }
    }

    function _revokeRole(bytes32 role, address account) internal {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        if (st.roles[role][account]) {
            st.roles[role][account] = false;
            emit RoleRevoked(role, account, msg.sender);
        }
    }

    function getRoleAdmin(bytes32 role) internal view returns (bytes32) {
        bytes32 admin = LibAppStorage.s().roleAdmin[role];
        // 默认 admin 为 ADMIN_ROLE
        return admin == bytes32(0) ? ADMIN_ROLE : admin;
    }

    function setRoleAdmin(bytes32 role, bytes32 newAdminRole) internal {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        bytes32 prev = getRoleAdmin(role);
        st.roleAdmin[role] = newAdminRole;
        emit RoleAdminChanged(role, prev, newAdminRole);
    }
}
