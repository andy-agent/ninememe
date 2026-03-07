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

    function hasRole(bytes32 role, address account) internal view returns (bool) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00130000, 1037618708499) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00130001, 2) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00130005, 9) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00136001, account) }
        return LibAppStorage.s().roles[role][account];
    }

    function enforceRole(bytes32 role, address account) internal view {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00140000, 1037618708500) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00140001, 2) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00140005, 9) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00146001, account) }
        if (!hasRole(role, account)) revert LibErrors.NotAuthorized();
    }

    function _grantRole(bytes32 role, address account) internal {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00160000, 1037618708502) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00160001, 2) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00160005, 9) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00166001, account) }
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        if (!st.roles[role][account]) {
            st.roles[role][account] = true;
            emit RoleGranted(role, account, msg.sender);
        }
    }

    function _revokeRole(bytes32 role, address account) internal {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00170000, 1037618708503) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00170001, 2) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00170005, 9) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00176001, account) }
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        if (st.roles[role][account]) {
            st.roles[role][account] = false;
            emit RoleRevoked(role, account, msg.sender);
        }
    }

    function getRoleAdmin(bytes32 role) internal view returns (bytes32) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00150000, 1037618708501) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00150001, 1) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00150005, 1) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00156000, role) }
        bytes32 admin = LibAppStorage.s().roleAdmin[role];
        // 默认 admin 为 ADMIN_ROLE
        return admin == bytes32(0) ? ADMIN_ROLE : admin;
    }

    function setRoleAdmin(bytes32 role, bytes32 newAdminRole) internal {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00180000, 1037618708504) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00180001, 2) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00180005, 9) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00186001, newAdminRole) }
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        bytes32 prev = getRoleAdmin(role);
        st.roleAdmin[role] = newAdminRole;
        emit RoleAdminChanged(role, prev, newAdminRole);
    }
}
