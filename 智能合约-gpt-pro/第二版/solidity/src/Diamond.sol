// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {LibDiamond} from './libraries/LibDiamond.sol';
import {IDiamondCut} from './interfaces/IDiamondCut.sol';
import {IDiamondLoupe} from './interfaces/IDiamondLoupe.sol';
import {IERC165} from './interfaces/IERC165.sol';

/// @notice NeutralNet CrossGov Diamond.
/// @dev Facets MUST NOT define state variables. All app state lives in LibAppStorage.
contract Diamond is IERC165 {
    constructor(address contractOwner_, address diamondCutFacet_) payable {
        require(contractOwner_ != address(0), 'Diamond: owner=0');
        LibDiamond.setContractOwner(contractOwner_);

        // Register supported interfaces
        LibDiamond.addSupportedInterface(type(IERC165).interfaceId);
        LibDiamond.addSupportedInterface(type(IDiamondCut).interfaceId);
        LibDiamond.addSupportedInterface(type(IDiamondLoupe).interfaceId);

        // Add the diamondCut function from the DiamondCutFacet
        IDiamondCut.FacetCut[] memory cut = new IDiamondCut.FacetCut[](1);
        bytes4[] memory selectors = new bytes4[](1);
        selectors[0] = IDiamondCut.diamondCut.selector;
        cut[0] = IDiamondCut.FacetCut({
            facetAddress: diamondCutFacet_,
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: selectors
        });
        LibDiamond.diamondCut(cut, address(0), '');
    }

    // Find facet for function that is called and execute the
    // function if a facet is found and return any value.
    fallback() external payable {
        LibDiamond.DiamondStorage storage ds = LibDiamond.diamondStorage();
        address facet = ds.selectorToFacetAndPosition[msg.sig].facetAddress;
        require(facet != address(0), 'Diamond: Function does not exist');
        assembly {
            // copy function selector and any arguments
            calldatacopy(0, 0, calldatasize())
            // execute function call using the facet
            let result := delegatecall(gas(), facet, 0, calldatasize(), 0, 0)
            // get any return value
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

    function supportsInterface(bytes4 interfaceId) external view override returns (bool) {
        return LibDiamond.supportsInterface(interfaceId);
    }
}
