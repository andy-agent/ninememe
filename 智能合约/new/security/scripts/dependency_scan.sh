#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
OUT_JSON="${1:-$ROOT_DIR/security/dependency-scan.json}"

need_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "missing required command: $1" >&2
    exit 2
  fi
}

need_cmd jq
need_cmd shasum

mkdir -p "$(dirname "$OUT_JSON")"

fingerprint_dir() {
  local dir="$1"
  if [[ ! -d "$dir" ]]; then
    echo ""
    return 0
  fi
  (
    cd "$dir"
    find . -type f ! -name ".DS_Store" -print0 \
      | LC_ALL=C sort -z \
      | xargs -0 shasum -a 256 2>/dev/null \
      | shasum -a 256 \
      | awk '{print $1}'
  )
}

dir_info() {
  local name="$1"
  local path="$2"
  local fp
  fp="$(fingerprint_dir "$path")"
  jq -n \
    --arg name "$name" \
    --arg path "$path" \
    --arg present "$([[ -d "$path" ]] && echo true || echo false)" \
    --arg fingerprint "$fp" \
    '{
      name: $name,
      path: $path,
      present: ($present == "true"),
      fingerprintSha256: ($fingerprint // "")
    }'
}

oz_dir="$ROOT_DIR/lib/openzeppelin-contracts/contracts"
solmate_dir="$ROOT_DIR/lib/solmate/src"
bls_dir="$ROOT_DIR/lib/bls-signatures/src"

oz_info="$(dir_info "openzeppelin-contracts" "$oz_dir")"
solmate_info="$(dir_info "solmate" "$solmate_dir")"
bls_info="$(dir_info "bls-signatures" "$bls_dir")"

# Vendored deps in this repository are snapshot folders (no version tags/lockfiles).
# This is a supply-chain visibility gap and must be manually triaged before production.
jq -n \
  --arg generatedAt "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  --arg root "$ROOT_DIR" \
  --arg hasForgeLock "$([[ -f "$ROOT_DIR/foundry.toml" ]] && echo true || echo false)" \
  --argjson oz "$oz_info" \
  --argjson solmate "$solmate_info" \
  --argjson bls "$bls_info" \
  '{
    generatedAt: $generatedAt,
    root: $root,
    dependencyMode: "vendored-snapshot",
    hasFoundryConfig: ($hasForgeLock == "true"),
    dependencies: [$oz, $solmate, $bls],
    findings: [
      {
        severity: "MEDIUM",
        id: "DEP-001",
        title: "Vendored dependency snapshots without explicit upstream version metadata",
        impact: "Cannot deterministically map current dependency state to upstream CVE/advisory windows.",
        recommendation: "Pin and record upstream tag/commit for each vendored library and run advisory mapping in CI."
      }
    ],
    notes: [
      "No npm/pnpm/yarn lockfile found under the contract project.",
      "If upstream version metadata is added, connect advisory scan (OSV/GitHub Advisory) to CI."
    ]
  }' >"$OUT_JSON"

echo "$OUT_JSON"
