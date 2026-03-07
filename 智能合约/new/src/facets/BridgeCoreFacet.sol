// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {LibAppStorage} from '../libraries/LibAppStorage.sol';
import {LibAccessControl} from '../libraries/LibAccessControl.sol';
import {LibBytes} from '../libraries/LibBytes.sol';
import {LibMerkle} from '../libraries/LibMerkle.sol';
import {LibBLS} from '../libraries/LibBLS.sol';
import {LibBitmap} from '../libraries/LibBitmap.sol';
import {LibReentrancy} from '../libraries/LibReentrancy.sol';
import {IBridgeVault} from '../interfaces/IBridgeVault.sol';
import {IZKVerifier} from '../interfaces/IZKVerifier.sol';

/// @notice Cross-chain bridge core logic (batch attestation, optimistic challenge, merkle claims).
contract BridgeCoreFacet {
    using LibAppStorage for LibAppStorage.AppStorage;

    // --- constants ---
    uint256 internal constant MESSAGE_LEN = 253;
    uint256 internal constant GAS_LIMIT_EXTERNAL_CALL = 100_000;
    uint256 internal constant ZK_INPUTS_LEN = 9;
    uint256 internal constant ZK_INPUT_DOMAIN = 0;
    uint256 internal constant ZK_INPUT_DIGEST = 1;
    uint256 internal constant ZK_INPUT_MERKLE_ROOT = 2;
    uint256 internal constant ZK_INPUT_RECIPIENT = 3;
    uint256 internal constant ZK_INPUT_SOURCE_CHAIN = 4;
    uint256 internal constant ZK_INPUT_DEST_CHAIN = 5;
    uint256 internal constant ZK_INPUT_BATCH_NONCE = 6;
    uint256 internal constant ZK_INPUT_AMOUNT = 7;
    uint256 internal constant ZK_INPUT_TIMESTAMP = 8;

    // --- errors ---
    error Paused();
    error BadMessageLength(uint256 got);
    error DestChainMismatch(uint32 got, uint32 want);
    error BadRecipient(bytes32 got, bytes32 want);
    error BatchExists(bytes32 batchId);
    error BatchNotFound(bytes32 batchId);
    error BadBatchStatus(LibAppStorage.BatchStatus got);
    error ChallengeWindowPassed(uint256 nowTs, uint256 deadline);
    error NotInChallengeWindow(uint256 nowTs, uint256 deadline);
    error InvalidBond(uint256 got, uint256 want);
    error InvalidMerkleProof();
    error LeafAlreadyClaimed(bytes32 leaf);
    error NonceAlreadyUsed(bytes32 nonceKey);
    error RecipientZero();
    error RecipientNotEvmAddress(bytes32 recipient);
    error InsufficientVaultLiquidity(uint256 needed, uint256 available);
    error ZKVerifierNotSet();
    error ZKProofInvalid();
    error ZKProofReplay(bytes32 replayKey);
    error BadZKPublicInputsLength(uint256 got, uint256 want);
    error ZKPublicInputMismatch(uint256 index, bytes32 got, bytes32 want);
    error NotGuardian();
    error RelayerStakeTooLow(address relayer, uint256 stake, uint256 minStake);
    error TreasuryWithdrawFailed();
    error TimestampTooFarInFuture(uint64 timestamp, uint256 nowTs, uint64 maxFutureDrift);

    // --- events (Graph indexing) ---
    event BatchSubmitted(
        bytes32 indexed batchId,
        uint64 indexed batchNonce,
        uint32 indexed sourceChain,
        bytes32 merkleRoot,
        uint256 totalValue,
        uint64 timestamp,
        bytes signature,
        bytes5 bitmap
    );

    event BatchChallenged(bytes32 indexed batchId, address indexed challenger, uint256 bond);
    event BatchChallengeResolved(bytes32 indexed batchId, bool valid, uint256 slashedTotal, address indexed resolver);
    event BatchFinalized(bytes32 indexed batchId, uint256 totalValue);
    event LeafClaimed(
        bytes32 indexed batchId,
        bytes32 indexed leaf,
        uint64 indexed nonce,
        address sender,
        address recipient,
        uint256 amount
    );

    // --- modifiers ---
    modifier whenNotPaused() {
        if (LibAppStorage.appStorage().paused) revert Paused();
        _;
    }

    modifier nonReentrant() {
        LibReentrancy.enter();
        _;
        LibReentrancy.exit();
    }

    modifier onlyGuardian() {
        if (!LibAccessControl.hasRole(LibAppStorage.GUARDIAN_ROLE, msg.sender)) revert NotGuardian();
        _;
    }

    // --- external API ---

    /// @notice Submit a batch attestation message (optimistic mode).
    /// @dev message layout MUST match the spec exactly.
    function submitBatch(bytes calldata message) external whenNotPaused nonReentrant {
        _submitBatch(message, false, new bytes(0), new bytes32[](0));
    }

    /// @notice Submit a batch attestation message with an optional ZK proof.
    /// @dev If ZK proof verifies, the batch becomes Finalized immediately (no challenge window).
    function submitBatchWithZK(bytes calldata message, bytes calldata proof, bytes32[] calldata publicInputs)
        external
        whenNotPaused
        nonReentrant
    {
        _submitBatch(message, true, proof, publicInputs);
    }

    function challengeBatch(uint32 sourceChain, uint64 batchNonce) external payable whenNotPaused nonReentrant {
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        bytes32 id = LibAppStorage.batchId(sourceChain, batchNonce);
        LibAppStorage.Batch storage b = s.batches[id];
        if (b.status == LibAppStorage.BatchStatus.None) revert BatchNotFound(id);
        if (b.status != LibAppStorage.BatchStatus.Pending) revert BadBatchStatus(b.status);

        uint256 deadline = uint256(b.submittedAt) + uint256(s.challengeWindow);
        if (block.timestamp > deadline) revert ChallengeWindowPassed(block.timestamp, deadline);

        uint256 bond = computeBond(b.totalValue);
        if (msg.value != bond) revert InvalidBond(msg.value, bond);

        // record state before interactions
        b.status = LibAppStorage.BatchStatus.Challenged;
        b.challenger = msg.sender;
        b.bond = bond;

        emit BatchChallenged(id, msg.sender, bond);

        // keep protocol funds separate from user funds
        IBridgeVault(s.treasuryVault).deposit{value: bond}(msg.sender);
    }

    /// @notice Resolve a challenged batch (guardian arbitration).
    /// @dev Upgrade direction: replace with permissionless dispute game.
    function resolveChallenge(uint32 sourceChain, uint64 batchNonce, bool valid) external onlyGuardian whenNotPaused nonReentrant {
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        bytes32 id = LibAppStorage.batchId(sourceChain, batchNonce);
        LibAppStorage.Batch storage b = s.batches[id];
        if (b.status == LibAppStorage.BatchStatus.None) revert BatchNotFound(id);
        if (b.status != LibAppStorage.BatchStatus.Challenged) revert BadBatchStatus(b.status);

        address challenger = b.challenger;
        uint256 bond = b.bond;
        bytes5 bitmap = b.bitmap;

        uint256 slashedTotal = 0;

        if (valid) {
            // Challenger loses bond to treasury; batch goes back to Pending.
            b.status = LibAppStorage.BatchStatus.Pending;
            b.challenger = address(0);
            b.bond = 0;
            // bond already deposited to treasuryVault; no further action.
        } else {
            // Batch is invalid: cancel it, refund challenger bond and slash signers.
            b.status = LibAppStorage.BatchStatus.Canceled;

            // Slash signer stakes and pay challenger as reward.
            uint8 signerCount = LibBitmap.count(bitmap);
            if (signerCount > 0) {
                uint256 slashPerSigner = (bond + signerCount - 1) / signerCount;
                for (uint8 i = 0; i < 5; i++) {
                    if (LibBitmap.isSet(bitmap, i)) {
                        address relayer = s.relayers[i];
                        uint256 st = s.stakeOf[relayer];
                        if (st == 0) continue;
                        uint256 slashAmt = st < slashPerSigner ? st : slashPerSigner;
                        s.stakeOf[relayer] = st - slashAmt;
                        slashedTotal += slashAmt;
                    }
                }
            }

            // Payout to challenger from treasury vault: bond + slashedTotal
            // NOTE: TreasuryVault must hold enough liquidity for this payout.
            uint256 payout = bond + slashedTotal;
            if (payout > 0) {
                // we do not trust challenger contract; limit gas.
                bool ok = IBridgeVault(s.treasuryVault).withdraw(payable(challenger), payout, GAS_LIMIT_EXTERNAL_CALL);
                if (!ok) revert TreasuryWithdrawFailed();
            }

            // clear challenge data
            b.challenger = address(0);
            b.bond = 0;
        }

        emit BatchChallengeResolved(id, valid, slashedTotal, msg.sender);
    }

    function finalizeBatch(uint32 sourceChain, uint64 batchNonce) external whenNotPaused {
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        bytes32 id = LibAppStorage.batchId(sourceChain, batchNonce);
        LibAppStorage.Batch storage b = s.batches[id];
        if (b.status == LibAppStorage.BatchStatus.None) revert BatchNotFound(id);
        if (b.status != LibAppStorage.BatchStatus.Pending) revert BadBatchStatus(b.status);

        uint256 deadline = uint256(b.submittedAt) + uint256(s.challengeWindow);
        if (block.timestamp < deadline) revert NotInChallengeWindow(block.timestamp, deadline);

        // Liquidity check: BridgeVault must be able to cover all outstanding obligations.
        uint256 needed = s.totalObligation + b.totalValue;
        uint256 available = address(s.bridgeVault).balance;
        if (available < needed) revert InsufficientVaultLiquidity(needed, available);

        b.status = LibAppStorage.BatchStatus.Finalized;
        s.totalObligation = needed;

        emit BatchFinalized(id, b.totalValue);
    }

    /// @notice Claim a transfer leaf from a finalized batch.
    /// @param sourceChain Source chain ID.
    /// @param batchNonce Batch nonce (attestation nonce).
    /// @param nonce Transfer nonce (leaf nonce).
    /// @param sender Sender (32 bytes, EVM left-padded).
    /// @param recipient Recipient (32 bytes, EVM left-padded). Must map to a non-zero EVM address.
    /// @param amount Amount.
    /// @param proof Merkle proof (length 10).
    /// @param index Leaf index (0..1023).
    function claim(
        uint32 sourceChain,
        uint64 batchNonce,
        uint64 nonce,
        bytes32 sender,
        bytes32 recipient,
        uint256 amount,
        bytes32[] calldata proof,
        uint16 index
    ) external whenNotPaused nonReentrant {
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        bytes32 id = LibAppStorage.batchId(sourceChain, batchNonce);
        LibAppStorage.Batch storage b = s.batches[id];
        if (b.status == LibAppStorage.BatchStatus.None) revert BatchNotFound(id);
        if (b.status != LibAppStorage.BatchStatus.Finalized) revert BadBatchStatus(b.status);

        // recipient must be an EVM address (left padded) and not zero
        if (uint256(recipient) >> 160 != 0) revert RecipientNotEvmAddress(recipient);
        address payable to = payable(LibAppStorage.toAddress(recipient));
        if (to == address(0)) revert RecipientZero();

        // leaf hash per spec
        bytes32 leaf = keccak256(abi.encodePacked(nonce, sender, recipient, amount));
        if (s.leafClaimed[leaf]) revert LeafAlreadyClaimed(leaf);

        // cross-chain replay protection by nonce
        bytes32 nonceKey = LibAppStorage.leafId(sourceChain, nonce);
        if (s.nonceUsed[nonceKey]) revert NonceAlreadyUsed(nonceKey);

        // verify merkle proof against batch root
        if (!LibMerkle.verify(b.merkleRoot, leaf, proof, index)) revert InvalidMerkleProof();

        // effects
        s.leafClaimed[leaf] = true;
        s.nonceUsed[nonceKey] = true;
        b.claimedTotal += amount;
        // safety: claimedTotal must never exceed batch totalValue
        require(b.claimedTotal <= b.totalValue, 'claimed>total');

        // interactions: withdraw from BridgeVault
        bool ok = IBridgeVault(s.bridgeVault).withdraw(to, amount, GAS_LIMIT_EXTERNAL_CALL);
        require(ok, 'withdraw failed');

        // update global obligation after successful payout
        s.totalObligation -= amount;

        emit LeafClaimed(id, leaf, nonce, LibAppStorage.toAddress(sender), to, amount);
    }

    // --- views / pure helpers ---

    function getBatch(uint32 sourceChain, uint64 batchNonce) external view returns (LibAppStorage.Batch memory) {
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        bytes32 id = LibAppStorage.batchId(sourceChain, batchNonce);
        LibAppStorage.Batch memory b = s.batches[id];
        if (b.status == LibAppStorage.BatchStatus.None) revert BatchNotFound(id);
        return b;
    }

    function getTotalObligation() external view returns (uint256) {
        return LibAppStorage.appStorage().totalObligation;
    }

    function isLeafClaimed(bytes32 leaf) external view returns (bool) {
        return LibAppStorage.appStorage().leafClaimed[leaf];
    }

    function isNonceUsed(uint32 sourceChain, uint64 nonce) external view returns (bool) {
        return LibAppStorage.appStorage().nonceUsed[LibAppStorage.leafId(sourceChain, nonce)];
    }

    function computeBond(uint256 batchValue) public pure returns (uint256) {
        uint256 tenEth = 10 ether;
        uint256 tenth = batchValue / 10;
        return tenth > tenEth ? tenth : tenEth;
    }

    // --- internal ---

    function _submitBatch(bytes calldata message, bool withZk, bytes memory zkProof, bytes32[] memory publicInputs) internal {
        if (message.length != MESSAGE_LEN) revert BadMessageLength(message.length);
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();

        uint64 batchNonce = LibBytes.toUint64BE(message, 0);
        uint32 sourceChain = LibBytes.toUint32BE(message, 8);
        uint32 destChain = LibBytes.toUint32BE(message, 12);
        bytes32 sender = LibBytes.toBytes32(message, 16);
        bytes32 recipient = LibBytes.toBytes32(message, 48);
        uint256 amount = LibBytes.toUint256(message, 80);
        bytes32 payloadHash = LibBytes.toBytes32(message, 112);
        uint64 timestamp = LibBytes.toUint64BE(message, 144);
        bytes memory signature = LibBytes.slice(message, 152, 96);
        bytes5 bitmap = LibBytes.toBytes5(message, 248);

        if (destChain != s.thisChainId) revert DestChainMismatch(destChain, s.thisChainId);
        uint256 nowTs = block.timestamp;
        if (uint256(timestamp) > nowTs + uint256(s.forcedInclusionDelay)) {
            revert TimestampTooFarInFuture(timestamp, nowTs, s.forcedInclusionDelay);
        }
        // batch recipient must be the configured BridgeVault (prevents replay to other vault)
        bytes32 expectedRecipient = LibAppStorage.toBytes32Address(s.bridgeVault);
        if (recipient != expectedRecipient) revert BadRecipient(recipient, expectedRecipient);

        bytes32 id = LibAppStorage.batchId(sourceChain, batchNonce);
        if (s.batches[id].status != LibAppStorage.BatchStatus.None) revert BatchExists(id);

        // stake check for signers
        for (uint8 i = 0; i < 5; i++) {
            if (LibBitmap.isSet(bitmap, i)) {
                address relayer = s.relayers[i];
                uint256 st = s.stakeOf[relayer];
                if (st < s.minimumStake) revert RelayerStakeTooLow(relayer, st, s.minimumStake);
            }
        }

        // domain-separated digest
        bytes32 digest = keccak256(
            abi.encodePacked(
                'NN_CROSSGOV_BATCH_V1',
                batchNonce,
                sourceChain,
                destChain,
                sender,
                recipient,
                amount,
                payloadHash,
                timestamp,
                address(this)
            )
        );

        // verify threshold BLS signature
        LibBLS.verifyThreshold(digest, signature, bitmap);

        // optional zk verification
        LibAppStorage.BatchStatus status = LibAppStorage.BatchStatus.Pending;
        bool finalizedNow = false;
        if (withZk) {
            address zk = s.zkVerifier;
            if (zk == address(0)) revert ZKVerifierNotSet();

            _validateZkPublicInputs(publicInputs, digest, payloadHash, recipient, sourceChain, destChain, batchNonce, amount, timestamp);
            bytes32 replayKey = keccak256(zkProof);
            if (s.zkProofUsed[replayKey]) revert ZKProofReplay(replayKey);

            bool ok = IZKVerifier(zk).verify(zkProof, publicInputs);
            if (!ok) revert ZKProofInvalid();
            s.zkProofUsed[replayKey] = true;

            status = LibAppStorage.BatchStatus.Finalized;
            finalizedNow = true;

            // liquidity check when finalizing directly
            uint256 needed = s.totalObligation + amount;
            uint256 available = address(s.bridgeVault).balance;
            if (available < needed) revert InsufficientVaultLiquidity(needed, available);
            s.totalObligation = needed;
        }

        // store
        LibAppStorage.Batch storage b = s.batches[id];
        b.batchNonce = batchNonce;
        b.sourceChain = sourceChain;
        b.destChain = destChain;
        b.merkleRoot = payloadHash;
        b.totalValue = amount;
        b.timestamp = timestamp;
        b.signature = signature;
        b.bitmap = bitmap;
        b.submittedAt = uint64(block.timestamp);
        b.status = status;

        emit BatchSubmitted(id, batchNonce, sourceChain, payloadHash, amount, timestamp, signature, bitmap);

        if (finalizedNow) {
            emit BatchFinalized(id, amount);
        }
    }

    function _validateZkPublicInputs(
        bytes32[] memory publicInputs,
        bytes32 digest,
        bytes32 payloadHash,
        bytes32 recipient,
        uint32 sourceChain,
        uint32 destChain,
        uint64 batchNonce,
        uint256 amount,
        uint64 timestamp
    ) internal view {
        if (publicInputs.length != ZK_INPUTS_LEN) revert BadZKPublicInputsLength(publicInputs.length, ZK_INPUTS_LEN);

        bytes32 domain = keccak256(abi.encodePacked('NN_ZK_BATCH_V1', block.chainid, address(this)));
        _requireInput(publicInputs, ZK_INPUT_DOMAIN, domain);
        _requireInput(publicInputs, ZK_INPUT_DIGEST, digest);
        _requireInput(publicInputs, ZK_INPUT_MERKLE_ROOT, payloadHash);
        _requireInput(publicInputs, ZK_INPUT_RECIPIENT, recipient);
        _requireInput(publicInputs, ZK_INPUT_SOURCE_CHAIN, bytes32(uint256(sourceChain)));
        _requireInput(publicInputs, ZK_INPUT_DEST_CHAIN, bytes32(uint256(destChain)));
        _requireInput(publicInputs, ZK_INPUT_BATCH_NONCE, bytes32(uint256(batchNonce)));
        _requireInput(publicInputs, ZK_INPUT_AMOUNT, bytes32(amount));
        _requireInput(publicInputs, ZK_INPUT_TIMESTAMP, bytes32(uint256(timestamp)));
    }

    function _requireInput(bytes32[] memory publicInputs, uint256 index, bytes32 expected) internal pure {
        bytes32 got = publicInputs[index];
        if (got != expected) revert ZKPublicInputMismatch(index, got, expected);
    }
}
