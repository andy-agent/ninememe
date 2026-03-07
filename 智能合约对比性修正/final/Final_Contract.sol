// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

/// @custom:security-contact security@example.com
/// @title FinalContract
/// @notice Fusion contract from Codex(A) and GPT-pro(B) with dual safety strategy.
/// @dev Security redlines enforced: no selfdestruct, no user-controlled delegatecall, strict CEI.
import {AccessControlDefaultAdminRules} from "@openzeppelin/contracts/access/extensions/AccessControlDefaultAdminRules.sol";
import {Pausable} from "@openzeppelin/contracts/security/Pausable.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/security/ReentrancyGuard.sol";

contract FinalContract is AccessControlDefaultAdminRules, Pausable, ReentrancyGuard {
    bytes32 public constant GUARDIAN_ROLE = keccak256("GUARDIAN_ROLE");
    bytes32 public constant RELAYER_ROLE = keccak256("RELAYER_ROLE");

    uint256 public constant MAX_CALLBACK_GAS = 100_000;
    uint256 public constant MIN_PROPOSER_BOND = 10 ether;

    struct Message {
        uint64 batchId;
        uint64 nonce;
        uint32 sourceChain;
        uint32 destChain;
        uint64 timestamp;
        bytes32 payloadHash;
        address recipient;
        uint256 amount;
        bytes5 signerBitmap;
    }

    struct Proposal {
        bytes32 stateRoot;
        address proposer;
        address challenger;
        uint256 batchValue;
        uint256 proposerBond;
        uint256 challengerBond;
        uint64 proposedAt;
        uint64 challengeEnd;
        bool challenged;
        bool finalized;
        bool rejected;
    }

    uint8 public signatureThreshold;
    uint32 public immutable localChainId;
    uint32 public immutable sourceChainId;
    uint64 public challengeWindow;
    uint64 public maxClockSkewPast;
    uint64 public maxClockSkewFuture;
    uint256 public maxExecutionGasPrice;
    bool public safeMode;

    address[5] public relayers;

    mapping(uint64 => Proposal) public proposals;
    mapping(bytes32 => bool) public nonceUsed;
    mapping(address => uint256) public protocolBalance;

    error InvalidRelayerCount();
    error InvalidThreshold();
    error ZeroAddress();
    error SafeModeEnabled();
    error InvalidDestinationChain(uint32 expected, uint32 actual);
    error TimestampOutOfRange(uint64 provided, uint256 currentTs);
    error GasPriceTooHigh(uint256 maxAllowed, uint256 provided);
    error NonceAlreadyUsed(bytes32 nonceKey);
    error InvalidProposalState();
    error ChallengeWindowActive();
    error ChallengeWindowClosed();
    error InvalidBond(uint256 expected, uint256 provided);
    error InvalidBitmap();
    error PayoutFailed();

    event CircuitBreakerUpdated(bool paused, bool safeMode, address indexed operator);
    event RelayersUpdated(address[5] relayers, uint8 threshold);
    event ExecutionLimitsUpdated(uint256 maxGasPrice, uint64 maxPast, uint64 maxFuture);
    event RootProposed(uint64 indexed batchId, bytes32 indexed stateRoot, address indexed proposer, uint64 challengeEnd);
    event RootChallenged(uint64 indexed batchId, address indexed challenger, uint256 challengeBond);
    event RootFinalized(uint64 indexed batchId, bytes32 indexed stateRoot);
    event RootRejected(uint64 indexed batchId, address indexed challenger, uint256 payout);
    event MessageProcessed(uint64 indexed batchId, uint64 indexed nonce, address indexed recipient, uint256 amount);
    event ProtocolBalanceWithdrawn(address indexed account, uint256 amount);

    modifier whenCircuitClosed() {
        if (safeMode) {
            revert SafeModeEnabled();
        }
        _requireNotPaused();
        _;
    }

    constructor(
        address admin,
        address[] memory guardians,
        address[5] memory initialRelayers,
        uint8 threshold,
        uint32 _localChainId,
        uint32 _sourceChainId,
        uint48 adminTransferDelay
    ) AccessControlDefaultAdminRules(adminTransferDelay, admin) {
        if (admin == address(0)) revert ZeroAddress();
        localChainId = _localChainId;
        sourceChainId = _sourceChainId;
        challengeWindow = 4 hours;
        maxClockSkewPast = 120;
        maxClockSkewFuture = 900;

        for (uint256 i = 0; i < guardians.length; i++) {
            if (guardians[i] == address(0)) revert ZeroAddress();
            _grantRole(GUARDIAN_ROLE, guardians[i]);
        }

        _setRelayers(initialRelayers, threshold);
    }

    receive() external payable {}

    function setCircuitBreaker(bool paused_, bool safeMode_) external onlyRole(GUARDIAN_ROLE) {
        safeMode = safeMode_;
        if (paused_) {
            _pause();
        } else {
            _unpause();
        }
        emit CircuitBreakerUpdated(paused_, safeMode_, msg.sender);
    }

    function setExecutionLimits(
        uint256 maxGasPrice,
        uint64 maxPast,
        uint64 maxFuture
    ) external onlyRole(DEFAULT_ADMIN_ROLE) {
        maxExecutionGasPrice = maxGasPrice;
        maxClockSkewPast = maxPast;
        maxClockSkewFuture = maxFuture;
        emit ExecutionLimitsUpdated(maxGasPrice, maxPast, maxFuture);
    }

    function updateRelayers(address[5] calldata newRelayers, uint8 threshold) external onlyRole(DEFAULT_ADMIN_ROLE) {
        _setRelayers(newRelayers, threshold);
    }

    function proposeRoot(uint64 batchId, bytes32 stateRoot, uint256 batchValue, bytes5 signerBitmap)
        external
        payable
        nonReentrant
        whenCircuitClosed
        onlyRole(RELAYER_ROLE)
    {
        Proposal storage p = proposals[batchId];
        if (p.proposedAt != 0) revert InvalidProposalState();
        _requireBitmapThreshold(signerBitmap);

        uint256 requiredBond = bondRequired(batchValue);
        if (msg.value != requiredBond) revert InvalidBond(requiredBond, msg.value);

        p.stateRoot = stateRoot;
        p.proposer = msg.sender;
        p.batchValue = batchValue;
        p.proposerBond = requiredBond;
        p.proposedAt = uint64(block.timestamp);
        p.challengeEnd = uint64(block.timestamp) + challengeWindow;

        emit RootProposed(batchId, stateRoot, msg.sender, p.challengeEnd);
    }

    function challengeRoot(uint64 batchId) external payable nonReentrant whenCircuitClosed {
        Proposal storage p = proposals[batchId];
        if (p.proposedAt == 0 || p.finalized || p.rejected || p.challenged) revert InvalidProposalState();
        if (block.timestamp > p.challengeEnd) revert ChallengeWindowClosed();

        uint256 requiredBond = bondRequired(p.batchValue);
        if (msg.value != requiredBond) revert InvalidBond(requiredBond, msg.value);

        p.challenged = true;
        p.challenger = msg.sender;
        p.challengerBond = requiredBond;

        emit RootChallenged(batchId, msg.sender, requiredBond);
    }

    function finalizeRoot(uint64 batchId) external nonReentrant whenCircuitClosed {
        Proposal storage p = proposals[batchId];
        if (p.proposedAt == 0 || p.finalized || p.rejected) revert InvalidProposalState();
        if (p.challenged) revert InvalidProposalState();
        if (block.timestamp <= p.challengeEnd) revert ChallengeWindowActive();

        p.finalized = true;
        protocolBalance[p.proposer] += p.proposerBond;
        p.proposerBond = 0;

        emit RootFinalized(batchId, p.stateRoot);
    }

    function resolveChallenge(uint64 batchId, bool proofValid) external nonReentrant whenCircuitClosed {
        Proposal storage p = proposals[batchId];
        if (p.proposedAt == 0 || p.finalized || p.rejected || !p.challenged) revert InvalidProposalState();
        if (block.timestamp <= p.challengeEnd) revert ChallengeWindowActive();

        if (proofValid) {
            p.finalized = true;
            protocolBalance[p.proposer] += p.proposerBond + p.challengerBond;
            emit RootFinalized(batchId, p.stateRoot);
        } else {
            p.rejected = true;
            uint256 payout = p.proposerBond + p.challengerBond;
            protocolBalance[p.challenger] += payout;
            emit RootRejected(batchId, p.challenger, payout);
        }

        p.proposerBond = 0;
        p.challengerBond = 0;
    }

    function processMessage(Message calldata m, bytes calldata payload)
        external
        nonReentrant
        whenCircuitClosed
        returns (bytes memory)
    {
        if (maxExecutionGasPrice > 0 && tx.gasprice > maxExecutionGasPrice) {
            revert GasPriceTooHigh(maxExecutionGasPrice, tx.gasprice);
        }
        if (m.destChain != localChainId) {
            revert InvalidDestinationChain(localChainId, m.destChain);
        }
        if (
            m.timestamp + maxClockSkewPast < block.timestamp
                || m.timestamp > block.timestamp + maxClockSkewFuture
        ) {
            revert TimestampOutOfRange(m.timestamp, block.timestamp);
        }
        if (m.recipient == address(0)) revert ZeroAddress();
        if (m.payloadHash != keccak256(payload)) revert InvalidProposalState();

        Proposal storage p = proposals[m.batchId];
        if (!p.finalized) revert InvalidProposalState();

        _requireBitmapThreshold(m.signerBitmap);

        bytes32 key = _nonceKey(m.sourceChain, m.nonce);
        if (nonceUsed[key]) revert NonceAlreadyUsed(key);

        // CEI: effects before interactions
        nonceUsed[key] = true;

        (bool ok, bytes memory ret) = m.recipient.call{value: m.amount, gas: MAX_CALLBACK_GAS}(payload);
        if (!ok) revert PayoutFailed();

        emit MessageProcessed(m.batchId, m.nonce, m.recipient, m.amount);
        return ret;
    }

    function withdrawProtocolBalance() external nonReentrant {
        uint256 amount = protocolBalance[msg.sender];
        protocolBalance[msg.sender] = 0;

        (bool ok,) = msg.sender.call{value: amount, gas: MAX_CALLBACK_GAS}("");
        if (!ok) revert PayoutFailed();

        emit ProtocolBalanceWithdrawn(msg.sender, amount);
    }

    function bondRequired(uint256 batchValue) public pure returns (uint256) {
        uint256 tenPercent = batchValue / 10;
        return tenPercent > MIN_PROPOSER_BOND ? tenPercent : MIN_PROPOSER_BOND;
    }

    function _setRelayers(address[5] memory newRelayers, uint8 threshold) internal {
        if (threshold < 3 || threshold > 5) revert InvalidThreshold();

        for (uint8 i = 0; i < 5; i++) {
            if (newRelayers[i] == address(0)) revert InvalidRelayerCount();

            address previous = relayers[i];
            if (previous != address(0)) {
                _revokeRole(RELAYER_ROLE, previous);
            }

            relayers[i] = newRelayers[i];
            _grantRole(RELAYER_ROLE, newRelayers[i]);
        }
        signatureThreshold = threshold;
        emit RelayersUpdated(newRelayers, threshold);
    }

    function _requireBitmapThreshold(bytes5 bitmap) internal view {
        uint8 count = 0;
        uint8 bits = uint8(bitmap[0]);
        for (uint8 i = 0; i < 5; i++) {
            if (((bits >> i) & 1) == 1) {
                if (relayers[i] == address(0)) revert InvalidBitmap();
                count++;
            }
        }
        if (count < signatureThreshold) revert InvalidBitmap();
    }

    function _nonceKey(uint32 sourceChain, uint64 nonce) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked(sourceChain, nonce));
    }
}
