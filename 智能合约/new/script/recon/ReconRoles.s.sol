// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {ReconBase} from './ReconBase.s.sol';

interface IRoleProbe {
    function owner() external view returns (address);
    function hasRole(bytes32 role, address account) external view returns (bool);
    function getRelayers() external view returns (address[5] memory relayers, bytes[5] memory pubkeys);
    function getStakeOf(address relayer) external view returns (uint256);
}

contract ReconRoles is ReconBase {
    event OwnerRoleProbe(string tag, address indexed diamond, address indexed owner, bool isAdmin, bool isGuardian);
    event RelayerProbe(string tag, address indexed diamond, address indexed relayer, uint256 stake);

    bytes32 internal constant ADMIN_ROLE = keccak256('ADMIN_ROLE');
    bytes32 internal constant GUARDIAN_ROLE = keccak256('GUARDIAN_ROLE');

    function run() external {
        _probe('A', vm.envAddress('TARGET_DIAMOND_A'));
        _probe('B', vm.envAddress('TARGET_DIAMOND_B'));
    }

    function _probe(string memory tag, address diamond) internal {
        IRoleProbe g = IRoleProbe(diamond);
        address owner = g.owner();
        emit OwnerRoleProbe(tag, diamond, owner, g.hasRole(ADMIN_ROLE, owner), g.hasRole(GUARDIAN_ROLE, owner));

        (address[5] memory relayers,) = g.getRelayers();
        for (uint256 i; i < relayers.length; i++) {
            emit RelayerProbe(tag, diamond, relayers[i], g.getStakeOf(relayers[i]));
        }
    }
}
