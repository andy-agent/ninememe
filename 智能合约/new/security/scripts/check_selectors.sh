#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
OUT_JSON="${1:-$ROOT_DIR/security/out/selector-check.json}"
mkdir -p "$(dirname "$OUT_JSON")"

need_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "missing required command: $1" >&2
    exit 2
  fi
}

need_cmd jq
need_cmd cast
need_cmd node

ARTIFACTS=(
  "$ROOT_DIR/out/BridgeCoreFacet.sol/BridgeCoreFacet.json"
  "$ROOT_DIR/out/DiamondCutFacet.sol/DiamondCutFacet.json"
  "$ROOT_DIR/out/DiamondLoupeFacet.sol/DiamondLoupeFacet.json"
  "$ROOT_DIR/out/EmergencyFacet.sol/EmergencyFacet.json"
  "$ROOT_DIR/out/GovernanceFacet.sol/GovernanceFacet.json"
  "$ROOT_DIR/out/OwnershipFacet.sol/OwnershipFacet.json"
)

TMP_ROWS="$(mktemp)"
trap 'rm -f "$TMP_ROWS"' EXIT

for artifact in "${ARTIFACTS[@]}"; do
  if [[ ! -f "$artifact" ]]; then
    echo "artifact not found: $artifact" >&2
    exit 2
  fi
  facet="$(basename "$artifact" .json)"
  jq -r '.abi[] | select(.type=="function") | .name + "(" + ((.inputs // []) | map(.type) | join(",")) + ")"' "$artifact" |
    while IFS= read -r signature; do
      [[ -z "$signature" ]] && continue
      selector="$(cast sig "$signature" | tr '[:upper:]' '[:lower:]')"
      printf '%s\t%s\t%s\n' "$selector" "$facet" "$signature" >>"$TMP_ROWS"
    done
done

node - "$TMP_ROWS" "$OUT_JSON" <<'NODE'
const fs = require('fs');

const [rowsFile, outFile] = process.argv.slice(2);
const rows = fs.readFileSync(rowsFile, 'utf8')
  .split('\n')
  .map((line) => line.trim())
  .filter(Boolean)
  .map((line) => {
    const [selector, facet, signature] = line.split('\t');
    return { selector, facet, signature };
  });

const grouped = new Map();
for (const row of rows) {
  const list = grouped.get(row.selector) || [];
  list.push({ facet: row.facet, signature: row.signature });
  grouped.set(row.selector, list);
}

const collisions = [];
for (const [selector, list] of grouped.entries()) {
  const uniqueFacets = [...new Set(list.map((i) => i.facet))];
  if (uniqueFacets.length > 1) {
    collisions.push({ selector, routes: list });
  }
}

const expectedSignatures = [
  'diamondCut(tuple[],address,bytes)',
  'submitBatchWithZK(bytes,bytes,bytes32[])',
  'getVaults()',
  'emergencyPause()',
  'facetAddress(bytes4)'
];

const presentSignatures = new Set(rows.map((r) => r.signature));
const missingExpected = expectedSignatures.filter((sig) => !presentSignatures.has(sig));

const payload = {
  generatedAt: new Date().toISOString(),
  totalSelectors: grouped.size,
  totalRoutes: rows.length,
  collisions,
  missingExpected,
  passed: collisions.length === 0 && missingExpected.length === 0
};

fs.writeFileSync(outFile, JSON.stringify(payload, null, 2));
if (!payload.passed) process.exit(1);
NODE
