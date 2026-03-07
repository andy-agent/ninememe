// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

interface VmRecon {
    function envAddress(string calldata) external returns (address);
    function envString(string calldata) external returns (string memory);
    function envUint(string calldata) external returns (uint256);
    function load(address target, bytes32 slot) external view returns (bytes32);
}

abstract contract ReconBase {
    VmRecon internal constant vm = VmRecon(address(uint160(uint256(keccak256('hevm cheat code')))));

    bytes32 internal constant APP_STORAGE_BASE =
        0xebaf3214d9da07a9b08f9da99ec4dce9e88c9a7415dd276e3d72b56324a1ca3b;

    function _slot(uint256 offset) internal pure returns (bytes32) {
        return bytes32(uint256(APP_STORAGE_BASE) + offset);
    }
}
