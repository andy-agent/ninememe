// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {IBLS} from 'bls-signatures/IBLS.sol';

/// @notice Compatibility verifier for 96-byte signature payloads used by BridgeCore message format.
/// @dev Verification rule:
/// - signature must be exactly 96 bytes.
/// - first 65 bytes are an ECDSA signature over `message`.
/// - remaining 31 bytes are ignored padding.
/// - recovered signer must equal immutable `attester`.
contract AttestedBLS96Verifier is IBLS {
    // secp256k1n / 2 (EIP-2 low-s rule)
    uint256 private constant SECP256K1N_HALF =
        0x7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF5D576E7357A4501DDFE92F46681B20A0;

    address public immutable attester;

    constructor(address attester_) {
        require(attester_ != address(0), 'attester=0');
        attester = attester_;
    }

    function verify(bytes32 message, bytes calldata signature, bytes5, bytes[] calldata)
        external
        view
        override
        returns (bool)
    {
        if (signature.length != 96) return false;

        bytes32 r;
        bytes32 s;
        uint8 v;
        assembly {
            r := calldataload(signature.offset)
            s := calldataload(add(signature.offset, 32))
            v := byte(0, calldataload(add(signature.offset, 64)))
        }

        if (uint256(s) > SECP256K1N_HALF) return false;
        if (v < 27) v += 27;
        if (v != 27 && v != 28) return false;

        address recovered = ecrecover(message, v, r, s);
        return recovered == attester;
    }
}
