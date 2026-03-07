// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {LibAppStorage} from '../libraries/LibAppStorage.sol';
import {LibAccessControl} from '../libraries/LibAccessControl.sol';

/// @notice Emergency pause/unpause facet.
contract EmergencyFacet {
    event Paused(address indexed by);
    event Unpaused(address indexed by);

    modifier onlyRole(bytes32 role) {
        LibAccessControl.checkRole(role, msg.sender);
        _;
    }

    function paused() external view returns (bool) {
        return LibAppStorage.appStorage().paused;
    }

    function emergencyPause() external onlyRole(LibAppStorage.GUARDIAN_ROLE) {
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        if (!s.paused) {
            s.paused = true;
            emit Paused(msg.sender);
        }
    }

    function emergencyUnpause() external onlyRole(LibAppStorage.GUARDIAN_ROLE) {
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        if (s.paused) {
            s.paused = false;
            emit Unpaused(msg.sender);
        }
    }
}
