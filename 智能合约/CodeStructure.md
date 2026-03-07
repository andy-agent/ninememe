# 具体代码结构与内容

## EVM

```text
evm/
├─ contracts/
│  ├─ Diamond.sol
│  ├─ interfaces/IDiamondCut.sol
│  ├─ libraries/
│  │  ├─ LibDiamond.sol
│  │  ├─ LibAppStorage.sol
│  │  └─ LibBridgeMessage.sol
│  ├─ facets/
│  │  ├─ DiamondCutFacet.sol
│  │  ├─ GovernanceFacet.sol
│  │  ├─ BridgeCoreFacet.sol
│  │  └─ EmergencyFacet.sol
│  └─ mocks/
│     ├─ PayloadReceiver.sol
│     ├─ GasGriefingReceiver.sol
│     ├─ ReentrancyAttacker.sol
│     └─ BridgeCoreFacetV2.sol
├─ test/
│  ├─ attack/security.red.test.ts
│  ├─ flows/bridge.flow.test.ts
│  └─ helpers/{deploy.ts,message.ts}
├─ hardhat.config.ts
└─ package.json
```

### 关键代码说明
- `BridgeCoreFacet.processMessage`：固定 253 字节解码 + 时间窗 + nonce 防重 + 回调 gas=100k + 事件。
- `GovernanceFacet.initializeGovernance`：5 relayer + threshold(3~5) + challenge 参数。
- `EmergencyFacet`：pause/resume/safe mode。
- `Diamond + DiamondCutFacet`：支持 facet 热升级，测试验证升级后 `processedNonces` 持久。

## Solana

```text
solana/
├─ Anchor.toml
├─ Cargo.toml
├─ programs/settlement-layer/
│  ├─ Cargo.toml
│  └─ src/lib.rs
├─ tests/settlement_layer.ts
└─ migrations/deploy.ts
```

### 关键代码说明
- `initialize_bridge`：创建 `BridgeConfig` / `MessageQueue` / `Stakes` PDA。
- `process_message`：读取 253 字节消息，校验 finality、threshold、nonce，再入队。
- `execute_settlement`：支持 `use_zk=true`（proof stub）或乐观窗口。
- `emergency_pause`：guardian 多签阈值（>=3）控制暂停。
