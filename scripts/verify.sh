#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPTS_DIR="$ROOT_DIR/scripts"
CONTRACT_DIR="$ROOT_DIR/智能合约/new"
BACKEND_DIR="$ROOT_DIR/codex开发/neutralnet-core"
REPORT_BASE_DIR="$ROOT_DIR/doc/reports/verify"

MODE="full"
CONFIRMATIONS="2"
BUDGET_ETH="0.03"
AUTO_FIX="true"
REDEPLOY_MODE="on-mismatch"
OUT_DIR=""
MAX_FIX_RETRY="3"
MAX_REDEPLOY="1"
EXEC_ENV="online-v6"
CHAIN_NAME="sepolia"
CHAIN_ID_EXPECTED="11155111"
SIGNER_SOURCE="server-env"
A_DIAMOND="0xa9e445287dce9543221bd9c70a4b008502ed4364"
B_DIAMOND="0xa65bb1b4de17f1abafd67cadf298809f6c05fcb7"
EXPECTED_CONTRACT="$B_DIAMOND"
EXPECTED_SELECTOR="0x197d71e6"
EXPECTED_TOPIC0="0x1ee8bdf5e1f0b0883efd7b3aa8355b2d0ff9d3d17a9fe1da7f450388cbc4d826"
EXPECTED_MODE="diamond_submitBatchWithZK"
ALLOW_LEGACY_A="false"
B_RUNTIME_BLS_VERIFIER="0x22b25c8fd916f1d6236b52c2abecda14e3ce5d78"
B_RUNTIME_ZK_VERIFIER="0xa4a933d8e3399f06e27d9941c1b9051c2f346325"
B_RUNTIME_BLS_CODEHASH="0xb2850d4110d296864f8465e8c2ccd5116895a0e3d7cf4ba5da47c1952a617d96"
B_RUNTIME_ZK_CODEHASH="0x378da3876c0cfa1cef8a03b3ff0d50b920d15defd93af6ed4c96340a170746ac"
B_RUNTIME_ATTESTER="0x56f7924e04c21ff2f076fa6513809b8979797a2d"
EXPECTED_BLS_VERIFIER=""
EXPECTED_ZK_VERIFIER=""
EXPECTED_BLS_CODEHASH=""
EXPECTED_ZK_CODEHASH=""
EXPECTED_ATTESTER=""
EXPLORER_BASE_URL="${EXPLORER_BASE_URL:-https://sepolia.etherscan.io}"
BASE_URL="${VERIFY_BASE_URL:-https://v6.residential-agent.com}"
API_PREFIX="${VERIFY_API_PREFIX:-/api}"
SERVICE_NAME="${VERIFY_REMOTE_SERVICE:-token-neutralnet-core.service}"
REMOTE_HOST="${VERIFY_REMOTE_HOST:-154.37.208.72}"
REMOTE_USER="${VERIFY_REMOTE_USER:-root}"
SSH_KEY_DEFAULT_1="/Users/cnyirui/git/key/id_ed25519_154_37_208_72"
SSH_KEY_DEFAULT_2="/Users/cnyirui/key/id_ed25519_154_37_208_72"
CHAIN_VERIFY_RPC_URL="${CHAIN_VERIFY_RPC_URL:-}"

START_TS="$(date -u +%Y%m%dT%H%M%SZ)"
TMP_DIR=""
SSH_KEY=""
HAS_SSH="false"
REMOTE_ENV_CACHE=""
DEPLOY_OR_CONNECT_JSON=""
PREFLIGHT_JSON=""
REPAIR_LOG_JSON=""
E2E_EVIDENCE_JSON=""
VERIFIER_PINNING_JSON=""
PROGRESS_AUDIT_JSON=""
CHECKPOINT_MD=""
TEST_PLAN_MD=""
RISK_GATE_MD=""
ROUND4_JSON=""
CLOSURE_JSON=""
T7_JSON=""
REDEPLOY_RESULT_JSON=""
TOTAL_REDEPLOY_COUNT=0

usage() {
  cat <<'USAGE'
Usage:
  verify.sh [options]

Options:
  --mode preflight|connect|deploy|e2e|full
  --confirmations N
  --budget-eth FLOAT
  --auto-fix true|false
  --redeploy on-mismatch|always|never
  --out /abs/path/to/report-dir
  --max-fix-retry N
  --max-redeploy N
  --expected-contract A|B|0x...
  --expected-selector 0x...
  --expected-topic0 0x...
  --allow-legacy-a true|false
  --expected-bls-verifier 0x...
  --expected-zk-verifier 0x...
  --expected-bls-codehash 0x...
  --expected-zk-codehash 0x...
  --expected-attester 0x...
  --base-url https://...
  --api-prefix /api
  --rpc-url https://...
  --help
USAGE
}

log() {
  printf '[verify][%s] %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$*"
}

abort() {
  log "ERROR: $*"
  exit 1
}

need_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    abort "Missing required command: $1"
  fi
}

sanitize_url() {
  local raw="$1"
  if [[ "$raw" =~ ^(https?://[^/]+/v2/)([^/]+)(.*)$ ]]; then
    printf '%s<redacted>%s\n' "${BASH_REMATCH[1]}" "${BASH_REMATCH[3]}"
  else
    printf '%s\n' "$raw"
  fi
}

resolve_ssh_key() {
  if [[ -f "$SSH_KEY_DEFAULT_1" ]]; then
    SSH_KEY="$SSH_KEY_DEFAULT_1"
  elif [[ -f "$SSH_KEY_DEFAULT_2" ]]; then
    SSH_KEY="$SSH_KEY_DEFAULT_2"
  else
    SSH_KEY=""
  fi
}

ssh_run() {
  local cmd="$1"
  ssh -i "$SSH_KEY" -o StrictHostKeyChecking=accept-new -o ServerAliveInterval=30 -o ServerAliveCountMax=5 "${REMOTE_USER}@${REMOTE_HOST}" "$cmd"
}

can_use_ssh() {
  if [[ -z "$SSH_KEY" ]]; then
    return 1
  fi
  ssh -i "$SSH_KEY" -o BatchMode=yes -o ConnectTimeout=6 -o StrictHostKeyChecking=accept-new "${REMOTE_USER}@${REMOTE_HOST}" "echo ok" >/dev/null 2>&1
}

append_repair_log() {
  local category="$1"
  local action="$2"
  local result="$3"
  local detail="$4"
  node - "$REPAIR_LOG_JSON" "$category" "$action" "$result" "$detail" <<'NODE'
const fs = require("fs");
const [file, category, action, result, detail] = process.argv.slice(2);
let data = [];
if (fs.existsSync(file)) {
  data = JSON.parse(fs.readFileSync(file, "utf8"));
  if (!Array.isArray(data)) data = [];
}
data.push({
  at: new Date().toISOString(),
  category,
  action,
  result,
  detail
});
fs.writeFileSync(file, JSON.stringify(data, null, 2));
NODE
}

load_remote_env_cache() {
  if [[ "$HAS_SSH" != "true" ]]; then
    return 0
  fi
  REMOTE_ENV_CACHE="$TMP_DIR/remote-env.txt"
  ssh_run "systemctl show '$SERVICE_NAME' -p Environment | tr ' ' '\n' | grep '^BLOCKCHAIN_'" >"$REMOTE_ENV_CACHE"
}

get_remote_env_value() {
  local key="$1"
  if [[ -z "$REMOTE_ENV_CACHE" || ! -f "$REMOTE_ENV_CACHE" ]]; then
    printf ''
    return 0
  fi
  awk -F= -v k="$key" '$1==k {sub($1"=","",$0); print $0}' "$REMOTE_ENV_CACHE" | tail -n 1
}

prepare_paths() {
  if [[ -z "$OUT_DIR" ]]; then
    OUT_DIR="$REPORT_BASE_DIR/$START_TS"
  fi
  mkdir -p "$OUT_DIR"
  PREFLIGHT_JSON="$OUT_DIR/preflight.json"
  DEPLOY_OR_CONNECT_JSON="$OUT_DIR/deploy-or-connect.json"
  REPAIR_LOG_JSON="$OUT_DIR/repair-log.json"
  E2E_EVIDENCE_JSON="$OUT_DIR/e2e-evidence.json"
  VERIFIER_PINNING_JSON="$OUT_DIR/verifier-pinning.json"
  PROGRESS_AUDIT_JSON="$OUT_DIR/progress-audit.json"
  CHECKPOINT_MD="$OUT_DIR/checkpoint-final.md"
  TEST_PLAN_MD="$OUT_DIR/test-plan.md"
  RISK_GATE_MD="$OUT_DIR/risk-gate.md"
  T7_JSON="$OUT_DIR/t7-failure-injection.json"
  REDEPLOY_RESULT_JSON="$OUT_DIR/redeploy-result.json"
  printf '[]\n' >"$REPAIR_LOG_JSON"
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --mode)
        MODE="${2:-}"; shift 2 ;;
      --confirmations)
        CONFIRMATIONS="${2:-}"; shift 2 ;;
      --budget-eth)
        BUDGET_ETH="${2:-}"; shift 2 ;;
      --auto-fix)
        AUTO_FIX="${2:-}"; shift 2 ;;
      --redeploy)
        REDEPLOY_MODE="${2:-}"; shift 2 ;;
      --out)
        OUT_DIR="${2:-}"; shift 2 ;;
      --max-fix-retry)
        MAX_FIX_RETRY="${2:-}"; shift 2 ;;
      --max-redeploy)
        MAX_REDEPLOY="${2:-}"; shift 2 ;;
      --expected-contract)
        EXPECTED_CONTRACT="${2:-}"; shift 2 ;;
      --expected-selector)
        EXPECTED_SELECTOR="${2:-}"; shift 2 ;;
      --expected-topic0)
        EXPECTED_TOPIC0="${2:-}"; shift 2 ;;
      --allow-legacy-a)
        ALLOW_LEGACY_A="${2:-}"; shift 2 ;;
      --expected-bls-verifier)
        EXPECTED_BLS_VERIFIER="${2:-}"; shift 2 ;;
      --expected-zk-verifier)
        EXPECTED_ZK_VERIFIER="${2:-}"; shift 2 ;;
      --expected-bls-codehash)
        EXPECTED_BLS_CODEHASH="${2:-}"; shift 2 ;;
      --expected-zk-codehash)
        EXPECTED_ZK_CODEHASH="${2:-}"; shift 2 ;;
      --expected-attester)
        EXPECTED_ATTESTER="${2:-}"; shift 2 ;;
      --base-url)
        BASE_URL="${2:-}"; shift 2 ;;
      --api-prefix)
        API_PREFIX="${2:-}"; shift 2 ;;
      --rpc-url)
        CHAIN_VERIFY_RPC_URL="${2:-}"; shift 2 ;;
      --help|-h)
        usage; exit 0 ;;
      *)
        abort "Unknown argument: $1" ;;
    esac
  done

  case "$MODE" in
    preflight|connect|deploy|e2e|full) ;;
    *) abort "Invalid --mode: $MODE" ;;
  esac
  case "$REDEPLOY_MODE" in
    on-mismatch|always|never) ;;
    *) abort "Invalid --redeploy: $REDEPLOY_MODE" ;;
  esac
  case "$AUTO_FIX" in
    true|false) ;;
    *) abort "Invalid --auto-fix: $AUTO_FIX" ;;
  esac
  case "$ALLOW_LEGACY_A" in
    true|false) ;;
    *) abort "Invalid --allow-legacy-a: $ALLOW_LEGACY_A" ;;
  esac
}

resolve_expected_profile() {
  local selector="$EXPECTED_CONTRACT"
  selector="$(echo "$selector" | tr '[:upper:]' '[:lower:]')"
  case "$selector" in
    a)
      EXPECTED_CONTRACT="$A_DIAMOND" ;;
    b)
      EXPECTED_CONTRACT="$B_DIAMOND" ;;
    *)
      EXPECTED_CONTRACT="$selector" ;;
  esac

  if [[ "$EXPECTED_CONTRACT" == "$A_DIAMOND" && "$ALLOW_LEGACY_A" != "true" ]]; then
    abort "Legacy A diamond is blocked by default. Use --allow-legacy-a true for forensic-only checks."
  fi

  if [[ "$EXPECTED_CONTRACT" == "$B_DIAMOND" ]]; then
    if [[ -z "$EXPECTED_BLS_VERIFIER" ]]; then EXPECTED_BLS_VERIFIER="$B_RUNTIME_BLS_VERIFIER"; fi
    if [[ -z "$EXPECTED_ZK_VERIFIER" ]]; then EXPECTED_ZK_VERIFIER="$B_RUNTIME_ZK_VERIFIER"; fi
    if [[ -z "$EXPECTED_BLS_CODEHASH" ]]; then EXPECTED_BLS_CODEHASH="$B_RUNTIME_BLS_CODEHASH"; fi
    if [[ -z "$EXPECTED_ZK_CODEHASH" ]]; then EXPECTED_ZK_CODEHASH="$B_RUNTIME_ZK_CODEHASH"; fi
    if [[ -z "$EXPECTED_ATTESTER" ]]; then EXPECTED_ATTESTER="$B_RUNTIME_ATTESTER"; fi
  fi

  EXPECTED_BLS_VERIFIER="$(echo "${EXPECTED_BLS_VERIFIER:-}" | tr '[:upper:]' '[:lower:]')"
  EXPECTED_ZK_VERIFIER="$(echo "${EXPECTED_ZK_VERIFIER:-}" | tr '[:upper:]' '[:lower:]')"
  EXPECTED_BLS_CODEHASH="$(echo "${EXPECTED_BLS_CODEHASH:-}" | tr '[:upper:]' '[:lower:]')"
  EXPECTED_ZK_CODEHASH="$(echo "${EXPECTED_ZK_CODEHASH:-}" | tr '[:upper:]' '[:lower:]')"
  EXPECTED_ATTESTER="$(echo "${EXPECTED_ATTESTER:-}" | tr '[:upper:]' '[:lower:]')"
}

write_test_plan() {
  cat >"$TEST_PLAN_MD" <<EOF
# Test Plan

- GeneratedAt: $(date -u +%Y-%m-%dT%H:%M:%SZ)
- Env: $EXEC_ENV
- Chain: $CHAIN_NAME ($CHAIN_ID_EXPECTED)
- Mode: $MODE
- Confirmations: $CONFIRMATIONS
- BudgetCapEth: $BUDGET_ETH
- DeployStrategy: connect-first
- AutoFix: $AUTO_FIX
- RedeployMode: $REDEPLOY_MODE

## Steps
1. Preflight: RPC/chain/fee/nonce/balance/health checks and budget gate.
2. Connect check: code/selector/status/mode/address consistency.
   - includes verifier pinning checks (BLS/ZK address + runtime codehash + attester when configured).
   - blocks legacy A target unless explicitly allowed.
3. Deploy fallback (if needed): Foundry broadcast + online config switch + recheck.
4. Real E2E:
   - single closure path
   - 4-round user regression
   - 9-role commercial closure
   - ABI evidence consistency
   - financial reconciliation
   - failure injection (bad RPC degrade)
5. Failure loop: script/config retry -> optional redeploy -> rerun.
6. Deliverables: evidence JSON, repair log, progress audit, checkpoint report.

## Rollback Strategy
- Config rollback: restore previous systemd env and restart service.
- Address rollback: restore previous BLOCKCHAIN_CONTRACT_ADDRESS and rerun connect check.
- Deploy rollback: keep old contract address as safe fallback if new deploy validation fails.
EOF
}

resolve_rpc_url() {
  if [[ -n "$CHAIN_VERIFY_RPC_URL" ]]; then
    return 0
  fi
  if [[ "$HAS_SSH" != "true" ]]; then
    abort "CHAIN_VERIFY_RPC_URL is required when SSH is unavailable"
  fi
  local rpc
  rpc="$(get_remote_env_value "BLOCKCHAIN_RPC_URL" || true)"
  if [[ -z "$rpc" ]]; then
    abort "Unable to resolve BLOCKCHAIN_RPC_URL from remote environment"
  fi
  CHAIN_VERIFY_RPC_URL="$rpc"
}

run_preflight() {
  log "Preflight: checking RPC, chain, balance, nonce, service health and budget gate"
  resolve_rpc_url
  local status_url="${BASE_URL%/}${API_PREFIX}/v1/blockchain/status"
  local health_url="${BASE_URL%/}${API_PREFIX}/healthz"
  (
    cd "$BACKEND_DIR"
    node - "$PREFLIGHT_JSON" "$CHAIN_VERIFY_RPC_URL" "$CHAIN_ID_EXPECTED" "$BUDGET_ETH" "$CONFIRMATIONS" "$status_url" "$health_url" "$EXPECTED_CONTRACT" "$EXPECTED_MODE" <<'NODE'
const fs = require("fs");
const { JsonRpcProvider, formatEther, parseEther } = require("ethers");

const [
  outFile,
  rpcUrl,
  chainIdExpectedRaw,
  budgetEthRaw,
  confirmationsRaw,
  statusUrl,
  healthUrl,
  expectedContract,
  expectedMode
] = process.argv.slice(2);

const chainIdExpected = Number(chainIdExpectedRaw);
const confirmations = Number(confirmationsRaw);
const budgetWei = parseEther(String(budgetEthRaw));
const now = new Date().toISOString();

function fail(message) {
  throw new Error(message);
}

(async () => {
  const provider = new JsonRpcProvider(rpcUrl);
  const [network, latestBlock, feeData] = await Promise.all([
    provider.getNetwork(),
    provider.getBlockNumber(),
    provider.getFeeData()
  ]);
  const statusRes = await fetch(statusUrl);
  const healthRes = await fetch(healthUrl);
  const statusJson = await statusRes.json();
  const healthText = await healthRes.text();
  const publisherAddress = String(statusJson?.deployment?.publisherAddress ?? "");
  if (!publisherAddress) {
    fail("publisherAddress missing from blockchain status");
  }

  const [balanceWei, nonce] = await Promise.all([
    provider.getBalance(publisherAddress),
    provider.getTransactionCount(publisherAddress, "latest")
  ]);

  const estimatedTxCount = 12n;
  const estimatedGasPerTx = 350000n;
  const maxFee = feeData.maxFeePerGas ?? 0n;
  const estimatedCostWei = estimatedTxCount * estimatedGasPerTx * maxFee;
  const budgetCapHit = estimatedCostWei > budgetWei;
  const balanceInsufficient = balanceWei < estimatedCostWei;
  const chainOk = Number(network.chainId) === chainIdExpected;
  const serviceOk = statusRes.ok && healthRes.ok && healthText.includes("neutralnet-core");
  const statusContract = String(statusJson?.deployment?.contractAddress ?? "").toLowerCase();
  const statusMode = String(statusJson?.deployment?.txPublisher ?? "");

  const checks = {
    rpcReachable: true,
    chainIdExpected: chainIdExpected,
    chainIdActual: Number(network.chainId),
    chainIdMatched: chainOk,
    latestBlock,
    fee: {
      maxFeePerGasWei: maxFee.toString(),
      maxPriorityFeePerGasWei: (feeData.maxPriorityFeePerGas ?? 0n).toString()
    },
    confirmationsPolicy: confirmations,
    publisherAddress,
    nonce,
    balanceEth: formatEther(balanceWei),
    expectedContract: expectedContract.toLowerCase(),
    contractOnStatus: statusContract,
    expectedMode,
    txPublisherMode: statusMode,
    serviceStatusHttpOk: serviceOk,
    estimatedTxCount: Number(estimatedTxCount),
    estimatedGasPerTx: Number(estimatedGasPerTx),
    estimatedCostEth: formatEther(estimatedCostWei),
    budgetCapEth: budgetEthRaw,
    budgetCapHit,
    balanceInsufficient,
    chainEnabled: Boolean(statusJson?.deployment?.chainEnabled),
    rpcReachableFromService: Boolean(statusJson?.deployment?.rpcReachable)
  };

  const destructiveAllowed = !budgetCapHit && !balanceInsufficient && chainOk && serviceOk && checks.chainEnabled && checks.rpcReachableFromService;
  const stopReason = destructiveAllowed ? null : (
    balanceInsufficient
      ? "需要充值/领水: deployer balance is lower than estimated transaction cost"
      : budgetCapHit
        ? "budget cap exceeded by estimated transaction cost"
        : "preflight chain/service checks failed"
  );

  const payload = {
    generatedAt: now,
    stage: "preflight",
    checks,
    destructiveAllowed,
    stopReason
  };
  fs.writeFileSync(outFile, JSON.stringify(payload, null, 2));
})().catch((err) => {
  const payload = {
    generatedAt: now,
    stage: "preflight",
    error: String(err?.message ?? err),
    destructiveAllowed: false,
    stopReason: "preflight execution failed"
  };
  fs.writeFileSync(outFile, JSON.stringify(payload, null, 2));
  process.exit(1);
});
NODE
  )
}

run_connect_check() {
  log "Connect check: validating bytecode, selector routing, vault/params, backend ABI mode"
  local remote_contract remote_mode
  remote_contract="$(get_remote_env_value "BLOCKCHAIN_CONTRACT_ADDRESS" || true)"
  remote_mode="$(get_remote_env_value "BLOCKCHAIN_CONTRACT_MODE" || true)"
  (
    cd "$BACKEND_DIR"
    node - "$DEPLOY_OR_CONNECT_JSON" "$CHAIN_VERIFY_RPC_URL" "$CHAIN_ID_EXPECTED" "$EXPECTED_CONTRACT" "$EXPECTED_SELECTOR" "$EXPECTED_MODE" "$remote_contract" "$remote_mode" "${BASE_URL%/}${API_PREFIX}/v1/blockchain/status" "$EXPECTED_BLS_VERIFIER" "$EXPECTED_ZK_VERIFIER" "$EXPECTED_BLS_CODEHASH" "$EXPECTED_ZK_CODEHASH" "$EXPECTED_ATTESTER" "$VERIFIER_PINNING_JSON" <<'NODE'
const fs = require("fs");
const { JsonRpcProvider, Interface, keccak256 } = require("ethers");
const [
  outFile,
  rpcUrl,
  chainIdExpectedRaw,
  expectedContractRaw,
  expectedSelectorRaw,
  expectedMode,
  remoteContractRaw,
  remoteModeRaw,
  statusUrl,
  expectedBlsVerifierRaw,
  expectedZkVerifierRaw,
  expectedBlsCodehashRaw,
  expectedZkCodehashRaw,
  expectedAttesterRaw,
  pinningOutFile
] = process.argv.slice(2);

const expectedContract = expectedContractRaw.toLowerCase();
const expectedSelector = expectedSelectorRaw.toLowerCase();
const remoteContract = String(remoteContractRaw || "").toLowerCase();
const remoteMode = String(remoteModeRaw || "");
const chainIdExpected = Number(chainIdExpectedRaw);
const expectedBlsVerifier = String(expectedBlsVerifierRaw || "").toLowerCase();
const expectedZkVerifier = String(expectedZkVerifierRaw || "").toLowerCase();
const expectedBlsCodehash = String(expectedBlsCodehashRaw || "").toLowerCase();
const expectedZkCodehash = String(expectedZkCodehashRaw || "").toLowerCase();
const expectedAttester = String(expectedAttesterRaw || "").toLowerCase();
const loupe = new Interface(["function facetAddress(bytes4) view returns (address)"]);
const governance = new Interface([
  "function getVaults() view returns (address bridgeVault, address treasuryVault)",
  "function getParams() view returns (uint8 threshold,uint64 challengeWindow,uint64 forcedInclusionDelay,uint256 minimumStake)"
]);
const attesterIface = new Interface(["function attester() view returns (address)"]);

const APP_STORAGE_BASE = BigInt("0xebaf3214d9da07a9b08f9da99ec4dce9e88c9a7415dd276e3d72b56324a1ca3b");
const SLOT_BLS = toSlotHex(APP_STORAGE_BASE + 17n);
const SLOT_ZK = toSlotHex(APP_STORAGE_BASE + 18n);

function isAddressLike(v) {
  return /^0x[0-9a-fA-F]{40}$/.test(String(v || ""));
}

function toSlotHex(slot) {
  return `0x${slot.toString(16).padStart(64, "0")}`;
}

function addressFromSlotWord(word) {
  const raw = String(word || "");
  if (!/^0x[0-9a-fA-F]{64}$/.test(raw)) {
    return null;
  }
  const addr = `0x${raw.slice(26).toLowerCase()}`;
  return isAddressLike(addr) ? addr : null;
}

async function runtimeCodeHash(provider, contractAddress) {
  if (!isAddressLike(contractAddress)) {
    return null;
  }
  const runtimeCode = await provider.getCode(contractAddress);
  if (!runtimeCode || runtimeCode === "0x") {
    return "0x0";
  }
  return keccak256(runtimeCode).toLowerCase();
}

async function readAttester(provider, contractAddress) {
  if (!isAddressLike(contractAddress)) {
    return null;
  }
  try {
    const raw = await provider.call({
      to: contractAddress,
      data: attesterIface.encodeFunctionData("attester")
    });
    const [attester] = attesterIface.decodeFunctionResult("attester", raw);
    return String(attester).toLowerCase();
  } catch {
    return null;
  }
}

(async () => {
  const provider = new JsonRpcProvider(rpcUrl);
  const [code, network, statusRes, slotBlsRaw, slotZkRaw] = await Promise.all([
    provider.getCode(expectedContract),
    provider.getNetwork(),
    fetch(statusUrl),
    provider.getStorage(expectedContract, SLOT_BLS),
    provider.getStorage(expectedContract, SLOT_ZK)
  ]);
  const statusJson = await statusRes.json();
  const blsVerifierFromSlot = addressFromSlotWord(slotBlsRaw);
  const zkVerifierFromSlot = addressFromSlotWord(slotZkRaw);
  const [blsCodehash, zkCodehash, blsAttester, zkAttester] = await Promise.all([
    runtimeCodeHash(provider, blsVerifierFromSlot),
    runtimeCodeHash(provider, zkVerifierFromSlot),
    readAttester(provider, blsVerifierFromSlot),
    readAttester(provider, zkVerifierFromSlot)
  ]);
  const facetRaw = await provider.call({
    to: expectedContract,
    data: loupe.encodeFunctionData("facetAddress", [expectedSelector])
  });
  const [facetAddress] = loupe.decodeFunctionResult("facetAddress", facetRaw);
  const vaultRaw = await provider.call({
    to: expectedContract,
    data: governance.encodeFunctionData("getVaults")
  });
  const paramsRaw = await provider.call({
    to: expectedContract,
    data: governance.encodeFunctionData("getParams")
  });
  const [bridgeVault, treasuryVault] = governance.decodeFunctionResult("getVaults", vaultRaw);
  const [threshold, challengeWindow, forcedInclusionDelay, minimumStake] =
    governance.decodeFunctionResult("getParams", paramsRaw);

  const checks = {
    chainIdMatched: Number(network.chainId) === chainIdExpected,
    codePresent: typeof code === "string" && code !== "0x",
    selectorFacetPresent: isAddressLike(facetAddress) && String(facetAddress).toLowerCase() !== "0x0000000000000000000000000000000000000000",
    bridgeVaultValid: isAddressLike(bridgeVault),
    treasuryVaultValid: isAddressLike(treasuryVault),
    backendContractMatched: String(statusJson?.deployment?.contractAddress ?? "").toLowerCase() === expectedContract,
    backendChainEnabled: Boolean(statusJson?.deployment?.chainEnabled),
    backendRpcReachable: Boolean(statusJson?.deployment?.rpcReachable),
    remoteContractMatched: remoteContract ? remoteContract === expectedContract : null,
    remoteModeMatched: remoteMode ? remoteMode === expectedMode : null,
    blsVerifierMatched: expectedBlsVerifier ? blsVerifierFromSlot === expectedBlsVerifier : null,
    zkVerifierMatched: expectedZkVerifier ? zkVerifierFromSlot === expectedZkVerifier : null,
    blsCodehashMatched: expectedBlsCodehash ? blsCodehash === expectedBlsCodehash : null,
    zkCodehashMatched: expectedZkCodehash ? zkCodehash === expectedZkCodehash : null,
    blsAttesterMatched: expectedAttester ? blsAttester === expectedAttester : null,
    zkAttesterMatched: expectedAttester ? zkAttester === expectedAttester : null
  };

  const nullSafe = Object.values(checks).every((v) => v === null || v === true);
  const payload = {
    generatedAt: new Date().toISOString(),
    stage: "connect-or-deploy",
    expected: {
      contract: expectedContract,
      selector: expectedSelector,
      mode: expectedMode
    },
    remote: {
      contract: remoteContract || null,
      mode: remoteMode || null
    },
    observed: {
      chainId: Number(network.chainId),
      codeBytes: (code.length - 2) / 2,
      selectorFacet: String(facetAddress),
      vaults: {
        bridgeVault: String(bridgeVault),
        treasuryVault: String(treasuryVault)
      },
      params: {
        threshold: Number(threshold),
        challengeWindow: Number(challengeWindow),
        forcedInclusionDelay: Number(forcedInclusionDelay),
        minimumStake: String(minimumStake)
      },
      verifier: {
        expected: {
          blsVerifier: expectedBlsVerifier || null,
          zkVerifier: expectedZkVerifier || null,
          blsCodehash: expectedBlsCodehash || null,
          zkCodehash: expectedZkCodehash || null,
          attester: expectedAttester || null
        },
        storageSlots: {
          blsSlot: SLOT_BLS,
          blsVerifier: blsVerifierFromSlot,
          zkSlot: SLOT_ZK,
          zkVerifier: zkVerifierFromSlot
        },
        runtime: {
          blsCodehash,
          zkCodehash,
          blsAttester,
          zkAttester
        }
      },
      deployment: statusJson?.deployment ?? null
    },
    checks,
    passed: nullSafe
  };
  const verifierChecks = {
    blsVerifierMatched: checks.blsVerifierMatched,
    zkVerifierMatched: checks.zkVerifierMatched,
    blsCodehashMatched: checks.blsCodehashMatched,
    zkCodehashMatched: checks.zkCodehashMatched,
    blsAttesterMatched: checks.blsAttesterMatched,
    zkAttesterMatched: checks.zkAttesterMatched
  };
  const verifierPassed = Object.values(verifierChecks).every((v) => v === null || v === true);
  const pinningPayload = {
    generatedAt: payload.generatedAt,
    stage: "verifier-pinning",
    expected: payload.observed?.verifier?.expected ?? null,
    observed: {
      storageSlots: payload.observed?.verifier?.storageSlots ?? null,
      runtime: payload.observed?.verifier?.runtime ?? null
    },
    checks: verifierChecks,
    passed: verifierPassed
  };
  fs.writeFileSync(outFile, JSON.stringify(payload, null, 2));
  if (pinningOutFile) {
    fs.writeFileSync(pinningOutFile, JSON.stringify(pinningPayload, null, 2));
  }
  if (!nullSafe) {
    process.exit(2);
  }
})().catch((err) => {
  const payload = {
    generatedAt: new Date().toISOString(),
    stage: "connect-or-deploy",
    passed: false,
    error: String(err?.message ?? err)
  };
  const pinningPayload = {
    generatedAt: new Date().toISOString(),
    stage: "verifier-pinning",
    passed: false,
    error: String(err?.message ?? err)
  };
  fs.writeFileSync(outFile, JSON.stringify(payload, null, 2));
  if (pinningOutFile) {
    fs.writeFileSync(pinningOutFile, JSON.stringify(pinningPayload, null, 2));
  }
  process.exit(2);
});
NODE
  )
}

apply_remote_config_fix() {
  if [[ "$HAS_SSH" != "true" ]]; then
    append_repair_log "config" "remote-config-fix" "skipped" "SSH unavailable"
    return 1
  fi
  local target_contract="$1"
  target_contract="$(echo "$target_contract" | tr '[:upper:]' '[:lower:]')"
  if [[ "$target_contract" == "$A_DIAMOND" && "$ALLOW_LEGACY_A" != "true" ]]; then
    append_repair_log "config" "remote-config-fix" "failed" "legacy A diamond target is blocked by policy"
    return 1
  fi
  log "Auto-fix: applying remote blockchain mode/address alignment"
  ssh_run '
set -euo pipefail
CFG="/etc/systemd/system/token-neutralnet-core.service.d/10-blockchain.conf"
mkdir -p "$(dirname "$CFG")"
[[ -f "$CFG" ]] || printf "[Service]\n" > "$CFG"
cp "$CFG" "${CFG}.bak.$(date +%Y%m%d%H%M%S)"
set_env() {
  local key="$1"
  local value="$2"
  if grep -q "^Environment=${key}=" "$CFG"; then
    sed -i "s#^Environment=${key}=.*#Environment=${key}=${value}#" "$CFG"
  else
    printf "Environment=%s=%s\n" "$key" "$value" >> "$CFG"
  fi
}
set_env BLOCKCHAIN_CONTRACT_MODE "'"$EXPECTED_MODE"'"
set_env BLOCKCHAIN_CONTRACT_ADDRESS "'"$target_contract"'"
set_env BLOCKCHAIN_SOURCE_CHAIN_ID 100
set_env BLOCKCHAIN_ANCHOR_AMOUNT_WEI 0
set_env BLOCKCHAIN_CONFIRMATIONS 1
set_env BLOCKCHAIN_TIMEOUT_MS 120000
systemctl daemon-reload
systemctl restart "'"$SERVICE_NAME"'"
systemctl is-active --quiet "'"$SERVICE_NAME"'"
'
  load_remote_env_cache
  append_repair_log "config" "remote-config-fix" "applied" "remote service aligned to expected mode/address"
}

sync_project_info_md() {
  local sync_log="$OUT_DIR/sync-project-info.log"
  if ! command -v node >/dev/null 2>&1; then
    append_repair_log "metadata" "sync-project-info" "failed" "node command missing"
    return 1
  fi
  if [[ -z "${CHAIN_VERIFY_RPC_URL:-}" ]]; then
    append_repair_log "metadata" "sync-project-info" "failed" "rpc url missing"
    return 1
  fi
  if node "$SCRIPTS_DIR/update_project_info.mjs" --rpc-url "$CHAIN_VERIFY_RPC_URL" >"$sync_log" 2>&1; then
    append_repair_log "metadata" "sync-project-info" "passed" "/Users/cnyirui/git/projects/coin-vpn/智能合约/项目信息测试基础信息.md"
    return 0
  fi
  append_repair_log "metadata" "sync-project-info" "failed" "see $sync_log"
  return 1
}

write_risk_gate() {
  local reason="$1"
  cat >"$RISK_GATE_MD" <<EOF
# Risk Gate

- GeneratedAt: $(date -u +%Y-%m-%dT%H:%M:%SZ)
- Reason: $reason

## Risk Description
- This action may introduce irreversible operational impact on contract address/config.
- For testnet only; no real asset transfer is permitted.

## Alternative
- Keep current deployment and only re-run connect/e2e checks.

## Rollback Plan
1. Restore previous \`BLOCKCHAIN_CONTRACT_ADDRESS\` from service backup.
2. Restart \`$SERVICE_NAME\`.
3. Re-run \`--mode connect\` to ensure recovery.
EOF
}

ensure_risk_gate_file() {
  if [[ ! -f "$RISK_GATE_MD" ]]; then
    write_risk_gate "no destructive redeploy/config mutation was required in this run"
  fi
}

redeploy_contract() {
  if [[ "$TOTAL_REDEPLOY_COUNT" -ge "$MAX_REDEPLOY" ]]; then
    append_repair_log "deploy" "redeploy" "skipped" "max redeploy reached"
    return 1
  fi
  if [[ ! -d "$CONTRACT_DIR" ]]; then
    append_repair_log "deploy" "redeploy" "failed" "contract directory missing"
    return 1
  fi
  if ! command -v forge >/dev/null 2>&1; then
    append_repair_log "deploy" "redeploy" "failed" "forge not installed"
    return 1
  fi

  local missing=()
  for k in DEPLOYER_PK RELAYER_PK_0 RELAYER_PK_1 RELAYER_PK_2 RELAYER_PK_3 RELAYER_PK_4; do
    if [[ -z "${!k:-}" ]]; then
      missing+=("$k")
    fi
  done
  if [[ "${#missing[@]}" -gt 0 ]]; then
    append_repair_log "deploy" "redeploy" "failed" "missing env keys: ${missing[*]}"
    return 1
  fi

  write_risk_gate "redeploy requested by mismatch and auto-fix loop"
  log "Redeploy: running Foundry broadcast (keys are read from env and never printed)"
  local redeploy_log="$OUT_DIR/redeploy.log"
  (
    cd "$CONTRACT_DIR"
    DEPLOYER_PK="${DEPLOYER_PK}" \
    RELAYER_PK_0="${RELAYER_PK_0}" \
    RELAYER_PK_1="${RELAYER_PK_1}" \
    RELAYER_PK_2="${RELAYER_PK_2}" \
    RELAYER_PK_3="${RELAYER_PK_3}" \
    RELAYER_PK_4="${RELAYER_PK_4}" \
    forge script script/DeployAndNestedSmoke.s.sol:DeployAndNestedSmoke \
      --rpc-url "$CHAIN_VERIFY_RPC_URL" \
      --broadcast -vv
  ) >"$redeploy_log" 2>&1

  node - "$REDEPLOY_RESULT_JSON" "$CONTRACT_DIR/broadcast/DeployAndNestedSmoke.s.sol/11155111/run-latest.json" <<'NODE'
const fs = require("fs");
const [outFile, runLatestPath] = process.argv.slice(2);
const raw = JSON.parse(fs.readFileSync(runLatestPath, "utf8"));
const createDiamond = (raw.transactions || []).find((t) => t.transactionType === "CREATE" && t.contractName === "Diamond");
if (!createDiamond || !createDiamond.contractAddress) {
  throw new Error("failed to parse Diamond address from run-latest.json");
}
const payload = {
  generatedAt: new Date().toISOString(),
  action: "redeploy",
  contractAddress: createDiamond.contractAddress,
  txHash: createDiamond.hash ?? null,
  blockNumber: createDiamond.receipt?.blockNumber ?? null,
  broadcastPath: runLatestPath
};
fs.writeFileSync(outFile, JSON.stringify(payload, null, 2));
NODE

  EXPECTED_CONTRACT="$(node -e "const fs=require('fs');const j=JSON.parse(fs.readFileSync(process.argv[1],'utf8'));process.stdout.write(j.contractAddress);" "$REDEPLOY_RESULT_JSON")"
  TOTAL_REDEPLOY_COUNT=$((TOTAL_REDEPLOY_COUNT + 1))
  append_repair_log "deploy" "redeploy" "applied" "new contract ${EXPECTED_CONTRACT}"
  apply_remote_config_fix "$EXPECTED_CONTRACT"
  sync_project_info_md || true
}

run_4round_regression() {
  local run_log="$OUT_DIR/4round.log"
  log "E2E: running 4-round real-chain regression"
  if ! (
    cd "$ROOT_DIR"
    REGRESSION_BASE_URL="$BASE_URL" \
    REGRESSION_API_BASE_URL="$BASE_URL" \
    REGRESSION_API_PREFIX="$API_PREFIX" \
    REQUIRE_CHAIN_ANCHOR="true" \
    CHAIN_VERIFY_RPC_URL="$CHAIN_VERIFY_RPC_URL" \
    CHAIN_EXPECT_TO="$EXPECTED_CONTRACT" \
    CHAIN_EXPECT_SELECTOR="$EXPECTED_SELECTOR" \
    CHAIN_EXPECT_FIRST_TOPIC="$EXPECTED_TOPIC0" \
    REGRESSION_REPORT_TAG="verify-${START_TS}" \
    node scripts/run_v6_4round_regression.mjs
  ) >"$run_log" 2>&1; then
    append_repair_log "e2e" "4round" "failed" "see $run_log"
    return 1
  fi
  ROUND4_JSON="$(sed -n 's/^Report JSON: //p' "$run_log" | tail -n 1)"
  if [[ -z "$ROUND4_JSON" || ! -f "$ROUND4_JSON" ]]; then
    append_repair_log "e2e" "4round" "failed" "report json not found"
    return 1
  fi
  append_repair_log "e2e" "4round" "passed" "$ROUND4_JSON"
}

run_commercial_closure() {
  local run_log="$OUT_DIR/commercial.log"
  log "E2E: running commercial role closure regression"
  if ! (
    cd "$ROOT_DIR"
    CLOSURE_BASE_URL="$BASE_URL" \
    CLOSURE_API_BASE_URL="$BASE_URL" \
    CLOSURE_API_PREFIX="$API_PREFIX" \
    REQUIRE_CHAIN_ANCHOR="true" \
    CHAIN_VERIFY_RPC_URL="$CHAIN_VERIFY_RPC_URL" \
    CHAIN_EXPECT_TO="$EXPECTED_CONTRACT" \
    CHAIN_EXPECT_SELECTOR="$EXPECTED_SELECTOR" \
    CHAIN_EXPECT_FIRST_TOPIC="$EXPECTED_TOPIC0" \
    CLOSURE_REPORT_TAG="verify-${START_TS}" \
    node scripts/run_v6_commercial_closure.mjs
  ) >"$run_log" 2>&1; then
    append_repair_log "e2e" "commercial" "failed" "see $run_log"
    return 1
  fi
  CLOSURE_JSON="$(sed -n 's/^Report JSON: //p' "$run_log" | tail -n 1)"
  if [[ -z "$CLOSURE_JSON" || ! -f "$CLOSURE_JSON" ]]; then
    append_repair_log "e2e" "commercial" "failed" "report json not found"
    return 1
  fi
  append_repair_log "e2e" "commercial" "passed" "$CLOSURE_JSON"
}

run_failure_injection() {
  log "E2E: running bad-RPC failure injection"
  local tmp_case_dir
  tmp_case_dir="$(mktemp -d "$TMP_DIR/t7-XXXXXX")"
  local port="3111"
  local pid_file="$tmp_case_dir/pid"
  local server_log="$tmp_case_dir/server.log"
  local pid=""

  (
    cd "$BACKEND_DIR"
    PORT="$port" STORE_BACKEND=file NEUTRALNET_DATA_DIR="$tmp_case_dir/data" \
    BLOCKCHAIN_ENABLED=true BLOCKCHAIN_NETWORK=ethereum-sepolia BLOCKCHAIN_DEPLOY_STAGE=testing \
    BLOCKCHAIN_RPC_URL="http://127.0.0.1:9" \
    BLOCKCHAIN_PRIVATE_KEY="0x1111111111111111111111111111111111111111111111111111111111111111" \
    BLOCKCHAIN_CONTRACT_MODE="$EXPECTED_MODE" \
    BLOCKCHAIN_CONTRACT_ADDRESS="$EXPECTED_CONTRACT" \
    BLOCKCHAIN_SOURCE_CHAIN_ID=100 BLOCKCHAIN_ANCHOR_AMOUNT_WEI=0 \
    npm run dev >"$server_log" 2>&1 &
    echo $! >"$pid_file"
  )

  if [[ -f "$pid_file" ]]; then
    pid="$(cat "$pid_file" || true)"
  fi
  cleanup_t7() {
    if [[ -n "${pid:-}" ]]; then
      kill "${pid:-}" >/dev/null 2>&1 || true
      wait "${pid:-}" >/dev/null 2>&1 || true
    fi
  }
  trap cleanup_t7 RETURN

  local up="false"
  for _ in $(seq 1 30); do
    if curl -sSf "http://127.0.0.1:${port}/healthz" >/dev/null 2>&1; then
      up="true"
      break
    fi
    sleep 1
  done
  if [[ "$up" != "true" ]]; then
    append_repair_log "e2e" "failure-injection" "failed" "local test service did not boot"
    return 1
  fi

  local resp session_id anchor_payload
  resp="$(curl -sS -X POST "http://127.0.0.1:${port}/v1/demo/run" \
    -H 'content-type: application/json' \
    -d '{"clientId":"verify-badrpc","region":"us-east","maxCandidates":2,"needsResidential":true,"needsSha":true,"budgetNc":100,"unitPriceNc":10,"invokeUnits":2,"payload":{"scenario":"verify-bad-rpc"}}')"
  session_id="$(printf '%s' "$resp" | node -e 'let s="";process.stdin.on("data",d=>s+=d);process.stdin.on("end",()=>{const j=JSON.parse(s);process.stdout.write(j.close.session.id);});')"
  anchor_payload="$(curl -sS "http://127.0.0.1:${port}/v1/blockchain/anchors?sessionId=${session_id}&limit=5")"
  node - "$T7_JSON" "$resp" "$anchor_payload" <<'NODE'
const fs = require("fs");
const [outFile, closeRespRaw, anchorsRaw] = process.argv.slice(2);
const closeResp = JSON.parse(closeRespRaw);
const anchors = JSON.parse(anchorsRaw);
const a = (anchors.anchors || [])[0] || null;
const payload = {
  generatedAt: new Date().toISOString(),
  stage: "failure-injection",
  closeChainAnchor: {
    status: closeResp.close?.chainAnchor?.status ?? null,
    error: closeResp.close?.chainAnchor?.error ?? null,
    txHash: closeResp.close?.chainAnchor?.txHash ?? null
  },
  anchorQuery: {
    status: a?.status ?? null,
    error: a?.error ?? null,
    txHash: a?.txHash ?? null
  }
};
fs.writeFileSync(outFile, JSON.stringify(payload, null, 2));
NODE
  append_repair_log "e2e" "failure-injection" "passed" "$T7_JSON"
}

build_e2e_evidence() {
  log "Building e2e evidence artifact"
  node - "$E2E_EVIDENCE_JSON" "$ROUND4_JSON" "$CLOSURE_JSON" "$T7_JSON" "$EXPLORER_BASE_URL" <<'NODE'
const fs = require("fs");
const [outFile, round4Path, closurePath, t7Path, explorerBase] = process.argv.slice(2);
const safeReadJson = (path, fallback) => {
  if (!path || !fs.existsSync(path)) return fallback;
  return JSON.parse(fs.readFileSync(path, "utf8"));
};

const round4 = safeReadJson(round4Path, {
  generatedAt: new Date().toISOString(),
  rounds: [],
  summary: { passedRounds: 0, failedRounds: 0 },
  missingSource: true
});
const closure = safeReadJson(closurePath, {
  generatedAt: new Date().toISOString(),
  results: {
    roleChecks: [],
    personas: [],
    finance: { summary: null }
  },
  missingSource: true
});
const t7 = safeReadJson(t7Path, {
  generatedAt: new Date().toISOString(),
  missingSource: true,
  closeChainAnchor: { status: null, error: null, txHash: null },
  anchorQuery: { status: null, error: null, txHash: null }
});

function txEvidence(entry) {
  if (!entry) return null;
  const txHash = entry.chainAnchorTxHash || entry.txHash || null;
  return {
    txHash,
    blockNumber: entry.chainAnchorBlockNumber || null,
    selector: entry.rpcReceipt?.inputSelector || null,
    firstTopic: entry.rpcReceipt?.firstTopic || null,
    digestLinked: entry.rpcReceipt?.digestLinked ?? null,
    explorerUrl: txHash ? `${explorerBase.replace(/\/+$/, "")}/tx/${txHash}` : null
  };
}

const fourRounds = (round4.rounds || []).map((r) => ({
  name: r.name,
  status: r.status,
  evidence: txEvidence(r.detail || {})
}));
const personas = (closure.results?.personas || []).map((p) => ({
  persona: p.persona,
  sessionId: p.sessionId,
  anchorStatus: p.chainAnchorStatus,
  evidence: txEvidence(p)
}));

const payload = {
  generatedAt: new Date().toISOString(),
  cases: [
    {
      id: "C1",
      name: "single closure path",
      passed: fourRounds.length > 0 && fourRounds[0].status === "passed",
      evidence: fourRounds[0] || null
    },
    {
      id: "C2",
      name: "4-round user regression",
      passed: Number(round4.summary?.passedRounds || 0) === 4 && Number(round4.summary?.failedRounds || 0) === 0,
      evidence: fourRounds
    },
    {
      id: "C3",
      name: "9-role commercial closure",
      passed: (closure.results?.roleChecks || []).length === 9 && (closure.results?.roleChecks || []).every((x) => x.status === "passed"),
      evidence: {
        roles: closure.results?.roleChecks || [],
        personas
      }
    },
    {
      id: "C4",
      name: "ABI consistency (to/selector/topic/digest)",
      passed: [...fourRounds, ...personas].every((x) => {
        const e = x.evidence;
        return e && e.selector === "0x197d71e6" && !!e.firstTopic && e.digestLinked === true;
      }),
      evidence: { fourRounds, personas }
    },
    {
      id: "C5",
      name: "financial reconciliation",
      passed: Number(closure.results?.finance?.summary?.usageNc ?? NaN) === Number(closure.results?.finance?.summary?.settledNc ?? NaN),
      evidence: closure.results?.finance?.summary || null
    },
    {
      id: "C6",
      name: "failure injection degrade path",
      passed: t7.closeChainAnchor?.status === "failed" && t7.anchorQuery?.status === "failed",
      evidence: t7
    }
  ],
  sourceReports: {
    round4Path: round4Path || null,
    round4Exists: Boolean(round4Path && fs.existsSync(round4Path)),
    closurePath: closurePath || null,
    closureExists: Boolean(closurePath && fs.existsSync(closurePath)),
    t7Path: t7Path || null,
    t7Exists: Boolean(t7Path && fs.existsSync(t7Path))
  }
};

fs.writeFileSync(outFile, JSON.stringify(payload, null, 2));
NODE
}

build_progress_audit() {
  log "Building DoD progress audit"
  node - "$PROGRESS_AUDIT_JSON" "$PREFLIGHT_JSON" "$DEPLOY_OR_CONNECT_JSON" "$E2E_EVIDENCE_JSON" "$REPAIR_LOG_JSON" "$CHECKPOINT_MD" "$SCRIPTS_DIR/verify.sh" <<'NODE'
const fs = require("fs");
const [outFile, preflightPath, connectPath, e2ePath, repairPath, checkpointPath, verifyPath] = process.argv.slice(2);
const preflight = JSON.parse(fs.readFileSync(preflightPath, "utf8"));
const connect = JSON.parse(fs.readFileSync(connectPath, "utf8"));
const e2e = fs.existsSync(e2ePath)
  ? JSON.parse(fs.readFileSync(e2ePath, "utf8"))
  : { generatedAt: new Date().toISOString(), skipped: true, cases: [] };
const repair = fs.existsSync(repairPath)
  ? JSON.parse(fs.readFileSync(repairPath, "utf8"))
  : [];

const d1 = Boolean(connect.passed);
const d2 = Array.isArray(e2e.cases) && e2e.cases.length >= 6 && e2e.cases.every((c) => c.passed === true);
const d3 = (e2e.cases || []).every((c) => {
  if (!c.evidence) return false;
  if (c.id === "C5" || c.id === "C6") return true;
  const flat = JSON.stringify(c.evidence);
  return flat.includes("txHash") || flat.includes("explorerUrl");
});
const d4 = (e2e.cases || []).find((c) => c.id === "C6")?.passed === true;
const d5 = fs.existsSync(verifyPath) && (fs.statSync(verifyPath).mode & 0o111) !== 0;
const d6 = d1 && d2 && d3 && d4 && d5;

const dod = [
  { id: "DoD1", name: "deploy/connect success and init state", passed: d1 },
  { id: "DoD2", name: ">=5 real-chain e2e flows passed", passed: d2 },
  { id: "DoD3", name: "per-case on-chain evidence complete", passed: d3 },
  { id: "DoD4", name: "failure loop validated (diagnose/fix/retest)", passed: d4 },
  { id: "DoD5", name: "one-click verify entry exists", passed: d5 },
  { id: "DoD6", name: "checkpoint + progress audit complete", passed: d6 }
];

const payload = {
  generatedAt: new Date().toISOString(),
  preflight: {
    destructiveAllowed: preflight.destructiveAllowed,
    stopReason: preflight.stopReason
  },
  dod,
  repairs: repair,
  allPassed: dod.every((x) => x.passed === true)
};
fs.writeFileSync(outFile, JSON.stringify(payload, null, 2));
NODE
}

write_checkpoint_report() {
  local all_passed
  all_passed="$(node -e "const fs=require('fs');const j=JSON.parse(fs.readFileSync(process.argv[1],'utf8'));process.stdout.write(String(j.allPassed));" "$PROGRESS_AUDIT_JSON")"
  cat >"$CHECKPOINT_MD" <<EOF
# Checkpoint Report (Final)

- GeneratedAt: $(date -u +%Y-%m-%dT%H:%M:%SZ)
- Env: $EXEC_ENV
- Chain: $CHAIN_NAME ($CHAIN_ID_EXPECTED)
- ExpectedContract: $EXPECTED_CONTRACT
- ExpectedSelector: $EXPECTED_SELECTOR
- ExpectedTopic0: $EXPECTED_TOPIC0
- ExpectedBLSVerifier: ${EXPECTED_BLS_VERIFIER:-N/A}
- ExpectedZKVerifier: ${EXPECTED_ZK_VERIFIER:-N/A}
- ExpectedBLSCodehash: ${EXPECTED_BLS_CODEHASH:-N/A}
- ExpectedZKCodehash: ${EXPECTED_ZK_CODEHASH:-N/A}
- ExpectedAttester: ${EXPECTED_ATTESTER:-N/A}
- BudgetCapEth: $BUDGET_ETH
- Confirmations: $CONFIRMATIONS
- Result: $all_passed

## Artifacts
- preflight: $PREFLIGHT_JSON
- test plan: $TEST_PLAN_MD
- deploy/connect: $DEPLOY_OR_CONNECT_JSON
- verifier pinning: $VERIFIER_PINNING_JSON
- e2e evidence: $E2E_EVIDENCE_JSON
- repair log: $REPAIR_LOG_JSON
- progress audit: $PROGRESS_AUDIT_JSON
- risk gate: $RISK_GATE_MD
- 4-round report: ${ROUND4_JSON:-N/A}
- commercial report: ${CLOSURE_JSON:-N/A}
- failure injection: $T7_JSON
- redeploy result: $REDEPLOY_RESULT_JSON

## Verification Commands
1. \`bash scripts/verify.sh --mode preflight\`
2. \`bash scripts/verify.sh --mode connect\`
3. \`bash scripts/verify.sh --mode full\`

## Rollback Notes
1. Restore previous \`BLOCKCHAIN_CONTRACT_ADDRESS\` from service backup file.
2. Keep \`BLOCKCHAIN_CONTRACT_MODE=$EXPECTED_MODE\`.
3. Restart service: \`systemctl restart $SERVICE_NAME\`.
4. Recheck: \`GET ${BASE_URL%/}${API_PREFIX}/v1/blockchain/status\`.
EOF
}

should_run_connect() {
  [[ "$MODE" == "connect" || "$MODE" == "deploy" || "$MODE" == "e2e" || "$MODE" == "full" ]]
}

should_run_e2e() {
  [[ "$MODE" == "e2e" || "$MODE" == "full" ]]
}

should_allow_deploy() {
  [[ "$MODE" == "deploy" || "$MODE" == "full" || "$MODE" == "e2e" ]]
}

attempt_connect_with_fix() {
  local ok="false"
  if run_connect_check; then
    ok="true"
  else
    append_repair_log "connect" "initial-check" "failed" "connect mismatch detected"
  fi
  if [[ "$ok" == "true" ]]; then
    return 0
  fi

  if [[ "$AUTO_FIX" == "true" ]]; then
    if apply_remote_config_fix "$EXPECTED_CONTRACT"; then
      if run_connect_check; then
        append_repair_log "connect" "post-config-fix" "passed" "connect check recovered"
        return 0
      fi
      append_repair_log "connect" "post-config-fix" "failed" "still mismatch after config fix"
    fi
  fi

  if should_allow_deploy && [[ "$REDEPLOY_MODE" != "never" ]]; then
    if redeploy_contract; then
      if run_connect_check; then
        append_repair_log "connect" "post-redeploy" "passed" "connect check recovered after redeploy"
        return 0
      fi
      append_repair_log "connect" "post-redeploy" "failed" "still mismatch after redeploy"
    fi
  fi
  return 1
}

run_e2e_once() {
  local failed=0
  run_4round_regression || failed=1
  run_commercial_closure || failed=1
  run_failure_injection || failed=1
  build_e2e_evidence || failed=1
  return "$failed"
}

attempt_e2e_with_fix_loop() {
  local attempt=0
  while true; do
    if run_e2e_once; then
      append_repair_log "e2e" "run" "passed" "attempt=$attempt"
      return 0
    fi
    append_repair_log "e2e" "run" "failed" "attempt=$attempt"

    if [[ "$AUTO_FIX" != "true" ]]; then
      return 1
    fi
    if [[ "$attempt" -ge "$MAX_FIX_RETRY" ]]; then
      return 1
    fi

    if apply_remote_config_fix "$EXPECTED_CONTRACT"; then
      :
    fi
    if should_allow_deploy && [[ "$REDEPLOY_MODE" != "never" ]] && [[ "$TOTAL_REDEPLOY_COUNT" -lt "$MAX_REDEPLOY" ]]; then
      if [[ "$REDEPLOY_MODE" == "always" ]]; then
        redeploy_contract || true
      fi
    fi
    attempt=$((attempt + 1))
  done
}

main() {
  parse_args "$@"
  resolve_expected_profile
  need_cmd node
  need_cmd curl
  need_cmd sed
  need_cmd awk

  TMP_DIR="$(mktemp -d "/tmp/verify-truechain-XXXXXX")"
  trap 'rm -rf "$TMP_DIR"' EXIT

  resolve_ssh_key
  if can_use_ssh; then
    HAS_SSH="true"
  fi
  prepare_paths
  load_remote_env_cache || true

  log "Execution started: mode=$MODE base_url=$BASE_URL out_dir=$OUT_DIR"
  log "Expected target: $EXPECTED_CONTRACT (allow_legacy_a=$ALLOW_LEGACY_A)"
  if [[ -n "${EXPECTED_BLS_VERIFIER:-}" || -n "${EXPECTED_ZK_VERIFIER:-}" ]]; then
    log "Verifier pinning: bls=$EXPECTED_BLS_VERIFIER zk=$EXPECTED_ZK_VERIFIER blsCodehash=$EXPECTED_BLS_CODEHASH zkCodehash=$EXPECTED_ZK_CODEHASH attester=$EXPECTED_ATTESTER"
  fi
  log "RPC source: $(sanitize_url "$CHAIN_VERIFY_RPC_URL") (resolved later if empty)"
  write_test_plan
  run_preflight

  local destructive_allowed
  destructive_allowed="$(node -e "const fs=require('fs');const j=JSON.parse(fs.readFileSync(process.argv[1],'utf8'));process.stdout.write(String(Boolean(j.destructiveAllowed)));" "$PREFLIGHT_JSON")"
  if [[ "$destructive_allowed" != "true" && "$MODE" != "preflight" && "$MODE" != "connect" ]]; then
    append_repair_log "preflight" "gate" "blocked" "destructive operation blocked by budget/balance/service gate"
    if [[ ! -f "$E2E_EVIDENCE_JSON" ]]; then
      printf '{"generatedAt":"%s","skipped":true,"cases":[]}\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >"$E2E_EVIDENCE_JSON"
    fi
    ensure_risk_gate_file
    build_progress_audit || true
    write_checkpoint_report
    abort "Preflight gate failed: destructive operations blocked. See $PREFLIGHT_JSON"
  fi

  if should_run_connect; then
    if ! attempt_connect_with_fix; then
      if [[ ! -f "$E2E_EVIDENCE_JSON" ]]; then
        printf '{"generatedAt":"%s","skipped":true,"cases":[]}\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >"$E2E_EVIDENCE_JSON"
      fi
      if [[ ! -f "$T7_JSON" ]]; then
        printf '{"generatedAt":"%s","skipped":true}\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >"$T7_JSON"
      fi
      if [[ ! -f "$REDEPLOY_RESULT_JSON" ]]; then
        printf '{"generatedAt":"%s","skipped":true}\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >"$REDEPLOY_RESULT_JSON"
      fi
      ensure_risk_gate_file
      build_progress_audit || true
      write_checkpoint_report
      abort "Connect/deploy stage failed. See $DEPLOY_OR_CONNECT_JSON"
    fi
  fi

  if should_run_e2e; then
    if ! attempt_e2e_with_fix_loop; then
      if [[ ! -f "$E2E_EVIDENCE_JSON" ]]; then
        printf '{"generatedAt":"%s","skipped":true,"cases":[]}\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >"$E2E_EVIDENCE_JSON"
      fi
      if [[ ! -f "$T7_JSON" ]]; then
        printf '{"generatedAt":"%s","skipped":true}\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >"$T7_JSON"
      fi
      if [[ ! -f "$REDEPLOY_RESULT_JSON" ]]; then
        printf '{"generatedAt":"%s","skipped":true}\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >"$REDEPLOY_RESULT_JSON"
      fi
      ensure_risk_gate_file
      build_progress_audit || true
      write_checkpoint_report
      abort "E2E stage failed after fix loop. See $REPAIR_LOG_JSON"
    fi
  fi

  sync_project_info_md || true

  if [[ "$MODE" == "preflight" && ! -f "$DEPLOY_OR_CONNECT_JSON" ]]; then
    printf '{"generatedAt":"%s","stage":"connect-or-deploy","passed":null,"skipped":true}\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >"$DEPLOY_OR_CONNECT_JSON"
  fi
  if [[ ! -f "$VERIFIER_PINNING_JSON" ]]; then
    printf '{"generatedAt":"%s","stage":"verifier-pinning","passed":null,"skipped":true}\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >"$VERIFIER_PINNING_JSON"
  fi
  if [[ ! -f "$E2E_EVIDENCE_JSON" ]]; then
    printf '{"generatedAt":"%s","skipped":true,"cases":[]}\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >"$E2E_EVIDENCE_JSON"
  fi
  if [[ ! -f "$T7_JSON" ]]; then
    printf '{"generatedAt":"%s","skipped":true}\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >"$T7_JSON"
  fi
  if [[ ! -f "$REDEPLOY_RESULT_JSON" ]]; then
    printf '{"generatedAt":"%s","skipped":true}\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >"$REDEPLOY_RESULT_JSON"
  fi
  ensure_risk_gate_file

  build_progress_audit
  write_checkpoint_report

  local all_passed
  all_passed="$(node -e "const fs=require('fs');const j=JSON.parse(fs.readFileSync(process.argv[1],'utf8'));process.stdout.write(String(j.allPassed));" "$PROGRESS_AUDIT_JSON")"
  log "Artifacts ready:"
  log "  $PREFLIGHT_JSON"
  log "  $DEPLOY_OR_CONNECT_JSON"
  log "  $VERIFIER_PINNING_JSON"
  log "  $E2E_EVIDENCE_JSON"
  log "  $REPAIR_LOG_JSON"
  log "  $PROGRESS_AUDIT_JSON"
  log "  $CHECKPOINT_MD"

  if [[ "$MODE" == "preflight" ]]; then
    log "Preflight mode completed"
    exit 0
  fi
  if [[ "$MODE" == "connect" || "$MODE" == "deploy" ]]; then
    local connect_passed
    connect_passed="$(node -e "const fs=require('fs');const j=JSON.parse(fs.readFileSync(process.argv[1],'utf8'));process.stdout.write(String(j.passed===true));" "$DEPLOY_OR_CONNECT_JSON")"
    if [[ "$connect_passed" == "true" ]]; then
      log "Connect/deploy mode completed"
      exit 0
    fi
    abort "Connect/deploy mode failed. See $DEPLOY_OR_CONNECT_JSON"
  fi
  if [[ "$all_passed" == "true" ]]; then
    log "DoD all passed"
    exit 0
  fi
  abort "DoD not fully passed. See $PROGRESS_AUDIT_JSON"
}

main "$@"
