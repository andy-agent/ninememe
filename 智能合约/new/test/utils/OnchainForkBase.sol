// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {TestBase} from './TestBase.sol';
import {IDiamondCut} from '../../src/interfaces/IDiamondCut.sol';

interface IDiamondLoupeLite {
    function facetAddress(bytes4 _functionSelector) external view returns (address facetAddress_);
}

interface IOwnershipLite {
    function owner() external view returns (address);
}

interface IGovernanceLite {
    function hasRole(bytes32 role, address account) external view returns (bool);
    function grantRole(bytes32 role, address account) external;
    function revokeRole(bytes32 role, address account) external;
    function getUpgradeController() external view returns (address);
    function getRelayers() external view returns (address[5] memory relayers, bytes[5] memory pubkeys);
    function getStakeOf(address relayer) external view returns (uint256);
}

interface IEmergencyLite {
    function emergencyPause() external;
    function emergencyUnpause() external;
}

interface IUpgradeTimelockLite {
    function propose(IDiamondCut.FacetCut[] calldata cuts, address init, bytes calldata initCalldata, bytes32 salt)
        external
        returns (bytes32 proposalId);

    function approve(bytes32 proposalId) external;

    function execute(IDiamondCut.FacetCut[] calldata cuts, address init, bytes calldata initCalldata, bytes32 salt)
        external
        returns (bytes32 proposalId);
}

abstract contract OnchainForkBase is TestBase {
    // A: current production closure deployment
    address internal constant DIAMOND_A = 0xA9e445287DCE9543221bd9C70A4b008502Ed4364;
    address internal constant OWNER_A = 0x59D47A5058e95281947d3DcaD7c83e6C11faAC2F;

    // B: latest audited deployment
    address internal constant DIAMOND_B = 0xA65bB1b4De17F1abafd67CADF298809f6c05fcb7;
    address internal constant OWNER_B = 0x56F7924e04C21ff2f076fA6513809B8979797a2D;

    address internal constant RANDOM_ATTACKER = 0x000000000000000000000000000000000000dEaD;

    // B published addresses
    address internal constant BLS_VERIFIER_B = 0x5967F8Fe4F16867BF081751Ccce19e6C13E308bb;
    address internal constant ZK_VERIFIER_B = 0xa4A933d8e3399f06E27d9941c1B9051C2f346325;

    // selectors under mandatory validation
    bytes4 internal constant SEL_DIAMOND_CUT = 0x1f931c1c;
    bytes4 internal constant SEL_SUBMIT_BATCH_WITH_ZK = 0x197d71e6;
    bytes4 internal constant SEL_SUBMIT_BATCH = 0x509409ba;
    bytes4 internal constant SEL_EMERGENCY_PAUSE = 0x51858e27;
    bytes4 internal constant SEL_EMERGENCY_UNPAUSE = 0x4a4e3bd5;
    bytes4 internal constant SEL_GET_UPGRADE_CONTROLLER = 0x1de9d1c3;
    bytes4 internal constant SEL_INIT_OLD = 0x5e4df940;
    bytes4 internal constant SEL_INIT_NEW = 0x18eca67c;

    // errors
    bytes4 internal constant ERR_NOT_UPGRADE_CONTROLLER = bytes4(keccak256('NotUpgradeController(address,address)'));
    bytes4 internal constant ERR_ACCESS_CONTROL = bytes4(keccak256('AccessControlUnauthorizedAccount(address,bytes32)'));
    bytes4 internal constant ERR_NOT_OWNER = bytes4(keccak256('NotOwner(address)'));

    bytes32 internal constant ADMIN_ROLE = keccak256('ADMIN_ROLE');
    bytes32 internal constant GUARDIAN_ROLE = keccak256('GUARDIAN_ROLE');

    function _facet(address diamond, bytes4 selector) internal view returns (address) {
        return IDiamondLoupeLite(diamond).facetAddress(selector);
    }

    function _owner(address diamond) internal view returns (address) {
        return IOwnershipLite(diamond).owner();
    }

    function _emptyCuts() internal pure returns (IDiamondCut.FacetCut[] memory cuts) {
        cuts = new IDiamondCut.FacetCut[](0);
    }

    function _diamondCutCall(address diamond, address caller) internal returns (bool ok, bytes memory data) {
        vm.deal(caller, 1 ether);
        vm.prank(caller);
        (ok, data) = diamond.call(abi.encodeWithSelector(IDiamondCut.diamondCut.selector, _emptyCuts(), address(0), bytes('')));
    }

    function _callSelector(address target, bytes4 selector) internal returns (bool ok, bytes memory data) {
        (ok, data) = target.call(abi.encodeWithSelector(selector));
    }

    function _decodeAddress(bytes memory data) internal pure returns (address out) {
        if (data.length == 32) {
            out = abi.decode(data, (address));
        }
    }
}
