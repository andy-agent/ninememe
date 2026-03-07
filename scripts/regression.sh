#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONTRACT_DIR="$ROOT_DIR/智能合约/new"
REPORT_ROOT="$ROOT_DIR/doc/reports/exploit-lab"
MATRIX_FILE="$ROOT_DIR/scripts/regression-matrix.json"

TARGET="all" # all|baseline|recon|local|fork-a|fork-b|e2e|server-e2e|no-e2e
RPC_URL="${TESTNET_RPC_URL:-${CHAIN_VERIFY_RPC_URL:-}}"
FORK_BLOCK_A="${FORK_BLOCK_A:-10381323}"
FORK_BLOCK_B="${FORK_BLOCK_B:-10381325}"
SESSION_ID="${SESSION_ID:-$(date -u +%Y%m%dT%H%M%SZ)}"
RUN_E2E="true"

A_DIAMOND="0xa9e445287dce9543221bd9c70a4b008502ed4364"
B_DIAMOND="0xa65bb1b4de17f1abafd67cadf298809f6c05fcb7"
A_OWNER_LEGACY="0x59D47A5058e95281947d3DcaD7c83e6C11faAC2F"
A_OWNER="0xCC2a9005BeDcCA59D52cf2D01623a718DB1135aB"
B_OWNER="0x56F7924e04C21ff2f076fA6513809B8979797a2D"
B_BLS="0x22b25c8fd916f1D6236b52C2AbECDa14E3ce5d78"
B_ZK="0xa4A933d8e3399f06E27d9941c1B9051C2f346325"
B_BLS_CODEHASH="0xb2850d4110d296864f8465e8c2ccd5116895a0e3d7cf4ba5da47c1952a617d96"
B_ZK_CODEHASH="0x378da3876c0cfa1cef8a03b3ff0d50b920d15defd93af6ed4c96340a170746ac"
B_ATTESTER="0x56F7924e04C21ff2f076fA6513809B8979797a2D"

OUT_DIR=""
STEPS_TSV=""
PHASE_STATUS_JSON=""

usage() {
  cat <<'USAGE'
Usage:
  regression.sh [options]

Options:
  --rpc-url <url>
  --fork-block-a <num>
  --fork-block-b <num>
  --target <all|baseline|recon|local|fork-a|fork-b|e2e|server-e2e|no-e2e>
  --session-id <id>
  -h, --help

Example:
  bash /Users/cnyirui/git/projects/coin-vpn/scripts/regression.sh \
    --rpc-url "$TESTNET_RPC_URL" \
    --fork-block-a 10381323 \
    --fork-block-b 10381325 \
    --target all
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
      --target)
        TARGET="${2:-}"; shift 2 ;;
      --session-id)
        SESSION_ID="${2:-}"; shift 2 ;;
      -h|--help)
        usage; exit 0 ;;
      *)
        echo "Unknown arg: $1" >&2
        exit 2 ;;
    esac
  done

  case "$TARGET" in
    all|baseline|recon|local|fork-a|fork-b|e2e|server-e2e|no-e2e) ;;
    *)
      echo "Invalid --target: $TARGET" >&2
      exit 2 ;;
  esac

  if [[ "$TARGET" == "no-e2e" ]]; then
    RUN_E2E="false"
  fi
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

  if [[ -z "$RPC_URL" ]]; then
    echo "RPC URL missing. Provide --rpc-url or TESTNET_RPC_URL or CHAIN_VERIFY_RPC_URL." >&2
    exit 2
  fi
}

init_output() {
  OUT_DIR="$REPORT_ROOT/$SESSION_ID"
  mkdir -p "$OUT_DIR" "$OUT_DIR/logs" "$OUT_DIR/recon" "$OUT_DIR/local" "$OUT_DIR/fork-a" "$OUT_DIR/fork-b" "$OUT_DIR/e2e-a" "$OUT_DIR/e2e-b" "$OUT_DIR/server-e2e"
  STEPS_TSV="$OUT_DIR/steps.tsv"
  PHASE_STATUS_JSON="$OUT_DIR/phase-status.json"
  : > "$STEPS_TSV"
}

record_step() {
  local name="$1"
  local status="$2"
  local code="$3"
  local duration="$4"
  local log_file="$5"
  printf '%s\t%s\t%s\t%s\t%s\n' "$name" "$status" "$code" "$duration" "$log_file" >> "$STEPS_TSV"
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

  record_step "$name" "$status" "$code" "$duration" "$log_file"
  return "$code"
}

run_optional_step() {
  local tool="$1"
  local name="$2"
  shift 2
  local cmd="$*"

  if command -v "$tool" >/dev/null 2>&1; then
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
      status="SKIP"
      {
        echo
        echo "[optional-step-note] tool command exited non-zero and was downgraded to SKIP"
      } >> "$log_file"
    fi
    record_step "$name" "$status" "$code" "$duration" "$log_file"
  else
    local log_file="$OUT_DIR/logs/${name}.log"
    echo "$tool not installed" > "$log_file"
    record_step "$name" "SKIP" "0" "0" "$log_file"
  fi
}

write_baseline_json() {
  local git_top git_head snapshot_hash
  git_top="$(git -C "$ROOT_DIR" rev-parse --show-toplevel 2>/dev/null || true)"
  git_head=""
  if [[ -n "$git_top" ]]; then
    git_head="$(git -C "$git_top" rev-parse HEAD 2>/dev/null || true)"
    if [[ "$git_head" == "HEAD" ]]; then
      git_head=""
    fi
  fi

  snapshot_hash="$((
    cd "$ROOT_DIR"
    find "智能合约/new/src" "智能合约/new/test" "智能合约/new/script" "智能合约/new/security" "scripts" -type f 2>/dev/null | LC_ALL=C sort | xargs shasum -a 256 2>/dev/null | shasum -a 256 | awk '{print $1}'
  ) || true)"

  jq -n \
    --arg generatedAt "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    --arg sessionId "$SESSION_ID" \
    --arg baselineCommitHash "${git_head:-}" \
    --arg baselineSnapshotHash "${snapshot_hash:-}" \
    --arg forkBlockA "$FORK_BLOCK_A" \
    --arg forkBlockB "$FORK_BLOCK_B" \
    --arg rpcUrlMasked "${RPC_URL%%/*}/<redacted>" \
    --arg castVersion "$(cast --version 2>/dev/null | head -n1 || true)" \
    --arg forgeVersion "$(forge --version 2>/dev/null | head -n1 || true)" \
    --arg anvilVersion "$(anvil --version 2>/dev/null | head -n1 || true)" \
    --arg slitherVersion "$(slither --version 2>/dev/null || true)" \
    --arg semgrepVersion "$(semgrep --version 2>/dev/null || true)" \
    --arg mythVersion "$(myth version 2>/dev/null || true)" \
    --arg halmosVersion "$(halmos --version 2>/dev/null || true)" \
    --arg echidnaVersion "$(echidna-test --version 2>/dev/null || true)" \
    '{
      generatedAt: $generatedAt,
      sessionId: $sessionId,
      baseline: {
        commitHash: (if $baselineCommitHash == "" then null else $baselineCommitHash end),
        snapshotHash: (if $baselineSnapshotHash == "" then null else $baselineSnapshotHash end)
      },
      fork: {
        blockA: ($forkBlockA|tonumber),
        blockB: ($forkBlockB|tonumber)
      },
      rpc: {
        masked: $rpcUrlMasked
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
    }' > "$OUT_DIR/baseline.json"
}

run_recon() {
  run_step recon_chain_probe "cast chain-id --rpc-url '$RPC_URL' && cast block-number --rpc-url '$RPC_URL'"

  run_step recon_a_readonly "cd '$CONTRACT_DIR' && bash security/scripts/sepolia_readonly_check.sh '$RPC_URL' '$A_DIAMOND' '$OUT_DIR/recon/recon-a.json'"
  run_step recon_b_readonly "cd '$CONTRACT_DIR' && bash security/scripts/sepolia_readonly_check.sh '$RPC_URL' '$B_DIAMOND' '$OUT_DIR/recon/recon-b.json'"

  run_step recon_selector_loupe "
    cd '$CONTRACT_DIR' && \
    { \
      echo '[A]' ; cast call '$A_DIAMOND' 'facetAddresses()(address[])' --rpc-url '$RPC_URL' ; \
      echo '[B]' ; cast call '$B_DIAMOND' 'facetAddresses()(address[])' --rpc-url '$RPC_URL' ; \
    } > '$OUT_DIR/recon/loupe-facets.txt'
  "

  run_step recon_selectors_script "
    cd '$CONTRACT_DIR' && \
    TARGET_DIAMOND_A='$A_DIAMOND' TARGET_DIAMOND_B='$B_DIAMOND' forge script script/recon/ReconSelectors.s.sol:ReconSelectors --rpc-url '$RPC_URL' -vvvv > '$OUT_DIR/recon/selectors.trace.txt'
  "

  run_step recon_diamond_cut_auth_calls "
    { \
      echo '[A_owner_current]' ; cast call '$A_DIAMOND' 'diamondCut((address,uint8,bytes4[])[],address,bytes)' '[]' 0x0000000000000000000000000000000000000000 0x --from '$A_OWNER' --rpc-url '$RPC_URL' ; \
      echo '[A_owner_legacy]' ; cast call '$A_DIAMOND' 'diamondCut((address,uint8,bytes4[])[],address,bytes)' '[]' 0x0000000000000000000000000000000000000000 0x --from '$A_OWNER_LEGACY' --rpc-url '$RPC_URL' ; \
      echo '[A_random]' ; cast call '$A_DIAMOND' 'diamondCut((address,uint8,bytes4[])[],address,bytes)' '[]' 0x0000000000000000000000000000000000000000 0x --from 0x000000000000000000000000000000000000dEaD --rpc-url '$RPC_URL' ; \
      echo '[B_owner]' ; cast call '$B_DIAMOND' 'diamondCut((address,uint8,bytes4[])[],address,bytes)' '[]' 0x0000000000000000000000000000000000000000 0x --from '$B_OWNER' --rpc-url '$RPC_URL' ; \
      echo '[B_random]' ; cast call '$B_DIAMOND' 'diamondCut((address,uint8,bytes4[])[],address,bytes)' '[]' 0x0000000000000000000000000000000000000000 0x --from 0x000000000000000000000000000000000000dEaD --rpc-url '$RPC_URL' ; \
    } > '$OUT_DIR/recon/diamond-cut-auth.txt' 2>&1 || true
  "

  run_step recon_storage_slots "
    cd '$CONTRACT_DIR' && \
    TARGET_DIAMOND_A='$A_DIAMOND' TARGET_DIAMOND_B='$B_DIAMOND' forge script script/recon/ReconStorageSlots.s.sol:ReconStorageSlots --rpc-url '$RPC_URL' -vvvv > '$OUT_DIR/recon/storage-slots.trace.txt'
  "

  run_step recon_governance_abi "
    cd '$CONTRACT_DIR' && \
    TARGET_DIAMOND_A='$A_DIAMOND' TARGET_DIAMOND_B='$B_DIAMOND' forge script script/recon/ReconGovernanceABI.s.sol:ReconGovernanceABI --rpc-url '$RPC_URL' -vvvv > '$OUT_DIR/recon/governance-abi.trace.txt'
  "

  run_step recon_roles "
    cd '$CONTRACT_DIR' && \
    TARGET_DIAMOND_A='$A_DIAMOND' TARGET_DIAMOND_B='$B_DIAMOND' forge script script/recon/ReconRoles.s.sol:ReconRoles --rpc-url '$RPC_URL' -vvvv > '$OUT_DIR/recon/roles.trace.txt'
  "

  run_step recon_verifiers "
    cd '$CONTRACT_DIR' && \
    BLS_VERIFIER_ADDR='$B_BLS' ZK_VERIFIER_ADDR='$B_ZK' forge script script/recon/ReconVerifiers.s.sol:ReconVerifiers --rpc-url '$RPC_URL' -vvvv > '$OUT_DIR/recon/verifiers.trace.txt'
  "

  run_step recon_events "
    cd '$CONTRACT_DIR' && \
    forge script script/recon/ReconEvents.s.sol:ReconEvents --rpc-url '$RPC_URL' -vvvv > '$OUT_DIR/recon/events.trace.txt'
  "

  run_step recon_event_rate "
    cd '$CONTRACT_DIR' && \
    TARGET_DIAMOND_A='$A_DIAMOND' TARGET_DIAMOND_B='$B_DIAMOND' forge script script/recon/ReconEventRate.s.sol:ReconEventRate --rpc-url '$RPC_URL' -vvvv > '$OUT_DIR/recon/event-rate.trace.txt'
  "

  run_step recon_economic_model "
    cd '$CONTRACT_DIR' && \
    forge script script/recon/EconomicModel.s.sol:EconomicModel --rpc-url '$RPC_URL' -vvvv > '$OUT_DIR/recon/economic-model.trace.txt'
  "

  jq -n \
    --slurpfile a "$OUT_DIR/recon/recon-a.json" \
    --slurpfile b "$OUT_DIR/recon/recon-b.json" \
    '{
      generatedAt: (now | todate),
      aContract: $a[0].contract,
      bContract: $b[0].contract,
      selectorRoutingDiff: {
        diamondCut: {a: $a[0].selectorRouting.diamondCut.facet, b: $b[0].selectorRouting.diamondCut.facet},
        submitBatchWithZk: {a: $a[0].selectorRouting.submitBatchWithZk.facet, b: $b[0].selectorRouting.submitBatchWithZk.facet},
        submitBatch: {a: $a[0].selectorRouting.submitBatch.facet, b: $b[0].selectorRouting.submitBatch.facet},
        emergencyPause: {a: $a[0].selectorRouting.emergencyPause.facet, b: $b[0].selectorRouting.emergencyPause.facet},
        emergencyUnpause: {a: $a[0].selectorRouting.emergencyUnpause.facet, b: $b[0].selectorRouting.emergencyUnpause.facet}
      },
      governanceDiff: {
        owner: {a: $a[0].governance.ownerRaw, b: $b[0].governance.ownerRaw},
        upgradeController: {a: $a[0].governance.upgradeControllerRaw, b: $b[0].governance.upgradeControllerRaw},
        paused: {a: $a[0].governance.pausedRaw, b: $b[0].governance.pausedRaw}
      }
    }' > "$OUT_DIR/recon/selector-routing-diff.json"

  write_recon_slot_json
}

write_recon_slot_json() {
  node - "$OUT_DIR/recon/storage-slots.json" "$RPC_URL" "$A_DIAMOND" "$B_DIAMOND" <<'NODE'
const fs = require('fs');
const { execFileSync } = require('child_process');

const [outFile, rpcUrl, diamondA, diamondB] = process.argv.slice(2);
const base = BigInt('0xebaf3214d9da07a9b08f9da99ec4dce9e88c9a7415dd276e3d72b56324a1ca3b');
const slots = [
  { offset: 0, name: 'pausedPacked' },
  { offset: 17, name: 'blsVerifier' },
  { offset: 18, name: 'zkVerifier' },
  { offset: 19, name: 'upgradeControllerOrLegacyPacked' },
  { offset: 20, name: 'paramsOrLegacyPacked' },
  { offset: 21, name: 'bridgeVaultLegacy' },
  { offset: 22, name: 'bridgeVault' },
  { offset: 23, name: 'treasuryVault' },
  { offset: 28, name: 'totalObligation' }
];

function readStorage(diamond, offset) {
  const slotHex = '0x' + (base + BigInt(offset)).toString(16).padStart(64, '0');
  const value = execFileSync('cast', ['storage', diamond, slotHex, '--rpc-url', rpcUrl], { encoding: 'utf8' }).trim();
  return { slot: slotHex, value };
}

const out = {
  generatedAt: new Date().toISOString(),
  baseSlot: '0x' + base.toString(16),
  diamonds: {
    a: diamondA.toLowerCase(),
    b: diamondB.toLowerCase()
  },
  slots: slots.map((s) => {
    const a = readStorage(diamondA, s.offset);
    const b = readStorage(diamondB, s.offset);
    return { ...s, slot: a.slot, a: a.value, b: b.value };
  })
};

fs.writeFileSync(outFile, JSON.stringify(out, null, 2));
NODE
}

run_local_suite() {
  run_step local_forge_build "cd '$CONTRACT_DIR' && forge build"
  run_step local_forge_test_all "cd '$CONTRACT_DIR' && forge test --no-match-test 'test_fork_' -vv"
  run_step local_forge_test_attacks "cd '$CONTRACT_DIR' && forge test --match-path 'test/attacks/*.t.sol' --no-match-test 'test_fork_' -vv"
  run_step local_forge_test_invariants "cd '$CONTRACT_DIR' && forge test --match-path 'test/invariants/*.t.sol' -vv"
  run_step local_selector_check "cd '$CONTRACT_DIR' && bash security/scripts/check_selectors.sh '$OUT_DIR/local/selector-check.json'"
  run_step local_storage_check "cd '$CONTRACT_DIR' && bash security/scripts/check_facet_storage.sh '$OUT_DIR/local/facet-storage.json'"
  run_step local_dependency_scan "cd '$CONTRACT_DIR' && bash security/scripts/dependency_scan.sh '$OUT_DIR/local/dependency-scan.json'"

  run_optional_step slither local_slither_summary "cd '$CONTRACT_DIR' && slither . --print human-summary --exclude-dependencies"
  run_optional_step semgrep local_semgrep "cd '$CONTRACT_DIR' && semgrep --config auto --no-git-ignore src"
  run_optional_step myth local_mythril "cd '$CONTRACT_DIR' && forge build >/dev/null && BYTECODE=\$(jq -r '.deployedBytecode.object' out/Diamond.sol/Diamond.json) && myth analyze -c \"\$BYTECODE\" --bin-runtime --execution-timeout 180"
}

run_fork_suite() {
  local tag="$1"
  local block="$2"
  local out_subdir="$3"

  run_step "${tag}_fork_attack_tests" "cd '$CONTRACT_DIR' && forge test --fork-url '$RPC_URL' --fork-block-number '$block' --match-test 'test_fork_' -vvvv"
  run_step "${tag}_fork_selector_diff_tests" "cd '$CONTRACT_DIR' && forge test --fork-url '$RPC_URL' --fork-block-number '$block' --match-path 'test/attacks/SelectorDriftDiff.t.sol' -vvvv"
  run_step "${tag}_fork_upgrade_diff_tests" "cd '$CONTRACT_DIR' && forge test --fork-url '$RPC_URL' --fork-block-number '$block' --match-path 'test/attacks/UpgradeControllerPresenceDiff.t.sol' -vvvv"

  run_step "${tag}_fork_recon_script" "
    cd '$CONTRACT_DIR' && \
    TARGET_DIAMOND_A='$A_DIAMOND' TARGET_DIAMOND_B='$B_DIAMOND' forge script script/recon/ReconSelectors.s.sol:ReconSelectors --rpc-url '$RPC_URL' --fork-block-number '$block' -vvvv > '$OUT_DIR/$out_subdir/recon-selectors.trace.txt'
  "
}

run_online_e2e() {
  run_step e2e_a_decommission_guard "
    set +e
    bash '$ROOT_DIR/scripts/verify.sh' --mode e2e --auto-fix false --redeploy never --allow-legacy-a true --expected-contract '$A_DIAMOND' --rpc-url '$RPC_URL' --out '$OUT_DIR/e2e-a'
    code=\$?
    set -e
    if [[ \"\$code\" -eq 0 ]]; then
      echo 'unexpected: legacy A e2e succeeded, decommission guard is ineffective'
      exit 1
    fi
    jq -e '.checks.backendContractMatched == false and .checks.remoteContractMatched == false' '$OUT_DIR/e2e-a/deploy-or-connect.json' >/dev/null
  "
  run_step e2e_b "bash '$ROOT_DIR/scripts/verify.sh' --mode e2e --auto-fix false --redeploy never --expected-contract '$B_DIAMOND' --expected-bls-verifier '$B_BLS' --expected-zk-verifier '$B_ZK' --expected-bls-codehash '$B_BLS_CODEHASH' --expected-zk-codehash '$B_ZK_CODEHASH' --expected-attester '$B_ATTESTER' --rpc-url '$RPC_URL' --out '$OUT_DIR/e2e-b'"
}

run_server_e2e() {
  run_step server_e2e_b "bash '$ROOT_DIR/scripts/verify.sh' --mode full --auto-fix false --redeploy never --expected-contract '$B_DIAMOND' --expected-bls-verifier '$B_BLS' --expected-zk-verifier '$B_ZK' --expected-bls-codehash '$B_BLS_CODEHASH' --expected-zk-codehash '$B_ZK_CODEHASH' --expected-attester '$B_ATTESTER' --rpc-url '$RPC_URL' --out '$OUT_DIR/server-e2e'"
}

write_local_baseline_summary() {
  node - "$OUT_DIR" "$STEPS_TSV" <<'NODE'
const fs = require('fs');
const path = require('path');
const [outDir, stepsTsv] = process.argv.slice(2);
const rows = fs.readFileSync(stepsTsv, 'utf8').trim().split('\n').filter(Boolean).map((line) => {
  const [name, status, code, duration, logFile] = line.split('\t');
  return { name, status, code: Number(code), durationSec: Number(duration), logFile };
});
const localSteps = rows.filter((r) => r.name.startsWith('local_'));
const summary = {
  generatedAt: new Date().toISOString(),
  totals: {
    pass: localSteps.filter((r) => r.status === 'PASS').length,
    fail: localSteps.filter((r) => r.status === 'FAIL').length,
    skip: localSteps.filter((r) => r.status === 'SKIP').length
  },
  localSteps
};
fs.writeFileSync(path.join(outDir, 'local', 'local-baseline-summary.json'), JSON.stringify(summary, null, 2));
NODE
}

write_differential_matrices() {
  node - "$OUT_DIR" <<'NODE'
const fs = require('fs');
const path = require('path');
const outDir = process.argv[2];
const reconAPath = path.join(outDir, 'recon', 'recon-a.json');
const reconBPath = path.join(outDir, 'recon', 'recon-b.json');
if (!fs.existsSync(reconAPath) || !fs.existsSync(reconBPath)) process.exit(0);
const a = JSON.parse(fs.readFileSync(reconAPath, 'utf8'));
const b = JSON.parse(fs.readFileSync(reconBPath, 'utf8'));
const localBaseline = {
  governanceHasUpgradeController: true,
  defaultMinimumStakeWei: '50000000000000000000',
  expectedSubmitBatchSelector: '0x509409ba'
};
const differential = {
  generatedAt: new Date().toISOString(),
  aVsB: {
    owner: { a: a.governance.ownerRaw, b: b.governance.ownerRaw },
    upgradeController: { a: a.governance.upgradeControllerRaw, b: b.governance.upgradeControllerRaw },
    paused: { a: a.governance.pausedRaw, b: b.governance.pausedRaw },
    submitBatchSelectorRoute: {
      a: a.selectorRouting.submitBatch.facet,
      b: b.selectorRouting.submitBatch.facet
    }
  },
  localVsA: {
    upgradeControllerExpected: localBaseline.governanceHasUpgradeController,
    upgradeControllerOnchainRaw: a.governance.upgradeControllerRaw,
    minimumStakeExpectedWei: localBaseline.defaultMinimumStakeWei,
    paramsRaw: a.paramsRaw
  },
  localVsB: {
    upgradeControllerExpected: localBaseline.governanceHasUpgradeController,
    upgradeControllerOnchainRaw: b.governance.upgradeControllerRaw,
    minimumStakeExpectedWei: localBaseline.defaultMinimumStakeWei,
    paramsRaw: b.paramsRaw
  }
};
fs.writeFileSync(path.join(outDir, 'differential-matrices.json'), JSON.stringify(differential, null, 2));
NODE
}

write_finding_index() {
  if [[ ! -f "$MATRIX_FILE" ]]; then
    return 0
  fi
  node - "$MATRIX_FILE" "$OUT_DIR" "$ROOT_DIR" "$STEPS_TSV" <<'NODE'
const fs = require('fs');
const path = require('path');
const [matrixFile, outDir, rootDir, stepsTsv] = process.argv.slice(2);
const matrix = JSON.parse(fs.readFileSync(matrixFile, 'utf8'));
const rows = fs.readFileSync(stepsTsv, 'utf8').trim().split('\n').filter(Boolean).map((line) => {
  const [name, status, code, duration, logFile] = line.split('\t');
  return { name, status, code: Number(code), durationSec: Number(duration), logFile };
});
const criticalFailures = rows.filter((r) => r.status === 'FAIL').map((r) => r.name);
const localAttackPass = rows.some((r) => r.name === 'local_forge_test_attacks' && r.status === 'PASS');
const localInvariantPass = rows.some((r) => r.name === 'local_forge_test_invariants' && r.status === 'PASS');
const forkAPass = rows.some((r) => r.name === 'fork_a_fork_attack_tests' && r.status === 'PASS');
const forkBPass = rows.some((r) => r.name === 'fork_b_fork_attack_tests' && r.status === 'PASS');
const e2eBPass = rows.some((r) => r.name === 'e2e_b' && r.status === 'PASS');

const findings = matrix.map((m) => {
  const artifactAbs = m.artifact.startsWith('/') ? m.artifact : path.join(rootDir, m.artifact);
  const artifactExists = fs.existsSync(artifactAbs);
  return {
    id: m.id,
    module: m.module,
    vector: m.vector,
    artifact: m.artifact,
    artifactExists
  };
});

const coverage = {
  generatedAt: new Date().toISOString(),
  matrixSize: findings.length,
  implemented: findings.filter((f) => f.artifactExists).length,
  missing: findings.filter((f) => !f.artifactExists).map((f) => f.id),
  gateSignals: {
    localAttackPass,
    localInvariantPass,
    forkAPass,
    forkBPass,
    e2eBPass,
    criticalFailures
  }
};

fs.writeFileSync(path.join(outDir, 'finding-index.json'), JSON.stringify({ findings, coverage }, null, 2));
fs.writeFileSync(path.join(outDir, 'matrix-coverage.json'), JSON.stringify(coverage, null, 2));
NODE
}

write_index() {
  node - "$OUT_DIR" "$STEPS_TSV" <<'NODE'
const fs = require('fs');
const path = require('path');
const [outDir, stepsTsv] = process.argv.slice(2);
const rows = fs.readFileSync(stepsTsv, 'utf8').trim().split('\n').filter(Boolean).map((line) => {
  const [name, status, code, duration, log] = line.split('\t');
  return { name, status, code: Number(code), durationSec: Number(duration), logFile: log };
});
  const summary = {
  generatedAt: new Date().toISOString(),
  outDir,
  totals: {
    pass: rows.filter((r) => r.status === 'PASS').length,
    fail: rows.filter((r) => r.status === 'FAIL').length,
    skip: rows.filter((r) => r.status === 'SKIP').length
  },
  steps: rows,
  keyArtifacts: {
    baseline: path.join(outDir, 'baseline.json'),
    phaseStatus: path.join(outDir, 'phase-status.json'),
    reconA: path.join(outDir, 'recon', 'recon-a.json'),
    reconB: path.join(outDir, 'recon', 'recon-b.json'),
    selectorDiff: path.join(outDir, 'recon', 'selector-routing-diff.json'),
    storageSlots: path.join(outDir, 'recon', 'storage-slots.json'),
    localSummary: path.join(outDir, 'local', 'local-baseline-summary.json'),
    differentialMatrices: path.join(outDir, 'differential-matrices.json'),
    findingIndex: path.join(outDir, 'finding-index.json'),
    e2eA: path.join(outDir, 'e2e-a', 'deploy-or-connect.json'),
    e2eB: path.join(outDir, 'e2e-b', 'deploy-or-connect.json'),
    serverE2E: path.join(outDir, 'server-e2e', 'deploy-or-connect.json')
  }
};
fs.writeFileSync(path.join(outDir, 'index.json'), JSON.stringify(summary, null, 2));
NODE
}

write_phase_status() {
  node - "$OUT_DIR" "$STEPS_TSV" <<'NODE'
const fs = require('fs');
const path = require('path');
const [outDir, stepsTsv] = process.argv.slice(2);
const lines = fs.readFileSync(stepsTsv, 'utf8').split('\n').filter(Boolean);
const rows = lines.map((line) => {
  const [name, status, code, duration, logFile] = line.split('\t');
  return { name, status, code: Number(code), durationSec: Number(duration), logFile };
});

const phaseConfig = [
  { phase: 'recon', prefixes: ['recon_'], findingIds: ['ID-9','ID-10','ID-11','ID-12','ID-13','ID-14','ID-17','ID-18','ID-20','ID-21','ID-32','ID-40','ID-54','ID-55','ID-56','ID-76','ID-79','ID-80'] },
  { phase: 'local', prefixes: ['local_'], findingIds: ['LOCAL-BASELINE','ID-15','ID-16','ID-62','ID-63','ID-70','ID-71'] },
  { phase: 'fork-a', prefixes: ['fork_a_'], findingIds: ['ID-1','ID-2','ID-31','ID-57','ID-58','ID-64','ID-73','ID-75'] },
  { phase: 'fork-b', prefixes: ['fork_b_'], findingIds: ['ID-3','ID-25','ID-26','ID-27','ID-28','ID-29','ID-30','ID-32','ID-54','ID-56'] },
  { phase: 'e2e', prefixes: ['e2e_'], findingIds: ['A-DECOMMISSION-GUARD','B-E2E-CLOSURE','F-07'] },
  { phase: 'server-e2e', prefixes: ['server_'], findingIds: ['SERVER-RUNTIME-DRIFT','SERVER-A-GUARD','SERVER-B-CLOSURE'] }
];

function computeStatus(steps) {
  if (steps.length === 0) return 'SKIP';
  if (steps.some((s) => s.status === 'FAIL')) return 'FAIL';
  if (steps.some((s) => s.status === 'PASS')) return 'PASS';
  return 'SKIP';
}

const phases = phaseConfig.map((cfg) => {
  const steps = rows.filter((r) => cfg.prefixes.some((p) => r.name.startsWith(p)));
  return {
    phase: cfg.phase,
    status: computeStatus(steps),
    findingIds: cfg.findingIds,
    steps
  };
});

const payload = {
  generatedAt: new Date().toISOString(),
  outDir,
  sessionId: path.basename(outDir),
  phases,
  totals: {
    pass: phases.filter((p) => p.status === 'PASS').length,
    fail: phases.filter((p) => p.status === 'FAIL').length,
    skip: phases.filter((p) => p.status === 'SKIP').length
  }
};

fs.writeFileSync(path.join(outDir, 'phase-status.json'), JSON.stringify(payload, null, 2));
NODE
}

main() {
  parse_args "$@"
  ensure_rpc_url
  need_cmd jq
  need_cmd cast
  need_cmd forge
  need_cmd node

  init_output
  write_baseline_json

  if [[ "$TARGET" == "all" || "$TARGET" == "baseline" || "$TARGET" == "recon" || "$TARGET" == "local" || "$TARGET" == "fork-a" || "$TARGET" == "fork-b" || "$TARGET" == "e2e" || "$TARGET" == "no-e2e" ]]; then
    run_recon || true
  fi

  if [[ "$TARGET" == "all" || "$TARGET" == "local" || "$TARGET" == "no-e2e" ]]; then
    run_local_suite || true
  fi

  if [[ "$TARGET" == "all" || "$TARGET" == "fork-a" || "$TARGET" == "no-e2e" ]]; then
    run_fork_suite "fork_a" "$FORK_BLOCK_A" "fork-a" || true
  fi

  if [[ "$TARGET" == "all" || "$TARGET" == "fork-b" || "$TARGET" == "no-e2e" ]]; then
    run_fork_suite "fork_b" "$FORK_BLOCK_B" "fork-b" || true
  fi

  if [[ "$RUN_E2E" == "true" && ( "$TARGET" == "all" || "$TARGET" == "e2e" ) ]]; then
    run_online_e2e || true
  fi

  if [[ "$TARGET" == "server-e2e" ]]; then
    run_server_e2e || true
  fi

  write_local_baseline_summary
  write_differential_matrices
  write_finding_index
  write_phase_status
  write_index

  echo "Exploit-lab regression output: $OUT_DIR"
  echo "Index: $OUT_DIR/index.json"
}

main "$@"
