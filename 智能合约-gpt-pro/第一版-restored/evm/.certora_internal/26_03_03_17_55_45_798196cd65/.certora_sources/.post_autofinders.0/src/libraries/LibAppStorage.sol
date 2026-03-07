// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

library LibAppStorage {
    bytes32 internal constant APP_STORAGE_POSITION =
        keccak256("neutralnet.crossgov.app.storage.v1");

    struct UnstakeRequest {
        uint256 amount;
        uint64 unlockTime;
    }

    struct Proposal {
        bytes32 solanaBlockHash;
        bytes32 stateRoot;
        bytes32 validatorSetHash;
        uint256 batchValue;

        address proposer;
        address challenger;

        uint256 proposerBond;
        uint256 challengerBond;

        uint64 proposedAt;
        uint64 challengeEnd;

        bool challenged;
        bool finalized;
        bool rejected;

        uint32 relayerSetId;
        uint8 protocolVersion;
    }

    struct AppStorage {
        // pause & reentrancy
        bool paused;
        uint256 reentrancyStatus;

        // roles (AccessControl-like)
        mapping(bytes32 => mapping(address => bool)) roles;
        mapping(bytes32 => bytes32) roleAdmin;

        // relayers: fixed 5
        address[5] relayerAddrs;
        bytes relayerPubkeysPacked; // 5 * 48 = 240 bytes
        mapping(address => uint8) relayerIndexPlus1; // 1..5

        uint8 threshold; // 3
        uint256 minimumStake; // 50 ether
        mapping(address => uint256) stakeOf;
        mapping(address => UnstakeRequest) unstakeReq;
        uint64 unstakeDelay; // e.g. 7 days (governable with bounds)

        uint64 challengeWindow; // 14400
        uint64 forcedInclusionDelay; // 600

        // chain ids (for nonce scope & peer config)
        uint32 evmChainId;
        uint32 solanaChainId;

        // (source_chain, nonce) used
        mapping(bytes32 => bool) nonceUsed;

        // proposals by batchId
        mapping(uint64 => Proposal) proposals;

        // protocol balances (bond refunds, etc) - pull pattern
        mapping(address => uint256) protocolBalance;

        // external components
        address blsVerifier;
        address groth16Verifier;
        address bridgeVault;

        // versioning
        uint32 relayerSetId;
        uint8 protocolVersion;
    }

    function s() internal pure returns (AppStorage storage st) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00070000, 1037618708487) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00070001, 0) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00070004, 0) }
        bytes32 position = APP_STORAGE_POSITION;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000003d,position)}
        assembly {
            st.slot := position
        }
    }
}
