// FusionRules.spec
// Certora-style rules for FinalContract

methods {
    function processMessage(FinalContract.Message calldata m, bytes calldata payload) external returns (bytes memory);
    function withdrawProtocolBalance() external;
    function proposeRoot(uint64 batchId, bytes32 stateRoot, uint256 batchValue, bytes5 signerBitmap) external payable;
    function finalizeRoot(uint64 batchId) external;
    function updateRelayers(address[5] calldata newRelayers, uint8 threshold) external;
}

// 1) 资金守恒（抽象级）
invariant totalAssetsCorrectness()
    sum(protocolBalance) <= currentContractBalance();

// 2) 权限不变
invariant onlyAdminCanUpdateRelayers()
    always(
        lastCaller(updateRelayers) == defaultAdmin() || reverted(updateRelayers)
    );

// 3) 状态机安全：禁止 finalized 回退到未提案状态
rule stateTransitionValidity(uint64 batchId) {
    uint beforeFinalized = proposalFinalized(batchId);
    env e;
    calldataarg args;
    method f;

    f(e, args);

    uint afterFinalized = proposalFinalized(batchId);
    assert beforeFinalized == 1 => afterFinalized == 1;
}

// 4) 重入防护
rule noReentrancy(method f, method g) {
    require f.isView == false && g.isView == false;
    require f != g;
    env e;
    calldataarg argsF;
    calldataarg argsG;

    f(e, argsF);
    // callback attempt
    g(e, argsG);

    assert !doubleSpendDetected();
}
