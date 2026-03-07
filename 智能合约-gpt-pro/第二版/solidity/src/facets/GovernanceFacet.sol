// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {IAccessControl} from 'openzeppelin-contracts/access/IAccessControl.sol';
import {LibAppStorage} from '../libraries/LibAppStorage.sol';
import {LibAccessControl} from '../libraries/LibAccessControl.sol';
import {IBridgeVault} from '../interfaces/IBridgeVault.sol';

/// @notice Governance and configuration facet (EVM main governance).
/// @dev Provides OZ-IAccessControl compatible methods.
contract GovernanceFacet is IAccessControl {
    // --- errors ---
    error AlreadyInitialized();
    error InvalidRelayerCount();
    error InvalidPubkey(uint256 index, uint256 len);
    error ZeroAddress();

    // --- events ---
    event Initialized(address indexed admin, address indexed guardian, uint32 thisChainId);
    event RelayersUpdated(address[5] relayers);
    event BLSVerifierUpdated(address indexed blsVerifier);
    event ZKVerifierUpdated(address indexed zkVerifier);
    event VaultsUpdated(address indexed bridgeVault, address indexed treasuryVault);
    event ParamsUpdated(uint8 threshold, uint64 challengeWindow, uint64 forcedInclusionDelay, uint256 minimumStake);
    event PeerChainUpdated(uint32 indexed chainId, bytes32 indexed peer);
    event RelayerStaked(address indexed relayer, uint256 amount, uint256 newTotal);

    // --- modifiers ---
    modifier onlyRole(bytes32 role) {
        LibAccessControl.checkRole(role, msg.sender);
        _;
    }

    /// @notice One-time init called via diamondCut(_init, _calldata).
    /// @param admin EVM governance executor (DAO / multisig / timelock).
    /// @param guardian Emergency multisig (3/5 suggested).
    /// @param relayers Five relayer EVM addresses.
    /// @param blsPubkeys Five BLS pubkeys, verifier-specific encoding.
    /// @param blsVerifier BLS verifier contract.
    /// @param zkVerifier Optional ZK verifier contract.
    /// @param bridgeVault User-funds vault.
    /// @param treasuryVault Protocol-funds vault.
    function initCrossGov(
        address admin,
        address guardian,
        address[5] calldata relayers,
        bytes[] calldata blsPubkeys,
        address blsVerifier,
        address zkVerifier,
        address bridgeVault,
        address treasuryVault
    ) external {
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        if (s.thisChainId != 0) revert AlreadyInitialized();
        if (admin == address(0) || guardian == address(0) || bridgeVault == address(0) || treasuryVault == address(0)) revert ZeroAddress();
        if (blsPubkeys.length != 5) revert InvalidRelayerCount();

        // chain id must fit uint32 per spec
        uint256 cid = block.chainid;
        require(cid <= type(uint32).max, 'chainid>uint32');
        s.thisChainId = uint32(cid);

        // init reentrancy guard
        s.reentrancyStatus = 1;

        // Init role admin graph (OZ default)
        s.roleAdmins[LibAppStorage.DEFAULT_ADMIN_ROLE] = LibAppStorage.DEFAULT_ADMIN_ROLE;
        // grant admin roles
        LibAccessControl._grantRole(LibAppStorage.DEFAULT_ADMIN_ROLE, admin);
        LibAccessControl._grantRole(LibAppStorage.ADMIN_ROLE, admin);
        LibAccessControl._grantRole(LibAppStorage.GUARDIAN_ROLE, guardian);

        // setup relayers
        for (uint256 i; i < 5; i++) {
            address r = relayers[i];
            if (r == address(0)) revert ZeroAddress();
            s.relayers[i] = r;
            LibAccessControl._grantRole(LibAppStorage.RELAYER_ROLE, r);

            uint256 pkLen = blsPubkeys[i].length;
            // common encodings: 48 (G1) or 96 (G2). Keep flexible but non-empty.
            if (pkLen == 0) revert InvalidPubkey(i, pkLen);
            s.blsPubkeys[i] = blsPubkeys[i];
        }

        // params
        s.signatureThreshold = 3;
        s.challengeWindow = 14400;
        s.forcedInclusionDelay = 600;
        s.minimumStake = 50 ether;

        // verifiers
        s.blsVerifier = blsVerifier;
        s.zkVerifier = zkVerifier;

        // vaults
        s.bridgeVault = bridgeVault;
        s.treasuryVault = treasuryVault;

        emit Initialized(admin, guardian, s.thisChainId);
        emit RelayersUpdated(relayers);
        emit BLSVerifierUpdated(blsVerifier);
        emit ZKVerifierUpdated(zkVerifier);
        emit VaultsUpdated(bridgeVault, treasuryVault);
        emit ParamsUpdated(s.signatureThreshold, s.challengeWindow, s.forcedInclusionDelay, s.minimumStake);
    }

    // -------- IAccessControl views --------

    function hasRole(bytes32 role, address account) external view override returns (bool) {
        return LibAccessControl.hasRole(role, account);
    }

    function getRoleAdmin(bytes32 role) external view override returns (bytes32) {
        return LibAccessControl.getRoleAdmin(role);
    }

    // -------- IAccessControl mutations --------

    function grantRole(bytes32 role, address account) external override onlyRole(LibAccessControl.getRoleAdmin(role)) {
        LibAccessControl._grantRole(role, account);
    }

    function revokeRole(bytes32 role, address account) external override onlyRole(LibAccessControl.getRoleAdmin(role)) {
        LibAccessControl._revokeRole(role, account);
    }

    function renounceRole(bytes32 role, address account) external override {
        require(account == msg.sender, 'can only renounce self');
        LibAccessControl._revokeRole(role, account);
    }

    // -------- CrossGov config --------

    function setPeerChain(uint32 chainId, bytes32 peer) external onlyRole(LibAppStorage.ADMIN_ROLE) {
        LibAppStorage.appStorage().peerChains[chainId] = peer;
        emit PeerChainUpdated(chainId, peer);
    }

    function getPeerChain(uint32 chainId) external view returns (bytes32) {
        return LibAppStorage.appStorage().peerChains[chainId];
    }

    function setVerifiers(address blsVerifier, address zkVerifier) external onlyRole(LibAppStorage.ADMIN_ROLE) {
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        s.blsVerifier = blsVerifier;
        s.zkVerifier = zkVerifier;
        emit BLSVerifierUpdated(blsVerifier);
        emit ZKVerifierUpdated(zkVerifier);
    }

    function setVaults(address bridgeVault, address treasuryVault) external onlyRole(LibAppStorage.ADMIN_ROLE) {
        if (bridgeVault == address(0) || treasuryVault == address(0)) revert ZeroAddress();
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        s.bridgeVault = bridgeVault;
        s.treasuryVault = treasuryVault;
        emit VaultsUpdated(bridgeVault, treasuryVault);
    }

    function setParams(uint8 threshold, uint64 challengeWindow, uint64 forcedInclusionDelay, uint256 minimumStake) external onlyRole(LibAppStorage.ADMIN_ROLE) {
        require(threshold > 0 && threshold <= 5, 'bad threshold');
        require(challengeWindow >= 60, 'window too small');
        require(forcedInclusionDelay <= 1 days, 'delay too large');
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        s.signatureThreshold = threshold;
        s.challengeWindow = challengeWindow;
        s.forcedInclusionDelay = forcedInclusionDelay;
        s.minimumStake = minimumStake;
        emit ParamsUpdated(threshold, challengeWindow, forcedInclusionDelay, minimumStake);
    }

    function getParams() external view returns (uint8 threshold, uint64 challengeWindow, uint64 forcedInclusionDelay, uint256 minimumStake) {
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        return (s.signatureThreshold, s.challengeWindow, s.forcedInclusionDelay, s.minimumStake);
    }

    function getVaults() external view returns (address bridgeVault, address treasuryVault) {
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        return (s.bridgeVault, s.treasuryVault);
    }

    function getRelayers() external view returns (address[5] memory relayers, bytes[5] memory pubkeys) {
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        return (s.relayers, s.blsPubkeys);
    }

    function getStakeOf(address relayer) external view returns (uint256) {
        return LibAppStorage.appStorage().stakeOf[relayer];
    }

    function setRelayers(address[5] calldata relayers, bytes[] calldata blsPubkeys) external onlyRole(LibAppStorage.ADMIN_ROLE) {
        if (blsPubkeys.length != 5) revert InvalidRelayerCount();
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        for (uint256 i; i < 5; i++) {
            address r = relayers[i];
            if (r == address(0)) revert ZeroAddress();

            // revoke role from previous relayer if different
            address prev = s.relayers[i];
            if (prev != address(0) && prev != r) {
                LibAccessControl._revokeRole(LibAppStorage.RELAYER_ROLE, prev);
            }
            s.relayers[i] = r;
            LibAccessControl._grantRole(LibAppStorage.RELAYER_ROLE, r);

            uint256 pkLen = blsPubkeys[i].length;
            if (pkLen == 0) revert InvalidPubkey(i, pkLen);
            s.blsPubkeys[i] = blsPubkeys[i];
        }
        emit RelayersUpdated(relayers);
    }

    /// @notice Relayer stake deposit (protocol funds vault). Min stake enforced at submit time.
    function stake() external payable onlyRole(LibAppStorage.RELAYER_ROLE) {
        require(msg.value > 0, 'stake=0');
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        s.stakeOf[msg.sender] += msg.value;
        // Keep protocol funds separate from user funds: stake is immediately forwarded to TreasuryVault.
        require(s.treasuryVault != address(0), 'treasuryVault=0');
        IBridgeVault(s.treasuryVault).deposit{value: msg.value}(msg.sender);
        emit RelayerStaked(msg.sender, msg.value, s.stakeOf[msg.sender]);
    }
}
