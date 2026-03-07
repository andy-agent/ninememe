// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

library LibAppStorage {
    bytes32 internal constant APP_STORAGE_POSITION = keccak256("coinvpn.crossgover.app.storage");

    bytes32 internal constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 internal constant RELAYER_ROLE = keccak256("RELAYER_ROLE");
    bytes32 internal constant GUARDIAN_ROLE = keccak256("GUARDIAN_ROLE");

    uint256 internal constant REENTRANCY_NOT_ENTERED = 1;
    uint256 internal constant REENTRANCY_ENTERED = 2;

    error AccessDenied(bytes32 role, address account);

    event RoleGranted(bytes32 indexed role, address indexed account, address indexed sender);
    event RoleRevoked(bytes32 indexed role, address indexed account, address indexed sender);

    struct AppStorage {
        mapping(bytes32 => mapping(address => bool)) roles;
        mapping(uint64 => bool) processedNonces;
        address[5] relayers;
        uint8 signatureThreshold;
        uint32 localChainId;
        uint64 challengeWindow;
        uint64 forcedInclusionDelay;
        uint64 maxClockSkewPast;
        uint64 maxClockSkewFuture;
        uint256 baseChallengeBond;
        uint256 minimumStake;
        uint256 maxChallengeBond;
        uint256 maxExecutionGasPrice;
        mapping(uint32 => bytes32) peerChains;
        bool paused;
        bool safeMode;
        bool governanceInitialized;
        uint256 reentrancyStatus;
        bytes32 domainSeparator;
    }

    function appStorage() internal pure returns (AppStorage storage s) {
        bytes32 position = APP_STORAGE_POSITION;
        assembly {
            s.slot := position
        }
    }

    function hasRole(bytes32 role, address account) internal view returns (bool) {
        return appStorage().roles[role][account];
    }

    function enforceRole(bytes32 role) internal view {
        if (!hasRole(role, msg.sender)) {
            revert AccessDenied(role, msg.sender);
        }
    }

    function _grantRole(bytes32 role, address account) internal {
        AppStorage storage s = appStorage();
        if (!s.roles[role][account]) {
            s.roles[role][account] = true;
            emit RoleGranted(role, account, msg.sender);
        }
    }

    function _revokeRole(bytes32 role, address account) internal {
        AppStorage storage s = appStorage();
        if (s.roles[role][account]) {
            s.roles[role][account] = false;
            emit RoleRevoked(role, account, msg.sender);
        }
    }
}
