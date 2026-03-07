// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import { IDiamondCut } from "../interfaces/IDiamondCut.sol";

library LibDiamond {
    bytes32 internal constant DIAMOND_STORAGE_POSITION = keccak256("diamond.standard.coinvpn.storage");

    error NotContractOwner(address sender, address owner);
    error InvalidFacetAddress(address facetAddress);
    error FunctionAlreadyExists(bytes4 selector);
    error FunctionDoesNotExist(bytes4 selector);
    error InvalidFacetCutAction(uint8 action);
    error InitializationFunctionReverted(bytes data);

    event DiamondCut(IDiamondCut.FacetCut[] diamondCut, address init, bytes calldataPayload);

    struct FacetAddressAndSelectorPosition {
        address facetAddress;
        uint96 selectorPosition;
    }

    struct DiamondStorage {
        mapping(bytes4 => FacetAddressAndSelectorPosition) selectorToFacet;
        bytes4[] selectors;
        address contractOwner;
    }

    function diamondStorage() internal pure returns (DiamondStorage storage ds) {
        bytes32 position = DIAMOND_STORAGE_POSITION;
        assembly {
            ds.slot := position
        }
    }

    function setContractOwner(address newOwner) internal {
        diamondStorage().contractOwner = newOwner;
    }

    function contractOwner() internal view returns (address) {
        return diamondStorage().contractOwner;
    }

    function enforceIsContractOwner() internal view {
        address owner = contractOwner();
        if (msg.sender != owner) {
            revert NotContractOwner(msg.sender, owner);
        }
    }

    function diamondCut(IDiamondCut.FacetCut[] memory diamondCut_, address init, bytes memory calldata_) internal {
        for (uint256 facetIndex = 0; facetIndex < diamondCut_.length; ++facetIndex) {
            IDiamondCut.FacetCutAction action = diamondCut_[facetIndex].action;
            if (action == IDiamondCut.FacetCutAction.Add) {
                _addFunctions(diamondCut_[facetIndex].facetAddress, diamondCut_[facetIndex].functionSelectors);
            } else if (action == IDiamondCut.FacetCutAction.Replace) {
                _replaceFunctions(diamondCut_[facetIndex].facetAddress, diamondCut_[facetIndex].functionSelectors);
            } else if (action == IDiamondCut.FacetCutAction.Remove) {
                _removeFunctions(diamondCut_[facetIndex].functionSelectors);
            } else {
                revert InvalidFacetCutAction(uint8(action));
            }
        }

        emit DiamondCut(diamondCut_, init, calldata_);
        _initializeDiamondCut(init, calldata_);
    }

    function facetAddress(bytes4 selector) internal view returns (address) {
        return diamondStorage().selectorToFacet[selector].facetAddress;
    }

    function _addFunctions(address facetAddress_, bytes4[] memory selectors) private {
        if (facetAddress_ == address(0)) {
            revert InvalidFacetAddress(facetAddress_);
        }

        DiamondStorage storage ds = diamondStorage();
        for (uint256 selectorIndex = 0; selectorIndex < selectors.length; ++selectorIndex) {
            bytes4 selector = selectors[selectorIndex];
            if (ds.selectorToFacet[selector].facetAddress != address(0)) {
                revert FunctionAlreadyExists(selector);
            }
            ds.selectorToFacet[selector] = FacetAddressAndSelectorPosition({
                facetAddress: facetAddress_,
                selectorPosition: uint96(ds.selectors.length)
            });
            ds.selectors.push(selector);
        }
    }

    function _replaceFunctions(address facetAddress_, bytes4[] memory selectors) private {
        if (facetAddress_ == address(0)) {
            revert InvalidFacetAddress(facetAddress_);
        }

        DiamondStorage storage ds = diamondStorage();
        for (uint256 selectorIndex = 0; selectorIndex < selectors.length; ++selectorIndex) {
            bytes4 selector = selectors[selectorIndex];
            address oldFacet = ds.selectorToFacet[selector].facetAddress;
            if (oldFacet == address(0)) {
                revert FunctionDoesNotExist(selector);
            }
            ds.selectorToFacet[selector].facetAddress = facetAddress_;
        }
    }

    function _removeFunctions(bytes4[] memory selectors) private {
        DiamondStorage storage ds = diamondStorage();
        for (uint256 selectorIndex = 0; selectorIndex < selectors.length; ++selectorIndex) {
            bytes4 selector = selectors[selectorIndex];
            FacetAddressAndSelectorPosition memory oldFacet = ds.selectorToFacet[selector];
            if (oldFacet.facetAddress == address(0)) {
                revert FunctionDoesNotExist(selector);
            }

            uint256 oldSelectorPosition = oldFacet.selectorPosition;
            uint256 lastSelectorPosition = ds.selectors.length - 1;
            if (oldSelectorPosition != lastSelectorPosition) {
                bytes4 lastSelector = ds.selectors[lastSelectorPosition];
                ds.selectors[oldSelectorPosition] = lastSelector;
                ds.selectorToFacet[lastSelector].selectorPosition = uint96(oldSelectorPosition);
            }

            ds.selectors.pop();
            delete ds.selectorToFacet[selector];
        }
    }

    function _initializeDiamondCut(address init, bytes memory calldata_) private {
        if (init == address(0)) {
            return;
        }

        (bool success, bytes memory error) = init.delegatecall(calldata_);
        if (!success) {
            revert InitializationFunctionReverted(error);
        }
    }
}
