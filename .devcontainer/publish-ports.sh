#!/usr/bin/env bash
# Make the dashboard, Grafana and the API gateway reachable without a GitHub login.
# Prometheus stays private (it has no authentication).
# Fallback if this fails: Ports tab → right-click a port → Port Visibility → Public.
set -u
[ -n "${CODESPACE_NAME:-}" ] || exit 0

for _ in $(seq 10); do
  if gh codespace ports visibility 3000:public 3001:public 8080:public -c "$CODESPACE_NAME" 2>/dev/null; then
    echo "Ports 3000, 3001 and 8080 are public."
    exit 0
  fi
  sleep 6   # ports are not forwarded yet
done
echo "Could not make ports public automatically. Use the Ports tab: right-click → Port Visibility → Public."
