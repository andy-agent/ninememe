#!/usr/bin/env bash
set -euo pipefail

RPC_URL="${1:-}"
CONTRACT="${2:-0xa9e445287dce9543221bd9c70a4b008502ed4364}"
OUT_JSON="${3:-}"

if [[ -z "$RPC_URL" ]]; then
  echo "usage: sepolia_readonly_check.sh <rpc-url> [contract] [out-json]" >&2
  exit 2
fi

if [[ -z "$OUT_JSON" ]]; then
  OUT_JSON="$(pwd)/sepolia-readonly-check.json"
fi

mkdir -p "$(dirname "$OUT_JSON")"

need_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "missing required command: $1" >&2
    exit 2
  fi
}

safe_cast_call() {
  local to="$1"
  local sig="$2"
  shift 2
  local out
  if out="$(cast call "$to" "$sig" "$@" --rpc-url "$RPC_URL" --rpc-timeout 20 2>/tmp/sepolia-readonly.err)"; then
    printf '%s' "$out"
    return 0
  fi
  printf '__ERROR__:%s' "$(tr '\n' ' ' </tmp/sepolia-readonly.err)"
}

need_cmd cast
need_cmd jq

CHAIN_ID="$(cast chain-id --rpc-url "$RPC_URL" --rpc-timeout 20)"
LATEST_BLOCK="$(cast block-number --rpc-url "$RPC_URL" --rpc-timeout 20)"
CODE="$(cast code "$CONTRACT" --rpc-url "$RPC_URL" --rpc-timeout 20)"

SEL_SUBMIT_ZK="0x197d71e6"
SEL_SUBMIT="0x509409ba"
SEL_DIAMOND_CUT="0x1f931c1c"
SEL_EMERGENCY_PAUSE="0x51858e27"
SEL_EMERGENCY_UNPAUSE="0x4a4e3bd5"

FACET_SUBMIT_ZK="$(safe_cast_call "$CONTRACT" "facetAddress(bytes4)(address)" "$SEL_SUBMIT_ZK")"
FACET_SUBMIT="$(safe_cast_call "$CONTRACT" "facetAddress(bytes4)(address)" "$SEL_SUBMIT")"
FACET_DIAMOND_CUT="$(safe_cast_call "$CONTRACT" "facetAddress(bytes4)(address)" "$SEL_DIAMOND_CUT")"
FACET_EMERGENCY_PAUSE="$(safe_cast_call "$CONTRACT" "facetAddress(bytes4)(address)" "$SEL_EMERGENCY_PAUSE")"
FACET_EMERGENCY_UNPAUSE="$(safe_cast_call "$CONTRACT" "facetAddress(bytes4)(address)" "$SEL_EMERGENCY_UNPAUSE")"

OWNER_RAW="$(safe_cast_call "$CONTRACT" "owner()(address)")"
UPGRADE_CTRL_RAW="$(safe_cast_call "$CONTRACT" "getUpgradeController()(address)")"
VAULTS_RAW="$(safe_cast_call "$CONTRACT" "getVaults()(address,address)")"
PARAMS_RAW="$(safe_cast_call "$CONTRACT" "getParams()(uint8,uint64,uint64,uint256)")"
PAUSED_RAW="$(safe_cast_call "$CONTRACT" "paused()(bool)")"

jq -n \
  --arg generatedAt "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  --arg contract "$CONTRACT" \
  --arg chainId "$CHAIN_ID" \
  --arg latestBlock "$LATEST_BLOCK" \
  --arg code "$CODE" \
  --arg selSubmitZk "$SEL_SUBMIT_ZK" \
  --arg selSubmit "$SEL_SUBMIT" \
  --arg selDiamondCut "$SEL_DIAMOND_CUT" \
  --arg selEmergencyPause "$SEL_EMERGENCY_PAUSE" \
  --arg selEmergencyUnpause "$SEL_EMERGENCY_UNPAUSE" \
  --arg facetSubmitZk "$FACET_SUBMIT_ZK" \
  --arg facetSubmit "$FACET_SUBMIT" \
  --arg facetDiamondCut "$FACET_DIAMOND_CUT" \
  --arg facetEmergencyPause "$FACET_EMERGENCY_PAUSE" \
  --arg facetEmergencyUnpause "$FACET_EMERGENCY_UNPAUSE" \
  --arg ownerRaw "$OWNER_RAW" \
  --arg upgradeCtrlRaw "$UPGRADE_CTRL_RAW" \
  --arg vaults "$VAULTS_RAW" \
  --arg params "$PARAMS_RAW" \
  --arg paused "$PAUSED_RAW" \
  '{
    generatedAt: $generatedAt,
    contract: ($contract | ascii_downcase),
    chainId: $chainId,
    latestBlock: ($latestBlock | tonumber),
    codePresent: ($code != "0x"),
    selectorRouting: {
      submitBatchWithZk: { selector: $selSubmitZk, facet: $facetSubmitZk },
      submitBatch: { selector: $selSubmit, facet: $facetSubmit },
      diamondCut: { selector: $selDiamondCut, facet: $facetDiamondCut },
      emergencyPause: { selector: $selEmergencyPause, facet: $facetEmergencyPause },
      emergencyUnpause: { selector: $selEmergencyUnpause, facet: $facetEmergencyUnpause }
    },
    governance: {
      ownerRaw: $ownerRaw,
      upgradeControllerRaw: $upgradeCtrlRaw,
      pausedRaw: $paused
    },
    vaultsRaw: $vaults,
    paramsRaw: $params
  }' >"$OUT_JSON"

echo "$OUT_JSON"
