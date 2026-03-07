// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import { LibAppStorage } from "../libraries/LibAppStorage.sol";

contract EmergencyFacet {
    event BridgePaused(address indexed operator);
    event BridgeResumed(address indexed operator);
    event SafeModeUpdated(bool enabled, address indexed operator);

    function pauseBridge() external {
        LibAppStorage.enforceRole(LibAppStorage.GUARDIAN_ROLE);
        LibAppStorage.appStorage().paused = true;
        emit BridgePaused(msg.sender);
    }

    function resumeBridge() external {
        LibAppStorage.enforceRole(LibAppStorage.ADMIN_ROLE);
        LibAppStorage.appStorage().paused = false;
        emit BridgeResumed(msg.sender);
    }

    function setSafeMode(bool enabled) external {
        LibAppStorage.enforceRole(LibAppStorage.GUARDIAN_ROLE);
        LibAppStorage.appStorage().safeMode = enabled;
        emit SafeModeUpdated(enabled, msg.sender);
    }

    function isPaused() external view returns (bool) {
        return LibAppStorage.appStorage().paused;
    }

    function isSafeMode() external view returns (bool) {
        return LibAppStorage.appStorage().safeMode;
    }
}
