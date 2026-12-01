#!/usr/bin/env bash
# Runs on every codespace start: write .env (first time only), then deploy
# the published images from GHCR with `make deploy`.
set -uo pipefail
cd "$(dirname "$0")/.."

# Codespaces sets CODESPACE_NAME and GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN.
public_url() { echo "https://${CODESPACE_NAME}-$1.${GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN:-app.github.dev}"; }

if [ ! -f .env ]; then
  echo "Creating .env with random passwords..."
  cp .env.example .env
  # Replace every change-me-* placeholder with its own random secret.
  while grep -q 'change-me-' .env; do
    sed -i "0,/change-me-[a-z]*/s//$(openssl rand -hex 16)/" .env
  done
  owner="${GITHUB_REPOSITORY%%/*}"
  owner="${owner:-lk-hour}"
  sed -i "s|^GHCR_OWNER=.*|GHCR_OWNER=${owner,,}|" .env
  {
    echo
    echo "# --- Codespaces deployment (written by .devcontainer/start.sh) ---"
    echo "COMPOSE_FILE=docker-compose.yml:.devcontainer/compose.codespaces.yml"
    echo "COMPOSE_PROFILES=demo"
    echo "GRAFANA_ROOT_URL=$(public_url 3001)/"
  } >> .env
  # Optional Telegram alerts: add these as Codespaces secrets in the repo settings.
  for var in TELEGRAM_BOT_TOKEN TELEGRAM_CHAT_ID; do
    if [ -n "${!var:-}" ]; then sed -i "s|^${var}=.*|${var}=${!var}|" .env; fi
  done
fi

# docker-in-docker starts its daemon in the background; wait for it.
for _ in $(seq 30); do docker info >/dev/null 2>&1 && break; sleep 2; done

make deploy
status=$?

# Make the public URLs work even when nobody opens the codespace in an editor.
bash .devcontainer/publish-ports.sh

grafana_pw=$(grep '^GRAFANA_ADMIN_PASSWORD=' .env | cut -d= -f2)
cat <<EOF

================ MiniOps is deployed ================
Dashboard    $(public_url 3000)
Grafana      $(public_url 3001)   (admin / ${grafana_pw})
API gateway  $(public_url 8080)/health
Prometheus   $(public_url 9090)
=====================================================
EOF
exit "$status"
