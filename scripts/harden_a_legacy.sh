#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

A_DIAMOND_DEFAULT="0xa9e445287dce9543221bd9c70a4b008502ed4364"
OLD_OWNER_DEFAULT="0x59D47A5058e95281947d3DcaD7c83e6C11faAC2F"
TIMELOCK_DEFAULT="0xCC2a9005BeDcCA59D52cf2D01623a718DB1135aB"

RPC_URL="${TESTNET_RPC_URL:-${CHAIN_VERIFY_RPC_URL:-}}"
PRIVATE_KEY="${PRIVATE_KEY:-}"
A_DIAMOND="$A_DIAMOND_DEFAULT"
OLD_OWNER="$OLD_OWNER_DEFAULT"
TIMELOCK="$TIMELOCK_DEFAULT"
OUT_DIR="${OUT_DIR:-$ROOT_DIR/doc/reports/exploit-lab/a-hardening-$(date -u +%Y%m%dT%H%M%SZ)}"

usage() {
  cat <<'USAGE'
Usage:
  harden_a_legacy.sh [options]

Options:
  --rpc-url <url>
  --private-key <hex>
  --a-diamond <0x...>
  --old-owner <0x...>
  --timelock <0x...>
  --out <dir>
  -h, --help

Example:
  bash /Users/cnyirui/git/projects/coin-vpn/scripts/harden_a_legacy.sh \
    --rpc-url "$TESTNET_RPC_URL" \
    --private-key "$PRIVATE_KEY"
USAGE
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --rpc-url) RPC_URL="${2:-}"; shift 2 ;;
      --private-key) PRIVATE_KEY="${2:-}"; shift 2 ;;
      --a-diamond) A_DIAMOND="${2:-}"; shift 2 ;;
      --old-owner) OLD_OWNER="${2:-}"; shift 2 ;;
      --timelock) TIMELOCK="${2:-}"; shift 2 ;;
      --out) OUT_DIR="${2:-}"; shift 2 ;;
      -h|--help) usage; exit 0 ;;
      *) echo "Unknown arg: $1" >&2; exit 2 ;;
    esac
  done
}

need_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "missing command: $1" >&2
    exit 2
  fi
}

send_step() {
  local name="$1"; shift
  local tx receipt block tx_status gas
  echo "[step] $name"
  tx="$(cast send "$A_DIAMOND" "$@" --rpc-url "$RPC_URL" --private-key "$PRIVATE_KEY" | sed -n 's/^transactionHash[[:space:]]*//p' | tail -n1)"
  if [[ -z "$tx" ]]; then
    echo "cannot parse tx hash for step=$name" >&2
    exit 1
  fi
  receipt="$(cast receipt "$tx" --rpc-url "$RPC_URL" --json)"
  echo "$receipt" > "$OUT_DIR/${name}.receipt.json"
  block="$(jq -r '.blockNumber' <<<"$receipt")"
  tx_status="$(jq -r '.status' <<<"$receipt")"
  gas="$(jq -r '.gasUsed' <<<"$receipt")"
  echo "$name tx=$tx block=$block status=$tx_status gas=$gas" | tee -a "$OUT_DIR/tx-sequence.log"
}

verify_post_state() {
  local admin guardian default
  admin="$(cast keccak "ADMIN_ROLE")"
  guardian="$(cast keccak "GUARDIAN_ROLE")"
  default="0x0000000000000000000000000000000000000000000000000000000000000000"

  local owner_now paused
  owner_now="$(cast call "$A_DIAMOND" 'owner()(address)' --rpc-url "$RPC_URL")"
  paused="$(cast call "$A_DIAMOND" 'paused()(bool)' --rpc-url "$RPC_URL")"
  read -r threshold challengeWindow forcedInclusionDelay minimumStake <<<"$(cast call "$A_DIAMOND" 'getParams()(uint8,uint64,uint64,uint256)' --rpc-url "$RPC_URL" | tr '\n' ' ')"

  local old_default old_admin old_guardian new_default new_admin new_guardian
  old_default="$(cast call "$A_DIAMOND" 'hasRole(bytes32,address)(bool)' "$default" "$OLD_OWNER" --rpc-url "$RPC_URL")"
  old_admin="$(cast call "$A_DIAMOND" 'hasRole(bytes32,address)(bool)' "$admin" "$OLD_OWNER" --rpc-url "$RPC_URL")"
  old_guardian="$(cast call "$A_DIAMOND" 'hasRole(bytes32,address)(bool)' "$guardian" "$OLD_OWNER" --rpc-url "$RPC_URL")"
  new_default="$(cast call "$A_DIAMOND" 'hasRole(bytes32,address)(bool)' "$default" "$TIMELOCK" --rpc-url "$RPC_URL")"
  new_admin="$(cast call "$A_DIAMOND" 'hasRole(bytes32,address)(bool)' "$admin" "$TIMELOCK" --rpc-url "$RPC_URL")"
  new_guardian="$(cast call "$A_DIAMOND" 'hasRole(bytes32,address)(bool)' "$guardian" "$TIMELOCK" --rpc-url "$RPC_URL")"

  jq -n \
    --arg chainId "$(cast chain-id --rpc-url "$RPC_URL")" \
    --arg block "$(cast block-number --rpc-url "$RPC_URL")" \
    --arg ownerNow "$owner_now" \
    --arg paused "$paused" \
    --arg threshold "$threshold" \
    --arg challengeWindow "$challengeWindow" \
    --arg forcedInclusionDelay "$forcedInclusionDelay" \
    --arg minimumStake "$minimumStake" \
    --arg oldOwner "$OLD_OWNER" \
    --arg timelock "$TIMELOCK" \
    --arg oldDefault "$old_default" \
    --arg oldAdmin "$old_admin" \
    --arg oldGuardian "$old_guardian" \
    --arg newDefault "$new_default" \
    --arg newAdmin "$new_admin" \
    --arg newGuardian "$new_guardian" \
    '{
      chainId: ($chainId|tonumber),
      block: ($block|tonumber),
      ownerNow: $ownerNow,
      paused: ($paused == "true"),
      params: {
        threshold: ($threshold|tonumber),
        challengeWindow: ($challengeWindow|tonumber),
        forcedInclusionDelay: ($forcedInclusionDelay|tonumber),
        minimumStake: $minimumStake
      },
      roles: {
        oldOwner: {
          address: $oldOwner,
          defaultAdmin: ($oldDefault == "true"),
          admin: ($oldAdmin == "true"),
          guardian: ($oldGuardian == "true")
        },
        timelock: {
          address: $timelock,
          defaultAdmin: ($newDefault == "true"),
          admin: ($newAdmin == "true"),
          guardian: ($newGuardian == "true")
        }
      }
    }' > "$OUT_DIR/post-hardening-state.json"
}

build_index() {
  node - "$OUT_DIR" "$A_DIAMOND" <<'NODE'
const fs = require('fs');
const path = require('path');
const [outDir, diamond] = process.argv.slice(2);
const receipts = fs.readdirSync(outDir).filter((f) => f.endsWith('.receipt.json')).sort();
const steps = receipts.map((f) => {
  const r = JSON.parse(fs.readFileSync(path.join(outDir, f), 'utf8'));
  return {
    step: f.replace('.receipt.json', ''),
    txHash: r.transactionHash,
    blockNumber: parseInt(r.blockNumber, 16),
    status: r.status,
    gasUsed: r.gasUsed
  };
});
const out = {
  generatedAt: new Date().toISOString(),
  chainId: 11155111,
  diamond,
  txCount: steps.length,
  steps,
  postState: path.join(outDir, 'post-hardening-state.json')
};
fs.writeFileSync(path.join(outDir, 'index.json'), JSON.stringify(out, null, 2));
NODE
}

main() {
  parse_args "$@"
  need_cmd cast
  need_cmd jq
  need_cmd node

  if [[ -z "$RPC_URL" ]]; then
    echo "missing rpc url, provide --rpc-url or TESTNET_RPC_URL/CHAIN_VERIFY_RPC_URL" >&2
    exit 2
  fi

  mkdir -p "$OUT_DIR"
  : > "$OUT_DIR/tx-sequence.log"

  local current_owner current_owner_lc old_owner_lc
  current_owner="$(cast call "$A_DIAMOND" 'owner()(address)' --rpc-url "$RPC_URL")"
  current_owner_lc="$(echo "$current_owner" | tr '[:upper:]' '[:lower:]')"
  old_owner_lc="$(echo "$OLD_OWNER" | tr '[:upper:]' '[:lower:]')"
  if [[ "$current_owner_lc" != "$old_owner_lc" ]]; then
    echo "owner is $current_owner (not OLD_OWNER=$OLD_OWNER), skipping tx sequence and exporting current state."
    verify_post_state
    build_index
    echo "A hardening state exported (no tx broadcast). Evidence: $OUT_DIR/index.json"
    exit 0
  fi

  if [[ -z "$PRIVATE_KEY" ]]; then
    echo "missing private key, provide --private-key or PRIVATE_KEY env" >&2
    exit 2
  fi

  local default admin guardian
  default="0x0000000000000000000000000000000000000000000000000000000000000000"
  admin="$(cast keccak "ADMIN_ROLE")"
  guardian="$(cast keccak "GUARDIAN_ROLE")"

  send_step grant_default_admin_to_timelock 'grantRole(bytes32,address)' "$default" "$TIMELOCK"
  send_step grant_admin_to_timelock 'grantRole(bytes32,address)' "$admin" "$TIMELOCK"
  send_step grant_guardian_to_timelock 'grantRole(bytes32,address)' "$guardian" "$TIMELOCK"
  send_step set_params_hardened 'setParams(uint8,uint64,uint64,uint256)' 3 60 600 50000000000000000000
  send_step emergency_pause 'emergencyPause()'
  send_step revoke_guardian_from_owner 'revokeRole(bytes32,address)' "$guardian" "$OLD_OWNER"
  send_step revoke_admin_from_owner 'revokeRole(bytes32,address)' "$admin" "$OLD_OWNER"
  send_step revoke_default_admin_from_owner 'revokeRole(bytes32,address)' "$default" "$OLD_OWNER"
  send_step transfer_ownership_to_timelock 'transferOwnership(address)' "$TIMELOCK"

  verify_post_state
  build_index
  echo "A hardening completed. Evidence: $OUT_DIR/index.json"
}

main "$@"
