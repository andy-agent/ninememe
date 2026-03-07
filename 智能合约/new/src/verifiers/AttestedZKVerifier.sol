// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {IZKVerifier} from '../interfaces/IZKVerifier.sol';

/// @notice Real cryptographic verifier for ZK attestations bound to public inputs.
/// @dev Proof format (73 bytes total):
/// - bytes[0..7]   : big-endian `validUntil` (uint64 unix timestamp)
/// - bytes[8..72]  : secp256k1 signature (r,s,v) over domain-separated digest
///
/// digest = keccak256("NN_ZK_ATTEST_V1", chainId, verifierAddress, keccak256(publicInputs), validUntil)
contract AttestedZKVerifier is IZKVerifier {
    // secp256k1n / 2 (EIP-2 low-s rule)
    uint256 private constant SECP256K1N_HALF =
        0x7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF5D576E7357A4501DDFE92F46681B20A0;

    address public immutable attester;

    constructor(address attester_) {
        require(attester_ != address(0), 'attester=0');
        attester = attester_;
    }

    function verify(bytes calldata proof, bytes32[] calldata publicInputs) external view override returns (bool) {
        if (proof.length != 73) return false;

        uint64 validUntil = _toUint64BE(proof, 0);
        if (block.timestamp > validUntil) return false;

        bytes32 inputsHash = keccak256(abi.encodePacked(publicInputs));
        bytes32 digest = keccak256(abi.encodePacked('NN_ZK_ATTEST_V1', block.chainid, address(this), inputsHash, validUntil));

        address recovered = _recoverAt(digest, proof, 8);
        return recovered == attester;
    }

    function _toUint64BE(bytes calldata data, uint256 start) internal pure returns (uint64 out) {
        unchecked {
            for (uint256 i = 0; i < 8; i++) {
                out = (out << 8) | uint8(data[start + i]);
            }
        }
    }

    function _recoverAt(bytes32 digest, bytes calldata data, uint256 start) internal pure returns (address signer) {
        uint256 base;
        assembly {
            base := data.offset
        }
        uint256 offset = base + start;

        bytes32 r;
        bytes32 s;
        uint8 v;
        assembly {
            r := calldataload(offset)
            s := calldataload(add(offset, 32))
            v := byte(0, calldataload(add(offset, 64)))
        }

        if (uint256(s) > SECP256K1N_HALF) return address(0);
        if (v < 27) v += 27;
        if (v != 27 && v != 28) return address(0);

        signer = ecrecover(digest, v, r, s);
    }
}
