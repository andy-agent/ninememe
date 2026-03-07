// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {LibDiamond} from '../libraries/LibDiamond.sol';

/// @notice Ownership management for Diamond bootstrap.
contract OwnershipFacet {
    function transferOwnership(address newOwner) external {
        LibDiamond.enforceIsContractOwner();
        require(newOwner != address(0), 'owner=0');
        LibDiamond.setContractOwner(newOwner);
    }

    function owner() external view returns (address) {
        return LibDiamond.contractOwner();
    }
}
