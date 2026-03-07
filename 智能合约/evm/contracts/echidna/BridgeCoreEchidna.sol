// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {BridgeCoreFacet} from "../facets/BridgeCoreFacet.sol";

contract BridgeCoreEchidna {
    BridgeCoreFacet internal core;
    uint64 private fuzzNonce;

    constructor() {
        core = new BridgeCoreFacet();
    }

    function setNonce(uint64 value) external {
        fuzzNonce = value;
    }

    function echidna_message_len_constant() external view returns (bool) {
        return core.messageLength() == 253;
    }

    function echidna_nonce_unset_by_default() external view returns (bool) {
        return !core.isNonceProcessed(fuzzNonce);
    }
}
