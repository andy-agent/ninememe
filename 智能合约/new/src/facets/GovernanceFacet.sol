// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {IAccessControl} from 'openzeppelin-contracts/access/IAccessControl.sol';
import {LibAppStorage} from '../libraries/LibAppStorage.sol';
import {LibAccessControl} from '../libraries/LibAccessControl.sol';
import {LibReentrancy} from '../libraries/LibReentrancy.sol';
import {IBridgeVault} from '../interfaces/IBridgeVault.sol';

/// @notice Governance and configuration facet (EVM main governance).
/// @dev Provides OZ-IAccessControl compatible methods.
contract GovernanceFacet is IAccessControl {
    // --- errors ---
    error AlreadyInitialized();
    error InvalidRelayerCount();
    error InvalidPubkey(uint256 index, uint256 len);
    error DuplicateRelayer(address relayer);
    error ZeroAddress();
    error InvalidUpgradeController(address upgradeController);

    // --- events ---
    event Initialized(address indexed admin, address indexed guardian, uint32 thisChainId);
    event RelayersUpdated(address[5] relayers);
    event BLSVerifierUpdated(address indexed blsVerifier);
    event ZKVerifierUpdated(address indexed zkVerifier);
    event UpgradeControllerUpdated(address indexed upgradeController);
    event VaultsUpdated(address indexed bridgeVault, address indexed treasuryVault);
    event ParamsUpdated(uint8 threshold, uint64 challengeWindow, uint64 forcedInclusionDelay, uint256 minimumStake);
    event PeerChainUpdated(uint32 indexed chainId, bytes32 indexed peer);
    event RelayerStaked(address indexed relayer, uint256 amount, uint256 newTotal);

    // --- modifiers ---
    modifier onlyRole(bytes32 role) {
        LibAccessControl.checkRole(role, msg.sender);
        _;
    }

    modifier nonReentrant() {
        LibReentrancy.enter();
        _;
        LibReentrancy.exit();
    }

    /// @notice One-time init called via diamondCut(_init, _calldata).
    /// @param admin EVM governance executor (DAO / multisig / timelock).
    /// @param guardian Emergency multisig (3/5 suggested).
    /// @param relayers Five relayer EVM addresses.
    /// @param blsPubkeys Five BLS pubkeys, verifier-specific encoding.
    /// @param blsVerifier BLS verifier contract.
    /// @param zkVerifier Optional ZK verifier contract.
    /// @param upgradeController Timelock + multisig contract controlling diamondCut.
    /// @param bridgeVault User-funds vault.
    /// @param treasuryVault Protocol-funds vault.
    function initCrossGov(
        address admin,
        address guardian,
        address[5] calldata relayers,
        bytes[] calldata blsPubkeys,
        address blsVerifier,
        address zkVerifier,
        address upgradeController,
        address bridgeVault,
        address treasuryVault
    ) external {
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        if (s.thisChainId != 0) revert AlreadyInitialized();
        if (admin == address(0) || guardian == address(0) || bridgeVault == address(0) || treasuryVault == address(0)) revert ZeroAddress();
        if (upgradeController == address(0)) revert InvalidUpgradeController(upgradeController);
        if (blsPubkeys.length != 5) revert InvalidRelayerCount();
        _checkUniqueRelayers(relayers);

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
        s.upgradeController = upgradeController;

        // vaults
        s.bridgeVault = bridgeVault;
        s.treasuryVault = treasuryVault;

        emit Initialized(admin, guardian, s.thisChainId);
        emit RelayersUpdated(relayers);
        emit BLSVerifierUpdated(blsVerifier);
        emit ZKVerifierUpdated(zkVerifier);
        emit UpgradeControllerUpdated(upgradeController);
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

    function grantRole(bytes32 role, address account) external override {
        _enforceRoleMutationAuthorization(role);
        LibAccessControl._grantRole(role, account);
    }

    function revokeRole(bytes32 role, address account) external override {
        _enforceRoleMutationAuthorization(role);
        LibAccessControl._revokeRole(role, account);
    }

    function renounceRole(bytes32 role, address account) external override {
        require(account == msg.sender, 'can only renounce self');
        LibAccessControl._revokeRole(role, account);
    }

    // -------- CrossGov config --------

    function setPeerChain(uint32 chainId, bytes32 peer) external {
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        address controller = s.upgradeController;
        if (msg.sender != controller) revert OnlyUpgradeController(msg.sender, controller);
        s.peerChains[chainId] = peer;
        emit PeerChainUpdated(chainId, peer);
    }

    function getPeerChain(uint32 chainId) external view returns (bytes32) {
        return LibAppStorage.appStorage().peerChains[chainId];
    }

    /// @notice Set BLS and ZK verifier contracts. Must be called through UpgradeTimelockMultisig.
    /// @dev This ensures verifier changes have timelock delay and multisig approval.
    function setVerifiers(address blsVerifier, address zkVerifier) external {
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        address controller = s.upgradeController;
        if (msg.sender != controller) revert OnlyUpgradeController(msg.sender, controller);
        
        s.blsVerifier = blsVerifier;
        s.zkVerifier = zkVerifier;
        emit BLSVerifierUpdated(blsVerifier);
        emit ZKVerifierUpdated(zkVerifier);
    }

    /// @notice Set BridgeVault and TreasuryVault addresses. Must be called through UpgradeTimelockMultisig.
    /// @dev This ensures vault changes have timelock delay and multisig approval.
    function setVaults(address bridgeVault, address treasuryVault) external {
        if (bridgeVault == address(0) || treasuryVault == address(0)) revert ZeroAddress();
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        address controller = s.upgradeController;
        if (msg.sender != controller) revert OnlyUpgradeController(msg.sender, controller);
        
        s.bridgeVault = bridgeVault;
        s.treasuryVault = treasuryVault;
        emit VaultsUpdated(bridgeVault, treasuryVault);
    }

    error OnlyUpgradeController(address caller, address controller);

    /// @notice Set governance parameters. Must be called through UpgradeTimelockMultisig.
    /// @dev This ensures parameter changes have timelock delay and multisig approval.
    function setParams(uint8 threshold, uint64 challengeWindow, uint64 forcedInclusionDelay, uint256 minimumStake) external {
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        address controller = s.upgradeController;
        if (msg.sender != controller) revert OnlyUpgradeController(msg.sender, controller);
        
        require(threshold > 0 && threshold <= 5, 'bad threshold');
        require(challengeWindow >= 60, 'window too small');
        require(forcedInclusionDelay <= 1 days, 'delay too large');
        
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

    function getUpgradeController() external view returns (address) {
        return LibAppStorage.appStorage().upgradeController;
    }

    function getStakeOf(address relayer) external view returns (uint256) {
        return LibAppStorage.appStorage().stakeOf[relayer];
    }

    /// @notice Set relayers and their BLS pubkeys. Must be called through UpgradeTimelockMultisig.
    /// @dev This ensures relayer changes have timelock delay and multisig approval.
    function setRelayers(address[5] calldata relayers, bytes[] calldata blsPubkeys) external {
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        address controller = s.upgradeController;
        if (msg.sender != controller) revert OnlyUpgradeController(msg.sender, controller);
        
        if (blsPubkeys.length != 5) revert InvalidRelayerCount();
        _checkUniqueRelayers(relayers);
        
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

    function _checkUniqueRelayers(address[5] calldata relayers) internal pure {
        for (uint256 i = 0; i < 5; i++) {
            for (uint256 j = i + 1; j < 5; j++) {
                if (relayers[i] == relayers[j]) revert DuplicateRelayer(relayers[i]);
            }
        }
    }

    function _enforceRoleMutationAuthorization(bytes32 role) internal view {
        if (_isControlPlaneRole(role)) {
            address controller = LibAppStorage.appStorage().upgradeController;
            if (msg.sender != controller) revert OnlyUpgradeController(msg.sender, controller);
            return;
        }
        LibAccessControl.checkRole(LibAccessControl.getRoleAdmin(role), msg.sender);
    }

    function _isControlPlaneRole(bytes32 role) internal pure returns (bool) {
        return role == LibAppStorage.DEFAULT_ADMIN_ROLE || role == LibAppStorage.ADMIN_ROLE
            || role == LibAppStorage.GUARDIAN_ROLE || role == LibAppStorage.RELAYER_ROLE;
    }

    /// @notice Relayer stake deposit (protocol funds vault). Min stake enforced at submit time.
    function stake() external payable onlyRole(LibAppStorage.RELAYER_ROLE) nonReentrant {
        require(msg.value > 0, 'stake=0');
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        s.stakeOf[msg.sender] += msg.value;
        // Keep protocol funds separate from user funds: stake is immediately forwarded to TreasuryVault.
        require(s.treasuryVault != address(0), 'treasuryVault=0');
        IBridgeVault(s.treasuryVault).deposit{value: msg.value}(msg.sender);
        emit RelayerStaked(msg.sender, msg.value, s.stakeOf[msg.sender]);
    }
}
