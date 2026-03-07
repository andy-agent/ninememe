// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/// @notice Diamond storage for NeutralNet CrossGov.
/// @dev All facets MUST access state through this AppStorage.
library LibAppStorage {
    bytes32 internal constant APP_STORAGE_POSITION = keccak256('neutralnet.crossgov.app.storage.v1');

    // Roles (OZ-style)
    bytes32 internal constant DEFAULT_ADMIN_ROLE = 0x00;
    bytes32 internal constant ADMIN_ROLE = keccak256('ADMIN_ROLE');
    bytes32 internal constant RELAYER_ROLE = keccak256('RELAYER_ROLE');
    bytes32 internal constant GUARDIAN_ROLE = keccak256('GUARDIAN_ROLE');

    enum BatchStatus {
        None,
        Pending,
        Challenged,
        Finalized,
        Canceled
    }

    struct Batch {
        uint64 batchNonce;
        uint32 sourceChain;
        uint32 destChain;
        bytes32 merkleRoot; // payload_hash
        uint256 totalValue; // amount
        uint64 timestamp; // from message
        bytes signature; // 96 bytes
        bytes5 bitmap; // 5 bytes
        uint64 submittedAt;
        BatchStatus status;
        address challenger;
        uint256 bond;
        uint256 claimedTotal;
    }

    struct AppStorage {
        // Emergency
        bool paused;

        // Reentrancy guard for facets (1 = unlocked, 2 = locked)
        uint256 reentrancyStatus;

        // Chain config
        uint32 thisChainId;
        mapping(uint32 => bytes32) peerChains; // e.g., Solana program id / peer contract id

        // Access control (OZ AccessControl-compatible storage)
        mapping(bytes32 => mapping(address => bool)) roles;
        mapping(bytes32 => bytes32) roleAdmins;

        // Relayers (fixed 5)
        address[5] relayers;
        bytes[5] blsPubkeys; // encoding is verifier-specific
        mapping(address => uint256) stakeOf; // per relayer address

        // Verifiers
        address blsVerifier; // IBLS
        address zkVerifier;  // optional
        address upgradeController; // timelock + multisig upgrade controller

        // Optimistic params
        uint8 signatureThreshold; // 3
        uint64 challengeWindow; // 14400
        uint64 forcedInclusionDelay; // 600 (reserved for upgrades / liveness)
        uint256 minimumStake; // 50 ether

        // Vaults
        address bridgeVault;   // user funds
        address treasuryVault; // protocol funds (bond/stake/fees)

        // Batches and claims
        mapping(bytes32 => Batch) batches; // batchId = keccak256(sourceChain, batchNonce)
        mapping(bytes32 => bool) leafClaimed; // leafHash -> claimed
        mapping(bytes32 => bool) nonceUsed; // leafId(sourceChain, nonce) -> claimed (cross-chain replay protection)
        mapping(bytes32 => bool) zkProofUsed; // zk proof replay protection
        uint256 totalObligation; // total finalized-but-unclaimed value across all batches

        // Reserved for future storage expansion (append-only)
        uint256[41] __gap;
    }

    function appStorage() internal pure returns (AppStorage storage s) {
        bytes32 position = APP_STORAGE_POSITION;
        assembly {
            s.slot := position
        }
    }

    function batchId(uint32 sourceChain, uint64 batchNonce) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked(sourceChain, batchNonce));
    }

    function leafId(uint32 sourceChain, uint64 nonce) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked(sourceChain, nonce));
    }

    function toBytes32Address(address a) internal pure returns (bytes32) {
        return bytes32(uint256(uint160(a)));
    }

    function toAddress(bytes32 b) internal pure returns (address) {
        return address(uint160(uint256(b)));
    }
}
