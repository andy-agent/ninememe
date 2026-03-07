// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import { IDiamondCut } from "../interfaces/IDiamondCut.sol";
import { LibDiamond } from "../libraries/LibDiamond.sol";
import { LibAppStorage } from "../libraries/LibAppStorage.sol";

contract DiamondCutFacet is IDiamondCut {
    function diamondCut(FacetCut[] calldata _diamondCut, address _init, bytes calldata _calldata) external override {
        LibAppStorage.enforceRole(LibAppStorage.ADMIN_ROLE);
        LibDiamond.diamondCut(_diamondCut, _init, _calldata);
    }
}
