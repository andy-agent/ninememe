// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import { IDiamondCut } from "./interfaces/IDiamondCut.sol";
import { LibDiamond } from "./libraries/LibDiamond.sol";
import { LibAppStorage } from "./libraries/LibAppStorage.sol";

contract Diamond {
    constructor(address contractOwner_, address diamondCutFacet) payable {
        LibDiamond.setContractOwner(contractOwner_);

        IDiamondCut.FacetCut[] memory cut = new IDiamondCut.FacetCut[](1);
        bytes4[] memory selectors = new bytes4[](1);
        selectors[0] = IDiamondCut.diamondCut.selector;
        cut[0] = IDiamondCut.FacetCut({
            facetAddress: diamondCutFacet,
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: selectors
        });

        LibDiamond.diamondCut(cut, address(0), "");

        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        s.reentrancyStatus = LibAppStorage.REENTRANCY_NOT_ENTERED;
        s.maxClockSkewPast = 120;
        s.maxClockSkewFuture = 900;
        LibAppStorage._grantRole(LibAppStorage.ADMIN_ROLE, contractOwner_);
        LibAppStorage._grantRole(LibAppStorage.GUARDIAN_ROLE, contractOwner_);
    }

    fallback() external payable {
        address facet = LibDiamond.facetAddress(msg.sig);
        require(facet != address(0), "Diamond: Function does not exist");

        assembly {
            calldatacopy(0, 0, calldatasize())
            let result := delegatecall(gas(), facet, 0, calldatasize(), 0, 0)
            returndatacopy(0, 0, returndatasize())
            switch result
            case 0 {
                revert(0, returndatasize())
            }
            default {
                return(0, returndatasize())
            }
        }
    }

    receive() external payable {}
}
