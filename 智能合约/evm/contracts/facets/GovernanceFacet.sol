// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import { LibAppStorage } from "../libraries/LibAppStorage.sol";

contract GovernanceFacet {
    error GovernanceAlreadyInitialized();
    error InvalidRelayerCount(uint256 provided);
    error InvalidThreshold(uint8 threshold);
    error ZeroAddress();

    event GovernanceInitialized(
        address[5] relayers,
        uint8 threshold,
        uint64 challengeWindow,
        uint64 forcedInclusionDelay,
        uint256 baseChallengeBond,
        uint256 minimumStake,
        uint32 localChainId,
        bytes32 domainSeparator
    );
    event GuardianUpdated(address indexed guardian, bool enabled);
    event RelayerUpdated(uint8 indexed position, address indexed relayer);
    event ThresholdUpdated(uint8 threshold);
    event LocalChainUpdated(uint32 chainId, bytes32 domainSeparator);
    event PeerChainUpdated(uint32 indexed chainId, bytes32 peerId, bytes32 domainSeparator);
    event ChallengeParamsUpdated(uint64 challengeWindow, uint64 forcedInclusionDelay, uint256 baseChallengeBond, uint256 minimumStake, uint256 maxChallengeBond);
    event ClockSkewUpdated(uint64 maxPast, uint64 maxFuture);
    event MaxGasPriceUpdated(uint256 maxGasPrice);

    function initializeGovernance(
        address[] calldata relayers,
        uint8 threshold,
        uint64 challengeWindow,
        uint64 forcedInclusionDelay,
        uint256 baseChallengeBond,
        uint256 minimumStake,
        uint32 localChainId
    ) external {
        LibAppStorage.enforceRole(LibAppStorage.ADMIN_ROLE);

        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        if (s.governanceInitialized) {
            revert GovernanceAlreadyInitialized();
        }

        if (relayers.length != 5) {
            revert InvalidRelayerCount(relayers.length);
        }

        if (threshold < 3 || threshold > 5) {
            revert InvalidThreshold(threshold);
        }

        for (uint8 i = 0; i < 5; ++i) {
            address relayer = relayers[i];
            if (relayer == address(0)) {
                revert ZeroAddress();
            }
            s.relayers[i] = relayer;
            LibAppStorage._grantRole(LibAppStorage.RELAYER_ROLE, relayer);
            emit RelayerUpdated(i, relayer);
        }

        s.signatureThreshold = threshold;
        s.challengeWindow = challengeWindow;
        s.forcedInclusionDelay = forcedInclusionDelay;
        s.baseChallengeBond = baseChallengeBond;
        s.minimumStake = minimumStake;
        s.maxChallengeBond = 500 ether;
        s.localChainId = localChainId;
        s.governanceInitialized = true;
        s.domainSeparator = _computeDomainSeparator(localChainId, bytes32(0));

        emit GovernanceInitialized(s.relayers, threshold, challengeWindow, forcedInclusionDelay, baseChallengeBond, minimumStake, localChainId, s.domainSeparator);
    }

    function grantGuardian(address guardian) external {
        LibAppStorage.enforceRole(LibAppStorage.ADMIN_ROLE);
        if (guardian == address(0)) {
            revert ZeroAddress();
        }
        LibAppStorage._grantRole(LibAppStorage.GUARDIAN_ROLE, guardian);
        emit GuardianUpdated(guardian, true);
    }

    function revokeGuardian(address guardian) external {
        LibAppStorage.enforceRole(LibAppStorage.ADMIN_ROLE);
        LibAppStorage._revokeRole(LibAppStorage.GUARDIAN_ROLE, guardian);
        emit GuardianUpdated(guardian, false);
    }

    function setThreshold(uint8 threshold) external {
        LibAppStorage.enforceRole(LibAppStorage.ADMIN_ROLE);
        if (threshold < 3 || threshold > 5) {
            revert InvalidThreshold(threshold);
        }
        LibAppStorage.appStorage().signatureThreshold = threshold;
        emit ThresholdUpdated(threshold);
    }

    function setLocalChainId(uint32 localChainId) external {
        LibAppStorage.enforceRole(LibAppStorage.ADMIN_ROLE);
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        s.localChainId = localChainId;
        s.domainSeparator = _computeDomainSeparator(localChainId, bytes32(0));
        emit LocalChainUpdated(localChainId, s.domainSeparator);
    }

    function setPeerChain(uint32 chainId, bytes32 peerId) external {
        LibAppStorage.enforceRole(LibAppStorage.ADMIN_ROLE);
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        s.peerChains[chainId] = peerId;
        s.domainSeparator = _computeDomainSeparator(s.localChainId, peerId);
        emit PeerChainUpdated(chainId, peerId, s.domainSeparator);
    }

    function setChallengeParams(
        uint64 challengeWindow,
        uint64 forcedInclusionDelay,
        uint256 baseChallengeBond,
        uint256 minimumStake,
        uint256 maxChallengeBond
    ) external {
        LibAppStorage.enforceRole(LibAppStorage.ADMIN_ROLE);
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        s.challengeWindow = challengeWindow;
        s.forcedInclusionDelay = forcedInclusionDelay;
        s.baseChallengeBond = baseChallengeBond;
        s.minimumStake = minimumStake;
        s.maxChallengeBond = maxChallengeBond;
        emit ChallengeParamsUpdated(challengeWindow, forcedInclusionDelay, baseChallengeBond, minimumStake, maxChallengeBond);
    }

    function setClockSkew(uint64 maxPast, uint64 maxFuture) external {
        LibAppStorage.enforceRole(LibAppStorage.ADMIN_ROLE);
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        s.maxClockSkewPast = maxPast;
        s.maxClockSkewFuture = maxFuture;
        emit ClockSkewUpdated(maxPast, maxFuture);
    }

    function setMaxExecutionGasPrice(uint256 maxGasPrice) external {
        LibAppStorage.enforceRole(LibAppStorage.ADMIN_ROLE);
        LibAppStorage.appStorage().maxExecutionGasPrice = maxGasPrice;
        emit MaxGasPriceUpdated(maxGasPrice);
    }

    function quoteChallengeBond(uint256 batchValue) external view returns (uint256) {
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        uint256 dynamicBond = (batchValue * 10) / 100;
        uint256 bond = dynamicBond > s.baseChallengeBond ? dynamicBond : s.baseChallengeBond;
        if (bond > s.maxChallengeBond) {
            return s.maxChallengeBond;
        }
        return bond;
    }

    function hasRole(bytes32 role, address account) external view returns (bool) {
        return LibAppStorage.hasRole(role, account);
    }

    function getRelayers() external view returns (address[5] memory) {
        return LibAppStorage.appStorage().relayers;
    }

    function getConfig()
        external
        view
        returns (
            uint8 threshold,
            uint64 challengeWindow,
            uint64 forcedInclusionDelay,
            uint256 baseChallengeBond,
            uint256 minimumStake,
            uint32 localChainId,
            uint256 maxExecutionGasPrice,
            bytes32 domainSeparator
        )
    {
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        return (
            s.signatureThreshold,
            s.challengeWindow,
            s.forcedInclusionDelay,
            s.baseChallengeBond,
            s.minimumStake,
            s.localChainId,
            s.maxExecutionGasPrice,
            s.domainSeparator
        );
    }

    function _computeDomainSeparator(uint32 localChainId, bytes32 peerId) private view returns (bytes32) {
        return keccak256(abi.encode(block.chainid, address(this), localChainId, peerId, keccak256("CROSSGOVER_V1")));
    }
}
