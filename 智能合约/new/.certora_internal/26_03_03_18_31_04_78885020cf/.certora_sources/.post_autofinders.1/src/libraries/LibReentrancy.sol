// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {LibAppStorage} from './LibAppStorage.sol';

library LibReentrancy {
    error Reentrancy();

    function enter() internal {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00300000, 1037618708528) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00300001, 0) }
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        if (s.reentrancyStatus != 1) revert Reentrancy();
        s.reentrancyStatus = 2;
    }

    function exit() internal {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00310000, 1037618708529) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00310001, 0) }
        LibAppStorage.appStorage().reentrancyStatus = 1;
    }
}
