# Code_EVM（Solidity 工程结构说明）

## 1. 目录结构

```
solidity/
  foundry.toml
  remappings.txt
  src/
    Diamond.sol
    facets/
      BridgeCoreFacet.sol
      DiamondCutFacet.sol
      DiamondLoupeFacet.sol
      EmergencyFacet.sol
      GovernanceFacet.sol
      OwnershipFacet.sol
    interfaces/
      IBridgeVault.sol
      IDiamondCut.sol
      IDiamondLoupe.sol
      IERC165.sol
      IZKVerifier.sol
    libraries/
      LibAccessControl.sol
      LibAppStorage.sol
      LibBLS.sol
      LibBitmap.sol
      LibBytes.sol
      LibDiamond.sol
      LibMerkle.sol
      LibReentrancy.sol
    vaults/
      BridgeVault.sol
      TreasuryVault.sol
    verifiers/
      MockBLSVerifier.sol
      MockZKVerifier.sol
  test/
    utils/
      TestBase.sol
      DeployCrossGov.sol
    attacks/
      ReentrancyAttack.t.sol
      ReplayBatchAttack.t.sol
      BitmapThresholdAttack.t.sol
      InsufficientStakeAttack.t.sol
      ChallengeWindowAttack.t.sol
    defenses/
      ChallengeFlow.t.sol
      Pause.t.sol
    happy/
      HappyPath.t.sol
    invariants/
      BondFuzz.t.sol
```

## 2. 架构要点

- **Diamond 路由**：所有外部调用打到 `Diamond`，由 selector 映射到 facet address，使用 delegatecall 执行。
- **AppStorage**：业务状态（paused、roles、relayers、batch、claims、totalObligation…）都存放在 `LibAppStorage.AppStorage`。
- **Vault 分离**：
  - BridgeVault：用户资金（claim payout）
  - TreasuryVault：协议资金（stake、bond、slashing）

## 3. TDD（测试驱动）组织方式

- `test/attacks/*`：先写攻击脚本（期望攻击失败/被 revert/无法获利）。
- 代码层面防御：
  - nonReentrant（LibReentrancy）
  - nonceUsed 防 replay
  - bitmap 严格校验
  - finalize 的 liquidity check + totalObligation
  - gasLimit<=100k
- `test/happy/*`：最后补齐正常流程 E2E。

## 4. 编译配置

- Solidity：0.8.19
- via-ir：开启
- optimizer：runs=20000

配置位于：`solidity/foundry.toml`。

## 5. 重要注意事项

- Facet 严禁添加状态变量。
- AppStorage 仅可追加字段，禁止删除/重排。
- 外部转账一律使用 `call{value: , gas: }`，禁止 transfer/send。
