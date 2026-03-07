#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
OUT_JSON="${1:-$ROOT_DIR/security/out/facet-storage-check.json}"
mkdir -p "$(dirname "$OUT_JSON")"

need_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "missing required command: $1" >&2
    exit 2
  fi
}

need_cmd forge
need_cmd jq
need_cmd node
need_cmd cast

FACETS=(
  "BridgeCoreFacet"
  "DiamondCutFacet"
  "DiamondLoupeFacet"
  "EmergencyFacet"
  "GovernanceFacet"
  "OwnershipFacet"
)

TMP_JSON="$(mktemp)"
trap 'rm -f "$TMP_JSON"' EXIT
printf '[]\n' >"$TMP_JSON"

for facet in "${FACETS[@]}"; do
  layout="$(cd "$ROOT_DIR" && forge inspect "$facet" storage-layout --json)"
  count="$(jq '.storage | length' <<<"$layout")"
  tmp_next="$(mktemp)"
  jq \
    --arg facet "$facet" \
    --argjson count "$count" \
    --argjson layout "$layout" \
    '. + [{contract: $facet, stateVarCount: $count, storage: $layout.storage}]' \
    "$TMP_JSON" >"$tmp_next"
  mv "$tmp_next" "$TMP_JSON"
done

read_slot_seed() {
  local file="$1"
  local constant_name="$2"
  sed -n "s/.*${constant_name}[[:space:]]*=[[:space:]]*keccak256('\\([^']*\\)').*/\\1/p" "$file" | head -n 1
}

APP_LIB="$ROOT_DIR/src/libraries/LibAppStorage.sol"
DIAMOND_LIB="$ROOT_DIR/src/libraries/LibDiamond.sol"

app_seed="$(read_slot_seed "$APP_LIB" "APP_STORAGE_POSITION")"
diamond_seed="$(read_slot_seed "$DIAMOND_LIB" "DIAMOND_STORAGE_POSITION")"

if [[ -z "$app_seed" || -z "$diamond_seed" ]]; then
  echo "failed to parse storage anchor seeds from libraries" >&2
  exit 1
fi

app_slot="$(cast keccak "$app_seed" | tr '[:upper:]' '[:lower:]')"
diamond_slot="$(cast keccak "$diamond_seed" | tr '[:upper:]' '[:lower:]')"

node - "$TMP_JSON" "$OUT_JSON" "$app_seed" "$diamond_seed" "$app_slot" "$diamond_slot" <<'NODE'
const fs = require('fs');
const [rowsFile, outFile, appSeed, diamondSeed, appSlot, diamondSlot] = process.argv.slice(2);
const contracts = JSON.parse(fs.readFileSync(rowsFile, 'utf8'));
const failed = contracts.filter((c) => Number(c.stateVarCount) > 0);
const slotAnchors = {
  appStorage: { seed: appSeed, slot: appSlot },
  diamondStorage: { seed: diamondSeed, slot: diamondSlot }
};
const anchorCollision = appSlot === diamondSlot;
const payload = {
  generatedAt: new Date().toISOString(),
  contracts,
  slotAnchors,
  anchorCollision,
  failedContracts: failed.map((c) => c.contract),
  passed: failed.length === 0 && !anchorCollision
};
fs.writeFileSync(outFile, JSON.stringify(payload, null, 2));
if (!payload.passed) process.exit(1);
NODE
