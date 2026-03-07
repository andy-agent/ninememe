// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {LibAppStorage} from './LibAppStorage.sol';

library LibReentrancy {
    error Reentrancy();

    function enter() internal {
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        if (s.reentrancyStatus != 1) revert Reentrancy();
        s.reentrancyStatus = 2;
    }

    function exit() internal {
        LibAppStorage.appStorage().reentrancyStatus = 1;
    }
}
