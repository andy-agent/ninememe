// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {LibAppStorage} from "../libraries/LibAppStorage.sol";
import {LibAccessControl} from "../libraries/LibAccessControl.sol";
import {LibErrors} from "../libraries/LibErrors.sol";
import {LibReentrancy} from "../libraries/LibReentrancy.sol";

contract GovernanceFacet {
    event RelayerSetUpdated(uint32 indexed relayerSetId, address[5] relayers, bytes32 pubkeysHash);
    event ParamsUpdated(uint64 challengeWindow, uint64 forcedInclusionDelay, uint256 minimumStake, uint8 threshold);
    event VerifierUpdated(address blsVerifier, address groth16Verifier);
    event VaultUpdated(address bridgeVault);

    modifier onlyAdmin() {
        LibAccessControl.enforceRole(LibAccessControl.ADMIN_ROLE, msg.sender);
        _;
    }

    modifier nonReentrant() {
        LibReentrancy.enter();
        _;
        LibReentrancy.exit();
    }

    function init(
        address admin,
        address guardian,
        address[5] calldata relayers,
        bytes calldata pubkeysPacked, // 240 bytes = 5*48
        address blsVerifier,
        address groth16Verifier,
        address bridgeVault,
        uint32 evmChainId,
        uint32 solanaChainId
    ) external nonReentrant {
        // init 只允许执行一次
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        if (st.relayerSetId != 0) revert LibErrors.NotAuthorized();

        if (admin == address(0) || guardian == address(0)) revert LibErrors.InvalidAddress();
        if (pubkeysPacked.length != 240) revert LibErrors.InvalidArrayLength();

        LibReentrancy.init();

        // roles
        LibAccessControl._grantRole(LibAccessControl.ADMIN_ROLE, admin);
        LibAccessControl._grantRole(LibAccessControl.GUARDIAN_ROLE, guardian);

        // relayers
        _setRelayers(relayers, pubkeysPacked);

        // params (fixed per spec, can be made governable with bounds)
        st.threshold = 3;
        st.minimumStake = 50 ether;
        st.challengeWindow = 14400;
        st.forcedInclusionDelay = 600;

        st.evmChainId = evmChainId;
        st.solanaChainId = solanaChainId;

        st.unstakeDelay = 7 days;
        st.protocolVersion = 1;

        st.blsVerifier = blsVerifier;
        st.groth16Verifier = groth16Verifier;
        st.bridgeVault = bridgeVault;

        emit ParamsUpdated(st.challengeWindow, st.forcedInclusionDelay, st.minimumStake, st.threshold);
        emit VerifierUpdated(blsVerifier, groth16Verifier);
        emit VaultUpdated(bridgeVault);
    }

    function _setRelayers(address[5] calldata relayers, bytes calldata pubkeysPacked) internal {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();

        // reset mapping
        for (uint8 i = 0; i < 5; i++) {
            address r = relayers[i];
            if (r == address(0)) revert LibErrors.InvalidAddress();

            st.relayerAddrs[i] = r;
            st.relayerIndexPlus1[r] = i + 1;

            // grant RELAYER role
            LibAccessControl._grantRole(LibAccessControl.RELAYER_ROLE, r);
        }

        st.relayerPubkeysPacked = pubkeysPacked;
        st.relayerSetId += 1;

        emit RelayerSetUpdated(st.relayerSetId, relayers, keccak256(pubkeysPacked));
    }

    function setRelayers(address[5] calldata relayers, bytes calldata pubkeysPacked) external onlyAdmin nonReentrant {
        if (pubkeysPacked.length != 240) revert LibErrors.InvalidArrayLength();
        _setRelayers(relayers, pubkeysPacked);
    }

    function setVerifiers(address blsVerifier, address groth16Verifier) external onlyAdmin {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        st.blsVerifier = blsVerifier;
        st.groth16Verifier = groth16Verifier;
        emit VerifierUpdated(blsVerifier, groth16Verifier);
    }

    function setVault(address bridgeVault) external onlyAdmin {
        if (bridgeVault == address(0)) revert LibErrors.InvalidAddress();
        LibAppStorage.s().bridgeVault = bridgeVault;
        emit VaultUpdated(bridgeVault);
    }

    function setParams(
        uint64 challengeWindow,
        uint64 forcedInclusionDelay,
        uint256 minimumStake,
        uint8 threshold
    ) external onlyAdmin {
        // enforce bounds (示例)
        if (challengeWindow < 3600 || challengeWindow > 172800) revert LibErrors.NotAuthorized();
        if (forcedInclusionDelay < 60 || forcedInclusionDelay > 3600) revert LibErrors.NotAuthorized();
        if (minimumStake < 10 ether || minimumStake > 1000 ether) revert LibErrors.NotAuthorized();
        if (threshold < 3 || threshold > 5) revert LibErrors.NotAuthorized();

        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        st.challengeWindow = challengeWindow;
        st.forcedInclusionDelay = forcedInclusionDelay;
        st.minimumStake = minimumStake;
        st.threshold = threshold;

        emit ParamsUpdated(challengeWindow, forcedInclusionDelay, minimumStake, threshold);
    }

    function depositStake() external payable nonReentrant {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        if (!LibAccessControl.hasRole(LibAccessControl.RELAYER_ROLE, msg.sender)) revert LibErrors.NotRelayer();
        st.stakeOf[msg.sender] += msg.value;
    }

    function requestUnstake(uint256 amount) external nonReentrant {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        if (!LibAccessControl.hasRole(LibAccessControl.RELAYER_ROLE, msg.sender)) revert LibErrors.NotRelayer();

        uint256 stake = st.stakeOf[msg.sender];
        if (amount == 0 || amount > stake) revert LibErrors.NotAuthorized();

        // 保留 minimumStake（如果仍在 relayer set 中）
        if (stake - amount < st.minimumStake) revert LibErrors.InsufficientStake();

        st.unstakeReq[msg.sender] = LibAppStorage.UnstakeRequest({
            amount: amount,
            unlockTime: uint64(block.timestamp) + st.unstakeDelay
        });
    }

    function withdrawStake() external nonReentrant {
        LibAppStorage.AppStorage storage st = LibAppStorage.s();
        LibAppStorage.UnstakeRequest memory req = st.unstakeReq[msg.sender];
        if (req.amount == 0) revert LibErrors.NotAuthorized();
        if (block.timestamp < req.unlockTime) revert LibErrors.NotAuthorized();

        st.unstakeReq[msg.sender] = LibAppStorage.UnstakeRequest({amount: 0, unlockTime: 0});
        st.stakeOf[msg.sender] -= req.amount;

        (bool ok,) = msg.sender.call{value: req.amount, gas: 100_000}("");
        require(ok, "UNSTAKE_FAIL");
    }
}
