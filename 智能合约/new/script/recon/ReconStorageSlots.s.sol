// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {ReconBase} from './ReconBase.s.sol';

contract ReconStorageSlots is ReconBase {
    event SlotProbe(string tag, address indexed diamond, bytes32 indexed slot, bytes32 value);

    function run() external {
        _probe('A', vm.envAddress('TARGET_DIAMOND_A'));
        _probe('B', vm.envAddress('TARGET_DIAMOND_B'));
    }

    function _probe(string memory tag, address diamond) internal {
        _emit(tag, diamond, 0);  // paused + padding
        _emit(tag, diamond, 17); // blsVerifier
        _emit(tag, diamond, 18); // zkVerifier
        _emit(tag, diamond, 19); // upgradeController / params (legacy drift)
        _emit(tag, diamond, 20); // params (new layout)
        _emit(tag, diamond, 21); // bridgeVault (legacy layout)
        _emit(tag, diamond, 22); // bridgeVault (new layout)
        _emit(tag, diamond, 23); // treasuryVault (new layout)
        _emit(tag, diamond, 28); // totalObligation
    }

    function _emit(string memory tag, address diamond, uint256 offset) internal {
        bytes32 slot = _slot(offset);
        emit SlotProbe(tag, diamond, slot, vm.load(diamond, slot));
    }
}
