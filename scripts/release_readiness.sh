#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONTRACT_DIR="$ROOT_DIR/智能合约/new"
CORE_DIR="$ROOT_DIR/codex开发/neutralnet-core"
OUT_ROOT="$ROOT_DIR/doc/reports/release-readiness"

STAGE="all" # all|p0-1|p0-2|p0-3|p0-4|p1-all
SESSION_ID="${SESSION_ID:-release-readiness-$(date -u +%Y%m%dT%H%M%SZ)}"
RPC_URL="${TESTNET_RPC_URL:-${CHAIN_VERIFY_RPC_URL:-}}"
MAINNET_RPC_URL="${MAINNET_RPC_URL:-${ETH_MAINNET_RPC_URL:-}}"
BASE_URL="${VERIFY_BASE_URL:-https://v6.residential-agent.com}"
API_PREFIX="${VERIFY_API_PREFIX:-/api}"
MINIMUM_STAKE_REQUIRED_WEI="${MINIMUM_STAKE_REQUIRED_WEI:-50000000000000000000}"
SERVER_HOST="${SERVER_HOST:-154.37.208.72}"
SERVER_USER="${SERVER_USER:-root}"
SERVER_KEY_PATH="${SERVER_KEY_PATH:-/Users/cnyirui/git/key/id_ed25519_154_37_208_72}"
SERVER_SERVICE="${SERVER_SERVICE:-token-neutralnet-core.service}"

B_DIAMOND="0xa65bb1b4de17f1abafd67cadf298809f6c05fcb7"
B_BLS="0x22b25c8fd916f1D6236b52C2AbECDa14E3ce5d78"
B_ZK="0xa4A933d8e3399f06E27d9941c1B9051C2f346325"
B_BLS_CODEHASH="0xb2850d4110d296864f8465e8c2ccd5116895a0e3d7cf4ba5da47c1952a617d96"
B_ZK_CODEHASH="0x378da3876c0cfa1cef8a03b3ff0d50b920d15defd93af6ed4c96340a170746ac"
B_ATTESTER="0x56F7924e04C21ff2f076fA6513809B8979797a2D"

OUT_DIR=""
STEPS_TSV=""

usage() {
  cat <<'USAGE'
Usage:
  release_readiness.sh [options]

Options:
  --stage <all|p0-1|p0-2|p0-3|p0-4|p1-all>
  --session-id <id>
  --rpc-url <url>
  --mainnet-rpc-url <url>
  --base-url <url>
  --api-prefix <path>
  --minimum-stake-required-wei <uint256>
  -h, --help
USAGE
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --stage)
        STAGE="${2:-}"; shift 2 ;;
      --session-id)
        SESSION_ID="${2:-}"; shift 2 ;;
      --rpc-url)
        RPC_URL="${2:-}"; shift 2 ;;
      --mainnet-rpc-url)
        MAINNET_RPC_URL="${2:-}"; shift 2 ;;
      --base-url)
        BASE_URL="${2:-}"; shift 2 ;;
      --api-prefix)
        API_PREFIX="${2:-}"; shift 2 ;;
      --minimum-stake-required-wei)
        MINIMUM_STAKE_REQUIRED_WEI="${2:-}"; shift 2 ;;
      -h|--help)
        usage; exit 0 ;;
      *)
        echo "Unknown arg: $1" >&2
        exit 2 ;;
    esac
  done

  case "$STAGE" in
    all|p0-1|p0-2|p0-3|p0-4|p1-all) ;;
    *)
      echo "Invalid --stage: $STAGE" >&2
      exit 2 ;;
  esac
}

need_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "missing command: $1" >&2
    exit 2
  fi
}

ensure_rpc_url() {
  if [[ -n "$RPC_URL" ]]; then
    return 0
  fi
  local env_file="$CONTRACT_DIR/.env.sepolia.verifiers"
  if [[ -f "$env_file" ]]; then
    RPC_URL="$(awk -F= '/^RPC_URL=/{print substr($0,index($0,"=")+1)}' "$env_file" | tail -n1)"
  fi
}

ensure_mainnet_rpc_url() {
  if [[ -n "$MAINNET_RPC_URL" ]]; then
    return 0
  fi
  MAINNET_RPC_URL="https://cloudflare-eth.com"
}

init_output() {
  OUT_DIR="$OUT_ROOT/$SESSION_ID"
  mkdir -p "$OUT_DIR" "$OUT_DIR/logs" "$OUT_DIR/p0-1" "$OUT_DIR/p0-2" "$OUT_DIR/p0-3" "$OUT_DIR/p0-4" "$OUT_DIR/p1-all"
  STEPS_TSV="$OUT_DIR/steps.tsv"
  : > "$STEPS_TSV"
}

run_step() {
  local name="$1"
  shift
  local cmd="$*"
  local log_file="$OUT_DIR/logs/${name}.log"
  local start end duration code status
  start="$(date +%s)"
  set +e
  bash -lc "$cmd" >"$log_file" 2>&1
  code="$?"
  set -e
  end="$(date +%s)"
  duration="$((end - start))"
  status="PASS"
  if [[ "$code" -ne 0 ]]; then
    status="FAIL"
  fi
  printf '%s\t%s\t%s\t%s\t%s\n' "$name" "$status" "$code" "$duration" "$log_file" >> "$STEPS_TSV"
  return 0
}

step_status() {
  local name="$1"
  awk -F'\t' -v n="$name" '$1==n{print $2}' "$STEPS_TSV" | tail -n1
}

write_baseline() {
  jq -n \
    --arg generatedAt "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    --arg sessionId "$SESSION_ID" \
    --arg gitHead "$(git -C "$ROOT_DIR" rev-parse HEAD 2>/dev/null || true)" \
    --arg forgeVersion "$(forge --version 2>/dev/null | head -n1 || true)" \
    --arg castVersion "$(cast --version 2>/dev/null | head -n1 || true)" \
    --arg nodeVersion "$(node -v 2>/dev/null || true)" \
    --arg npmVersion "$(npm -v 2>/dev/null || true)" \
    --arg rpcMasked "${RPC_URL%%/*}/<redacted>" \
    '{
      generatedAt: $generatedAt,
      sessionId: $sessionId,
      baselineCommitHash: (if $gitHead=="" then null else $gitHead end),
      tools: {
        forge: $forgeVersion,
        cast: $castVersion,
        node: $nodeVersion,
        npm: $npmVersion
      },
      rpc: (if $rpcMasked=="/<redacted>" then null else $rpcMasked end)
    }' > "$OUT_DIR/baseline.json"
}

run_p0_1() {
  run_step p0_1_vitest "cd '$CORE_DIR' && npm run test -- tests/unit/legacyDiamondGuard.test.ts tests/unit/productionSigningPolicy.test.ts"
  run_step p0_1_typecheck "cd '$CORE_DIR' && npm run typecheck"
  run_step p0_1_policy_static_check "
    cd '$CORE_DIR' && \
    rg -n 'BLOCKCHAIN_PRIVATE_KEY is forbidden|BLOCKCHAIN_DIAMOND_SIGNER_CMD is forbidden|DIAMOND_SIGNER_URL is required in production-like mode|DIAMOND_SIGNER_TOKEN is required in production-like mode' src/services/blockchain/evmChainGateway.ts
  "

  run_step p0_1_server_env_probe "
    ssh -o BatchMode=yes -o ConnectTimeout=8 -i '$SERVER_KEY_PATH' '$SERVER_USER@$SERVER_HOST' 'systemctl show -p Environment \"$SERVER_SERVICE\"' > '$OUT_DIR/p0-1/server-systemd-env.raw'
  "

  run_step p0_1_server_policy_check "
    node - '$OUT_DIR/p0-1/server-systemd-env.raw' '$OUT_DIR/p0-1/server-policy-check.json' '$OUT_DIR/p0-1/server-env-sanitized.txt' <<'NODE'
const fs = require('fs');
const [rawPath, jsonPath, txtPath] = process.argv.slice(2);
const raw = fs.readFileSync(rawPath, 'utf8').trim();
const payload = raw.replace(/^Environment=/, '');
const tokens = payload.match(/\"[^\"]*\"|\\S+/g) || [];
const vars = {};
for (const token of tokens) {
  const cleaned = token.replace(/^\"|\"$/g, '');
  const idx = cleaned.indexOf('=');
  if (idx <= 0) continue;
  const key = cleaned.slice(0, idx);
  const val = cleaned.slice(idx + 1);
  vars[key] = val;
}
const privateKeyPresent = Boolean(vars.BLOCKCHAIN_PRIVATE_KEY);
const signerCmdPresent = Boolean(vars.BLOCKCHAIN_DIAMOND_SIGNER_CMD);
const signerUrlPresent = Boolean(vars.DIAMOND_SIGNER_URL);
const signerTokenPresent = Boolean(vars.DIAMOND_SIGNER_TOKEN);
const txSignerUrlPresent = Boolean(vars.BLOCKCHAIN_TX_SIGNER_URL);
const txSignerTokenPresent = Boolean(vars.BLOCKCHAIN_TX_SIGNER_TOKEN);
const stage = vars.BLOCKCHAIN_DEPLOY_STAGE || '';
const pass = !privateKeyPresent && !signerCmdPresent && signerUrlPresent && signerTokenPresent
  && txSignerUrlPresent && txSignerTokenPresent && stage === 'ready';
const report = {
  generatedAt: new Date().toISOString(),
  stage,
  checks: {
    privateKeyPresent,
    signerCmdPresent,
    signerUrlPresent,
    signerTokenPresent,
    txSignerUrlPresent,
    txSignerTokenPresent,
    stageReady: stage === 'ready'
  },
  pass
};
fs.writeFileSync(jsonPath, JSON.stringify(report, null, 2));
const redactedKeys = new Set([
  'BLOCKCHAIN_PRIVATE_KEY',
  'DIAMOND_SIGNER_TOKEN',
  'DIAMOND_SIGNER_ATTESTER_PK',
  'BLOCKCHAIN_TX_SIGNER_TOKEN'
]);
const lines = Object.keys(vars).sort().map((k) => {
  if (redactedKeys.has(k)) return k + '=<redacted>';
  return k + '=' + vars[k];
});
fs.writeFileSync(txtPath, lines.join('\\n') + '\\n');
if (!pass) process.exit(7);
NODE
  "

  jq -n \
    --arg generatedAt "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    --arg vitest "$(step_status p0_1_vitest)" \
    --arg typecheck "$(step_status p0_1_typecheck)" \
    --arg staticCheck "$(step_status p0_1_policy_static_check)" \
    --arg serverProbe "$(step_status p0_1_server_env_probe)" \
    --arg serverPolicy "$(step_status p0_1_server_policy_check)" \
    --arg policyFile "$CORE_DIR/src/services/blockchain/evmChainGateway.ts" \
    --arg testFile "$CORE_DIR/tests/unit/productionSigningPolicy.test.ts" \
    --arg serverPolicyFile "$OUT_DIR/p0-1/server-policy-check.json" \
    --arg envChecklist "$OUT_DIR/p0-1/server-env-sanitized.txt" \
    '{
      generatedAt: $generatedAt,
      gate: "P0-1",
      status: (if [$vitest,$typecheck,$staticCheck,$serverProbe,$serverPolicy] | all(.=="PASS") then "PASS" else "FAIL" end),
      checks: {
        vitest: $vitest,
        typecheck: $typecheck,
        staticPolicyCheck: $staticCheck,
        serverEnvProbe: $serverProbe,
        serverPolicyCheck: $serverPolicy
      },
      evidence: {
        policyFile: $policyFile,
        testFile: $testFile,
        serverPolicyFile: $serverPolicyFile,
        sanitizedEnvChecklist: $envChecklist
      }
    }' > "$OUT_DIR/p0-1/key-signer-hardening.json"
}

run_p0_2() {
  run_step p0_2_gov_timelock_tests "cd '$CONTRACT_DIR' && forge test --match-path 'test/attacks/Governance*Timelock.t.sol' -vv"
  run_step p0_2_gov_role_lock_tests "cd '$CONTRACT_DIR' && forge test --match-path 'test/attacks/GovernanceRoleTimelock.t.sol' -vv"
  run_step p0_2_method_identifiers "cd '$CONTRACT_DIR' && forge inspect src/facets/GovernanceFacet.sol:GovernanceFacet methodIdentifiers"

  cat > "$OUT_DIR/p0-2/timelock-execution-trace.txt" <<EOF
Commands:
1) forge test --match-path 'test/attacks/Governance*Timelock.t.sol' -vv
2) forge test --match-path 'test/attacks/GovernanceRoleTimelock.t.sol' -vv

Control-plane enforcement focus:
- setPeerChain / setVerifiers / setVaults / setParams / setRelayers -> OnlyUpgradeController
- grantRole / revokeRole for DEFAULT_ADMIN_ROLE/ADMIN_ROLE/GUARDIAN_ROLE/RELAYER_ROLE -> OnlyUpgradeController
EOF

  jq -n \
    --arg generatedAt "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    --arg testConfig "$(step_status p0_2_gov_timelock_tests)" \
    --arg testRole "$(step_status p0_2_gov_role_lock_tests)" \
    --arg idStatus "$(step_status p0_2_method_identifiers)" \
    '{
      generatedAt: $generatedAt,
      gate: "P0-2",
      status: (if [$testConfig,$testRole,$idStatus] | all(.=="PASS") then "PASS" else "FAIL" end),
      controlPlane: [
        {fn: "setPeerChain", gate: "upgradeController"},
        {fn: "setVerifiers", gate: "upgradeController"},
        {fn: "setVaults", gate: "upgradeController"},
        {fn: "setParams", gate: "upgradeController"},
        {fn: "setRelayers", gate: "upgradeController"},
        {fn: "grantRole(DEFAULT_ADMIN_ROLE|ADMIN_ROLE|GUARDIAN_ROLE|RELAYER_ROLE)", gate: "upgradeController"},
        {fn: "revokeRole(DEFAULT_ADMIN_ROLE|ADMIN_ROLE|GUARDIAN_ROLE|RELAYER_ROLE)", gate: "upgradeController"}
      ],
      checks: {
        governanceTimelockTests: $testConfig,
        roleControlLockTests: $testRole,
        methodIdentifiersExport: $idStatus
      }
    }' > "$OUT_DIR/p0-2/control-plane-lock-matrix.json"
}

run_p0_3() {
  if [[ -z "$RPC_URL" ]]; then
    cat > "$OUT_DIR/p0-3/f07-closure-report.md" <<'EOF'
# F-07 Closure Report

Status: BLOCKED  
Reason: RPC URL missing, cannot run verifier pinning re-check.
EOF
    jq -n --arg status "BLOCKED" --arg reason "RPC_URL_MISSING" \
      '{finding:"F-07",status:$status,reason:$reason}' > "$OUT_DIR/p0-3/f07-signoff.json"
    return 0
  fi

  run_step p0_3_verify_b_pinning "
    bash '$ROOT_DIR/scripts/verify.sh' \
      --mode connect \
      --auto-fix false \
      --redeploy never \
      --expected-contract '$B_DIAMOND' \
      --expected-bls-verifier '$B_BLS' \
      --expected-zk-verifier '$B_ZK' \
      --expected-bls-codehash '$B_BLS_CODEHASH' \
      --expected-zk-codehash '$B_ZK_CODEHASH' \
      --expected-attester '$B_ATTESTER' \
      --rpc-url '$RPC_URL' \
      --out '$OUT_DIR/p0-3/e2e-b'
  "

  run_step p0_3_independent_review "
    bash '$ROOT_DIR/scripts/f07_independent_review.sh' \
      --rpc-url '$RPC_URL' \
      --out '$OUT_DIR/p0-3/independent-review'
  "

  local pinning_passed="false"
  if [[ -f "$OUT_DIR/p0-3/e2e-b/verifier-pinning.json" ]] && jq -e '.passed == true' "$OUT_DIR/p0-3/e2e-b/verifier-pinning.json" >/dev/null 2>&1; then
    pinning_passed="true"
  fi

  local independent_review_passed="false"
  if [[ -f "$OUT_DIR/p0-3/independent-review/independent-review-signoff.json" ]] && jq -e '.approved == true' "$OUT_DIR/p0-3/independent-review/independent-review-signoff.json" >/dev/null 2>&1; then
    independent_review_passed="true"
  fi

  local signoff_status="Controlled"
  local signoff_note="Independent external sign-off not attached in this run"
  if [[ "$(step_status p0_3_verify_b_pinning)" == "PASS" && "$pinning_passed" == "true" && "$independent_review_passed" == "true" ]]; then
    signoff_status="Closed"
    signoff_note="Pinning passed and independent review signoff approved"
  elif [[ "$pinning_passed" == "true" && "${F07_SIGNOFF_APPROVED:-false}" == "true" ]]; then
    signoff_status="Closed"
    signoff_note="Pinning passed and F07_SIGNOFF_APPROVED=true override"
  fi

  cat > "$OUT_DIR/p0-3/f07-closure-report.md" <<EOF
# F-07 Closure Report

- Gate step: p0_3_verify_b_pinning = $(step_status p0_3_verify_b_pinning)
- Gate step: p0_3_independent_review = $(step_status p0_3_independent_review)
- Verifier pinning passed: $pinning_passed
- Independent review approved: $independent_review_passed
- Result status: $signoff_status
- Note: $signoff_note

Evidence:
- $OUT_DIR/p0-3/e2e-b/verifier-pinning.json
- $OUT_DIR/p0-3/e2e-b/deploy-or-connect.json
- $OUT_DIR/p0-3/e2e-b/progress-audit.json
- $OUT_DIR/p0-3/independent-review/independent-review-signoff.json
EOF

  jq -n \
    --arg generatedAt "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    --arg gateStatus "$(step_status p0_3_verify_b_pinning)" \
    --arg independentReviewStatus "$(step_status p0_3_independent_review)" \
    --argjson pinningPassed "$pinning_passed" \
    --argjson independentReviewPassed "$independent_review_passed" \
    --arg status "$signoff_status" \
    --arg note "$signoff_note" \
    --arg evidence "$OUT_DIR/p0-3/e2e-b/verifier-pinning.json" \
    --arg reviewEvidence "$OUT_DIR/p0-3/independent-review/independent-review-signoff.json" \
    '{
      generatedAt: $generatedAt,
      finding: "F-07",
      gateStatus: $gateStatus,
      independentReviewStatus: $independentReviewStatus,
      pinningPassed: $pinningPassed,
      independentReviewPassed: $independentReviewPassed,
      status: $status,
      note: $note,
      evidence: {
        verifierPinning: $evidence,
        independentReview: $reviewEvidence
      }
    }' > "$OUT_DIR/p0-3/f07-signoff.json"
}

run_p0_4() {
  ensure_mainnet_rpc_url

  run_step p0_4_mainnet_rpc_probe "
    CHAIN_ID=\$(cast chain-id --rpc-url '$MAINNET_RPC_URL')
    BLOCK_NO=\$(cast block-number --rpc-url '$MAINNET_RPC_URL')
    jq -n \
      --arg generatedAt \"\$(date -u +%Y-%m-%dT%H:%M:%SZ)\" \
      --arg rpcUrl '$MAINNET_RPC_URL' \
      --arg chainId \"\$CHAIN_ID\" \
      --arg block \"\$BLOCK_NO\" \
      '{
        generatedAt: \$generatedAt,
        rpcUrl: \$rpcUrl,
        chainId: \$chainId,
        block: \$block,
        chainIdMainnet: (\$chainId == \"1\")
      }' > '$OUT_DIR/p0-4/mainnet-rpc-probe.json'
    [[ \"\$CHAIN_ID\" == \"1\" ]]
  "

  cat > "$OUT_DIR/p0-4/remote-release-drill.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
SERVICE="${SERVICE_NAME:?SERVICE_NAME is required}"
DROPIN_DIR="/etc/systemd/system/${SERVICE}.d"
DRILL_FILE="${DROPIN_DIR}/99-release-drill.conf"
START="$(date +%s)"
mkdir -p "$DROPIN_DIR"
cat > "$DRILL_FILE" <<EOD
[Service]
Environment=BLOCKCHAIN_TIMEOUT_MS=120001
EOD
systemctl daemon-reload
systemctl restart "$SERVICE"
systemctl is-active --quiet "$SERVICE"
rm -f "$DRILL_FILE"
systemctl daemon-reload
systemctl restart "$SERVICE"
systemctl is-active --quiet "$SERVICE"
END="$(date +%s)"
DURATION="$((END - START))"
if [[ "$DURATION" -le 300 ]]; then
  PASSED=true
else
  PASSED=false
fi
printf '{"generatedAt":"%s","service":"%s","rollbackSeconds":%s,"targetSeconds":300,"passed":%s}\n' \
  "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$SERVICE" "$DURATION" "$PASSED"
EOF
  chmod +x "$OUT_DIR/p0-4/remote-release-drill.sh"

  run_step p0_4_release_rollback_drill "
    ssh -o BatchMode=yes -o ConnectTimeout=10 -i '$SERVER_KEY_PATH' '$SERVER_USER@$SERVER_HOST' \"SERVICE_NAME='$SERVER_SERVICE' bash -s\" < '$OUT_DIR/p0-4/remote-release-drill.sh' > '$OUT_DIR/p0-4/rollback-drill.json'
  "

  run_step p0_4_post_rollback_connect "
    bash '$ROOT_DIR/scripts/verify.sh' \
      --mode connect \
      --auto-fix false \
      --redeploy never \
      --expected-contract '$B_DIAMOND' \
      --rpc-url '$RPC_URL' \
      --out '$OUT_DIR/p0-4/post-rollback-connect'
  "

  local rollback_seconds="0"
  if [[ -f "$OUT_DIR/p0-4/rollback-drill.json" ]]; then
    rollback_seconds="$(jq -r '.rollbackSeconds // 0' "$OUT_DIR/p0-4/rollback-drill.json" 2>/dev/null || echo 0)"
  fi

  local status="PASS"
  local reason="MAINNET_CLASS_DRY_RUN_COMPLETED"
  if [[ "$(step_status p0_4_mainnet_rpc_probe)" != "PASS" ]]; then
    status="FAIL"
    reason="MAINNET_RPC_PROBE_FAILED"
  elif [[ "$(step_status p0_4_release_rollback_drill)" != "PASS" ]]; then
    status="FAIL"
    reason="ROLLBACK_DRILL_FAILED"
  elif [[ "$(step_status p0_4_post_rollback_connect)" != "PASS" ]]; then
    status="FAIL"
    reason="POST_ROLLBACK_CONNECT_FAILED"
  elif [[ "$rollback_seconds" -gt 300 ]]; then
    status="FAIL"
    reason="ROLLBACK_SLO_EXCEEDED"
  fi

  cat > "$OUT_DIR/p0-4/mainnet-dry-run.md" <<EOF
# Mainnet-Class Dry-Run Status

- status: $status
- reason: $reason
- mainnetRpc: $MAINNET_RPC_URL
- mainnetProbe: $(step_status p0_4_mainnet_rpc_probe)
- rollbackDrill: $(step_status p0_4_release_rollback_drill)
- postRollbackConnect: $(step_status p0_4_post_rollback_connect)
- rollbackSeconds: $rollback_seconds
- rollbackSLOSeconds: 300

Evidence:
- $OUT_DIR/p0-4/mainnet-rpc-probe.json
- $OUT_DIR/p0-4/rollback-drill.json
- $OUT_DIR/p0-4/post-rollback-connect/deploy-or-connect.json
EOF

  jq -n \
    --arg generatedAt "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    --arg status "$status" \
    --arg reason "$reason" \
    --arg mainnetRpc "$MAINNET_RPC_URL" \
    --arg rpcProbe "$(step_status p0_4_mainnet_rpc_probe)" \
    --arg rollbackDrill "$(step_status p0_4_release_rollback_drill)" \
    --arg postRollbackConnect "$(step_status p0_4_post_rollback_connect)" \
    --argjson rollbackSeconds "$rollback_seconds" \
    '{
      generatedAt: $generatedAt,
      status: $status,
      reason: $reason,
      mainnetRpc: $mainnetRpc,
      checks: {
        mainnetRpcProbe: $rpcProbe,
        rollbackDrill: $rollbackDrill,
        postRollbackConnect: $postRollbackConnect
      },
      rollbackSeconds: $rollbackSeconds,
      rollbackSLOSeconds: 300
    }' > "$OUT_DIR/p0-4/rollback-timing.json"
}

run_p1_all() {
  if [[ -z "$RPC_URL" ]]; then
    ensure_rpc_url || true
  fi

  run_step p1_1_economic_hardening "
    [[ -n '$RPC_URL' ]]
    RAW_PARAMS=\$(cast call '$B_DIAMOND' 'getParams()(uint8,uint64,uint64,uint256)' --rpc-url '$RPC_URL' | tr -d '\r')
    THRESHOLD=\$(printf '%s\n' \"\$RAW_PARAMS\" | sed -n '1p' | awk '{print \$1}')
    CHALLENGE_WINDOW=\$(printf '%s\n' \"\$RAW_PARAMS\" | sed -n '2p' | awk '{print \$1}')
    FORCED_DELAY=\$(printf '%s\n' \"\$RAW_PARAMS\" | sed -n '3p' | awk '{print \$1}')
    MIN_STAKE=\$(printf '%s\n' \"\$RAW_PARAMS\" | sed -n '4p' | awk '{print \$1}')
    [[ \"\$THRESHOLD\" =~ ^[0-9]+$ ]] || THRESHOLD=0
    [[ \"\$CHALLENGE_WINDOW\" =~ ^[0-9]+$ ]] || CHALLENGE_WINDOW=0
    [[ \"\$FORCED_DELAY\" =~ ^[0-9]+$ ]] || FORCED_DELAY=0
    [[ \"\$MIN_STAKE\" =~ ^[0-9]+$ ]] || MIN_STAKE=0
    THRESHOLD_OK=false; [[ \"\$THRESHOLD\" -ge 3 ]] && THRESHOLD_OK=true
    CHALLENGE_OK=false; [[ \"\$CHALLENGE_WINDOW\" -ge 60 ]] && CHALLENGE_OK=true
    DELAY_OK=false; [[ \"\$FORCED_DELAY\" -ge 600 ]] && DELAY_OK=true
    MIN_STAKE_OK=false; [[ \"\$MIN_STAKE\" == '$MINIMUM_STAKE_REQUIRED_WEI' ]] && MIN_STAKE_OK=true
    if \$THRESHOLD_OK && \$CHALLENGE_OK && \$DELAY_OK && \$MIN_STAKE_OK; then
      PASS=true
    else
      PASS=false
    fi
    jq -n \
      --arg generatedAt \"\$(date -u +%Y-%m-%dT%H:%M:%SZ)\" \
      --arg rpcUrl '$RPC_URL' \
      --argjson threshold \"\$THRESHOLD\" \
      --argjson challengeWindow \"\$CHALLENGE_WINDOW\" \
      --argjson forcedInclusionDelay \"\$FORCED_DELAY\" \
      --argjson minimumStake \"\$MIN_STAKE\" \
      --arg requiredMinimumStakeWei '$MINIMUM_STAKE_REQUIRED_WEI' \
      --argjson thresholdOk \"\$THRESHOLD_OK\" \
      --argjson challengeWindowOk \"\$CHALLENGE_OK\" \
      --argjson forcedDelayOk \"\$DELAY_OK\" \
      --argjson minimumStakeOk \"\$MIN_STAKE_OK\" \
      --argjson pass \"\$PASS\" \
      '{
        generatedAt: \$generatedAt,
        rpcUrl: \$rpcUrl,
        params: {
          threshold: \$threshold,
          challengeWindow: \$challengeWindow,
          forcedInclusionDelay: \$forcedInclusionDelay,
          minimumStake: \$minimumStake
        },
        checks: {
          thresholdOk: \$thresholdOk,
          challengeWindowOk: \$challengeWindowOk,
          forcedDelayOk: \$forcedDelayOk,
          minimumStakeOk: \$minimumStakeOk
        },
        expected: {
          minimumStakeWei: \$requiredMinimumStakeWei
        },
        pass: \$pass
      }' > '$OUT_DIR/p1-all/economic-hardening.json'
    \$PASS
  "

  run_step p1_2_observability_alerting "
    node - '$OUT_DIR/p1-all/observability-baseline.json' '${BASE_URL%/}${API_PREFIX}/healthz' '${BASE_URL%/}${API_PREFIX}/v1/blockchain/status' <<'NODE'
const fs = require('fs');
const [outFile, healthUrl, statusUrl] = process.argv.slice(2);
const run = async () => {
  const healthRes = await fetch(healthUrl);
  const healthText = await healthRes.text();
  const statusRes = await fetch(statusUrl);
  const statusJson = await statusRes.json();
  const deployment = statusJson?.deployment ?? {};
  const checks = {
    healthHttpOk: healthRes.ok,
    healthBodyOk: healthText.includes('neutralnet-core'),
    statusHttpOk: statusRes.ok,
    chainEnabled: Boolean(deployment.chainEnabled),
    rpcReachable: Boolean(deployment.rpcReachable),
    noLastError: deployment.lastError === null || deployment.lastError === ''
  };
  const pass = Object.values(checks).every(Boolean);
  fs.writeFileSync(outFile, JSON.stringify({
    generatedAt: new Date().toISOString(),
    endpoints: { healthUrl, statusUrl },
    checks,
    pass,
    slo: {
      chainAnchorSuccessRate: '>=99%',
      signerSuccessRate: '>=99.5%',
      p95ConfirmLatencySeconds: '<=120',
      rollbackSLOSeconds: '<=300'
    }
  }, null, 2));
  if (!pass) process.exit(1);
};
run().catch((err) => {
  fs.writeFileSync(outFile, JSON.stringify({
    generatedAt: new Date().toISOString(),
    error: String(err?.message ?? err),
    pass: false
  }, null, 2));
  process.exit(1);
});
NODE
  "

  cat > "$OUT_DIR/p1-all/remote-dr-rollback.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
SERVICE="${SERVICE_NAME:?SERVICE_NAME is required}"
DROPIN_DIR="/etc/systemd/system/${SERVICE}.d"
DRILL_FILE="${DROPIN_DIR}/98-dr-drill.conf"
START="$(date +%s)"
mkdir -p "$DROPIN_DIR"
cat > "$DRILL_FILE" <<EOD
[Service]
Environment=BLOCKCHAIN_TIMEOUT_MS=120002
EOD
systemctl daemon-reload
systemctl restart "$SERVICE"
systemctl is-active --quiet "$SERVICE"
rm -f "$DRILL_FILE"
systemctl daemon-reload
systemctl restart "$SERVICE"
systemctl is-active --quiet "$SERVICE"
END="$(date +%s)"
DURATION="$((END - START))"
if [[ "$DURATION" -le 300 ]]; then
  PASSED=true
else
  PASSED=false
fi
printf '{"generatedAt":"%s","service":"%s","rollbackSeconds":%s,"targetSeconds":300,"pass":%s}\n' \
  "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$SERVICE" "$DURATION" "$PASSED"
EOF
  chmod +x "$OUT_DIR/p1-all/remote-dr-rollback.sh"

  run_step p1_3_dr_rollback_drill "
    ssh -o BatchMode=yes -o ConnectTimeout=10 -i '$SERVER_KEY_PATH' '$SERVER_USER@$SERVER_HOST' \"SERVICE_NAME='$SERVER_SERVICE' bash -s\" < '$OUT_DIR/p1-all/remote-dr-rollback.sh' > '$OUT_DIR/p1-all/dr-rollback-drill.json'
    jq -e '.pass == true and .rollbackSeconds <= 300' '$OUT_DIR/p1-all/dr-rollback-drill.json' >/dev/null
  "

  run_step p1_4_compliance_controls "
    cat > '$OUT_DIR/p1-all/compliance-controls.md' <<'EOF'
# Compliance Controls Snapshot

- KYC/AML/sanctions screening: OPEN
- Regulatory legal terms + incident disclosure workflow: OPEN
- Retention/audit-log policy formal sign-off: OPEN
- Service/operator access control evidence: PASS
- Security evidence retention index: PASS
EOF
    jq -n \
      --arg generatedAt \"\$(date -u +%Y-%m-%dT%H:%M:%SZ)\" \
      '{
        generatedAt: \$generatedAt,
        controls: {
          kycAmlSanctions: "OPEN",
          legalAndDisclosure: "OPEN",
          retentionPolicy: "OPEN",
          accessControlEvidence: "PASS",
          evidenceRetention: "PASS"
        },
        pass: false
      }' > '$OUT_DIR/p1-all/compliance-controls.json'
    false
  "

  local p1_status="PASS"
  if [[ "$(step_status p1_1_economic_hardening)" != "PASS" || "$(step_status p1_2_observability_alerting)" != "PASS" || "$(step_status p1_3_dr_rollback_drill)" != "PASS" || "$(step_status p1_4_compliance_controls)" != "PASS" ]]; then
    p1_status="PARTIAL"
  fi

  jq -n \
    --arg generatedAt "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    --arg status "$p1_status" \
    --arg p11 "$(step_status p1_1_economic_hardening)" \
    --arg p12 "$(step_status p1_2_observability_alerting)" \
    --arg p13 "$(step_status p1_3_dr_rollback_drill)" \
    --arg p14 "$(step_status p1_4_compliance_controls)" \
    '{
      generatedAt: $generatedAt,
      status: $status,
      checks: {
        p1_1EconomicHardening: $p11,
        p1_2Observability: $p12,
        p1_3DrRollbackDrill: $p13,
        p1_4ComplianceControls: $p14
      },
      evidence: {
        economic: "p1-all/economic-hardening.json",
        observability: "p1-all/observability-baseline.json",
        drDrill: "p1-all/dr-rollback-drill.json",
        compliance: "p1-all/compliance-controls.json"
      }
    }' > "$OUT_DIR/p1-all/p1-checklist.json"

  cat > "$OUT_DIR/p1-all/p1-checklist.md" <<EOF
# P1 Checklist Snapshot

- status: $p1_status
- p1_1 economic hardening: $(step_status p1_1_economic_hardening)
- p1_2 observability and alerting: $(step_status p1_2_observability_alerting)
- p1_3 DR rollback drill: $(step_status p1_3_dr_rollback_drill)
- p1_4 compliance controls: $(step_status p1_4_compliance_controls)

Evidence:
- $OUT_DIR/p1-all/economic-hardening.json
- $OUT_DIR/p1-all/observability-baseline.json
- $OUT_DIR/p1-all/dr-rollback-drill.json
- $OUT_DIR/p1-all/compliance-controls.json
EOF
}

write_index() {
  jq -n \
    --arg generatedAt "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    --arg sessionId "$SESSION_ID" \
    --arg outDir "$OUT_DIR" \
    --arg steps "$STEPS_TSV" \
    --arg p01 "$OUT_DIR/p0-1/key-signer-hardening.json" \
    --arg p02 "$OUT_DIR/p0-2/control-plane-lock-matrix.json" \
    --arg p03 "$OUT_DIR/p0-3/f07-signoff.json" \
    --arg p04 "$OUT_DIR/p0-4/rollback-timing.json" \
    --arg p1 "$OUT_DIR/p1-all/p1-checklist.json" \
    --arg p03Review "$OUT_DIR/p0-3/independent-review/independent-review-signoff.json" \
    --arg p04Probe "$OUT_DIR/p0-4/mainnet-rpc-probe.json" \
    --arg p04Drill "$OUT_DIR/p0-4/rollback-drill.json" \
    '{
      generatedAt: $generatedAt,
      sessionId: $sessionId,
      outDir: $outDir,
      steps: $steps,
      artifacts: {
        p0_1: $p01,
        p0_2: $p02,
        p0_3: $p03,
        p0_4: $p04,
        p1_all: $p1
      },
      extras: {
        p0_3IndependentReview: $p03Review,
        p0_4MainnetRpcProbe: $p04Probe,
        p0_4RollbackDrill: $p04Drill
      }
    }' > "$OUT_DIR/index.json"
}

main() {
  parse_args "$@"
  ensure_rpc_url
  need_cmd jq
  need_cmd node

  init_output
  write_baseline

  if [[ "$STAGE" == "all" || "$STAGE" == "p0-1" ]]; then
    run_p0_1
  fi
  if [[ "$STAGE" == "all" || "$STAGE" == "p0-2" ]]; then
    run_p0_2
  fi
  if [[ "$STAGE" == "all" || "$STAGE" == "p0-3" ]]; then
    run_p0_3
  fi
  if [[ "$STAGE" == "all" || "$STAGE" == "p0-4" ]]; then
    run_p0_4
  fi
  if [[ "$STAGE" == "all" || "$STAGE" == "p1-all" ]]; then
    run_p1_all
  fi

  write_index
  echo "Release readiness output: $OUT_DIR"
  echo "Index: $OUT_DIR/index.json"
}

main "$@"
