// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {ThresholdECDSABLSVerifier} from '../src/verifiers/ThresholdECDSABLSVerifier.sol';
import {AttestedZKVerifier} from '../src/verifiers/AttestedZKVerifier.sol';

interface Vm {
    function envUint(string calldata) external returns (uint256);
    function envAddress(string calldata) external returns (address);
    function addr(uint256 privateKey) external returns (address);
    function startBroadcast(uint256 privateKey) external;
    function stopBroadcast() external;
}

/// @notice Deploy production verifier contracts on Sepolia (or local test chain).
/// @dev Usage:
/// forge script script/DeployRealVerifiers.s.sol:DeployRealVerifiers --rpc-url <RPC> --broadcast -vv
contract DeployRealVerifiers {
    Vm internal constant vm = Vm(address(uint160(uint256(keccak256('hevm cheat code')))));

    event RealVerifiersDeployed(
        address indexed deployer, address indexed blsVerifier, address indexed zkVerifier, address zkAttester
    );

    function run() external {
        uint256 deployerPk = vm.envUint('DEPLOYER_PK');
        address deployer = vm.addr(deployerPk);
        address zkAttester = _envAddressOrDefault('ZK_ATTESTER', deployer);

        vm.startBroadcast(deployerPk);
        ThresholdECDSABLSVerifier bls = new ThresholdECDSABLSVerifier();
        AttestedZKVerifier zk = new AttestedZKVerifier(zkAttester);
        vm.stopBroadcast();

        emit RealVerifiersDeployed(deployer, address(bls), address(zk), zkAttester);
    }

    function _envAddressOrDefault(string memory key, address fallback_) internal returns (address) {
        try vm.envAddress(key) returns (address value) {
            if (value != address(0)) return value;
        } catch {}
        return fallback_;
    }
}
