#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FRONTEND_DIR="${FRONTEND_DIR:-$PROJECT_ROOT/kimi-3d-v2/app}"
BACKEND_DIR="${BACKEND_DIR:-$PROJECT_ROOT/codex开发/neutralnet-core}"

SERVER_HOST="${SERVER_HOST:-154.37.208.72}"
SERVER_USER="${SERVER_USER:-root}"
SSH_KEY="${SSH_KEY:-/Users/cnyirui/git/key/id_ed25519_154_37_208_72}"

REMOTE_FRONTEND_DIR="${REMOTE_FRONTEND_DIR:-/var/www/v6-residential-agent}"
REMOTE_BACKEND_DIR="${REMOTE_BACKEND_DIR:-/root/code/coin-vpn/codex开发/neutralnet-core}"
REMOTE_BACKEND_SERVICE="${REMOTE_BACKEND_SERVICE:-token-neutralnet-core.service}"

PUBLIC_DOMAIN="${PUBLIC_DOMAIN:-v6.residential-agent.com}"
API_HEALTH_PATH="${API_HEALTH_PATH:-/api/healthz}"

SSH_OPTS=(
  -i "$SSH_KEY"
  -o StrictHostKeyChecking=accept-new
  -o ServerAliveInterval=30
  -o ServerAliveCountMax=5
)

log() {
  printf '[deploy-v6] %s\n' "$*"
}

need_cmd() {
  local cmd="$1"
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Missing required command: $cmd" >&2
    exit 1
  fi
}

http_status() {
  local url="$1"
  curl -sS -o /dev/null -w '%{http_code}' "$url"
}

assert_http_ok() {
  local url="$1"
  local status
  status="$(http_status "$url")"
  if [[ "$status" != "200" ]]; then
    echo "HTTP check failed: $url -> $status" >&2
    exit 1
  fi
  log "HTTP 200: $url"
}

assert_api_health() {
  local url="$1"
  local body
  body="$(curl -sS "$url")"
  if [[ "$body" != *"neutralnet-core"* || "$body" != *"\"status\":\"ok\""* ]]; then
    echo "API health payload is not expected JSON from neutralnet-core: $url" >&2
    echo "Response preview: ${body:0:200}" >&2
    exit 1
  fi
  log "API health verified: $url"
}

remote_run() {
  local script="$1"
  ssh "${SSH_OPTS[@]}" "${SERVER_USER}@${SERVER_HOST}" "$script"
}

for cmd in npm rsync ssh curl grep; do
  need_cmd "$cmd"
done

if [[ ! -f "$SSH_KEY" && -f "/Users/cnyirui/key/id_ed25519_154_37_208_72" ]]; then
  SSH_KEY="/Users/cnyirui/key/id_ed25519_154_37_208_72"
  SSH_OPTS[0]="-i"
  SSH_OPTS[1]="$SSH_KEY"
fi

if [[ ! -f "$SSH_KEY" ]]; then
  echo "SSH key not found: $SSH_KEY" >&2
  exit 1
fi

log "Building frontend ($FRONTEND_DIR)"
pushd "$FRONTEND_DIR" >/dev/null
if [[ ! -d node_modules ]]; then
  npm install
fi
npm run build
if ! grep -q '"/assets/' dist/index.html; then
  echo "Frontend build does not contain absolute /assets paths; deep-link fix is not in effect." >&2
  exit 1
fi
popd >/dev/null

log "Building backend ($BACKEND_DIR)"
pushd "$BACKEND_DIR" >/dev/null
if [[ ! -d node_modules ]]; then
  npm install
fi
npm run build
popd >/dev/null

log "Syncing frontend dist to ${SERVER_USER}@${SERVER_HOST}:${REMOTE_FRONTEND_DIR}"
rsync -az --delete \
  -e "ssh ${SSH_OPTS[*]}" \
  "$FRONTEND_DIR/dist/" \
  "${SERVER_USER}@${SERVER_HOST}:${REMOTE_FRONTEND_DIR}/"

log "Syncing backend source to ${SERVER_USER}@${SERVER_HOST}:${REMOTE_BACKEND_DIR}"
rsync -az --delete \
  --exclude node_modules \
  --exclude dist \
  --exclude data \
  --exclude .env \
  -e "ssh ${SSH_OPTS[*]}" \
  "$BACKEND_DIR/" \
  "${SERVER_USER}@${SERVER_HOST}:${REMOTE_BACKEND_DIR}/"

log "Installing backend dependencies and restarting service ($REMOTE_BACKEND_SERVICE)"
remote_run "set -euo pipefail
cd '$REMOTE_BACKEND_DIR'
npm install --no-audit --no-fund
npm run build
systemctl restart '$REMOTE_BACKEND_SERVICE'
systemctl is-active --quiet '$REMOTE_BACKEND_SERVICE'
"

log "Running online regression checks"
assert_http_ok "https://${PUBLIC_DOMAIN}/"
assert_http_ok "https://${PUBLIC_DOMAIN}/dashboard"
assert_http_ok "https://${PUBLIC_DOMAIN}/dashboard/projects"
assert_api_health "https://${PUBLIC_DOMAIN}${API_HEALTH_PATH}"

log "Deployment completed successfully"
