// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {ReconBase} from './ReconBase.s.sol';

interface IDiamondLoupeRecon {
    function facetAddress(bytes4 _functionSelector) external view returns (address facetAddress_);
    function facetAddresses() external view returns (address[] memory facetAddresses_);
    function facetFunctionSelectors(address _facet) external view returns (bytes4[] memory facetFunctionSelectors_);
}

contract ReconSelectors is ReconBase {
    event SelectorRoute(string tag, address indexed diamond, bytes4 indexed selector, address indexed facet);
    event FacetInventory(string tag, address indexed diamond, address indexed facet, uint256 selectorCount);

    bytes4 internal constant SEL_DIAMOND_CUT = 0x1f931c1c;
    bytes4 internal constant SEL_SUBMIT_BATCH_WITH_ZK = 0x197d71e6;
    bytes4 internal constant SEL_SUBMIT_BATCH = 0x509409ba;
    bytes4 internal constant SEL_EMERGENCY_PAUSE = 0x51858e27;
    bytes4 internal constant SEL_EMERGENCY_UNPAUSE = 0x4a4e3bd5;

    function run() external {
        _recon('A', vm.envAddress('TARGET_DIAMOND_A'));
        _recon('B', vm.envAddress('TARGET_DIAMOND_B'));
    }

    function _recon(string memory tag, address diamond) internal {
        IDiamondLoupeRecon loupe = IDiamondLoupeRecon(diamond);
        emit SelectorRoute(tag, diamond, SEL_DIAMOND_CUT, loupe.facetAddress(SEL_DIAMOND_CUT));
        emit SelectorRoute(tag, diamond, SEL_SUBMIT_BATCH_WITH_ZK, loupe.facetAddress(SEL_SUBMIT_BATCH_WITH_ZK));
        emit SelectorRoute(tag, diamond, SEL_SUBMIT_BATCH, loupe.facetAddress(SEL_SUBMIT_BATCH));
        emit SelectorRoute(tag, diamond, SEL_EMERGENCY_PAUSE, loupe.facetAddress(SEL_EMERGENCY_PAUSE));
        emit SelectorRoute(tag, diamond, SEL_EMERGENCY_UNPAUSE, loupe.facetAddress(SEL_EMERGENCY_UNPAUSE));

        address[] memory facets = loupe.facetAddresses();
        for (uint256 i; i < facets.length; i++) {
            bytes4[] memory selectors = loupe.facetFunctionSelectors(facets[i]);
            emit FacetInventory(tag, diamond, facets[i], selectors.length);
        }
    }
}
