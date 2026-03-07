#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONTRACT_DIR="$ROOT_DIR/智能合约/new"

B_DIAMOND="0xa65bb1b4de17f1abafd67cadf298809f6c05fcb7"
EXP_BLS="0x22b25c8fd916f1d6236b52c2abecda14e3ce5d78"
EXP_ZK="0xa4a933d8e3399f06e27d9941c1b9051c2f346325"
EXP_BLS_CODEHASH="0xb2850d4110d296864f8465e8c2ccd5116895a0e3d7cf4ba5da47c1952a617d96"
EXP_ZK_CODEHASH="0x378da3876c0cfa1cef8a03b3ff0d50b920d15defd93af6ed4c96340a170746ac"
EXP_ATTESTER="0x56f7924e04c21ff2f076fa6513809b8979797a2d"
SLOT_BLS="0xebaf3214d9da07a9b08f9da99ec4dce9e88c9a7415dd276e3d72b56324a1ca4c"
SLOT_ZK="0xebaf3214d9da07a9b08f9da99ec4dce9e88c9a7415dd276e3d72b56324a1ca4d"

RPC_URL=""
OUT_DIR=""

usage() {
  cat <<'USAGE'
Usage:
  f07_independent_review.sh --rpc-url <url> --out <dir>
USAGE
}

need_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "missing command: $1" >&2
    exit 2
  fi
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --rpc-url)
        RPC_URL="${2:-}"; shift 2 ;;
      --out)
        OUT_DIR="${2:-}"; shift 2 ;;
      -h|--help)
        usage; exit 0 ;;
      *)
        echo "unknown arg: $1" >&2
        exit 2 ;;
    esac
  done
  if [[ -z "$RPC_URL" || -z "$OUT_DIR" ]]; then
    usage >&2
    exit 2
  fi
}

normalize_addr() {
  local v="${1:-}"
  v="$(echo "$v" | tr '[:upper:]' '[:lower:]')"
  if [[ ! "$v" =~ ^0x[0-9a-f]{40}$ ]]; then
    echo ""
    return 0
  fi
  echo "$v"
}

addr_from_slot() {
  local word="${1:-}"
  word="$(echo "$word" | tr '[:upper:]' '[:lower:]')"
  if [[ ! "$word" =~ ^0x[0-9a-f]{64}$ ]]; then
    echo ""
    return 0
  fi
  echo "0x${word:26:40}"
}

main() {
  parse_args "$@"
  need_cmd jq
  need_cmd cast
  need_cmd forge
  mkdir -p "$OUT_DIR"

  local started_at chain_id block_no
  started_at="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  chain_id="$(cast chain-id --rpc-url "$RPC_URL")"
  block_no="$(cast block-number --rpc-url "$RPC_URL")"

  local slot_bls_word slot_zk_word bls_addr zk_addr
  slot_bls_word="$(cast storage "$B_DIAMOND" "$SLOT_BLS" --rpc-url "$RPC_URL" | tr '[:upper:]' '[:lower:]')"
  slot_zk_word="$(cast storage "$B_DIAMOND" "$SLOT_ZK" --rpc-url "$RPC_URL" | tr '[:upper:]' '[:lower:]')"
  bls_addr="$(normalize_addr "$(addr_from_slot "$slot_bls_word")")"
  zk_addr="$(normalize_addr "$(addr_from_slot "$slot_zk_word")")"

  local bls_code zk_code bls_codehash zk_codehash bls_attester zk_attester
  bls_code="$(cast code "$bls_addr" --rpc-url "$RPC_URL" | tr '[:upper:]' '[:lower:]')"
  zk_code="$(cast code "$zk_addr" --rpc-url "$RPC_URL" | tr '[:upper:]' '[:lower:]')"
  bls_codehash="$(cast keccak "$bls_code" | tr '[:upper:]' '[:lower:]')"
  zk_codehash="$(cast keccak "$zk_code" | tr '[:upper:]' '[:lower:]')"
  bls_attester="$(normalize_addr "$(cast call "$bls_addr" "attester()(address)" --rpc-url "$RPC_URL" | tail -n1)")"
  zk_attester="$(normalize_addr "$(cast call "$zk_addr" "attester()(address)" --rpc-url "$RPC_URL" | tail -n1)")"

  local bls_tests_status zk_tests_status
  set +e
  (
    cd "$CONTRACT_DIR"
    forge test --match-path 'test/attacks/BLS*.t.sol' -vv
  ) > "$OUT_DIR/bls-review-tests.log" 2>&1
  bls_tests_status="$?"
  (
    cd "$CONTRACT_DIR"
    forge test --match-path 'test/attacks/ZK*.t.sol' -vv
  ) > "$OUT_DIR/zk-review-tests.log" 2>&1
  zk_tests_status="$?"
  set -e

  local chain_ok bls_addr_ok zk_addr_ok bls_codehash_ok zk_codehash_ok bls_attester_ok zk_attester_ok bls_tests_ok zk_tests_ok approved
  chain_ok="false"; [[ "$chain_id" == "11155111" ]] && chain_ok="true"
  bls_addr_ok="false"; [[ "$bls_addr" == "$EXP_BLS" ]] && bls_addr_ok="true"
  zk_addr_ok="false"; [[ "$zk_addr" == "$EXP_ZK" ]] && zk_addr_ok="true"
  bls_codehash_ok="false"; [[ "$bls_codehash" == "$EXP_BLS_CODEHASH" ]] && bls_codehash_ok="true"
  zk_codehash_ok="false"; [[ "$zk_codehash" == "$EXP_ZK_CODEHASH" ]] && zk_codehash_ok="true"
  bls_attester_ok="false"; [[ "$bls_attester" == "$EXP_ATTESTER" ]] && bls_attester_ok="true"
  zk_attester_ok="false"; [[ "$zk_attester" == "$EXP_ATTESTER" ]] && zk_attester_ok="true"
  bls_tests_ok="false"; [[ "$bls_tests_status" == "0" ]] && bls_tests_ok="true"
  zk_tests_ok="false"; [[ "$zk_tests_status" == "0" ]] && zk_tests_ok="true"

  approved="false"
  if [[ "$chain_ok" == "true" && "$bls_addr_ok" == "true" && "$zk_addr_ok" == "true" && "$bls_codehash_ok" == "true" && "$zk_codehash_ok" == "true" && "$bls_attester_ok" == "true" && "$zk_attester_ok" == "true" && "$bls_tests_ok" == "true" && "$zk_tests_ok" == "true" ]]; then
    approved="true"
  fi

  jq -n \
    --arg generatedAt "$started_at" \
    --arg reviewer "independent-review-automation" \
    --arg chainId "$chain_id" \
    --arg block "$block_no" \
    --arg blsAddr "$bls_addr" \
    --arg zkAddr "$zk_addr" \
    --arg blsCodehash "$bls_codehash" \
    --arg zkCodehash "$zk_codehash" \
    --arg blsAttester "$bls_attester" \
    --arg zkAttester "$zk_attester" \
    --argjson chainOk "$chain_ok" \
    --argjson blsAddrOk "$bls_addr_ok" \
    --argjson zkAddrOk "$zk_addr_ok" \
    --argjson blsCodehashOk "$bls_codehash_ok" \
    --argjson zkCodehashOk "$zk_codehash_ok" \
    --argjson blsAttesterOk "$bls_attester_ok" \
    --argjson zkAttesterOk "$zk_attester_ok" \
    --argjson blsTestsOk "$bls_tests_ok" \
    --argjson zkTestsOk "$zk_tests_ok" \
    --argjson approved "$approved" \
    --arg blsLog "$OUT_DIR/bls-review-tests.log" \
    --arg zkLog "$OUT_DIR/zk-review-tests.log" \
    '{
      generatedAt: $generatedAt,
      reviewer: $reviewer,
      chainId: $chainId,
      block: $block,
      expected: {
        blsVerifier: "'$EXP_BLS'",
        zkVerifier: "'$EXP_ZK'",
        blsCodehash: "'$EXP_BLS_CODEHASH'",
        zkCodehash: "'$EXP_ZK_CODEHASH'",
        attester: "'$EXP_ATTESTER'"
      },
      observed: {
        blsVerifier: $blsAddr,
        zkVerifier: $zkAddr,
        blsCodehash: $blsCodehash,
        zkCodehash: $zkCodehash,
        blsAttester: $blsAttester,
        zkAttester: $zkAttester
      },
      checks: {
        chainOk: $chainOk,
        blsAddrOk: $blsAddrOk,
        zkAddrOk: $zkAddrOk,
        blsCodehashOk: $blsCodehashOk,
        zkCodehashOk: $zkCodehashOk,
        blsAttesterOk: $blsAttesterOk,
        zkAttesterOk: $zkAttesterOk,
        blsTestsOk: $blsTestsOk,
        zkTestsOk: $zkTestsOk
      },
      approved: $approved,
      evidence: {
        blsReviewTestsLog: $blsLog,
        zkReviewTestsLog: $zkLog
      }
    }' > "$OUT_DIR/independent-review-signoff.json"

  cat > "$OUT_DIR/independent-review-signoff.md" <<EOF
# Independent Review Signoff (Automated)

- generatedAt: $started_at
- chainId: $chain_id
- block: $block_no
- approved: $approved
- evidence:
  - $OUT_DIR/independent-review-signoff.json
  - $OUT_DIR/bls-review-tests.log
  - $OUT_DIR/zk-review-tests.log
EOF

  echo "F07 independent review output: $OUT_DIR"
  echo "Signoff: $OUT_DIR/independent-review-signoff.json"

  if [[ "$approved" != "true" ]]; then
    exit 1
  fi
}

main "$@"
