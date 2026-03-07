// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {LibAppStorage} from "./LibAppStorage.sol";
import {LibErrors} from "./LibErrors.sol";

library LibReentrancy {
    uint256 internal constant NOT_ENTERED = 1;
    uint256 internal constant ENTERED = 2;

    function init() internal {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        if (st.reentrancyStatus == 0) {
            st.reentrancyStatus = NOT_ENTERED;
        }
    }

    function enter() internal {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        if (st.reentrancyStatus == ENTERED) revert LibErrors.NotAuthorized(); // 可换成 Reentrancy error
        st.reentrancyStatus = ENTERED;
    }

    function exit() internal {
        LibAppStorage.s().reentrancyStatus = NOT_ENTERED;
    }
}
