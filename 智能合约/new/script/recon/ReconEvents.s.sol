// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {ReconBase} from './ReconBase.s.sol';

contract ReconEvents is ReconBase {
    event EventTopic(string indexed name, bytes32 indexed topic0);

    function run() external {
        // Canonical event signatures used by bridge operations and upgrade governance.
        emit EventTopic('BatchSubmitted', keccak256('BatchSubmitted(bytes32,uint64,uint32,bytes32,uint256,uint64,bytes,bytes5)'));
        emit EventTopic('BatchFinalized', keccak256('BatchFinalized(bytes32,uint256)'));
        emit EventTopic('LeafClaimed', keccak256('LeafClaimed(bytes32,bytes32,uint64,address,address,uint256)'));
        emit EventTopic('DiamondCut', keccak256('DiamondCut((address,uint8,bytes4[])[],address,bytes)'));
        emit EventTopic('UpgradeExecuted', keccak256('UpgradeExecuted(bytes32,address)'));
    }
}
