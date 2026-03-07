// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {LibAppStorage} from '../libraries/LibAppStorage.sol';

/// @notice Timelock-only init payload used through diamondCut([], init, calldata).
/// @dev This contract is intended to be delegatecalled by the diamond so that
///      the UpgradeTimelockMultisig controller can harden runtime params on B
///      without adding/replacing any selectors.
contract MinimumStakeHardeningInit {
    error UnexpectedDiamond(address current, address expected);
    error UnexpectedCaller(address current, address expected);
    error UnexpectedController(address current, address expected);
    error UnexpectedCurrentParams(uint8 threshold, uint64 challengeWindow, uint64 forcedDelay, uint256 minimumStake);
    error InvalidTargetMinimumStake(uint256 value);

    event ParamsUpdated(uint8 threshold, uint64 challengeWindow, uint64 forcedInclusionDelay, uint256 minimumStake);

    function hardenMinimumStake(
        uint8 currentThreshold,
        uint64 currentChallengeWindow,
        uint64 currentForcedInclusionDelay,
        uint256 currentMinimumStake,
        uint256 targetMinimumStake,
        address expectedController,
        address expectedDiamond
    ) external {
        if (address(this) != expectedDiamond) revert UnexpectedDiamond(address(this), expectedDiamond);
        if (msg.sender != expectedController) revert UnexpectedCaller(msg.sender, expectedController);
        if (targetMinimumStake == 0) revert InvalidTargetMinimumStake(targetMinimumStake);

        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        if (s.upgradeController != expectedController) revert UnexpectedController(s.upgradeController, expectedController);
        if (
            s.signatureThreshold != currentThreshold || s.challengeWindow != currentChallengeWindow
                || s.forcedInclusionDelay != currentForcedInclusionDelay || s.minimumStake != currentMinimumStake
        ) {
            revert UnexpectedCurrentParams(
                s.signatureThreshold, s.challengeWindow, s.forcedInclusionDelay, s.minimumStake
            );
        }

        s.minimumStake = targetMinimumStake;
        emit ParamsUpdated(s.signatureThreshold, s.challengeWindow, s.forcedInclusionDelay, s.minimumStake);
    }
}
