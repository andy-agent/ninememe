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
    ) internal pure returns (bytes32) {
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

    function nonceKey(uint32 sourceChain, uint64 nonce) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked(sourceChain, nonce));
    }
}
