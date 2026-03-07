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
    ) internal pure returns (bytes32) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001f0000, 1037618708511) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001f0001, 7) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001f0005, 299593) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff001f6006, protocolVersion) }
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

    function nonceKey(uint32 sourceChain, uint64 nonce) internal pure returns (bytes32) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00200000, 1037618708512) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00200001, 2) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00200005, 9) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00206001, nonce) }
        return keccak256(abi.encodePacked(sourceChain, nonce));
    }
}
