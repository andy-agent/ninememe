// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {LibAppStorage} from './LibAppStorage.sol';

library LibReentrancy {
    error Reentrancy();

    function enter() internal {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00170000, 1037618708503) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00170001, 0) }
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0001005f,0)}
        if (s.reentrancyStatus != 1) revert Reentrancy();
        s.reentrancyStatus = 2;uint256 certora_local96 = s.reentrancyStatus;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000060,certora_local96)}
    }

    function exit() internal {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00180000, 1037618708504) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00180001, 0) }
        LibAppStorage.appStorage().reentrancyStatus = 1;
    }
}
