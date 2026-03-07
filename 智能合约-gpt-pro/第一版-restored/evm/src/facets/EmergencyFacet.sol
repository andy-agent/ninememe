// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {LibAppStorage} from "../libraries/LibAppStorage.sol";
import {LibAccessControl} from "../libraries/LibAccessControl.sol";
import {LibErrors} from "../libraries/LibErrors.sol";

contract EmergencyFacet {
    event Paused(address indexed by, bytes32 reason);
    event Unpaused(address indexed by, bytes32 reason);

    modifier onlyGuardian() {
        LibAccessControl.enforceRole(LibAccessControl.GUARDIAN_ROLE, msg.sender);
        _;
    }

    function pause(bytes32 reason) external onlyGuardian {
        LibAppStorage.s().paused = true;
        emit Paused(msg.sender, reason);
    }

    function unpause(bytes32 reason) external onlyGuardian {
        LibAppStorage.s().paused = false;
        emit Unpaused(msg.sender, reason);
    }
}
