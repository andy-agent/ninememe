// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {IDiamondCut} from '../interfaces/IDiamondCut.sol';
import {LibDiamond} from '../libraries/LibDiamond.sol';
import {LibAccessControl} from '../libraries/LibAccessControl.sol';
import {LibAppStorage} from '../libraries/LibAppStorage.sol';

/// @notice EIP-2535 DiamondCut facet.
contract DiamondCutFacet is IDiamondCut {
    error NotUpgradeController(address caller, address controller);

    function diamondCut(FacetCut[] calldata _diamondCut, address _init, bytes calldata _calldata) external override {
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        address controller = s.upgradeController;
        if (controller == address(0)) {
            // Bootstrap phase: owner or ADMIN_ROLE can cut before governance init sets controller.
            if (msg.sender != LibDiamond.contractOwner()) {
                LibAccessControl.checkRole(LibAppStorage.ADMIN_ROLE, msg.sender);
            }
        } else if (msg.sender != controller) {
            revert NotUpgradeController(msg.sender, controller);
        }
        LibDiamond.diamondCut(_diamondCut, _init, _calldata);
    }
}
