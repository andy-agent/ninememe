// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {IDiamondCut} from "../interfaces/IDiamondCut.sol";

library LibDiamond {
    bytes32 internal constant DIAMOND_STORAGE_POSITION =
        keccak256("neutralnet.crossgov.diamond.storage.v1");

    struct FacetAddressAndPosition {
        address facetAddress;
        uint96 functionSelectorPosition; // position in selectors array
    }

    struct DiamondStorage {
        mapping(bytes4 => FacetAddressAndPosition) selectorToFacetAndPosition;
        mapping(address => bytes4[]) facetFunctionSelectors;
        address[] facetAddresses;
        address contractOwner;
    }

    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    event DiamondCut(IDiamondCut.FacetCut[] _diamondCut, address _init, bytes _calldata);

    function diamondStorage() internal pure returns (DiamondStorage storage ds) {
        bytes32 position = DIAMOND_STORAGE_POSITION;
        assembly { ds.slot := position }
    }

    function setContractOwner(address newOwner) internal {
        DiamondStorage storage ds = diamondStorage();
        address prev = ds.contractOwner;
        ds.contractOwner = newOwner;
        emit OwnershipTransferred(prev, newOwner);
    }

    function contractOwner() internal view returns (address) {
        return diamondStorage().contractOwner;
    }

    function enforceIsContractOwner() internal view {
        require(msg.sender == diamondStorage().contractOwner, "NOT_OWNER");
    }

    // --- diamondCut ---
    function diamondCut(
        IDiamondCut.FacetCut[] memory _diamondCut,
        address _init,
        bytes memory _calldata
    ) internal {
        for (uint256 facetIndex; facetIndex < _diamondCut.length; facetIndex++) {
            IDiamondCut.FacetCutAction action = _diamondCut[facetIndex].action;
            if (action == IDiamondCut.FacetCutAction.Add) {
                addFunctions(_diamondCut[facetIndex].facetAddress, _diamondCut[facetIndex].functionSelectors);
            } else if (action == IDiamondCut.FacetCutAction.Replace) {
                replaceFunctions(_diamondCut[facetIndex].facetAddress, _diamondCut[facetIndex].functionSelectors);
            } else if (action == IDiamondCut.FacetCutAction.Remove) {
                removeFunctions(_diamondCut[facetIndex].facetAddress, _diamondCut[facetIndex].functionSelectors);
            }
        }
        emit DiamondCut(_diamondCut, _init, _calldata);

        // init call（注意：不在构造函数中做；通过部署后 diamondCut 的 init 实现）
        if (_init != address(0)) {
            (bool success, bytes memory error) = _init.delegatecall(_calldata);
            require(success, string(error));
        } else {
            require(_calldata.length == 0, "INIT_ZERO_BUT_DATA");
        }
    }

    function addFunctions(address facetAddress, bytes4[] memory selectors) internal {
        require(facetAddress != address(0), "FACET_ZERO");
        DiamondStorage storage ds = diamondStorage();

        if (ds.facetFunctionSelectors[facetAddress].length == 0) {
            ds.facetAddresses.push(facetAddress);
        }

        for (uint256 i; i < selectors.length; i++) {
            bytes4 selector = selectors[i];
            require(ds.selectorToFacetAndPosition[selector].facetAddress == address(0), "SELECTOR_EXISTS");
            ds.selectorToFacetAndPosition[selector] = FacetAddressAndPosition({
                facetAddress: facetAddress,
                functionSelectorPosition: uint96(ds.facetFunctionSelectors[facetAddress].length)
            });
            ds.facetFunctionSelectors[facetAddress].push(selector);
        }
    }

    function replaceFunctions(address facetAddress, bytes4[] memory selectors) internal {
        require(facetAddress != address(0), "FACET_ZERO");
        DiamondStorage storage ds = diamondStorage();

        if (ds.facetFunctionSelectors[facetAddress].length == 0) {
            ds.facetAddresses.push(facetAddress);
        }

        for (uint256 i; i < selectors.length; i++) {
            bytes4 selector = selectors[i];
            address oldFacet = ds.selectorToFacetAndPosition[selector].facetAddress;
            require(oldFacet != facetAddress, "SAME_FACET");
            require(oldFacet != address(0), "SELECTOR_MISSING");

            // remove selector from old facet
            _removeSelector(oldFacet, selector);

            // add to new facet
            ds.selectorToFacetAndPosition[selector] = FacetAddressAndPosition({
                facetAddress: facetAddress,
                functionSelectorPosition: uint96(ds.facetFunctionSelectors[facetAddress].length)
            });
            ds.facetFunctionSelectors[facetAddress].push(selector);
        }
    }

    function removeFunctions(address facetAddress, bytes4[] memory selectors) internal {
        DiamondStorage storage ds = diamondStorage();
        require(facetAddress == address(0), "REMOVE_FACET_ADDR_MUST_BE_ZERO"); // per EIP-2535

        for (uint256 i; i < selectors.length; i++) {
            bytes4 selector = selectors[i];
            address oldFacet = ds.selectorToFacetAndPosition[selector].facetAddress;
            require(oldFacet != address(0), "SELECTOR_MISSING");
            _removeSelector(oldFacet, selector);
            delete ds.selectorToFacetAndPosition[selector];
        }
    }

    function _removeSelector(address facet, bytes4 selector) internal {
        DiamondStorage storage ds = diamondStorage();
        bytes4[] storage selectors = ds.facetFunctionSelectors[facet];
        uint256 last = selectors.length - 1;

        uint256 pos = ds.selectorToFacetAndPosition[selector].functionSelectorPosition;
        if (pos != last) {
            bytes4 lastSel = selectors[last];
            selectors[pos] = lastSel;
            ds.selectorToFacetAndPosition[lastSel].functionSelectorPosition = uint96(pos);
        }
        selectors.pop();

        // if facet has no more selectors, remove facet address
        if (selectors.length == 0) {
            uint256 addrLast = ds.facetAddresses.length - 1;
            for (uint256 j; j < ds.facetAddresses.length; j++) {
                if (ds.facetAddresses[j] == facet) {
                    if (j != addrLast) ds.facetAddresses[j] = ds.facetAddresses[addrLast];
                    ds.facetAddresses.pop();
                    break;
                }
            }
        }
    }
}
