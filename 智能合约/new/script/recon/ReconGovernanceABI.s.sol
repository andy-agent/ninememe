// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {ReconBase} from './ReconBase.s.sol';

interface ILoupeAbiProbe {
    function facetAddress(bytes4 _functionSelector) external view returns (address facetAddress_);
}

contract ReconGovernanceABI is ReconBase {
    event GovernanceSelectorProbe(string tag, address indexed diamond, bytes4 indexed selector, address indexed facet);

    bytes4 internal constant SEL_INIT_OLD = 0x5e4df940;
    bytes4 internal constant SEL_INIT_NEW = 0x18eca67c;
    bytes4 internal constant SEL_GET_UPGRADE_CONTROLLER = 0x1de9d1c3;

    function run() external {
        _probe('A', vm.envAddress('TARGET_DIAMOND_A'));
        _probe('B', vm.envAddress('TARGET_DIAMOND_B'));
    }

    function _probe(string memory tag, address diamond) internal {
        ILoupeAbiProbe loupe = ILoupeAbiProbe(diamond);
        emit GovernanceSelectorProbe(tag, diamond, SEL_INIT_OLD, loupe.facetAddress(SEL_INIT_OLD));
        emit GovernanceSelectorProbe(tag, diamond, SEL_INIT_NEW, loupe.facetAddress(SEL_INIT_NEW));
        emit GovernanceSelectorProbe(tag, diamond, SEL_GET_UPGRADE_CONTROLLER, loupe.facetAddress(SEL_GET_UPGRADE_CONTROLLER));
    }
}
