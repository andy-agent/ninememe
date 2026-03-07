// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {IDiamondCut} from '../interfaces/IDiamondCut.sol';
import {LibDiamond} from '../libraries/LibDiamond.sol';
import {LibAccessControl} from '../libraries/LibAccessControl.sol';
import {LibAppStorage} from '../libraries/LibAppStorage.sol';

/// @notice EIP-2535 DiamondCut facet.
contract DiamondCutFacet is IDiamondCut {
    function diamondCut(FacetCut[] calldata _diamondCut, address _init, bytes calldata _calldata) external override {
        // Upgrade authority: either diamond owner (bootstrap) or ADMIN_ROLE.
        if (msg.sender != LibDiamond.contractOwner()) {
            LibAccessControl.checkRole(LibAppStorage.ADMIN_ROLE, msg.sender);
        }
        LibDiamond.diamondCut(_diamondCut, _init, _calldata);
    }
}
