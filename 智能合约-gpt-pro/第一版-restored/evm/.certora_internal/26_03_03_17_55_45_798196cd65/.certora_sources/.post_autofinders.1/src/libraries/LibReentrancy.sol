// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {LibAppStorage} from "./LibAppStorage.sol";
import {LibErrors} from "./LibErrors.sol";

library LibReentrancy {
    uint256 internal constant NOT_ENTERED = 1;
    uint256 internal constant ENTERED = 2;

    function init() internal {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00210000, 1037618708513) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00210001, 0) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00210004, 0) }
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        if (st.reentrancyStatus == 0) {
            st.reentrancyStatus = NOT_ENTERED;
        }
    }

    function enter() internal {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00220000, 1037618708514) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00220001, 0) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00220004, 0) }
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        if (st.reentrancyStatus == ENTERED) revert LibErrors.NotAuthorized(); // 可换成 Reentrancy error
        st.reentrancyStatus = ENTERED;
    }

    function exit() internal {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00230000, 1037618708515) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00230001, 0) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00230004, 0) }
        LibAppStorage.s().reentrancyStatus = NOT_ENTERED;
    }
}
