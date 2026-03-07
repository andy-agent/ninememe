#!/usr/bin/env bash
set -euo pipefail

CONTRACT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT_ROOT="$(cd "$CONTRACT_DIR/../.." && pwd)"
REPORT_BASE="$PROJECT_ROOT/doc/reports/security"

MODE="baseline" # baseline | full | live
OUT_DIR=""
SEPOLIA_RPC_URL="${SEPOLIA_RPC_URL:-}"
SEPOLIA_CONTRACT_ADDRESS="${SEPOLIA_CONTRACT_ADDRESS:-0xa9e445287dce9543221bd9c70a4b008502ed4364}"
INSTALL_TOOLS="${INSTALL_TOOLS:-false}"

usage() {
  cat <<'USAGE'
Usage:
  run_full_audit.sh [options]

Options:
  --mode baseline|full|live
  --out /abs/path
  --rpc-url https://...
  --contract 0x...
  --install-tools
  --help

Modes:
  baseline: local static + tests + fuzz + diamond checks
  full: baseline + fork/sepolia readonly checks (needs rpc-url)
  live: full + optional Sepolia broadcast/verify (needs deploy keys)
USAGE
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --mode)
        MODE="${2:-}"; shift 2 ;;
      --out)
        OUT_DIR="${2:-}"; shift 2 ;;
      --rpc-url)
        SEPOLIA_RPC_URL="${2:-}"; shift 2 ;;
      --contract)
        SEPOLIA_CONTRACT_ADDRESS="${2:-}"; shift 2 ;;
      --install-tools)
        INSTALL_TOOLS="true"; shift 1 ;;
      --help|-h)
        usage; exit 0 ;;
      *)
        echo "unknown arg: $1" >&2
        exit 2 ;;
    esac
  done

  case "$MODE" in
    baseline|full|live) ;;
    *)
      echo "invalid mode: $MODE" >&2
      exit 2 ;;
  esac
}

init_paths() {
  local ts
  ts="$(date -u +%Y%m%dT%H%M%SZ)"
  if [[ -z "$OUT_DIR" ]]; then
    OUT_DIR="$REPORT_BASE/$ts"
  fi
  mkdir -p "$OUT_DIR/logs"
  STEPS_TSV="$OUT_DIR/steps.tsv"
  SUMMARY_JSON="$OUT_DIR/summary.json"
  SUMMARY_MD="$OUT_DIR/summary.md"
  : >"$STEPS_TSV"
}

record_step() {
  local name="$1"
  local status="$2"
  local code="$3"
  local duration="$4"
  local log_file="$5"
  printf '%s\t%s\t%s\t%s\t%s\n' "$name" "$status" "$code" "$duration" "$log_file" >>"$STEPS_TSV"
}

run_step() {
  local name="$1"
  shift
  local cmd="$*"
  local log_file="$OUT_DIR/logs/${name}.log"
  local start end code duration status
  start="$(date +%s)"
  set +e
  bash -lc "cd '$CONTRACT_DIR' && $cmd" >"$log_file" 2>&1
  code="$?"
  set -e
  end="$(date +%s)"
  duration="$((end - start))"
  status="PASS"
  if [[ "$code" -ne 0 ]]; then
    status="FAIL"
  fi
  if [[ "$code" -eq 0 ]] && [[ "$name" =~ ^(forge-test-|fork-) ]] && grep -q "No tests found in project" "$log_file"; then
    code=3
    status="FAIL"
  fi
  record_step "$name" "$status" "$code" "$duration" "$log_file"
}

record_skip() {
  local name="$1"
  local reason="$2"
  local log_file="$OUT_DIR/logs/${name}.log"
  printf '%s\n' "$reason" >"$log_file"
  record_step "$name" "SKIP" "0" "0" "$log_file"
}

tool_exists() {
  command -v "$1" >/dev/null 2>&1
}

run_slither_json_step() {
  local name="slither-json"
  local log_file="$OUT_DIR/logs/${name}.log"
  local start end code duration status
  start="$(date +%s)"
  set +e
  (
    cd "$CONTRACT_DIR"
    slither . --exclude-dependencies --json "$OUT_DIR/slither.json"
  ) >"$log_file" 2>&1
  code="$?"
  set -e
  end="$(date +%s)"
  duration="$((end - start))"

  # slither often returns 255 when findings exist; treat as PASS for scan execution.
  if [[ "$code" -eq 0 || "$code" -eq 255 ]]; then
    status="PASS"
    code=0
  else
    status="FAIL"
  fi
  record_step "$name" "$status" "$code" "$duration" "$log_file"
}

run_baseline() {
  run_step "forge-build" "forge build"
  run_step "forge-test-all" "forge test"
  run_step "forge-test-attacks" "forge test --match-path 'test/attacks/*.t.sol'"
  run_step "forge-test-defenses" "forge test --match-path 'test/defenses/*.t.sol'"
  run_step "forge-test-invariants" "forge test --match-path 'test/invariants/*.t.sol'"
  run_step "selector-collision-check" "bash security/scripts/check_selectors.sh '$OUT_DIR/selector-check.json'"
  run_step "facet-storage-check" "bash security/scripts/check_facet_storage.sh '$OUT_DIR/facet-storage.json'"
  run_step "dependency-scan" "bash security/scripts/dependency_scan.sh '$OUT_DIR/dependency-scan.json'"

  if tool_exists slither; then
    run_step "slither-summary" "slither . --print human-summary --exclude-dependencies"
    run_slither_json_step
  else
    record_skip "slither-summary" "slither not installed"
    record_skip "slither-json" "slither not installed"
  fi

  if tool_exists myth; then
    run_mythril_step
  else
    record_skip "mythril-scan" "mythril(myth) not installed"
  fi

  if tool_exists semgrep; then
    run_step "semgrep-solidity" "semgrep --config auto --no-git-ignore src"
  else
    record_skip "semgrep-solidity" "semgrep not installed"
  fi

  run_echidna_step
}

run_echidna_step() {
  if tool_exists echidna-test; then
    run_step "echidna-bond" "echidna-test test/echidna/BondEchidna.sol --contract BondEchidna --config config.yaml"
    return 0
  fi
  if tool_exists echidna; then
    run_step "echidna-bond" "echidna test/echidna/BondEchidna.sol --contract BondEchidna --config config.yaml"
    return 0
  fi
  record_skip "echidna-bond" "echidna/echidna-test not installed"
}

run_mythril_step() {
  local name="mythril-scan"
  local log_file="$OUT_DIR/logs/${name}.log"
  local start end code duration status
  local artifact bytecode
  start="$(date +%s)"
  set +e
  (
    cd "$CONTRACT_DIR"
    artifact="$CONTRACT_DIR/out/Diamond.sol/Diamond.json"
    if [[ ! -f "$artifact" ]]; then
      forge build >/dev/null
    fi
    bytecode="$(jq -r '.deployedBytecode.object // empty' "$artifact")"
    if [[ -z "$bytecode" || "$bytecode" == "0x" ]]; then
      echo "missing deployed bytecode in $artifact" >&2
      exit 2
    fi
    [[ "${bytecode:0:2}" == "0x" ]] || bytecode="0x$bytecode"
    myth analyze -c "$bytecode" --bin-runtime --execution-timeout 300
  ) >"$log_file" 2>&1
  code="$?"
  set -e
  end="$(date +%s)"
  duration="$((end - start))"

  if grep -q "mythril.interfaces.cli \[ERROR\]" "$log_file" || grep -q "Traceback (most recent call last)" "$log_file"; then
    code=1
  elif [[ "$code" -ne 0 ]] && grep -q "SWC ID:" "$log_file"; then
    # Mythril exits non-zero when vulnerabilities are reported.
    # Treat this as scan execution success and rely on log triage/reporting.
    code=0
  fi

  status="PASS"
  if [[ "$code" -ne 0 ]]; then
    status="FAIL"
  fi
  record_step "$name" "$status" "$code" "$duration" "$log_file"
}

run_full_checks() {
  if [[ -z "$SEPOLIA_RPC_URL" ]]; then
    record_skip "sepolia-readonly-check" "rpc-url not provided"
    record_skip "fork-attack-suite" "rpc-url not provided"
    record_skip "fork-defense-suite" "rpc-url not provided"
    record_skip "fork-invariant-bond" "rpc-url not provided"
    return 0
  fi

  run_step "sepolia-readonly-check" "bash security/scripts/sepolia_readonly_check.sh '$SEPOLIA_RPC_URL' '$SEPOLIA_CONTRACT_ADDRESS' '$OUT_DIR/sepolia-readonly.json'"
  run_step "fork-attack-suite" "forge test --fork-url '$SEPOLIA_RPC_URL' --match-path 'test/attacks/*.t.sol'"
  run_step "fork-defense-suite" "forge test --fork-url '$SEPOLIA_RPC_URL' --match-path 'test/defenses/*.t.sol'"
  run_step "fork-invariant-bond" "forge test --fork-url '$SEPOLIA_RPC_URL' --match-path test/invariants/BondFuzz.t.sol"
}

run_live_checks() {
  if [[ -z "$SEPOLIA_RPC_URL" ]]; then
    record_skip "sepolia-live-deploy" "rpc-url not provided"
    return 0
  fi
  if [[ -z "${DEPLOYER_PK:-}" || -z "${RELAYER_PK_0:-}" || -z "${RELAYER_PK_1:-}" || -z "${RELAYER_PK_2:-}" || -z "${RELAYER_PK_3:-}" || -z "${RELAYER_PK_4:-}" ]]; then
    record_skip "sepolia-live-deploy" "deployer/relayer private keys are not fully configured in env"
    return 0
  fi
  if [[ -z "${BLS_VERIFIER_ADDR:-}" || -z "${ZK_VERIFIER_ADDR:-}" ]]; then
    record_skip "sepolia-live-deploy" "BLS_VERIFIER_ADDR or ZK_VERIFIER_ADDR is missing for real verifier mode"
    return 0
  fi

  run_step "sepolia-live-deploy" "forge script script/DeployAndNestedSmoke.s.sol:DeployAndNestedSmoke --rpc-url '$SEPOLIA_RPC_URL' --broadcast -vv"
  run_step "sepolia-live-readonly-postdeploy" "LIVE_DIAMOND=\$(jq -r '.transactions[] | select(.transactionType==\"CREATE\" and .contractName==\"Diamond\") | .contractAddress' broadcast/DeployAndNestedSmoke.s.sol/11155111/run-latest.json | tail -n 1); if [[ -z \"\$LIVE_DIAMOND\" || \"\$LIVE_DIAMOND\" == \"null\" ]]; then echo 'missing Diamond address in run-latest.json' >&2; exit 2; fi; bash security/scripts/sepolia_readonly_check.sh '$SEPOLIA_RPC_URL' \"\$LIVE_DIAMOND\" '$OUT_DIR/sepolia-live-readonly-postdeploy.json'"
  run_step "sync-project-info-md" "node '$PROJECT_ROOT/scripts/update_project_info.mjs' --rpc-url '$SEPOLIA_RPC_URL'"

  if [[ -n "${ETHERSCAN_API_KEY:-}" ]]; then
    record_skip "sepolia-live-verify" "source-verify pipeline requires per-contract constructor args; run dedicated verify script"
  else
    record_skip "sepolia-live-verify" "ETHERSCAN_API_KEY not provided"
  fi
}

build_summary() {
  node - "$STEPS_TSV" "$SUMMARY_JSON" "$SUMMARY_MD" "$MODE" "$OUT_DIR" <<'NODE'
const fs = require('fs');
const [stepsFile, outJson, outMd, mode, outDir] = process.argv.slice(2);
const rows = fs.readFileSync(stepsFile, 'utf8')
  .split('\n')
  .map((line) => line.trim())
  .filter(Boolean)
  .map((line) => {
    const [name, status, code, durationSec, logFile] = line.split('\t');
    return { name, status, code: Number(code), durationSec: Number(durationSec), logFile };
  });

const failed = rows.filter((r) => r.status === 'FAIL');
const skipped = rows.filter((r) => r.status === 'SKIP');
const passed = rows.filter((r) => r.status === 'PASS');

const payload = {
  generatedAt: new Date().toISOString(),
  mode,
  totals: {
    all: rows.length,
    passed: passed.length,
    failed: failed.length,
    skipped: skipped.length
  },
  failed,
  skipped,
  steps: rows,
  passed: failed.length === 0
};
fs.writeFileSync(outJson, JSON.stringify(payload, null, 2));

const md = [
  '# Security Audit Run Summary',
  '',
  `- generatedAt: ${payload.generatedAt}`,
  `- mode: ${mode}`,
  `- outDir: ${outDir}`,
  `- total: ${payload.totals.all}`,
  `- passed: ${payload.totals.passed}`,
  `- failed: ${payload.totals.failed}`,
  `- skipped: ${payload.totals.skipped}`,
  '',
  '## Steps',
  '| Step | Status | Code | Duration(s) | Log |',
  '|---|---:|---:|---:|---|'
];
for (const row of rows) {
  md.push(`| ${row.name} | ${row.status} | ${row.code} | ${row.durationSec} | ${row.logFile} |`);
}
if (failed.length > 0) {
  md.push('', '## Failed');
  for (const row of failed) {
    md.push(`- ${row.name}: ${row.logFile}`);
  }
}
if (skipped.length > 0) {
  md.push('', '## Skipped');
  for (const row of skipped) {
    md.push(`- ${row.name}: ${row.logFile}`);
  }
}
fs.writeFileSync(outMd, md.join('\n'));
NODE
}

main() {
  parse_args "$@"
  init_paths
  if [[ "$INSTALL_TOOLS" == "true" ]]; then
    run_step "install-audit-tools" "bash security/scripts/install_audit_tools.sh"
  fi
  run_baseline

  if [[ "$MODE" == "full" || "$MODE" == "live" ]]; then
    run_full_checks
  fi
  if [[ "$MODE" == "live" ]]; then
    run_live_checks
  fi

  build_summary
  echo "audit artifacts: $OUT_DIR"
  echo "summary json: $SUMMARY_JSON"
  echo "summary md: $SUMMARY_MD"

  if jq -e '.passed == true' "$SUMMARY_JSON" >/dev/null 2>&1; then
    exit 0
  fi
  exit 1
}

main "$@"
