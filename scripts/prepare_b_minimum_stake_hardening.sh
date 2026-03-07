#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONTRACT_DIR="$ROOT_DIR/智能合约/new"
BROADCAST_JSON="$CONTRACT_DIR/broadcast/DeployAndNestedSmoke.s.sol/11155111/run-latest.json"

RPC_URL="${TESTNET_RPC_URL:-${CHAIN_VERIFY_RPC_URL:-}}"
DIAMOND_B="${DIAMOND_B:-0xa65bb1b4de17f1abafd67cadf298809f6c05fcb7}"
TIMELOCK_B="${TIMELOCK_B:-0xCC2a9005BeDcCA59D52cf2D01623a718DB1135aB}"
TARGET_MINIMUM_STAKE_WEI="${TARGET_MINIMUM_STAKE_WEI:-50000000000000000000}"
INIT_ADDRESS="${INIT_ADDRESS:-}"
OUT_DIR="${OUT_DIR:-$ROOT_DIR/doc/reports/release-readiness/minimum-stake-hardening-$(date -u +%Y%m%dT%H%M%SZ)}"
SALT_HEX="${SALT_HEX:-0xad117a8de290aeb1856a5a6d898be08381b22e0991a1f741e92f14481939f08b}"

usage() {
  cat <<'USAGE'
Usage:
  prepare_b_minimum_stake_hardening.sh [options]

Options:
  --rpc-url <url>
  --diamond <0x...>
  --timelock <0x...>
  --target-minimum-stake-wei <uint256>
  --init-address <0x...>
  --out <dir>
  --salt <0x...>
  -h, --help
USAGE
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --rpc-url) RPC_URL="${2:-}"; shift 2 ;;
      --diamond) DIAMOND_B="${2:-}"; shift 2 ;;
      --timelock) TIMELOCK_B="${2:-}"; shift 2 ;;
      --target-minimum-stake-wei) TARGET_MINIMUM_STAKE_WEI="${2:-}"; shift 2 ;;
      --init-address) INIT_ADDRESS="${2:-}"; shift 2 ;;
      --out) OUT_DIR="${2:-}"; shift 2 ;;
      --salt) SALT_HEX="${2:-}"; shift 2 ;;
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

ensure_rpc() {
  if [[ -n "$RPC_URL" ]]; then
    return 0
  fi
  local env_file="$CONTRACT_DIR/.env.sepolia.verifiers"
  if [[ -f "$env_file" ]]; then
    RPC_URL="$(awk -F= '/^RPC_URL=/{print substr($0,index($0,"=")+1)}' "$env_file" | tail -n1)"
  fi
  if [[ -z "$RPC_URL" ]]; then
    echo "missing rpc url" >&2
    exit 2
  fi
}

main() {
  parse_args "$@"
  need_cmd cast
  need_cmd jq
  ensure_rpc

  mkdir -p "$OUT_DIR"

  local chain_id block_number threshold challenge_window forced_delay current_min_stake init_selector init_calldata
  chain_id="$(cast chain-id --rpc-url "$RPC_URL")"
  block_number="$(cast block-number --rpc-url "$RPC_URL")"
  read -r threshold challenge_window forced_delay current_min_stake <<<"$(cast call "$DIAMOND_B" 'getParams()(uint8,uint64,uint64,uint256)' --rpc-url "$RPC_URL" | tr '\n' ' ')"
  local timelock_threshold timelock_delay owner_list owner_json
  timelock_threshold="$(cast call "$TIMELOCK_B" 'threshold()(uint256)' --rpc-url "$RPC_URL")"
  timelock_delay="$(cast call "$TIMELOCK_B" 'minDelay()(uint64)' --rpc-url "$RPC_URL")"
  owner_list="$(jq -r '.transactions[]? | select(.contractName=="UpgradeTimelockMultisig") | .arguments[1]' "$BROADCAST_JSON" | tail -n1)"
  owner_json="$(printf '%s' "$owner_list" | jq -R 'sub("^\\["; "") | sub("\\]$"; "") | split(", ")')"

  init_selector="$(cast sig 'hardenMinimumStake(uint8,uint64,uint64,uint256,uint256,address,address)')"
  if [[ -n "$INIT_ADDRESS" ]]; then
    init_calldata="$(cast calldata 'hardenMinimumStake(uint8,uint64,uint64,uint256,uint256,address,address)' \
      "$threshold" "$challenge_window" "$forced_delay" "$current_min_stake" "$TARGET_MINIMUM_STAKE_WEI" "$TIMELOCK_B" "$DIAMOND_B")"
  else
    init_calldata="__DEPLOY_INIT_AND_REPLACE_ME__"
  fi
  local cuts_hash calldata_hash proposal_id init_address_for_package
  cuts_hash="0x569e75fc77c1a856f6daaf9e69d8a9566ca34aa47f9133711ce065a571af0cfd"
  calldata_hash=""
  proposal_id=""
  init_address_for_package="${INIT_ADDRESS:-<DEPLOYED_INIT_ADDRESS>}"
  if [[ "$init_calldata" == 0x* ]]; then
    calldata_hash="$(cast keccak "$init_calldata")"
  fi
  if [[ -n "$INIT_ADDRESS" && -n "$calldata_hash" ]]; then
    proposal_id="$(cast call "$TIMELOCK_B" 'computeProposalId(bytes32,address,bytes32,bytes32)(bytes32)' \
      "$cuts_hash" "$INIT_ADDRESS" "$calldata_hash" "$SALT_HEX" --rpc-url "$RPC_URL")"
  fi

  local deploy_cmd propose_cmd approve_cmd execute_cmd verify_cmd
  deploy_cmd="forge create $CONTRACT_DIR/src/upgrade/MinimumStakeHardeningInit.sol:MinimumStakeHardeningInit --rpc-url \"\$TESTNET_RPC_URL\" --private-key \"\${INIT_DEPLOYER_PK:?}\""
  propose_cmd="cast send $TIMELOCK_B \"propose((address,uint8,bytes4[])[],address,bytes,bytes32)\" \"[]\" $init_address_for_package $init_calldata $SALT_HEX --rpc-url \"\$TESTNET_RPC_URL\" --private-key \"\${OWNER0_PK:?}\""
  if [[ -n "$proposal_id" ]]; then
    approve_cmd="cast send $TIMELOCK_B \"approve(bytes32)\" $proposal_id --rpc-url \"\$TESTNET_RPC_URL\" --private-key \"\${OWNER1_PK:?}\""
  else
    approve_cmd="rerun package with --init-address <deployed_init> to derive proposalId"
  fi
  execute_cmd="cast send $TIMELOCK_B \"execute((address,uint8,bytes4[])[],address,bytes,bytes32)\" \"[]\" $init_address_for_package $init_calldata $SALT_HEX --rpc-url \"\$TESTNET_RPC_URL\" --private-key \"\${EXECUTOR_PK:?}\""
  verify_cmd="cast call $DIAMOND_B \"getParams()(uint8,uint64,uint64,uint256)\" --rpc-url \"\$TESTNET_RPC_URL\""

  jq -n \
    --arg generatedAt "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    --argjson chainId "$chain_id" \
    --argjson block "$block_number" \
    --arg issueId "git-uhr" \
    --arg objective "Harden B minimumStake via timelock-controlled zero-cut diamondCut init payload" \
    --arg diamond "$DIAMOND_B" \
    --arg timelock "$TIMELOCK_B" \
    --argjson owners "$owner_json" \
    --argjson timelockThreshold "$timelock_threshold" \
    --argjson timelockDelay "$timelock_delay" \
    --argjson threshold "$threshold" \
    --argjson challengeWindow "$challenge_window" \
    --argjson forcedDelay "$forced_delay" \
    --arg currentMinimumStake "$current_min_stake" \
    --arg targetMinimumStake "$TARGET_MINIMUM_STAKE_WEI" \
    --arg initSource "$CONTRACT_DIR/src/upgrade/MinimumStakeHardeningInit.sol" \
    --arg initSelector "$init_selector" \
    --arg initAddress "$init_address_for_package" \
    --arg initCalldata "$init_calldata" \
    --arg calldataHash "$calldata_hash" \
    --arg cutsHash "$cuts_hash" \
    --arg salt "$SALT_HEX" \
    --arg proposalId "$proposal_id" \
    --arg deployCmd "$deploy_cmd" \
    --arg proposeCmd "$propose_cmd" \
    --arg approveCmd "$approve_cmd" \
    --arg executeCmd "$execute_cmd" \
    --arg verifyCmd "$verify_cmd" \
    '{
      generatedAt: $generatedAt,
      chainId: $chainId,
      block: $block,
      issueId: $issueId,
      objective: $objective,
      deployment: {
        diamond: $diamond,
        timelock: $timelock,
        owners: $owners,
        threshold: $timelockThreshold,
        minDelay: $timelockDelay
      },
      currentParams: {
        threshold: $threshold,
        challengeWindow: $challengeWindow,
        forcedInclusionDelay: $forcedDelay,
        minimumStake: $currentMinimumStake
      },
      targetParams: {
        threshold: $threshold,
        challengeWindow: $challengeWindow,
        forcedInclusionDelay: $forcedDelay,
        minimumStake: $targetMinimumStake
      },
      initContract: {
        source: $initSource,
        selector: $initSelector,
        address: (if ($initAddress | startswith("0x")) then $initAddress else null end),
        calldata: (if ($initCalldata | startswith("0x")) then $initCalldata else null end),
        calldataHash: (if $calldataHash == "" then null else $calldataHash end)
      },
      timelockPackage: {
        salt: $salt,
        cutsHash: $cutsHash,
        proposalId: (if $proposalId == "" then null else $proposalId end),
        initAddress: $initAddress,
        etaSecondsAfterPropose: $timelockDelay
      },
      commands: {
        deployInit: $deployCmd,
        propose: $proposeCmd,
        approve: $approveCmd,
        execute: $executeCmd,
        verifyAfter: $verifyCmd
      },
      blockers: [
        (if ($initAddress | startswith("0x")) then empty else "Init contract not yet deployed on Sepolia" end)
      ]
    }' > "$OUT_DIR/package.json"

  cat > "$OUT_DIR/commands.md" <<EOF
# B MinimumStake Hardening Commands

- chainId: $chain_id
- current minimumStake: $current_min_stake
- target minimumStake: $TARGET_MINIMUM_STAKE_WEI
- timelock threshold/minDelay: $timelock_threshold/$timelock_delay

## Commands
1. $deploy_cmd
2. $propose_cmd
3. $approve_cmd
4. wait at least $timelock_delay seconds
5. $execute_cmd
6. $verify_cmd
EOF

  if [[ -n "$INIT_ADDRESS" ]]; then
    local ethcall_out="$OUT_DIR/execute-ethcall.txt"
    cast call "$TIMELOCK_B" \
      'execute((address,uint8,bytes4[])[],address,bytes,bytes32)(bytes32)' \
      '[]' "$INIT_ADDRESS" "$init_calldata" "$SALT_HEX" \
      --from "${OWNER_FROM_ADDRESS:-0x56F7924e04C21ff2f076fA6513809B8979797a2D}" \
      --rpc-url "$RPC_URL" > "$ethcall_out" 2>&1 || true
  fi

  echo "Minimum stake hardening package: $OUT_DIR/package.json"
}

main "$@"
