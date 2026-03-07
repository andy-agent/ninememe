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
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00010001,0)}
        bytes32 id = LibAppStorage.batchId(sourceChain, batchNonce);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000002,id)}
        LibAppStorage.Batch storage b = s.batches[id];assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00010003,0)}
        if (b.status == LibAppStorage.BatchStatus.None) revert BatchNotFound(id);
        if (b.status != LibAppStorage.BatchStatus.Pending) revert BadBatchStatus(b.status);

        uint256 deadline = uint256(b.submittedAt) + uint256(s.challengeWindow);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000004,deadline)}
        if (block.timestamp > deadline) revert ChallengeWindowPassed(block.timestamp, deadline);

        uint256 bond = computeBond(b.totalValue);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000005,bond)}
        if (msg.value != bond) revert InvalidBond(msg.value, bond);

        // record state before interactions
        b.status = LibAppStorage.BatchStatus.Challenged;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00020031,0)}
        b.challenger = msg.sender;address certora_local50 = b.challenger;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000032,certora_local50)}
        b.bond = bond;uint256 certora_local51 = b.bond;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000033,certora_local51)}

        emit BatchChallenged(id, msg.sender, bond);

        // keep protocol funds separate from user funds
        IBridgeVault(s.treasuryVault).deposit{value: bond}(msg.sender);
    }

    /// @notice Resolve a challenged batch (guardian arbitration).
    /// @dev Upgrade direction: replace with permissionless dispute game.
    function resolveChallenge(uint32 sourceChain, uint64 batchNonce, bool valid) external onlyGuardian whenNotPaused nonReentrant {
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00010006,0)}
        bytes32 id = LibAppStorage.batchId(sourceChain, batchNonce);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000007,id)}
        LibAppStorage.Batch storage b = s.batches[id];assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00010008,0)}
        if (b.status == LibAppStorage.BatchStatus.None) revert BatchNotFound(id);
        if (b.status != LibAppStorage.BatchStatus.Challenged) revert BadBatchStatus(b.status);

        address challenger = b.challenger;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000009,challenger)}
        uint256 bond = b.bond;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000000a,bond)}
        bytes5 bitmap = b.bitmap;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000000b,bitmap)}

        uint256 slashedTotal = 0;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000000c,slashedTotal)}

        if (valid) {
            // Challenger loses bond to treasury; batch goes back to Pending.
            b.status = LibAppStorage.BatchStatus.Pending;
            b.challenger = address(0);
            b.bond = 0;
            // bond already deposited to treasuryVault; no further action.
        } else {
            // Batch is invalid: cancel it, refund challenger bond and slash signers.
            b.status = LibAppStorage.BatchStatus.Canceled;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00020046,0)}

            // Slash signer stakes and pay challenger as reward.
            uint8 signerCount = LibBitmap.count(bitmap);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000044,signerCount)}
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
            uint256 payout = bond + slashedTotal;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000045,payout)}
            if (payout > 0) {
                // we do not trust challenger contract; limit gas.
                bool ok = IBridgeVault(s.treasuryVault).withdraw(payable(challenger), payout, GAS_LIMIT_EXTERNAL_CALL);
                if (!ok) revert TreasuryWithdrawFailed();
            }

            // clear challenge data
            b.challenger = address(0);address certora_local71 = b.challenger;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000047,certora_local71)}
            b.bond = 0;uint256 certora_local72 = b.bond;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000048,certora_local72)}
        }

        emit BatchChallengeResolved(id, valid, slashedTotal, msg.sender);
    }

    function finalizeBatch(uint32 sourceChain, uint64 batchNonce) external whenNotPaused {
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0001000d,0)}
        bytes32 id = LibAppStorage.batchId(sourceChain, batchNonce);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000000e,id)}
        LibAppStorage.Batch storage b = s.batches[id];assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0001000f,0)}
        if (b.status == LibAppStorage.BatchStatus.None) revert BatchNotFound(id);
        if (b.status != LibAppStorage.BatchStatus.Pending) revert BadBatchStatus(b.status);

        uint256 deadline = uint256(b.submittedAt) + uint256(s.challengeWindow);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000010,deadline)}
        if (block.timestamp < deadline) revert NotInChallengeWindow(block.timestamp, deadline);

        // Liquidity check: BridgeVault must be able to cover all outstanding obligations.
        uint256 needed = s.totalObligation + b.totalValue;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000011,needed)}
        uint256 available = address(s.bridgeVault).balance;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000012,available)}
        if (available < needed) revert InsufficientVaultLiquidity(needed, available);

        b.status = LibAppStorage.BatchStatus.Finalized;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00020034,0)}
        s.totalObligation = needed;uint256 certora_local53 = s.totalObligation;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000035,certora_local53)}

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
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00010013,0)}
        bytes32 id = LibAppStorage.batchId(sourceChain, batchNonce);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000014,id)}
        LibAppStorage.Batch storage b = s.batches[id];assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00010015,0)}
        if (b.status == LibAppStorage.BatchStatus.None) revert BatchNotFound(id);
        if (b.status != LibAppStorage.BatchStatus.Finalized) revert BadBatchStatus(b.status);

        // recipient must be an EVM address (left padded) and not zero
        if (uint256(recipient) >> 160 != 0) revert RecipientNotEvmAddress(recipient);
        address payable to = payable(LibAppStorage.toAddress(recipient));assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00010016,0)}
        if (to == address(0)) revert RecipientZero();

        // leaf hash per spec
        bytes32 leaf = keccak256(abi.encodePacked(nonce, sender, recipient, amount));assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000017,leaf)}
        if (s.leafClaimed[leaf]) revert LeafAlreadyClaimed(leaf);

        // cross-chain replay protection by nonce
        bytes32 nonceKey = LibAppStorage.leafId(sourceChain, nonce);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000018,nonceKey)}
        if (s.nonceUsed[nonceKey]) revert NonceAlreadyUsed(nonceKey);

        // verify merkle proof against batch root
        if (!LibMerkle.verify(b.merkleRoot, leaf, proof, index)) revert InvalidMerkleProof();

        // effects
        s.leafClaimed[leaf] = true;bool certora_local54 = s.leafClaimed[leaf];assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000036,certora_local54)}
        s.nonceUsed[nonceKey] = true;bool certora_local55 = s.nonceUsed[nonceKey];assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000037,certora_local55)}
        b.claimedTotal += amount;uint256 certora_local56 = b.claimedTotal;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000038,certora_local56)}
        // safety: claimedTotal must never exceed batch totalValue
        require(b.claimedTotal <= b.totalValue, 'claimed>total');

        // interactions: withdraw from BridgeVault
        bool ok = IBridgeVault(s.bridgeVault).withdraw(to, amount, GAS_LIMIT_EXTERNAL_CALL);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000019,ok)}
        require(ok, 'withdraw failed');

        // update global obligation after successful payout
        s.totalObligation -= amount;uint256 certora_local57 = s.totalObligation;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000039,certora_local57)}

        emit LeafClaimed(id, leaf, nonce, LibAppStorage.toAddress(sender), to, amount);
    }

    // --- views / pure helpers ---

    function getBatch(uint32 sourceChain, uint64 batchNonce) external view returns (LibAppStorage.Batch memory) {
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0001001a,0)}
        bytes32 id = LibAppStorage.batchId(sourceChain, batchNonce);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000001b,id)}
        LibAppStorage.Batch memory b = s.batches[id];assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0001001c,0)}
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

    function computeBond(uint256 batchValue) public pure returns (uint256) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00010000, 1037618708481) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00010001, 1) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00011000, batchValue) }
        uint256 tenEth = 10 ether;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000001d,tenEth)}
        uint256 tenth = batchValue / 10;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000001e,tenth)}
        return tenth > tenEth ? tenth : tenEth;
    }

    // --- internal ---

    function _submitBatch(bytes calldata message, bool withZk, bytes memory zkProof, bytes32[] memory publicInputs) internal {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00000000, 1037618708480) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00000001, 5) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00003000, message.offset) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00002000, message.length) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00001001, withZk) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00001002, zkProof) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00001003, publicInputs) }
        if (message.length != MESSAGE_LEN) revert BadMessageLength(message.length);
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0001001f,0)}

        uint64 batchNonce = LibBytes.toUint64BE(message, 0);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000020,batchNonce)}
        uint32 sourceChain = LibBytes.toUint32BE(message, 8);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000021,sourceChain)}
        uint32 destChain = LibBytes.toUint32BE(message, 12);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000022,destChain)}
        bytes32 sender = LibBytes.toBytes32(message, 16);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000023,sender)}
        bytes32 recipient = LibBytes.toBytes32(message, 48);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000024,recipient)}
        uint256 amount = LibBytes.toUint256(message, 80);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000025,amount)}
        bytes32 payloadHash = LibBytes.toBytes32(message, 112);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000026,payloadHash)}
        uint64 timestamp = LibBytes.toUint64BE(message, 144);uint64 certora_local39 = timestamp;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000027,certora_local39)}
        bytes memory signature = LibBytes.slice(message, 152, 96);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00010028,0)}
        bytes5 bitmap = LibBytes.toBytes5(message, 248);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000029,bitmap)}

        if (destChain != s.thisChainId) revert DestChainMismatch(destChain, s.thisChainId);
        uint256 nowTs = block.timestamp;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000002a,nowTs)}
        if (uint256(timestamp) > nowTs + uint256(s.forcedInclusionDelay)) {
            revert TimestampTooFarInFuture(timestamp, nowTs, s.forcedInclusionDelay);
        }
        // batch recipient must be the configured BridgeVault (prevents replay to other vault)
        bytes32 expectedRecipient = LibAppStorage.toBytes32Address(s.bridgeVault);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000002b,expectedRecipient)}
        if (recipient != expectedRecipient) revert BadRecipient(recipient, expectedRecipient);

        bytes32 id = LibAppStorage.batchId(sourceChain, batchNonce);assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000002c,id)}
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
        );assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000002d,digest)}

        // verify threshold BLS signature
        LibBLS.verifyThreshold(digest, signature, bitmap);

        // optional zk verification
        LibAppStorage.BatchStatus status = LibAppStorage.BatchStatus.Pending;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0001002e,0)}
        bool finalizedNow = false;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000002f,finalizedNow)}
        if (withZk) {
            address zk = s.zkVerifier;
            if (zk == address(0)) revert ZKVerifierNotSet();
            bool ok = IZKVerifier(zk).verify(zkProof, publicInputs);
            if (!ok) revert ZKProofInvalid();
            status = LibAppStorage.BatchStatus.Finalized;
            finalizedNow = true;

            // liquidity check when finalizing directly
            uint256 needed = s.totalObligation + amount;
            uint256 available = address(s.bridgeVault).balance;
            if (available < needed) revert InsufficientVaultLiquidity(needed, available);
            s.totalObligation = needed;
        }

        // store
        LibAppStorage.Batch storage b = s.batches[id];assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00010030,0)}
        b.batchNonce = batchNonce;uint64 certora_local58 = b.batchNonce;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000003a,certora_local58)}
        b.sourceChain = sourceChain;uint32 certora_local59 = b.sourceChain;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000003b,certora_local59)}
        b.destChain = destChain;uint32 certora_local60 = b.destChain;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000003c,certora_local60)}
        b.merkleRoot = payloadHash;bytes32 certora_local61 = b.merkleRoot;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000003d,certora_local61)}
        b.totalValue = amount;uint256 certora_local62 = b.totalValue;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000003e,certora_local62)}
        b.timestamp = timestamp;uint64 certora_local63 = b.timestamp;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff0000003f,certora_local63)}
        b.signature = signature;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00020040,0)}
        b.bitmap = bitmap;bytes5 certora_local65 = b.bitmap;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000041,certora_local65)}
        b.submittedAt = uint64(block.timestamp);uint64 certora_local66 = b.submittedAt;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00000042,certora_local66)}
        b.status = status;assembly ("memory-safe"){mstore(0xffffff6e4604afefe123321beef1b02fffffffffffffffffffffffff00020043,0)}

        emit BatchSubmitted(id, batchNonce, sourceChain, payloadHash, amount, timestamp, signature, bitmap);

        if (finalizedNow) {
            emit BatchFinalized(id, amount);
        }
    }
}
