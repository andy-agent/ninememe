// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

library LibErrors {
    error NotAuthorized();
    error Paused();
    error InvalidAddress();
    error InvalidArrayLength();
    error InvalidSignatureLength();
    error InvalidBitmap();
    error InvalidBond();
    error NotRelayer();
    error InsufficientStake();
    error AlreadyProposed();
    error NotProposed();
    error ChallengeWindowNotEnded();
    error AlreadyChallenged();
    error NotChallenged();
    error AlreadyFinalized();
    error AlreadyRejected();
    error ProofRequired();
    error InvalidProof();
    error NonceAlreadyUsed();
    error InvalidMerkleProof();
    error GasLimitTooHigh();
}
