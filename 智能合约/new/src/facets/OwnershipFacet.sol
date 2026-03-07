// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {LibDiamond} from '../libraries/LibDiamond.sol';
import {LibAppStorage} from '../libraries/LibAppStorage.sol';

/// @notice Ownership management for Diamond bootstrap.
contract OwnershipFacet {
    error OnlyUpgradeController(address caller, address controller);

    function transferOwnership(address newOwner) external {
        require(newOwner != address(0), 'owner=0');

        // Bootstrap phase (before governance init): allow contract owner to rotate owner.
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        address controller = s.upgradeController;
        if (controller == address(0)) {
            LibDiamond.enforceIsContractOwner();
        } else if (msg.sender != controller) {
            // Post-init phase: ownership changes must be timelock/multisig controlled.
            revert OnlyUpgradeController(msg.sender, controller);
        }

        LibDiamond.setContractOwner(newOwner);
    }

    function owner() external view returns (address) {
        return LibDiamond.contractOwner();
    }
}
