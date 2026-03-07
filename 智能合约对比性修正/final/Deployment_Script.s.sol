// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import "forge-std/Script.sol";
import {FinalContract} from "../src/Final_Contract.sol";

contract DeployFinalContract is Script {
    function run() external returns (FinalContract deployed) {
        address admin = vm.envAddress("FINAL_ADMIN");
        address guardian = vm.envAddress("FINAL_GUARDIAN");

        address[5] memory relayers = [
            vm.envAddress("RELAYER_0"),
            vm.envAddress("RELAYER_1"),
            vm.envAddress("RELAYER_2"),
            vm.envAddress("RELAYER_3"),
            vm.envAddress("RELAYER_4")
        ];

        address[] memory guardians = new address[](1);
        guardians[0] = guardian;

        vm.startBroadcast();
        deployed = new FinalContract(
            admin,
            guardians,
            relayers,
            3,
            uint32(vm.envUint("LOCAL_CHAIN_ID")),
            uint32(vm.envUint("SOURCE_CHAIN_ID")),
            uint48(vm.envUint("ADMIN_TRANSFER_DELAY"))
        );
        vm.stopBroadcast();
    }
}
