// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {LibAppStorage} from './LibAppStorage.sol';

/// @notice OZ AccessControl semantics implemented on top of LibAppStorage.
/// @dev Mirrors OpenZeppelin Contracts v4.9.3 behavior (storage/layout adapted for Diamond).
library LibAccessControl {
    error AccessControlUnauthorizedAccount(address account, bytes32 neededRole);

    function hasRole(bytes32 role, address account) internal view returns (bool) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001b0000, 1037618708507) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001b0001, 2) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001b1000, role) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001b1001, account) }
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        return s.roles[role][account];
    }

    function checkRole(bytes32 role, address account) internal view {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001c0000, 1037618708508) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001c0001, 2) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001c1000, role) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001c1001, account) }
        if (!hasRole(role, account)) revert AccessControlUnauthorizedAccount(account, role);
    }

    function getRoleAdmin(bytes32 role) internal view returns (bytes32) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001e0000, 1037618708510) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001e0001, 1) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001e1000, role) }
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        bytes32 admin = s.roleAdmins[role];
        // OZ default: if unset, DEFAULT_ADMIN_ROLE
        if (admin == bytes32(0) && role != LibAppStorage.DEFAULT_ADMIN_ROLE) {
            return LibAppStorage.DEFAULT_ADMIN_ROLE;
        }
        return admin;
    }

    function _setRoleAdmin(bytes32 role, bytes32 adminRole) internal {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001f0000, 1037618708511) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001f0001, 2) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001f1000, role) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001f1001, adminRole) }
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        bytes32 previous = getRoleAdmin(role);
        s.roleAdmins[role] = adminRole;
        emit RoleAdminChanged(role, previous, adminRole);
    }

    function _grantRole(bytes32 role, address account) internal {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001d0000, 1037618708509) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001d0001, 2) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001d1000, role) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001d1001, account) }
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        if (!s.roles[role][account]) {
            s.roles[role][account] = true;
            emit RoleGranted(role, account, msg.sender);
        }
    }

    function _revokeRole(bytes32 role, address account) internal {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00200000, 1037618708512) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00200001, 2) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00201000, role) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00201001, account) }
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        if (s.roles[role][account]) {
            s.roles[role][account] = false;
            emit RoleRevoked(role, account, msg.sender);
        }
    }

    // --- events (match OZ IAccessControl) ---
    event RoleAdminChanged(bytes32 indexed role, bytes32 indexed previousAdminRole, bytes32 indexed newAdminRole);
    event RoleGranted(bytes32 indexed role, address indexed account, address indexed sender);
    event RoleRevoked(bytes32 indexed role, address indexed account, address indexed sender);
}
