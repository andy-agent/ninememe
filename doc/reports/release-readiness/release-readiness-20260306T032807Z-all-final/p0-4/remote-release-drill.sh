#!/usr/bin/env bash
set -euo pipefail
SERVICE="${SERVICE_NAME:?SERVICE_NAME is required}"
DROPIN_DIR="/etc/systemd/system/${SERVICE}.d"
DRILL_FILE="${DROPIN_DIR}/99-release-drill.conf"
START="$(date +%s)"
mkdir -p "$DROPIN_DIR"
cat > "$DRILL_FILE" <<EOD
[Service]
Environment=BLOCKCHAIN_TIMEOUT_MS=120001
EOD
systemctl daemon-reload
systemctl restart "$SERVICE"
systemctl is-active --quiet "$SERVICE"
rm -f "$DRILL_FILE"
systemctl daemon-reload
systemctl restart "$SERVICE"
systemctl is-active --quiet "$SERVICE"
END="$(date +%s)"
DURATION="$((END - START))"
if [[ "$DURATION" -le 300 ]]; then
  PASSED=true
else
  PASSED=false
fi
printf '{"generatedAt":"%s","service":"%s","rollbackSeconds":%s,"targetSeconds":300,"passed":%s}\n' \
  "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$SERVICE" "$DURATION" "$PASSED"
