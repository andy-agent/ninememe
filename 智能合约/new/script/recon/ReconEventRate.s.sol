// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {ReconBase} from './ReconBase.s.sol';

contract ReconEventRate is ReconBase {
    event EventRateWindow(
        address indexed diamond,
        bytes32 indexed topic0,
        string eventName,
        uint256 fromBlock,
        uint256 toBlock,
        uint256 windowSize
    );

    function run() external {
        address a = vm.envAddress('TARGET_DIAMOND_A');
        address b = vm.envAddress('TARGET_DIAMOND_B');

        uint256 toBlock = block.number;
        uint256 fromBlock = toBlock > 2000 ? toBlock - 2000 : 0;
        uint256 windowSize = toBlock - fromBlock;

        // BatchSubmitted(bytes32,uint64,uint32,bytes32,uint256,uint64,bytes,bytes5)
        bytes32 batchSubmitted = keccak256('BatchSubmitted(bytes32,uint64,uint32,bytes32,uint256,uint64,bytes,bytes5)');
        // LeafClaimed(bytes32,bytes32,uint64,address,address,uint256)
        bytes32 leafClaimed = keccak256('LeafClaimed(bytes32,bytes32,uint64,address,address,uint256)');

        emit EventRateWindow(a, batchSubmitted, 'BatchSubmitted', fromBlock, toBlock, windowSize);
        emit EventRateWindow(a, leafClaimed, 'LeafClaimed', fromBlock, toBlock, windowSize);
        emit EventRateWindow(b, batchSubmitted, 'BatchSubmitted', fromBlock, toBlock, windowSize);
        emit EventRateWindow(b, leafClaimed, 'LeafClaimed', fromBlock, toBlock, windowSize);
    }
}
