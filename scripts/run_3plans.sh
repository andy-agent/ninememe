#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONTRACT_DIR="$ROOT_DIR/智能合约/new"
REPORT_ROOT="$ROOT_DIR/doc/reports/exploit-lab"

A_DIAMOND="0xa9e445287dce9543221bd9c70a4b008502ed4364"
B_DIAMOND="0xa65bb1b4de17f1abafd67cadf298809f6c05fcb7"
SERVICE_NAME="${VERIFY_REMOTE_SERVICE:-token-neutralnet-core.service}"
REMOTE_HOST="${VERIFY_REMOTE_HOST:-154.37.208.72}"
REMOTE_USER="${VERIFY_REMOTE_USER:-root}"
SSH_KEY_DEFAULT_1="/Users/cnyirui/git/key/id_ed25519_154_37_208_72"
SSH_KEY_DEFAULT_2="/Users/cnyirui/key/id_ed25519_154_37_208_72"

SESSION_ID="exploit-lab-v8-$(date -u +%Y%m%dT%H%M%SZ)-3plans"
RPC_URL="${TESTNET_RPC_URL:-${CHAIN_VERIFY_RPC_URL:-}}"
FORK_BLOCK_A="${FORK_BLOCK_A:-10381323}"
FORK_BLOCK_B="${FORK_BLOCK_B:-10381325}"

REPORT_DIR=""
PLAN1_DIR=""
PLAN2_DIR=""
PLAN3_DIR=""
LOG_DIR=""

usage() {
  cat <<USAGE
Usage:
  bash $ROOT_DIR/scripts/run_3plans.sh [options]

Options:
  --rpc-url <url>
  --fork-block-a <num>
  --fork-block-b <num>
  --session-id <id>
  -h, --help
USAGE
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --rpc-url)
        RPC_URL="${2:-}"; shift 2 ;;
      --fork-block-a)
        FORK_BLOCK_A="${2:-}"; shift 2 ;;
      --fork-block-b)
        FORK_BLOCK_B="${2:-}"; shift 2 ;;
      --session-id)
        SESSION_ID="${2:-}"; shift 2 ;;
      -h|--help)
        usage; exit 0 ;;
      *)
        echo "Unknown arg: $1" >&2
        exit 2 ;;
    esac
  done
}

ensure_rpc_url() {
  if [[ -n "$RPC_URL" ]]; then
    return 0
  fi
  local env_file="$CONTRACT_DIR/.env.sepolia.verifiers"
  if [[ -f "$env_file" ]]; then
    RPC_URL="$(awk -F= '/^RPC_URL=/{print substr($0,index($0,"=")+1)}' "$env_file" | tail -n1)"
  fi
  if [[ -z "$RPC_URL" ]]; then
    echo "RPC URL missing. Provide --rpc-url or TESTNET_RPC_URL." >&2
    exit 2
  fi
}

tool_ver() {
  local tool="$1"
  if command -v "$tool" >/dev/null 2>&1; then
    "$tool" --version 2>/dev/null | head -n1 || true
  else
    printf 'not-installed'
  fi
}

init_dirs() {
  REPORT_DIR="$REPORT_ROOT/$SESSION_ID"
  PLAN1_DIR="$REPORT_DIR/plan1-ab"
  PLAN2_DIR="$REPORT_DIR/plan2-onchain"
  PLAN3_DIR="$REPORT_DIR/plan3-server"
  LOG_DIR="$REPORT_DIR/logs"
  mkdir -p "$REPORT_DIR" "$PLAN1_DIR" "$PLAN2_DIR" "$PLAN2_DIR/e2e-a" "$PLAN2_DIR/e2e-b" "$PLAN3_DIR" "$PLAN3_DIR/server-e2e" "$LOG_DIR"
}

write_baseline() {
  local git_head snapshot_hash
  git_head="$(git -C "$ROOT_DIR" rev-parse HEAD 2>/dev/null || true)"
  snapshot_hash="$((
    cd "$ROOT_DIR"
    find "智能合约/new/src" "智能合约/new/test" "智能合约/new/script" "智能合约/new/security" "scripts" -type f 2>/dev/null | LC_ALL=C sort | xargs shasum -a 256 2>/dev/null | shasum -a 256 | awk '{print $1}'
  ) || true)"

  jq -n \
    --arg generatedAt "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    --arg sessionId "$SESSION_ID" \
    --arg commit "$git_head" \
    --arg snapshot "$snapshot_hash" \
    --arg rpcMasked "${RPC_URL%%/*}/<redacted>" \
    --arg chainId "11155111" \
    --arg blockA "$FORK_BLOCK_A" \
    --arg blockB "$FORK_BLOCK_B" \
    --arg plan1 "/Users/cnyirui/git/projects/coin-vpn/智能合约/new/docs/plans/PLAN_1_AB_FORK_DIFFERENTIAL.md" \
    --arg plan2 "/Users/cnyirui/git/projects/coin-vpn/智能合约/new/docs/plans/PLAN_2_TESTNET_ONCHAIN_VALIDATION.md" \
    --arg plan3 "/Users/cnyirui/git/projects/coin-vpn/智能合约/new/docs/plans/PLAN_3_SERVER_TESTNET_INTEGRATION.md" \
    --arg castVersion "$(tool_ver cast)" \
    --arg forgeVersion "$(tool_ver forge)" \
    --arg anvilVersion "$(tool_ver anvil)" \
    --arg slitherVersion "$(tool_ver slither)" \
    --arg semgrepVersion "$(tool_ver semgrep)" \
    --arg mythVersion "$(tool_ver myth)" \
    --arg halmosVersion "$(tool_ver halmos)" \
    --arg echidnaVersion "$(tool_ver echidna-test)" \
    '{
      generatedAt: $generatedAt,
      sessionId: $sessionId,
      baselineCommitHash: (if $commit == "" then null else $commit end),
      baselineSnapshotHash: (if $snapshot == "" then null else $snapshot end),
      chainId: ($chainId|tonumber),
      forkBlocks: {a: ($blockA|tonumber), b: ($blockB|tonumber)},
      rpc: {masked: $rpcMasked},
      plans: {
        plan1: $plan1,
        plan2: $plan2,
        plan3: $plan3
      },
      tools: {
        cast: $castVersion,
        forge: $forgeVersion,
        anvil: $anvilVersion,
        slither: $slitherVersion,
        semgrep: $semgrepVersion,
        mythril: $mythVersion,
        halmos: $halmosVersion,
        echidna: $echidnaVersion
      }
    }' > "$REPORT_DIR/baseline.json"
}

write_plan1_gate() {
  node - "$REPORT_DIR/phase-status.json" "$PLAN1_DIR/gate-result.json" <<'NODE'
const fs = require('fs');
const [phaseFile, outFile] = process.argv.slice(2);
let phase = { phases: [] };
if (fs.existsSync(phaseFile)) {
  phase = JSON.parse(fs.readFileSync(phaseFile, 'utf8'));
}
const req = ['recon', 'local', 'fork-a', 'fork-b'];
const map = new Map((phase.phases || []).map((p) => [p.phase, p.status]));
const checks = req.map((k) => ({ phase: k, status: map.get(k) || 'SKIP', pass: (map.get(k) || 'SKIP') === 'PASS' }));
const passed = checks.every((c) => c.pass === true);
const payload = {
  generatedAt: new Date().toISOString(),
  plan: 'plan1-ab',
  checks,
  passed
};
fs.writeFileSync(outFile, JSON.stringify(payload, null, 2));
process.exit(passed ? 0 : 1);
NODE
}

plan1_ab() {
  echo "[plan1] running A/B fork differential"
  bash "$ROOT_DIR/scripts/regression.sh" \
    --rpc-url "$RPC_URL" \
    --fork-block-a "$FORK_BLOCK_A" \
    --fork-block-b "$FORK_BLOCK_B" \
    --target no-e2e \
    --session-id "$SESSION_ID" > "$LOG_DIR/plan1-regression.log" 2>&1

  cp -f "$REPORT_DIR/recon/recon-a.json" "$PLAN1_DIR/recon-a.json" 2>/dev/null || true
  cp -f "$REPORT_DIR/recon/recon-b.json" "$PLAN1_DIR/recon-b.json" 2>/dev/null || true
  cp -f "$REPORT_DIR/recon/selector-routing-diff.json" "$PLAN1_DIR/selector-routing-diff.json" 2>/dev/null || true
  cp -f "$REPORT_DIR/recon/diamond-cut-auth.txt" "$PLAN1_DIR/diamond-cut-auth.txt" 2>/dev/null || true
  cp -f "$REPORT_DIR/recon/storage-slots.trace.txt" "$PLAN1_DIR/storage-slots.trace.txt" 2>/dev/null || true
  cp -f "$REPORT_DIR/differential-matrices.json" "$PLAN1_DIR/differential-matrix.json" 2>/dev/null || true

  write_plan1_gate
}

plan2_onchain() {
  echo "[plan2] running Sepolia on-chain validation (A forensic + B closure)"
  local a_log="$LOG_DIR/plan2-e2e-a.log"
  local b_log="$LOG_DIR/plan2-e2e-b.log"
  local a_code=0
  local b_code=0
  local a_guard_pass="false"
  local b_pass="false"
  local pinning_pass="false"
  local f07_status="OPEN"

  set +e
  bash "$ROOT_DIR/scripts/verify.sh" \
    --mode e2e \
    --auto-fix false \
    --redeploy never \
    --expected-contract A \
    --allow-legacy-a true \
    --rpc-url "$RPC_URL" \
    --out "$PLAN2_DIR/e2e-a" > "$a_log" 2>&1
  a_code=$?
  set -e

  if [[ "$a_code" -ne 0 ]] && [[ -f "$PLAN2_DIR/e2e-a/deploy-or-connect.json" ]]; then
    if jq -e '.checks.backendContractMatched == false and .checks.remoteContractMatched == false' "$PLAN2_DIR/e2e-a/deploy-or-connect.json" >/dev/null 2>&1; then
      a_guard_pass="true"
    fi
  fi

  set +e
  bash "$ROOT_DIR/scripts/verify.sh" \
    --mode e2e \
    --auto-fix false \
    --redeploy never \
    --expected-contract B \
    --rpc-url "$RPC_URL" \
    --out "$PLAN2_DIR/e2e-b" > "$b_log" 2>&1
  b_code=$?
  set -e

  if [[ "$b_code" -eq 0 ]]; then
    b_pass="true"
  fi

  if [[ -f "$PLAN2_DIR/e2e-b/verifier-pinning.json" ]]; then
    if jq -e '.passed == true' "$PLAN2_DIR/e2e-b/verifier-pinning.json" >/dev/null 2>&1; then
      pinning_pass="true"
      f07_status="Controlled"
    fi
  fi

  jq -n \
    --arg generatedAt "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    --arg status "$f07_status" \
    --arg source "$PLAN2_DIR/e2e-b/verifier-pinning.json" \
    '{
      generatedAt: $generatedAt,
      finding: "F-07",
      status: $status,
      evidence: {verifierPinning: $source}
    }' > "$PLAN2_DIR/f07-status.json"

  local passed="false"
  if [[ "$a_guard_pass" == "true" && "$b_pass" == "true" && "$pinning_pass" == "true" ]]; then
    passed="true"
  fi

  jq -n \
    --arg generatedAt "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    --arg aGuard "$a_guard_pass" \
    --arg bPass "$b_pass" \
    --arg pinning "$pinning_pass" \
    --arg passed "$passed" \
    '{
      generatedAt: $generatedAt,
      plan: "plan2-onchain",
      checks: {
        aDecommissionGuard: ($aGuard == "true"),
        bE2EClosure: ($bPass == "true"),
        verifierPinning: ($pinning == "true")
      },
      passed: ($passed == "true")
    }' > "$PLAN2_DIR/gate-result.json"

  if [[ "$passed" != "true" ]]; then
    echo "[plan2] gate failed. see $PLAN2_DIR/gate-result.json" >&2
    exit 1
  fi
}

resolve_ssh_key() {
  if [[ -f "$SSH_KEY_DEFAULT_1" ]]; then
    printf '%s' "$SSH_KEY_DEFAULT_1"
    return 0
  fi
  if [[ -f "$SSH_KEY_DEFAULT_2" ]]; then
    printf '%s' "$SSH_KEY_DEFAULT_2"
    return 0
  fi
  printf ''
}

plan3_server() {
  echo "[plan3] running server-testnet integration"
  local ssh_key ssh_ok service_active runtime_contract runtime_mode runtime_rpc
  local ssh_opts verify_code=0
  ssh_key="$(resolve_ssh_key)"
  ssh_ok="false"
  service_active="false"
  runtime_contract=""
  runtime_mode=""
  runtime_rpc=""

  if [[ -n "$ssh_key" ]]; then
    ssh_opts=(-i "$ssh_key" -o StrictHostKeyChecking=accept-new -o ConnectTimeout=8)
    if ssh "${ssh_opts[@]}" "${REMOTE_USER}@${REMOTE_HOST}" "echo ok" >/dev/null 2>&1; then
      ssh_ok="true"
    fi
  fi

  if [[ "$ssh_ok" == "true" ]]; then
    ssh "${ssh_opts[@]}" "${REMOTE_USER}@${REMOTE_HOST}" "systemctl cat '$SERVICE_NAME'" > "$PLAN3_DIR/systemd.cat.txt"
    ssh "${ssh_opts[@]}" "${REMOTE_USER}@${REMOTE_HOST}" "systemctl show '$SERVICE_NAME' -p Environment | tr ' ' '\n' | grep '^BLOCKCHAIN_'" > "$PLAN3_DIR/systemd.env.txt"
    ssh "${ssh_opts[@]}" "${REMOTE_USER}@${REMOTE_HOST}" "systemctl status '$SERVICE_NAME' --no-pager" > "$PLAN3_DIR/service.status.txt"
    if ssh "${ssh_opts[@]}" "${REMOTE_USER}@${REMOTE_HOST}" "systemctl is-active --quiet '$SERVICE_NAME'"; then
      service_active="true"
    fi
  else
    printf 'ssh unavailable for %s@%s\n' "$REMOTE_USER" "$REMOTE_HOST" > "$PLAN3_DIR/systemd.cat.txt"
    printf 'ssh unavailable for %s@%s\n' "$REMOTE_USER" "$REMOTE_HOST" > "$PLAN3_DIR/systemd.env.txt"
    printf 'ssh unavailable for %s@%s\n' "$REMOTE_USER" "$REMOTE_HOST" > "$PLAN3_DIR/service.status.txt"
  fi

  if [[ -f "$PLAN3_DIR/systemd.env.txt" ]]; then
    runtime_contract="$(awk -F= '/^BLOCKCHAIN_CONTRACT_ADDRESS=/{print $2}' "$PLAN3_DIR/systemd.env.txt" | tail -n1 | tr '[:upper:]' '[:lower:]')"
    runtime_mode="$(awk -F= '/^BLOCKCHAIN_CONTRACT_MODE=/{print $2}' "$PLAN3_DIR/systemd.env.txt" | tail -n1)"
    runtime_rpc="$(awk -F= '/^BLOCKCHAIN_RPC_URL=/{print $2}' "$PLAN3_DIR/systemd.env.txt" | tail -n1)"
  fi

  jq -n \
    --arg generatedAt "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    --arg sshAvailable "$ssh_ok" \
    --arg serviceActive "$service_active" \
    --arg mode "$runtime_mode" \
    --arg contract "$runtime_contract" \
    --arg rpc "${runtime_rpc%%/*}/<redacted>" \
    --arg expectedMode "diamond_submitBatchWithZK" \
    --arg expectedContract "$B_DIAMOND" \
    '{
      generatedAt: $generatedAt,
      sshAvailable: ($sshAvailable == "true"),
      serviceActive: ($serviceActive == "true"),
      runtime: {
        mode: (if $mode == "" then null else $mode end),
        contractAddress: (if $contract == "" then null else $contract end),
        rpcMasked: (if $rpc == "/<redacted>" then null else $rpc end)
      },
      expected: {
        mode: $expectedMode,
        contractAddress: ($expectedContract | ascii_downcase)
      },
      checks: {
        modeMatched: ($mode == $expectedMode),
        contractMatched: (($contract | ascii_downcase) == ($expectedContract | ascii_downcase))
      }
    }' > "$PLAN3_DIR/runtime-drift.json"

  set +e
  bash "$ROOT_DIR/scripts/verify.sh" \
    --mode full \
    --auto-fix false \
    --redeploy never \
    --expected-contract B \
    --rpc-url "$RPC_URL" \
    --out "$PLAN3_DIR/server-e2e" > "$LOG_DIR/plan3-server-e2e.log" 2>&1
  verify_code=$?
  set -e

  local a_guard="false"
  if [[ "$runtime_contract" != "$(echo "$A_DIAMOND" | tr '[:upper:]' '[:lower:]')" && -n "$runtime_contract" ]]; then
    a_guard="true"
  fi
  jq -n \
    --arg generatedAt "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    --arg runtimeContract "$runtime_contract" \
    --arg aContract "$(echo "$A_DIAMOND" | tr '[:upper:]' '[:lower:]')" \
    --arg pass "$a_guard" \
    '{
      generatedAt: $generatedAt,
      runtimeContract: (if $runtimeContract == "" then null else $runtimeContract end),
      blockedContractA: $aContract,
      passed: ($pass == "true")
    }' > "$PLAN3_DIR/a-guard-assertion.json"

  cat > "$PLAN3_DIR/rollback-pack.md" <<EOF
# Rollback Pack

1. Restore the previous known-good B address in systemd override:
   - BLOCKCHAIN_CONTRACT_MODE=diamond_submitBatchWithZK
   - BLOCKCHAIN_CONTRACT_ADDRESS=$B_DIAMOND
2. Reload and restart:
   - systemctl daemon-reload
   - systemctl restart $SERVICE_NAME
3. Validate:
   - systemctl is-active $SERVICE_NAME
   - curl -sS https://v6.residential-agent.com/api/v1/blockchain/status
EOF

  local runtime_ok="false"
  if jq -e '.checks.contractMatched == true and .checks.modeMatched == true and .serviceActive == true' "$PLAN3_DIR/runtime-drift.json" >/dev/null 2>&1; then
    runtime_ok="true"
  fi

  local verify_ok="false"
  if [[ "$verify_code" -eq 0 ]]; then
    verify_ok="true"
  fi

  local passed="false"
  if [[ "$runtime_ok" == "true" && "$verify_ok" == "true" && "$a_guard" == "true" ]]; then
    passed="true"
  fi

  jq -n \
    --arg generatedAt "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    --arg runtimeOk "$runtime_ok" \
    --arg verifyOk "$verify_ok" \
    --arg aGuard "$a_guard" \
    --arg passed "$passed" \
    '{
      generatedAt: $generatedAt,
      plan: "plan3-server",
      checks: {
        runtimeDriftPassed: ($runtimeOk == "true"),
        serverE2EPassed: ($verifyOk == "true"),
        aGuardPassed: ($aGuard == "true")
      },
      passed: ($passed == "true")
    }' > "$PLAN3_DIR/gate-result.json"

  if [[ "$passed" != "true" ]]; then
    echo "[plan3] gate failed. see $PLAN3_DIR/gate-result.json" >&2
    exit 1
  fi
}

write_index() {
  jq -n \
    --arg generatedAt "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    --arg session "$SESSION_ID" \
    --arg baseline "$REPORT_DIR/baseline.json" \
    --arg phaseStatus "$REPORT_DIR/phase-status.json" \
    --arg plan1Gate "$PLAN1_DIR/gate-result.json" \
    --arg plan2Gate "$PLAN2_DIR/gate-result.json" \
    --arg plan3Gate "$PLAN3_DIR/gate-result.json" \
    --arg reconA "$PLAN1_DIR/recon-a.json" \
    --arg reconB "$PLAN1_DIR/recon-b.json" \
    --arg selectorDiff "$PLAN1_DIR/selector-routing-diff.json" \
    --arg e2eA "$PLAN2_DIR/e2e-a/deploy-or-connect.json" \
    --arg e2eB "$PLAN2_DIR/e2e-b/deploy-or-connect.json" \
    --arg f07 "$PLAN2_DIR/f07-status.json" \
    --arg serverDrift "$PLAN3_DIR/runtime-drift.json" \
    --arg serverE2E "$PLAN3_DIR/server-e2e/deploy-or-connect.json" \
    --arg rollback "$PLAN3_DIR/rollback-pack.md" \
    '{
      generatedAt: $generatedAt,
      sessionId: $session,
      baseline: $baseline,
      phases: {
        phaseStatus: $phaseStatus,
        plan1Gate: $plan1Gate,
        plan2Gate: $plan2Gate,
        plan3Gate: $plan3Gate
      },
      artifacts: {
        plan1: {
          reconA: $reconA,
          reconB: $reconB,
          selectorDiff: $selectorDiff
        },
        plan2: {
          e2eA: $e2eA,
          e2eB: $e2eB,
          f07Status: $f07
        },
        plan3: {
          runtimeDrift: $serverDrift,
          serverE2E: $serverE2E,
          rollbackPack: $rollback
        }
      }
    }' > "$REPORT_DIR/index.json"
}

main() {
  parse_args "$@"
  ensure_rpc_url
  init_dirs
  write_baseline
  plan1_ab
  plan2_onchain
  plan3_server
  write_index
  echo "3-plan execution completed: $REPORT_DIR"
  echo "index: $REPORT_DIR/index.json"
}

main "$@"
