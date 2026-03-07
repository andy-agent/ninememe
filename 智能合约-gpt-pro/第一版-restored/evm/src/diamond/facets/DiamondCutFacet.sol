// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {IDiamondCut} from "../interfaces/IDiamondCut.sol";
import {LibDiamond} from "../libraries/LibDiamond.sol";
import {LibAccessControl} from "../../libraries/LibAccessControl.sol";
import {LibErrors} from "../../libraries/LibErrors.sol";

contract DiamondCutFacet is IDiamondCut {
    function diamondCut(FacetCut[] calldata _diamondCut, address _init, bytes calldata _calldata) external override {
        // bootstrap: owner OR ADMIN
        if (msg.sender != LibDiamond.contractOwner() && !LibAccessControl.hasRole(LibAccessControl.ADMIN_ROLE, msg.sender)) {
            revert LibErrors.NotAuthorized();
        }
        LibDiamond.diamondCut(_diamondCut, _init, _calldata);
    }
}
