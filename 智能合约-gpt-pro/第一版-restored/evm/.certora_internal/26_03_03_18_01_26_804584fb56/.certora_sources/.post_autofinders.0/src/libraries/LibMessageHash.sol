// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

library LibMessageHash {
    bytes32 internal constant DOMAIN_PROPOSAL = keccak256("NN_SOLANA_ROOT_V1");
    bytes32 internal constant DOMAIN_MESSAGE  = keccak256("NN_MSG_V1");

    function proposalHash(
        uint64 batchId,
        bytes32 solanaBlockHash,
        bytes32 stateRoot,
        bytes32 validatorSetHash,
        uint256 batchValue,
        uint32 relayerSetId,
        uint8 protocolVersion
    ) internal pure returns (bytes32) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000d0000, 1037618708493) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000d0001, 7) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000d1000, batchId) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000d1001, solanaBlockHash) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000d1002, stateRoot) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000d1003, validatorSetHash) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000d1004, batchValue) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000d1005, relayerSetId) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000d1006, protocolVersion) }
        return keccak256(
            abi.encodePacked(
                DOMAIN_PROPOSAL,
                batchId,
                solanaBlockHash,
                stateRoot,
                validatorSetHash,
                batchValue,
                relayerSetId,
                protocolVersion
            )
        );
    }

    function nonceKey(uint32 sourceChain, uint64 nonce) internal pure returns (bytes32) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000e0000, 1037618708494) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000e0001, 2) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000e1000, sourceChain) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff000e1001, nonce) }
        return keccak256(abi.encodePacked(sourceChain, nonce));
    }
}
