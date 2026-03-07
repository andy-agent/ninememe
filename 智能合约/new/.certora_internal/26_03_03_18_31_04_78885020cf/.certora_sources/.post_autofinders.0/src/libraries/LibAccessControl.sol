// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {LibAppStorage} from './LibAppStorage.sol';

/// @notice OZ AccessControl semantics implemented on top of LibAppStorage.
/// @dev Mirrors OpenZeppelin Contracts v4.9.3 behavior (storage/layout adapted for Diamond).
library LibAccessControl {
    error AccessControlUnauthorizedAccount(address account, bytes32 neededRole);

    function hasRole(bytes32 role, address account) internal view returns (bool) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00020000, 1037618708482) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00020001, 2) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00021000, role) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00021001, account) }
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00010049,0)}
        return s.roles[role][account];
    }

    function checkRole(bytes32 role, address account) internal view {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00030000, 1037618708483) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00030001, 2) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00031000, role) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00031001, account) }
        if (!hasRole(role, account)) revert AccessControlUnauthorizedAccount(account, role);
    }

    function getRoleAdmin(bytes32 role) internal view returns (bytes32) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00050000, 1037618708485) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00050001, 1) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00051000, role) }
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0001004a,0)}
        bytes32 admin = s.roleAdmins[role];assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000004b,admin)}
        // OZ default: if unset, DEFAULT_ADMIN_ROLE
        if (admin == bytes32(0) && role != LibAppStorage.DEFAULT_ADMIN_ROLE) {
            return LibAppStorage.DEFAULT_ADMIN_ROLE;
        }
        return admin;
    }

    function _setRoleAdmin(bytes32 role, bytes32 adminRole) internal {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00060000, 1037618708486) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00060001, 2) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00061000, role) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00061001, adminRole) }
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0001004c,0)}
        bytes32 previous = getRoleAdmin(role);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000004d,previous)}
        s.roleAdmins[role] = adminRole;bytes32 certora_local80 = s.roleAdmins[role];assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000050,certora_local80)}
        emit RoleAdminChanged(role, previous, adminRole);
    }

    function _grantRole(bytes32 role, address account) internal {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00040000, 1037618708484) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00040001, 2) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00041000, role) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00041001, account) }
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0001004e,0)}
        if (!s.roles[role][account]) {
            s.roles[role][account] = true;
            emit RoleGranted(role, account, msg.sender);
        }
    }

    function _revokeRole(bytes32 role, address account) internal {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00070000, 1037618708487) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00070001, 2) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00071000, role) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00071001, account) }
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0001004f,0)}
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
