#!/usr/bin/env node
import fs from 'fs';
import path from 'path';
import { execFileSync } from 'child_process';

const ZERO = '0x0000000000000000000000000000000000000000';

function parseArgs(argv) {
  const args = {
    repoRoot: '/Users/cnyirui/git/projects/coin-vpn',
    rpcUrl: process.env.CHAIN_VERIFY_RPC_URL || process.env.SEPOLIA_RPC_URL || '',
    infoPath: '/Users/cnyirui/git/projects/coin-vpn/智能合约/项目信息测试基础信息.md',
    onlineBaseUrl: 'https://v6.residential-agent.com',
    runLatestPath:
      '/Users/cnyirui/git/projects/coin-vpn/智能合约/new/broadcast/DeployAndNestedSmoke.s.sol/11155111/run-latest.json',
    keyEnvPath: '/Users/cnyirui/git/projects/coin-vpn/key/sepolia-test-keys.local.env',
    newDiamond: ''
  };

  for (let i = 2; i < argv.length; i += 1) {
    const k = argv[i];
    const v = argv[i + 1];
    if (k === '--repo-root') {
      args.repoRoot = v; i += 1;
    } else if (k === '--rpc-url') {
      args.rpcUrl = v; i += 1;
    } else if (k === '--info-path') {
      args.infoPath = v; i += 1;
    } else if (k === '--online-base-url') {
      args.onlineBaseUrl = v; i += 1;
    } else if (k === '--run-latest') {
      args.runLatestPath = v; i += 1;
    } else if (k === '--key-env') {
      args.keyEnvPath = v; i += 1;
    } else if (k === '--new-diamond') {
      args.newDiamond = v; i += 1;
    }
  }
  return args;
}

function normalizeAddress(v) {
  const s = String(v || '').trim();
  const m = s.match(/0x[0-9a-fA-F]{40}/);
  return m ? m[0] : '';
}

function readFileSafe(filePath) {
  try {
    return fs.readFileSync(filePath, 'utf8');
  } catch {
    return '';
  }
}

function getExistingMap(existingText) {
  const proxies = [...existingText.matchAll(/- Diamond Proxy: `([^`]+)`/g)].map((m) => normalizeAddress(m[1]));
  const pick = (label) => {
    const escaped = label.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
    const re = new RegExp(`- ${escaped}: \`([^\`]+)\``);
    const m = existingText.match(re);
    return m ? normalizeAddress(m[1]) : '';
  };
  return {
    aDiamond: proxies[0] || '',
    bDiamond: proxies[1] || '',
    aDiamondCut: pick('DiamondCut facet'),
    aDiamondLoupe: pick('DiamondLoupe facet'),
    aOwnership: pick('Ownership facet'),
    aGovernance: pick('Governance facet'),
    aEmergency: pick('Emergency facet'),
    aBridgeCore: pick('BridgeCore facet'),
    aOwner: pick('Owner'),

    bDiamondCut: pick('DiamondCutFacet'),
    bDiamondLoupe: pick('DiamondLoupeFacet'),
    bOwnership: pick('OwnershipFacet'),
    bGovernance: pick('GovernanceFacet'),
    bEmergency: pick('EmergencyFacet'),
    bBridgeCore: pick('BridgeCoreFacet'),
    bBridgeVault: pick('BridgeVault'),
    bTreasuryVault: pick('TreasuryVault'),
    bTimelock: pick('UpgradeTimelockMultisig'),
    bOwner: [...existingText.matchAll(/- Owner: `([^`]+)`/g)].map((m) => normalizeAddress(m[1]))[1] || '',

    blsVerifier: pick('BLS verifier'),
    zkVerifier: pick('ZK verifier')
  };
}

function castCall(rpcUrl, contract, signature, extraArgs = []) {
  if (!rpcUrl) return '';
  try {
    const out = execFileSync('cast', ['call', contract, signature, ...extraArgs, '--rpc-url', rpcUrl], {
      encoding: 'utf8',
      stdio: ['ignore', 'pipe', 'pipe']
    });
    return out.trim();
  } catch {
    return '';
  }
}

function facetAddress(rpcUrl, diamond, selector) {
  const out = castCall(rpcUrl, diamond, 'facetAddress(bytes4)(address)', [selector]);
  return normalizeAddress(out) || ZERO;
}

function ownerOf(rpcUrl, diamond) {
  const out = castCall(rpcUrl, diamond, 'owner()(address)');
  return normalizeAddress(out);
}

function upgradeControllerOf(rpcUrl, diamond) {
  const out = castCall(rpcUrl, diamond, 'getUpgradeController()(address)');
  return normalizeAddress(out);
}

function vaultsOf(rpcUrl, diamond) {
  const out = castCall(rpcUrl, diamond, 'getVaults()(address,address)');
  const arr = [...String(out).matchAll(/0x[0-9a-fA-F]{40}/g)].map((m) => m[0]);
  return {
    bridgeVault: arr[0] || '',
    treasuryVault: arr[1] || ''
  };
}

function parseRunLatest(runLatestPath) {
  const byName = {};
  try {
    const raw = JSON.parse(fs.readFileSync(runLatestPath, 'utf8'));
    const txs = Array.isArray(raw.transactions) ? raw.transactions : [];
    for (const tx of txs) {
      if (tx?.transactionType === 'CREATE' && tx.contractName && normalizeAddress(tx.contractAddress)) {
        byName[tx.contractName] = normalizeAddress(tx.contractAddress);
      }
    }
  } catch {
    // ignore
  }
  return byName;
}

function parseEnvVarFromFile(envText, key) {
  const re = new RegExp(`^${key}=(.*)$`, 'm');
  const m = envText.match(re);
  if (!m) return '';
  return normalizeAddress(m[1]);
}

async function fetchOnlineDiamond(baseUrl) {
  const url = `${baseUrl.replace(/\/+$/, '')}/api/v1/blockchain/status`;
  try {
    const c = new AbortController();
    const timer = setTimeout(() => c.abort(), 8000);
    const res = await fetch(url, { signal: c.signal });
    clearTimeout(timer);
    if (!res.ok) return '';
    const json = await res.json();
    return normalizeAddress(json?.deployment?.contractAddress || '');
  } catch {
    return '';
  }
}

function fill(v, fallback) {
  const n = normalizeAddress(v);
  if (n) return n;
  const f = normalizeAddress(fallback);
  return f || '';
}

function buildMarkdown(data) {
  return `你将审计的是 \`coin-vpn\` 项目的 Diamond 架构，代码与脚本路径如下：
- Repo: \`/Users/cnyirui/git/projects/coin-vpn\`
- Contracts: \`/Users/cnyirui/git/projects/coin-vpn/智能合约/new\`
- Existing attack tests: \`/Users/cnyirui/git/projects/coin-vpn/智能合约/new/test/attacks\`
- Existing invariant tests: \`/Users/cnyirui/git/projects/coin-vpn/智能合约/new/test/invariants\`
- Security pipeline: \`/Users/cnyirui/git/projects/coin-vpn/智能合约/new/security/run_full_audit.sh\`
- Online E2E verify pipeline: \`/Users/cnyirui/git/projects/coin-vpn/scripts/verify.sh\`

## 审计目标（双目标）
A. 线上闭环正在使用的 Diamond（优先）：
- Diamond Proxy: \`${data.aDiamond}\`
- Known facets (by selector routing):
  - DiamondCut facet: \`${data.aDiamondCut}\`
  - DiamondLoupe facet: \`${data.aDiamondLoupe}\`
  - Ownership facet: \`${data.aOwnership}\`
  - Governance facet: \`${data.aGovernance}\`
  - Emergency facet: \`${data.aEmergency}\`
  - BridgeCore facet: \`${data.aBridgeCore}\`
- Owner: \`${data.aOwner}\`

B. 最新安全审计部署 Diamond（对照）：
- Diamond Proxy: \`${data.bDiamond}\`
- DiamondCutFacet: \`${data.bDiamondCut}\`
- DiamondLoupeFacet: \`${data.bDiamondLoupe}\`
- OwnershipFacet: \`${data.bOwnership}\`
- GovernanceFacet: \`${data.bGovernance}\`
- EmergencyFacet: \`${data.bEmergency}\`
- BridgeCoreFacet: \`${data.bBridgeCore}\`
- BridgeVault: \`${data.bBridgeVault}\`
- TreasuryVault: \`${data.bTreasuryVault}\`
- UpgradeTimelockMultisig: \`${data.bTimelock}\`
- Owner: \`${data.bOwner}\`

## Real verifier addresses
- BLS verifier: \`${data.blsVerifier}\`
- ZK verifier: \`${data.zkVerifier}\`

## 关键函数/selector（以本项目代码为准）
- \`diamondCut((address,uint8,bytes4[])[],address,bytes)\` => \`0x1f931c1c\`
- \`submitBatchWithZK(bytes,bytes,bytes32[])\` => \`0x197d71e6\`
- \`submitBatch(bytes)\` => \`0x509409ba\`
- \`emergencyPause()\` => \`0x51858e27\`
- \`emergencyUnpause()\` => \`0x4a4e3bd5\`

## 审计硬约束
1. 必须基于真实链上数据和 fork 状态，不得只给静态代码评论。
2. 所有攻击测试必须可复现（Foundry test 或 script）。
3. 所有结论必须给证据（tx hash / block / event / storage slot / call trace）。
4. 输出必须区分 A（线上）与 B（最新部署）两套结果，并给差异风险结论。

> Last auto-sync: ${new Date().toISOString()}
`;
}

async function main() {
  const args = parseArgs(process.argv);
  if (!args.rpcUrl) {
    throw new Error('missing rpc url, pass --rpc-url or set CHAIN_VERIFY_RPC_URL/SEPOLIA_RPC_URL');
  }

  const existingText = readFileSafe(args.infoPath);
  const existing = getExistingMap(existingText);
  const runLatest = parseRunLatest(args.runLatestPath);
  const envText = readFileSafe(args.keyEnvPath);

  const onlineDiamond = fill(await fetchOnlineDiamond(args.onlineBaseUrl), existing.aDiamond);
  const bDiamond = fill(args.newDiamond || runLatest.Diamond, existing.bDiamond);

  const data = {
    aDiamond: onlineDiamond,
    aDiamondCut: onlineDiamond ? facetAddress(args.rpcUrl, onlineDiamond, '0x1f931c1c') : fill('', existing.aDiamondCut),
    aDiamondLoupe: onlineDiamond ? facetAddress(args.rpcUrl, onlineDiamond, '0xcdffacc6') : fill('', existing.aDiamondLoupe),
    aOwnership: onlineDiamond ? facetAddress(args.rpcUrl, onlineDiamond, '0x8da5cb5b') : fill('', existing.aOwnership),
    aGovernance: onlineDiamond ? facetAddress(args.rpcUrl, onlineDiamond, '0x44d00f82') : fill('', existing.aGovernance),
    aEmergency: onlineDiamond ? facetAddress(args.rpcUrl, onlineDiamond, '0x51858e27') : fill('', existing.aEmergency),
    aBridgeCore: onlineDiamond ? facetAddress(args.rpcUrl, onlineDiamond, '0x197d71e6') : fill('', existing.aBridgeCore),
    aOwner: onlineDiamond ? fill(ownerOf(args.rpcUrl, onlineDiamond), existing.aOwner) : fill('', existing.aOwner),

    bDiamond,
    bDiamondCut: bDiamond ? facetAddress(args.rpcUrl, bDiamond, '0x1f931c1c') : fill(runLatest.DiamondCutFacet, existing.bDiamondCut),
    bDiamondLoupe: bDiamond ? facetAddress(args.rpcUrl, bDiamond, '0xcdffacc6') : fill(runLatest.DiamondLoupeFacet, existing.bDiamondLoupe),
    bOwnership: bDiamond ? facetAddress(args.rpcUrl, bDiamond, '0x8da5cb5b') : fill(runLatest.OwnershipFacet, existing.bOwnership),
    bGovernance: bDiamond ? facetAddress(args.rpcUrl, bDiamond, '0x44d00f82') : fill(runLatest.GovernanceFacet, existing.bGovernance),
    bEmergency: bDiamond ? facetAddress(args.rpcUrl, bDiamond, '0x51858e27') : fill(runLatest.EmergencyFacet, existing.bEmergency),
    bBridgeCore: bDiamond ? facetAddress(args.rpcUrl, bDiamond, '0x197d71e6') : fill(runLatest.BridgeCoreFacet, existing.bBridgeCore),
    bBridgeVault: bDiamond ? fill(vaultsOf(args.rpcUrl, bDiamond).bridgeVault, runLatest.BridgeVault || existing.bBridgeVault) : fill(runLatest.BridgeVault, existing.bBridgeVault),
    bTreasuryVault: bDiamond ? fill(vaultsOf(args.rpcUrl, bDiamond).treasuryVault, runLatest.TreasuryVault || existing.bTreasuryVault) : fill(runLatest.TreasuryVault, existing.bTreasuryVault),
    bTimelock: bDiamond ? fill(upgradeControllerOf(args.rpcUrl, bDiamond), runLatest.UpgradeTimelockMultisig || existing.bTimelock) : fill(runLatest.UpgradeTimelockMultisig, existing.bTimelock),
    bOwner: bDiamond ? fill(ownerOf(args.rpcUrl, bDiamond), existing.bOwner) : fill('', existing.bOwner),

    blsVerifier: fill(process.env.BLS_VERIFIER_ADDR, parseEnvVarFromFile(envText, 'BLS_VERIFIER_ADDR') || existing.blsVerifier),
    zkVerifier: fill(process.env.ZK_VERIFIER_ADDR, parseEnvVarFromFile(envText, 'ZK_VERIFIER_ADDR') || existing.zkVerifier)
  };

  const markdown = buildMarkdown(data);
  fs.mkdirSync(path.dirname(args.infoPath), { recursive: true });
  fs.writeFileSync(args.infoPath, markdown, 'utf8');

  console.log(JSON.stringify({
    updated: args.infoPath,
    aDiamond: data.aDiamond,
    bDiamond: data.bDiamond,
    bTimelock: data.bTimelock,
    blsVerifier: data.blsVerifier,
    zkVerifier: data.zkVerifier
  }, null, 2));
}

main().catch((err) => {
  console.error(`update_project_info failed: ${err.message}`);
  process.exit(1);
});
