// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {LibAppStorage} from "../libraries/LibAppStorage.sol";
import {LibAccessControl} from "../libraries/LibAccessControl.sol";
import {LibErrors} from "../libraries/LibErrors.sol";
import {LibReentrancy} from "../libraries/LibReentrancy.sol";
import {LibBitmap} from "../libraries/LibBitmap.sol";
import {LibMessageHash} from "../libraries/LibMessageHash.sol";
import {LibMerkleProof} from "../libraries/LibMerkleProof.sol";

import {IBLSVerifier} from "../verifiers/IBLSVerifier.sol";
import {IGroth16Verifier} from "../verifiers/IGroth16Verifier.sol";
import {BridgeVault} from "../vault/BridgeVault.sol";

contract BridgeCoreFacet {
    using LibBitmap for bytes5;

    // --- events (Graph-friendly) ---
    event SolanaRootProposed(
        uint64 indexed batchId,
        bytes32 indexed stateRoot,
        address indexed proposer,
        uint256 proposerBond,
        uint64 challengeEnd,
        uint32 relayerSetId,
        uint8 protocolVersion
    );

    event SolanaRootChallenged(uint64 indexed batchId, address indexed challenger, uint256 challengeBond);
    event SolanaRootProved(uint64 indexed batchId, address indexed prover, bytes32 proofDigest);
    event SolanaRootFinalized(uint64 indexed batchId, bytes32 indexed stateRoot);
    event SolanaRootRejected(uint64 indexed batchId, bytes32 indexed stateRoot, uint256 slashedAmount);

    event Claimed(uint64 indexed batchId, uint64 indexed nonce, address indexed recipient, uint256 amount);

    modifier whenNotPaused() {
        if (LibAppStorage.s().paused) revert LibErrors.Paused();
        _;
    }

    modifier nonReentrant() {
        LibReentrancy.enter();
        _;
        LibReentrancy.exit();
    }

    function bondRequired(uint256 batchValue) public pure returns (uint256) {assembly ("memory-safe") { mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00120000, 1037618708498) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00120001, 1) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00120005, 1) mstore(0xffffff6e4604afefe123321beef1b01fffffffffffffffffffffffff00126000, batchValue) }
        uint256 tenPct = batchValue / 10;
        return tenPct > 10 ether ? tenPct : 10 ether;
    }

    function proposeSolanaRoot(
        uint64 batchId,
        bytes32 solanaBlockHash,
        bytes32 stateRoot,
        bytes32 validatorSetHash,
        uint256 batchValue,
        bytes calldata blsSignature,
        bytes5 bitmap
    ) external payable whenNotPaused nonReentrant {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();

        // only RELAYER & stake>=minimum
        if (!LibAccessControl.hasRole(LibAccessControl.RELAYER_ROLE, msg.sender)) revert LibErrors.NotRelayer();
        if (st.stakeOf[msg.sender] < st.minimumStake) revert LibErrors.InsufficientStake();

        LibAppStorage.Proposal storage p = st.proposals[batchId];
        if (p.proposedAt != 0) revert LibErrors.AlreadyProposed();

        if (blsSignature.length != 96) revert LibErrors.InvalidSignatureLength();

        // bitmap threshold check
        uint8 sigCount = LibBitmap.countSetBits(bitmap);
        if (sigCount < st.threshold) revert LibErrors.InvalidBitmap();

        // message hash includes relayerSetId & protocolVersion
        bytes32 h = LibMessageHash.proposalHash(
            batchId, solanaBlockHash, stateRoot, validatorSetHash, batchValue, st.relayerSetId, st.protocolVersion
        );

        // BLS verify via pluggable verifier
        if (!IBLSVerifier(st.blsVerifier).verify(h, blsSignature, st.relayerPubkeysPacked, bitmap)) {
            revert LibErrors.InvalidBitmap(); // 可换成 InvalidSignature
        }

        uint256 bond = bondRequired(batchValue);
        if (msg.value != bond) revert LibErrors.InvalidBond();

        p.solanaBlockHash = solanaBlockHash;
        p.stateRoot = stateRoot;
        p.validatorSetHash = validatorSetHash;
        p.batchValue = batchValue;

        p.proposer = msg.sender;
        p.proposerBond = bond;

        p.proposedAt = uint64(block.timestamp);
        p.challengeEnd = uint64(block.timestamp) + st.challengeWindow;
        p.relayerSetId = st.relayerSetId;
        p.protocolVersion = st.protocolVersion;

        emit SolanaRootProposed(batchId, stateRoot, msg.sender, bond, p.challengeEnd, p.relayerSetId, p.protocolVersion);
    }

    function challengeProposal(uint64 batchId) external payable whenNotPaused nonReentrant {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        LibAppStorage.Proposal storage p = st.proposals[batchId];
        if (p.proposedAt == 0) revert LibErrors.NotProposed();
        if (p.finalized) revert LibErrors.AlreadyFinalized();
        if (p.rejected) revert LibErrors.AlreadyRejected();
        if (p.challenged) revert LibErrors.AlreadyChallenged();
        if (block.timestamp > p.challengeEnd) revert LibErrors.ChallengeWindowNotEnded();

        uint256 bond = bondRequired(p.batchValue);
        if (msg.value != bond) revert LibErrors.InvalidBond();

        p.challenged = true;
        p.challenger = msg.sender;
        p.challengerBond = bond;

        emit SolanaRootChallenged(batchId, msg.sender, bond);
    }

    function proveSolanaRootWithGroth16(
        uint64 batchId,
        bytes calldata proof,
        bytes calldata publicInputs
    ) external whenNotPaused nonReentrant {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        LibAppStorage.Proposal storage p = st.proposals[batchId];
        if (p.proposedAt == 0) revert LibErrors.NotProposed();
        if (!p.challenged) revert LibErrors.NotChallenged();
        if (p.finalized) revert LibErrors.AlreadyFinalized();
        if (p.rejected) revert LibErrors.AlreadyRejected();
        if (block.timestamp > p.challengeEnd) revert LibErrors.ChallengeWindowNotEnded();

        // only proposer can prove (V1)，也可允许任何人 prove
        if (msg.sender != p.proposer) revert LibErrors.NotAuthorized();

        bool ok = IGroth16Verifier(st.groth16Verifier).verify(proof, publicInputs);
        if (!ok) revert LibErrors.InvalidProof();

        // finalize
        p.finalized = true;

        // bond settlement: challengerBond slashed (to treasury/proposer)
        st.protocolBalance[p.proposer] += p.proposerBond + p.challengerBond;
        p.proposerBond = 0;
        p.challengerBond = 0;

        emit SolanaRootProved(batchId, msg.sender, keccak256(proof));
        emit SolanaRootFinalized(batchId, p.stateRoot);
    }

    function finalizeSolanaRoot(uint64 batchId) external whenNotPaused nonReentrant {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        LibAppStorage.Proposal storage p = st.proposals[batchId];

        if (p.proposedAt == 0) revert LibErrors.NotProposed();
        if (p.finalized) revert LibErrors.AlreadyFinalized();
        if (p.rejected) revert LibErrors.AlreadyRejected();
        if (p.challenged) revert LibErrors.ProofRequired();
        if (block.timestamp <= p.challengeEnd) revert LibErrors.ChallengeWindowNotEnded();

        p.finalized = true;

        // refund proposer bond (pull)
        st.protocolBalance[p.proposer] += p.proposerBond;
        p.proposerBond = 0;

        emit SolanaRootFinalized(batchId, p.stateRoot);
    }

    function resolveChallenge(uint64 batchId) external whenNotPaused nonReentrant {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        LibAppStorage.Proposal storage p = st.proposals[batchId];

        if (p.proposedAt == 0) revert LibErrors.NotProposed();
        if (!p.challenged) revert LibErrors.NotChallenged();
        if (p.finalized) revert LibErrors.AlreadyFinalized();
        if (p.rejected) revert LibErrors.AlreadyRejected();
        if (block.timestamp <= p.challengeEnd) revert LibErrors.ChallengeWindowNotEnded();

        // proposer 未在窗口内证明 → reject
        p.rejected = true;

        // bond settlement: proposerBond + challengerBond -> challenger
        uint256 payout = p.proposerBond + p.challengerBond;
        st.protocolBalance[p.challenger] += payout;

        // 额外 slash stake（示例：扣 10 ETH 或者扣到 minimumStake 以下即踢出）
        uint256 slashAmt = 10 ether;
        if (st.stakeOf[p.proposer] >= slashAmt) {
            st.stakeOf[p.proposer] -= slashAmt;
            // slash 资金进入 protocolBalance[treasury]（此处简化）
        }

        p.proposerBond = 0;
        p.challengerBond = 0;

        emit SolanaRootRejected(batchId, p.stateRoot, slashAmt);
    }

    function claim(
        uint64 batchId,
        uint64 nonce,
        bytes32 sender32,
        address recipient,
        uint256 amount,
        bytes32[10] calldata merkleProof,
        uint256 leafIndex
    ) external whenNotPaused nonReentrant {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        LibAppStorage.Proposal storage p = st.proposals[batchId];
        if (!p.finalized) revert LibErrors.NotAuthorized(); // 可换成 NotFinalized

        // nonce uniqueness: scope by (solanaChainId, nonce)
        // 若未来支持多 peer chain，可把 sourceChainId 存入 proposal 并用于此处。
        bytes32 nkey = LibMessageHash.nonceKey(st.solanaChainId, nonce);
        if (st.nonceUsed[nkey]) revert LibErrors.NonceAlreadyUsed();

        if (recipient == address(0)) revert LibErrors.InvalidAddress();

        bytes32 recipient32 = bytes32(uint256(uint160(recipient)));
        bytes32 leaf = LibMerkleProof.leafHash(nonce, sender32, recipient32, amount);

        bool okProof = LibMerkleProof.verifyHeight10(p.stateRoot, leaf, merkleProof, leafIndex);
        if (!okProof) revert LibErrors.InvalidMerkleProof();

        // effects
        st.nonceUsed[nkey] = true;

        // interactions via vault, gas limited
        bool ok = BridgeVault(payable(st.bridgeVault)).payout(recipient, amount, 100_000);
        require(ok, "VAULT_PAYOUT_FAIL");

        emit Claimed(batchId, nonce, recipient, amount);
    }

    function withdrawProtocolBalance() external nonReentrant {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        uint256 bal = st.protocolBalance[msg.sender];
        st.protocolBalance[msg.sender] = 0;

        (bool ok,) = msg.sender.call{value: bal, gas: 100_000}("");
        require(ok, "WITHDRAW_FAIL");
    }
}
