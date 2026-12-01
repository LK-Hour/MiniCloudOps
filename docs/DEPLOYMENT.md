# Deployment

MiniOps is deployed to **GitHub Codespaces**, a cloud Linux VM run by GitHub. The codespace runs the same images that CI publishes to GHCR, with the same `make deploy` used on a local machine.

## Why Codespaces

The stack is 14 containers. Several of them need direct access to the host:

- **Alloy** reads `/var/run/docker.sock` to collect every container's logs.
- **cAdvisor** and **Node Exporter** read the host's `/sys` and `/proc` for CPU and memory metrics.

Platform-as-a-service hosts (Render, Railway, Fly.io) run one container per app and don't expose the Docker socket, so logging and metrics would not work there. A VM with Docker runs the stack unchanged. Codespaces gives a 2-core, 8 GB VM with Docker-in-Docker at no cost: the free plan includes 120 core-hours a month (about 60 hours on this machine size).

## How it works

```text
push to main ──► GitHub Actions: lint → tests → integration → build → publish to GHCR
                                                                          │
codespace start ──► .devcontainer/start.sh ──► make deploy ◄──────────────┘
                     │ writes .env (random      │ docker compose pull   (images from GHCR)
                     │ passwords, first start)  │ docker compose up -d --no-build
                     │                          │ scripts/healthcheck.sh
                     └► publish-ports.sh: dashboard, Grafana and gateway become public HTTPS URLs
```

| File | Role |
| --- | --- |
| `.devcontainer/devcontainer.json` | VM size, Docker-in-Docker, forwarded ports, start hooks |
| `.devcontainer/start.sh` | Creates `.env` on the first start, then runs `make deploy` and prints the URLs |
| `.devcontainer/compose.codespaces.yml` | Overrides for Codespaces: Grafana's public URL and read-only anonymous access, and a node-exporter mount that works in a nested container |
| `.devcontainer/publish-ports.sh` | Sets ports 3000, 3001 and 8080 to public |

## Deploy

1. On GitHub, open the repository → **Code** → **Codespaces** → **Create codespace on main**.
2. Wait about 3–5 minutes. The terminal ends with:

   ```text
   ================ MiniOps is deployed ================
   Dashboard    https://<codespace>-3000.app.github.dev
   Grafana      https://<codespace>-3001.app.github.dev   (admin / <password>)
   API gateway  https://<codespace>-8080.app.github.dev/health
   Prometheus   https://<codespace>-9090.app.github.dev
   =====================================================
   ```

   To see this output again: **View → Command Palette → Codespaces: View Creation Log**, or run `bash .devcontainer/start.sh`.
3. Open the Dashboard URL in a private browser window to confirm it is reachable without a GitHub login.

If the ports are still private, open the **Ports** tab, right-click 3000, 3001 and 8080, and choose **Port Visibility → Public**.

## Redeploy after a new push

When CI finishes publishing new images, run this in the codespace terminal:

```bash
make deploy
```

It pulls the new images, recreates the changed containers and runs the health check. To roll back, set `IMAGE_TAG=sha-<commit>` in `.env` and run `make deploy` again.

## Keeping it running

- A codespace stops after 30 idle minutes. Before a demo, raise the limit to 4 hours in **GitHub → Settings → Codespaces → Default idle timeout**.
- A stopped codespace keeps its data and URL. Restart it from **github.com/codespaces**. `start.sh` runs again and redeploys.
- Stop the codespace after the demo to save free hours.

## Optional: Telegram alerts

Add `TELEGRAM_BOT_TOKEN` and `TELEGRAM_CHAT_ID` as secrets under **Repository → Settings → Secrets and variables → Codespaces** before creating the codespace. `start.sh` copies them into `.env`.

## Fallback: local machine with a public tunnel

If Codespaces is unavailable, deploy on a laptop and expose the dashboard with Cloudflare's free quick tunnel (no account needed):

```bash
make deploy
cloudflared tunnel --url http://localhost:3000   # prints https://<random>.trycloudflare.com
```

The URL changes each time the tunnel restarts.
