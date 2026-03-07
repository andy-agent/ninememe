# API

> 本文档聚焦 EVM 侧 Solidity 合约（Diamond Facets）。

## 1. DiamondCutFacet

### diamondCut
```solidity
function diamondCut(
  IDiamondCut.FacetCut[] calldata _diamondCut,
  address _init,
  bytes calldata _calldata
) external;
```
- 权限：diamond owner（bootstrap）或 ADMIN_ROLE
- 用途：添加/替换/移除 selectors，及可选 init delegatecall

## 2. GovernanceFacet（IAccessControl + 参数/配置）

### initCrossGov
```solidity
function initCrossGov(
  address admin,
  address guardian,
  address[5] calldata relayers,
  bytes[] calldata blsPubkeys,
  address blsVerifier,
  address zkVerifier,
  address bridgeVault,
  address treasuryVault
) external;
```
- 仅一次初始化（thisChainId 作为锁）

### AccessControl（OZ IAccessControl）
```solidity
function hasRole(bytes32 role, address account) external view returns (bool);
function getRoleAdmin(bytes32 role) external view returns (bytes32);
function grantRole(bytes32 role, address account) external;
function revokeRole(bytes32 role, address account) external;
function renounceRole(bytes32 role, address account) external;
```

### 参数与配置
```solidity
function setPeerChain(uint32 chainId, bytes32 peer) external;
function getPeerChain(uint32 chainId) external view returns (bytes32);

function setVerifiers(address blsVerifier, address zkVerifier) external;
function setVaults(address bridgeVault, address treasuryVault) external;

function setParams(uint8 threshold, uint64 challengeWindow, uint64 forcedInclusionDelay, uint256 minimumStake) external;
function getParams() external view returns (uint8, uint64, uint64, uint256);

function getVaults() external view returns (address bridgeVault, address treasuryVault);
function getRelayers() external view returns (address[5] memory relayers, bytes[5] memory pubkeys);
function getStakeOf(address relayer) external view returns (uint256);
function setRelayers(address[5] calldata relayers, bytes[] calldata blsPubkeys) external;

function stake() external payable;
```

## 3. EmergencyFacet

```solidity
function paused() external view returns (bool);
function emergencyPause() external;
function emergencyUnpause() external;
```
- 权限：GUARDIAN_ROLE

## 4. BridgeCoreFacet

### 4.1 Batch 提交

#### submitBatch（乐观模式）
```solidity
function submitBatch(bytes calldata message) external;
```

#### submitBatchWithZK（ZK 快速路径）
```solidity
function submitBatchWithZK(bytes calldata message, bytes calldata proof, bytes32[] calldata publicInputs) external;
```

### 4.2 Challenge / Finalize

```solidity
function challengeBatch(uint32 sourceChain, uint64 batchNonce) external payable;
function resolveChallenge(uint32 sourceChain, uint64 batchNonce, bool valid) external;
function finalizeBatch(uint32 sourceChain, uint64 batchNonce) external;
```

### 4.3 Claim
```solidity
function claim(
  uint32 sourceChain,
  uint64 batchNonce,
  uint64 nonce,
  bytes32 sender,
  bytes32 recipient,
  uint256 amount,
  bytes32[] calldata proof,
  uint16 index
) external;
```
- proof 长度必须 10（高度固定 10）
- recipient bytes32 必须是 EVM address（高 12 bytes 为 0），且不为 0 地址

### 4.4 View
```solidity
function getBatch(uint32 sourceChain, uint64 batchNonce) external view returns (LibAppStorage.Batch memory);
function computeBond(uint256 batchValue) public pure returns (uint256);

function getTotalObligation() external view returns (uint256);
function isLeafClaimed(bytes32 leaf) external view returns (bool);
function isNonceUsed(uint32 sourceChain, uint64 nonce) external view returns (bool);
```

## 5. Vaults

### BridgeVault / TreasuryVault（同接口 IBridgeVault）
```solidity
function operator() external view returns (address);
function setOperator(address newOperator) external;
function deposit(address from) external payable;
function withdraw(address payable to, uint256 amount, uint256 gasLimit) external returns (bool);
```
- operator-only
- withdraw gasLimit <= 100k
