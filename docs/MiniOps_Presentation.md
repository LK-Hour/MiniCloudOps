---
marp: true
title: MiniOps: A Lightweight Microservices Monitoring Platform
paginate: true
size: 16:9
style: |
  section { font-family: "Public Sans", "Segoe UI", Helvetica, Arial, sans-serif; color: #1C252E; padding: 44px 60px; font-size: 26px; }
  h1 { color: #1C252E; font-size: 1.5em; margin-bottom: 0.3em; }
  h2 { color: #007867; font-size: 1.05em; margin: 0.3em 0; }
  strong { color: #007867; }
  table { font-size: 0.62em; }
  th { background: #E8F7F1; }
  code { background: #F4F6F8; color: #1C252E; }
  pre { font-size: 0.6em; line-height: 1.3; }
  ul, ol { margin: 0.2em 0; }
  li { margin: 0.1em 0; }
  section.lead { background: #00A76F; color: #fff; }
  section.lead h1, section.lead h2, section.lead strong { color: #fff; }
  section.divider { background: #1C252E; color: #fff; justify-content: center; }
  section.divider h1 { color: #fff; font-size: 1.8em; }
  section.divider h2 { color: #5BE49B; }
  .small { font-size: 0.68em; color: #637381; }
  .cols { display: grid; grid-template-columns: 1fr 1fr; gap: 28px; }
  .cols3 { display: grid; grid-template-columns: 1fr 1fr 1fr; gap: 20px; }
  .box { background: #F4F6F8; border-radius: 12px; padding: 12px 18px; font-size: 0.8em; }
  .big { font-size: 2.2em; font-weight: 700; color: #007867; line-height: 1; }
---

<!-- _class: lead -->
<!-- _paginate: false -->

# MiniOps

## A lightweight microservices monitoring platform

Register a URL → get health checks, incidents, alerts, metrics and logs, with one command.

**Group 7** · Loem Kimhour · Thornpunleu · Luy Virak · Panha Viraktitya · Ly Kimkheng

DevOps Project · CADT Year 4 Term 1 · 2026

<!--
SPEAKER (Loem Kimhour) · 0:00–0:20
"Good morning. We are Group 7 and our project is MiniOps, a small monitoring platform built as four microservices with a full DevOps pipeline around it."
Introduce each teammate by name and role (next slide).
-->

---

# Team and roles

| Member | Role | Owns | Presents |
| --- | --- | --- | --- |
| **Loem Kimhour** | DevOps & Observability Engineer | Docker Compose, CI/CD, GHCR, Codespaces deploy, Prometheus, Grafana, Loki | Overview, DevOps, deployment |
| **Thornpunleu** | Backend Engineer 1 | Target Service, URL validation, SSRF protection | Architecture, Target |
| **Luy Virak** | Backend Engineer 2 | Monitoring Service: scheduler, checks, incident rules | Monitoring, communication |
| **Panha Viraktitya** | Backend Engineer 3 | Incident + Notification services, Telegram | Incident, notifications, observability |
| **Ly Kimkheng** | Frontend Engineer | React dashboard, Demo Lab | Live demo, results |

Everyone can explain the full workflow: **register → check → incident → notify → resolve**.

<!--
SPEAKER (Loem Kimhour) · 0:20–0:40
CONFIRM before presenting: role-to-name mapping follows the class roster order. Fix it to match who did what.
Keep it short: one sentence per person.
-->

---

# Agenda

<div class="cols">
<div>

1. The problem and our users
2. What MiniOps does
3. Architecture diagram
4. The four services and why we split them
5. How a request flows
6. Implementation: APIs, data, communication, security

</div>
<div>

7. Docker and Docker Compose
8. CI/CD pipeline and image publishing
9. Cloud deployment
10. Observability: metrics, logs, alerts
11. **Live demo:** an outage, end to end
12. Investigating an error with logs
13. Testing and results
14. Lessons, limits, future work

</div>
</div>

<!--
SPEAKER (Loem Kimhour) · 0:40–0:50
Do not read the list. "We follow the order in the project guideline: overview, architecture, services, implementation, DevOps, observability, then a live demo."
-->

---

<!-- _class: divider -->
<!-- _paginate: false -->

# Part 1
## Project overview

---

# The problem

<div class="cols">
<div>

**Small teams run many apps at once**
- APIs, websites, background workers
- When one goes down, they hear it **from a user**

**Existing tools don't fit them**
- **Hosted suites** (Datadog, New Relic): paid, need an account
- **DIY Prometheus + Alertmanager**: days of setup
- Both **hide the mechanics** a learner needs to see

</div>
<div class="box">

**Our goal**

> Know an app is down *before* the users do, with a tool that is free, runs on your own machine, starts with one command, and shows how monitoring actually works.

</div>
</div>

<!--
SPEAKER (Loem Kimhour) · 0:50–1:20
Tell the story: "Imagine you run a shop API and a website. The API crashes at 2 a.m. You find out at 9 a.m. from an angry customer."
Then: big tools solve this but are expensive or complex. We wanted the small, understandable version.
-->

---

# Who it is for and what it does

<div class="cols">
<div>

## Users
| User | Gets |
| --- | --- |
| Developers | Alerts before users complain |
| DevOps learners | A readable, working example |
| Sysadmins | App health + container resources in one view |
| Small teams | Shared incidents, phone alerts |

</div>
<div>

## Five verbs
1. **Register** an app's URL
2. **Check** it on a schedule: UP / DOWN + response time
3. **Open an incident** after **3 failures in a row**: one per outage, never duplicated
4. **Notify** on the dashboard and in **Telegram**
5. **Resolve** automatically when the app recovers

Plus: container CPU/memory, centralized logs, Grafana dashboards.

</div>
</div>

<!--
SPEAKER (Loem Kimhour) · 1:20–1:50
Emphasize "3 in a row": that is debouncing, so a single network blip doesn't wake you up.
"One outage, one incident": no matter how many checks fail.
-->

---

# Scope of version 1

<div class="cols">
<div>

## In scope ✅
- HTTP health checks with configurable interval
- Incident lifecycle: OPEN → ACKNOWLEDGED → RESOLVED
- Notifications: dashboard + Telegram (alerts **and** bot commands)
- Container and host metrics
- Centralized JSON logs with correlation IDs
- Web dashboard with a **Demo Lab**
- Automated tests, image publishing, cloud deployment

</div>
<div>

## Out of scope ❌
- User accounts and login
- Kubernetes
- Managed cloud services (AWS / Azure / GCP)
- Distributed tracing
- Monitoring several machines

<span class="small">Kept out on purpose: MiniOps is local-first, free and open source (MIT).</span>

</div>
</div>

<!--
SPEAKER (Loem Kimhour) · skip quickly or merge into previous slide if short on time.
-->

---

<!-- _class: divider -->
<!-- _paginate: false -->

# Part 2
## Architecture and services

---

# Architecture

![w:1100](architecture.svg)

<!--
SPEAKER (Thornpunleu) · 1:50–2:50
Walk the diagram left to right, top to bottom:
1. Browser → React dashboard (nginx, port 3000).
2. Dashboard → ONE API gateway (nginx, port 8080). The only API entry point.
3. Gateway → four FastAPI services. They are NOT published to the host.
4. Each service → its OWN database in PostgreSQL. Four databases, four users.
5. Green arrows = REST calls between services.
6. Observability band: Prometheus scrapes metrics; Alloy collects logs into Loki; Grafana shows both.
7. CI/CD band: GitHub Actions builds images and publishes them to GHCR; Codespaces pulls them.
-->


---

# Architecture in detail

![w:1150](illustrations/01-architecture.png)

---

# The stack at a glance: 13 containers, 2 networks

| Layer | Containers | Published? | Network |
| --- | --- | --- | --- |
| **Edge** | `frontend` (React on nginx), `gateway` (nginx) | ✅ :3000, :8080 | public (+ internal for gateway) |
| **Business services** | `target-service`, `monitoring-service`, `incident-service`, `notification-service` | ❌ internal only | internal |
| **Data** | `postgres` (4 databases, 4 users) | ❌ never | internal |
| **Metrics** | `prometheus`, `cadvisor`, `node-exporter` | Prometheus :9090 | internal (+ public) |
| **Logs** | `loki`, `alloy` | ❌ | internal |
| **Dashboards** | `grafana` | ✅ :3001 | internal + public |
| **Demo (opt-in)** | `demo-app` sandbox with fault injection | ❌ | internal |

**Two networks** = the database and the services are unreachable from outside. Only the gateway can talk to them.

<!--
SPEAKER (Thornpunleu) · 2:50–3:10
Key point: the attack surface is small. You cannot reach PostgreSQL or a service directly, only through the gateway, which hides internal routes.
-->

---

# Four services, one job each

| Service | Responsibility | Owns (database) | Calls |
| --- | --- | --- | --- |
| **Target** | Register and manage monitored apps; validate URLs; **SSRF protection** | `target_db`: targets, target_configurations | — |
| **Monitoring** | Scheduler, health checks, failure counting, **decides when incidents open and resolve**; reads Prometheus | `monitoring_db`: health_checks, target_states | Target, Incident, Prometheus |
| **Incident** | Incident record, **state machine**, timeline | `incident_db`: incidents, incident_events | Notification |
| **Notification** | Store and **deduplicate** notifications; Telegram alerts and bot | `notification_db`: notifications | Telegram; Target, Monitoring, Incident (bot) |

<span class="small">Every service: Python 3.12 · FastAPI · SQLAlchemy 2 · Pydantic · same internal layout (routes, schemas, models, db, config, logging, middleware, errors, http_client).</span>

<!--
SPEAKER (Thornpunleu) · 3:10–3:40
One sentence per service. Point out that each service talks to at least one other, as the guideline requires.
-->

---

# Why split it this way?

We split along the **four steps of the monitoring workflow**. Each step changes for a different reason and fails in a different way.

| If this is down… | …what happens | Why it's OK |
| --- | --- | --- |
| **Target Service** | The scheduler skips one round | Nothing crashes, nothing lost |
| **Monitoring Service** | No new checks | Incidents and notifications still readable |
| **Incident Service** | Monitoring retries 3×, then reports on the next check | Outage is recorded late, not lost |
| **Notification Service** | Incident still saved; timeline shows `NOTIFICATION_FAILED` | The record of truth survives |
| **Prometheus** | CPU/memory shown as `null` ("no data") | Never a fake 0 % |

**Failure isolation:** one service down degrades **one feature**, not the whole platform. The Demo Lab proves each row live.

<!--
SPEAKER (Thornpunleu) · 3:40–4:10
This answers the guideline question "why is the application divided into these services?"
Single responsibility + failure isolation. Mention we'll demonstrate the Notification outage later.
-->


---

# Failure isolation and safe retries

![w:1150](illustrations/07-failure-isolation.png)

---

# Target Service

<div class="cols">
<div>

## API `/api/v1/targets`
| | |
| --- | --- |
| `POST /` | Register (201) |
| `GET /` | List, filter, paginate |
| `GET/PUT/DELETE /{id}` | Read, update, delete |
| `PATCH /{id}/enable · /disable` | Pause / resume |
| `PATCH /{id}/status` | **Internal**: gateway returns 404 |

## Data
`targets`: id, name (unique, case-insensitive), target_url, type, check_interval, enabled, status

</div>
<div>

## SSRF protection
A monitor sends requests to *any URL you give it*, so it could be abused to reach internal systems. Refused:
- `localhost`, loopback, link-local
- Cloud metadata `169.254.169.254`
- MiniOps's own containers (`postgres`…), by **name or IP**
- `user:pass@host` credentials, non-HTTP schemes
- **Every** resolved address is checked

**DNS cache** (30 s hit / 5 min miss): cut registration and checks from **~6 s → ~50 ms**.

</div>
</div>

<!--
SPEAKER (Thornpunleu) · backup detail; use if asked about the Target Service or security.
-->

---

# Monitoring Service: the brain

<div class="cols">
<div>

## Each check
1. Re-validate URL (SSRF) **before every request**
2. `GET` with **5 s timeout**, **no redirects**
3. 2xx/3xx = **UP**; 4xx, 5xx, timeout, DNS = **DOWN**
4. Save to `health_checks` (kept 7 days)
5. Update `target_states` (status, streak)
6. Report status to Target Service
7. Apply incident rules

## Failure classification
`timeout` · `dns` · `connection` · `tls` · `protocol` · `http_4xx` · `http_5xx` · `blocked`

</div>
<div>

## Incident rules
- **3 failures in a row** → open `CRITICAL` incident
- One success **resets** the counter (debouncing)
- `open_incident_id` stored in target state → **one incident per outage, even after restart**
- First UP → resolve
- Disable/delete target → resolve

## Policy (env vars)
| | Default |
| --- | --- |
| Scheduler tick | 5 s |
| Check interval | 30 s |
| Failure threshold | 3 |
| Slow-response warning | 2000 ms |
| Max concurrent checks | 10 |

</div>
</div>

<!--
SPEAKER (Luy Virak) · 4:10–4:50
This is where the business logic lives. Stress two ideas:
1. Debouncing: avoids alert noise.
2. Storing the incident ID makes "report this outage" safe to repeat: one incident per outage.
Failure classification is what lets the Telegram alert explain the likely cause.
-->

---

# Incident and Notification services

<div class="cols">
<div>

## Incident `/api/v1/incidents`
```
        ┌──► ACKNOWLEDGED ──┐
OPEN ───┤                   ├──► RESOLVED (final)
        └───────────────────┘
```
- Status **only moves forward**; wrong move → 422 with allowed moves
- **One active incident per target**, enforced by a **unique index**
- Repeat `POST` → returns the existing incident
- Timeline: `CREATED`, `ACKNOWLEDGED`, `RESOLVED`, `NOTIFICATION_SENT`, `NOTIFICATION_FAILED`
- **Saved before** notifying

</div>
<div>

## Notification `/api/v1/notifications`
- One notification **per incident event**: unique `dedup_key`
- Repeat `POST` → stored one, **200** not 201
- **Store first, deliver to Telegram in the background**: slow Telegram never blocks
- Read / unread, filter by incident
- `GET /channels`, `POST /channels/telegram/test`
- **Bot token never logged** (tested)

</div>
</div>

<!--
SPEAKER (Panha Viraktitya) · 4:50–5:20
State machine: no reopening. Unique index: the database itself guarantees one active incident per target, even if two requests race.
Dedup key: a retried call never sends two Telegram messages.
-->


---

# Incident lifecycle

![w:1150](illustrations/06-incident-lifecycle.png)

---

# How a request flows: one outage, end to end

```text
 every 5 s
┌────────────┐ 1. GET enabled targets     ┌────────────┐
│ Monitoring │───────────────────────────►│   Target   │
│  Service   │◄── 3. PATCH /status (UP/DOWN, internal) │
└─────┬──────┘                            └────────────┘
      │ 2. GET http://app/health  (5 s timeout, no redirects)
      ▼
  Monitored app  ── 503 ✗ ── 503 ✗ ── 503 ✗
      │
      │ 4. 3rd failure: POST /api/v1/incidents  {target, failure_kind, streak, last 5 checks}
      ▼
┌────────────┐ 5. POST /api/v1/notifications (background) ┌──────────────┐
│  Incident  │───────────────────────────────────────────►│ Notification │──► 📱 Telegram
│  Service   │                                            │   Service    │
└────────────┘                                            └──────────────┘
      ▲ 6. first ✓ 200: PATCH /incidents/{id}/status RESOLVED → INCIDENT_RESOLVED notification
```

🔗 Every call carries the **same `X-Correlation-ID`** (`check-…`) → one Loki query shows the whole path.

<!--
SPEAKER (Luy Virak) · 5:20–5:50
Trace it with your hand on the slide: 1, 2, 3 every check; 4 only at the threshold; 5 in the background; 6 on recovery.
End on the correlation ID: we'll use it in the logs demo.
-->


---

# Request flow: who does what

![w:1150](illustrations/02-request-flow.png)

---

<!-- _class: divider -->
<!-- _paginate: false -->

# Part 3
## Implementation

---

# Technology stack

| Layer | Technology | Why we chose it |
| --- | --- | --- |
| Services | **Python 3.12, FastAPI**, SQLAlchemy 2, Pydantic, httpx | Typed validation, automatic OpenAPI docs, async HTTP |
| Database | **PostgreSQL 16**: 1 container, 4 databases, 4 users | Strict data ownership, light enough for a laptop |
| Gateway | **nginx 1.27** | One entry point, hides internal routes, standard 503 |
| Frontend | **React 18, Vite, TanStack Query**, Framer Motion | Live polling dashboard, served as static files |
| Containers | **Docker, Docker Compose** | Whole stack with one command |
| CI/CD | **GitHub Actions → GHCR** | Free, next to the code, built-in token |
| Deploy | **GitHub Codespaces** (cloud VM) | Free VM with a real Docker daemon |
| Metrics | **Prometheus, cAdvisor, Node Exporter, Grafana** | Industry standard, file-provisioned |
| Logs | **Grafana Alloy → Loki → Grafana** | No code change to ship logs |
| Alerts | **Telegram Bot API** | Alerts on a phone, free |
| Testing | **pytest**, httpx MockTransport, Demo Lab | Unit, integration and live scenarios |

<!--
SPEAKER (Luy Virak) · 5:50–6:10
Don't read the table. Pick three "why"s: FastAPI gives OpenAPI for free, one Postgres with four users, Alloy needs no code change.
-->

---

# REST API conventions: the same in every service

| Convention | What it looks like |
| --- | --- |
| Versioned paths | `/api/v1/targets`, `/api/v1/monitoring`, `/api/v1/incidents`, `/api/v1/notifications` |
| Validation | Pydantic → **422** with **one error per field** |
| One error body | `{"error": {"code", "message", "details", "correlation_id"}}`, even for gateway 404/503 |
| Health | `GET /health` (alive) · `GET /health/ready` (database reachable) |
| Metrics | `GET /metrics/` in Prometheus format |
| Correlation ID | `X-Correlation-ID` accepted, generated if missing, returned, **forwarded** |
| Docs | OpenAPI per service → dashboard renders it as an **API reference** |
| Config | Environment variables only, no secrets in code or logs |

```json
{"error": {"code": 422, "message": "Request validation failed",
  "details": [{"field": "body.target_url", "message": "..."}], "correlation_id": "req-4f1c9a2e"}}
```

<!--
SPEAKER (Luy Virak) · backup; mention "same conventions everywhere = feels like one product".
-->

---

# Service-owned data

<div class="cols">
<div>

```sql
-- database/init.sh, for each service:
CREATE USER target_svc WITH PASSWORD '…';
CREATE DATABASE target_db OWNER target_svc;
REVOKE ALL ON DATABASE target_db FROM PUBLIC;
```

| Database | User | Tables |
| --- | --- | --- |
| `target_db` | `target_svc` | targets, target_configurations |
| `monitoring_db` | `monitoring_svc` | health_checks, target_states |
| `incident_db` | `incident_svc` | incidents, incident_events |
| `notification_db` | `notification_svc` | notifications |

</div>
<div>

- **Database per service**, enforced by **PostgreSQL permissions**, not by convention
- No service can read another's tables, even by mistake
- Cross-service references are **IDs only**: an incident stores `target_id`, no cross-database foreign key
- Need someone else's data? **Ask the owner over REST**
- **Why one container?** 4 Postgres containers = 4× memory for no gain at this size. Splitting later = change one `DATABASE_URL`

</div>
</div>

<!--
SPEAKER (Thornpunleu) · 6:10–6:30
The guideline says each service must own its data. We enforce it with database users: target_svc literally cannot open incident_db.
-->

---

# Service-to-service communication

<div class="cols">
<div>

## One shared HTTP client
| | |
| --- | --- |
| Timeout | **5 s** |
| Retries | Up to **3**, network errors + 5xx only |
| Backoff | Exponential: 0.5 s → 1 s |
| Host doesn't resolve | **No retry** (container is gone) |
| Correlation ID | Forwarded on every call |
| System proxies | Ignored |

</div>
<div>

## Idempotency: retries never duplicate
| Repeated call | Returns |
| --- | --- |
| `POST /incidents` (active one exists) | The existing incident |
| `PATCH` status to current status | Unchanged incident |
| `POST /notifications` (same event) | Stored one, **200** |

**Retries + idempotency** = safe to retry anything.

</div>
</div>

<!--
SPEAKER (Luy Virak) · 6:30–6:50
Retries are dangerous without idempotency: a retried "open incident" would create duplicates. Each retried call is safe to repeat.
"No retry on DNS failure" came from a real bug, shown later.
-->

---

# Security

| Risk | Control |
| --- | --- |
| **SSRF**: monitor used to reach internal systems | Target Service blocks loopback, link-local, metadata, own containers, credentials. Monitoring **re-checks before every request**, never follows redirects |
| Calling internal routes from outside | Gateway returns **404** for `PATCH /targets/{id}/status`; services have no published ports |
| Writing to the log store | Gateway exposes only 3 Loki **read** endpoints, **GET only** |
| Secrets in git / logs | `.env` only (git-ignored); Codespaces generates **random passwords**; Telegram token never logged |
| Cross-service data access | One database user per service |
| Container privileges | Services run as **non-root** (UID 10001); sandbox read-only as `nobody` |
| Unwanted Telegram users | Bot answers **only** the configured chat |

<span class="small">Known limit: the dashboard has no login (local-first by design). Optional login is in future work.</span>

<!--
SPEAKER (Thornpunleu) · backup, or 20 s summary: "SSRF is the main risk for a monitoring tool, and we defend it twice."
-->

---

# Dashboard and Demo Lab

<div class="cols">
<div>

## Pages
- **Overview**: status at a glance, host CPU/mem/disk
- **Targets**: add/edit/check now, charts, history
- **Incidents**: timeline, acknowledge, resolve
- **Notifications**: grouped by day, unread
- **Infrastructure**: containers, firing alerts
- **Documentation**: guides + live API reference
- **Settings · About**

Live polling every 5 s · Live/Degraded/Offline indicator · `Ctrl K` palette · light/dark · mobile

</div>
<div>

## Demo Lab: 8 live experiments
| # | Scenario |
| --- | --- |
| 1 | Outage detection & recovery |
| 2 | Alert debouncing |
| 3 | Latency & timeouts |
| 4 | Intermittent errors |
| 5 | Idempotency & state machine |
| 6 | Security guardrails |
| 7 | Notification Service outage |
| 8 | Incident Service outage |

Each: hypothesis → live steps → assertions → **pass/fail** + time to detect.

</div>
</div>

<!--
SPEAKER (Ly Kimkheng) · 6:50–7:10
The guideline says the frontend is optional; we built it to make the demo visible. The Demo Lab runs against the real stack, not mocks.
-->

---

# Telegram alerts and bot

<div class="cols">
<div>

```text
🔴 CRITICAL · Incident opened
Shop API is unavailable

Target    Shop API
Failure   HTTP 503 · Service Unavailable
Streak    3 failed checks in a row
Failing   16:16:34 +07 (1 min 30 s ago)

📊 Latest checks
✗ 503  ✗ 503  ✗ 503  ✓ 200

🔎 Likely cause
The app reports itself unavailable...

🛠 What to check
• Error logs · dependencies · recent deploys

[✅ Acknowledge] [▶ Check now] [📊 Status]
```

</div>
<div>

- **Severity sets sound**: CRITICAL/WARNING ring; INFO/RESOLVED silent
- **Likely cause** per failure kind and per HTTP code (500, 502, 503, 504, 401, 403, 404, 405, 429)
- **Resolved** message shows the downtime

## Bot commands
`/status` · `/targets` · `/incidents` · `/check <name>` · `/services` · `/quiet 30` · `/menu` · `/help`

**Long polling**, not webhooks → works on localhost. Answers **only** the configured chat.

</div>
</div>

<!--
SPEAKER (Panha Viraktitya) · 7:10–7:25
Optional feature. Point out the "likely cause" section: it comes from the failure classification in the Monitoring Service.
-->

---

<!-- _class: divider -->
<!-- _paginate: false -->

# Part 4
## DevOps workflow

---

# Docker: one Dockerfile per service

<div class="cols">
<div>

```dockerfile
FROM python:3.12-slim
ENV PYTHONUNBUFFERED=1 PIP_NO_CACHE_DIR=1
WORKDIR /app
COPY requirements.txt .
RUN pip install -r requirements.txt  # cached
COPY app ./app                       # changes often
RUN useradd --uid 10001 appuser
USER appuser                         # non-root
EXPOSE 8000
HEALTHCHECK --interval=15s CMD python -c "…/health…"
CMD ["uvicorn","app.main:app","--host","0.0.0.0",
     "--port","8000","--no-access-log"]
```

</div>
<div>

| Choice | Why |
| --- | --- |
| `python:3.12-slim` | Small, same version as CI |
| Deps before code | Layer cache → fast rebuilds |
| Non-root | Limits damage if compromised |
| Python healthcheck | No `curl` needed in image |
| `.dockerignore` | No tests/caches in image |

**Frontend: multi-stage**
`node:20-alpine` builds → `nginx:1.27-alpine` serves only `dist/`. No Node or source in the final image. `GIT_SHA` build arg → commit shown on About page.

</div>
</div>

<!--
SPEAKER (Loem Kimhour) · 7:25–7:40
Two points: layer ordering for fast builds; non-root for security. Multi-stage for the frontend.
-->

---

# Docker Compose: the whole stack, one command

<div class="cols">
<div>

```yaml
x-service-defaults: &service-defaults
  restart: unless-stopped
  networks: [internal]
  depends_on:
    postgres: { condition: service_healthy }

services:
  target-service:
    <<: *service-defaults
    image: ghcr.io/${GHCR_OWNER}/miniops-target-service:${IMAGE_TAG:-latest}
    build: ./services/target-service
    environment:
      DATABASE_URL: postgresql+psycopg://${TARGET_DB_USER}:…/target_db
```

</div>
<div>

- **13 containers** (+ sandbox with `--profile demo`)
- **Healthcheck-ordered** startup
- **`restart: unless-stopped`** everywhere
- **2 networks**: internal / public
- **4 named volumes**: Postgres, Prometheus, Loki, Grafana
- **`build:` + `image:`** → same file builds from source *or* pulls from GHCR
- **Pinned** third-party versions

| `make` | Does |
| --- | --- |
| `up` | Build + start |
| `deploy` | Pull from GHCR + start + health check |
| `test` / `integration` | Tests |
| `down` / `clean` | Stop / wipe |

</div>
</div>

<!--
SPEAKER (Loem Kimhour) · 7:40–7:55
DEMO OPTION: show `docker compose ps` with all containers healthy.
-->

---

# CI/CD pipeline: GitHub Actions

```text
                     ┌─► Test target-service ───────┐
                     ├─► Test monitoring-service ───┤
 validate ───────────┼─► Test incident-service ─────┼─► Integration tests ────┐
 ruff lint           ├─► Test notification-service ─┘   (full stack in runner) ├─► Build & publish ×5 → GHCR
 compose config      └─► Build frontend (npm ci + vite build) ─────────────────┘
```

| Job | Does | Detail |
| --- | --- | --- |
| **validate** | `ruff check`, `docker compose config` | Fails fast on lint/config |
| **test-services** ×4 | `pytest` per service, **in parallel** | pip cache; `fail-fast: false` |
| **test-frontend** | Production build | npm cache |
| **integration** | `docker compose --profile demo up --wait`, 14 end-to-end tests | Prints logs on failure, always tears down |
| **build-and-publish** ×5 | Buildx with GHA layer cache → **GHCR** | **Only after every test job passes** |

Triggers: push & PR to `main`/`develop`, `v*` tags, manual · Concurrency cancels outdated runs.

<!--
SPEAKER (Loem Kimhour) · 7:55–8:15
DEMO: open github.com/LK-Hour/MiniCloudOps/actions, show a green run and the job graph.
Key sentence: "A commit that breaks any test can never become an image."
-->


---

# CI/CD pipeline at a glance

![w:1150](illustrations/03-cicd-pipeline.png)

---

# Image publishing: GitHub Container Registry

<div class="cols">
<div>

## 5 images
- `ghcr.io/lk-hour/miniops-target-service`
- `ghcr.io/lk-hour/miniops-monitoring-service`
- `ghcr.io/lk-hour/miniops-incident-service`
- `ghcr.io/lk-hour/miniops-notification-service`
- `ghcr.io/lk-hour/miniops-frontend`

## Safeguards
- PRs **build only**, never push
- Publish job alone gets `packages: write`
- Built-in `GITHUB_TOKEN`, **no stored password**

</div>
<div>

## Tags
| Tag | When | Used for |
| --- | --- | --- |
| `latest` | Default branch | `make deploy` |
| `main`, `develop` | Branch push | Testing a branch |
| `sha-<commit>` | Every push | **Rollback** |
| `1.0.0` | `v*` tag | Releases |

**Rollback** = `IMAGE_TAG=sha-abc1234` in `.env`, then `make deploy`.

</div>
</div>

<!--
SPEAKER (Loem Kimhour) · 8:15–8:25
DEMO: open github.com/LK-Hour?tab=packages and show the five packages with their tags.
-->

---

# Cloud deployment: GitHub Codespaces

<div class="cols">
<div>

```text
push ─► CI: lint → test → integration → publish to GHCR
                                              │
codespace start ─► start.sh ─► make deploy ◄──┘
  • .env with random passwords   • docker compose pull
  • Telegram secrets copied      • up -d --no-build
                                 • healthcheck.sh
  └► publish-ports.sh → public HTTPS URLs
```

**Nothing is built in the VM**: it runs exactly the images CI tested.

## Why not Render / Railway / Fly.io?
They run one container per app with **no Docker socket and no host `/proc`, `/sys`**. Alloy, cAdvisor and Node Exporter need the host. Codespaces = **free VM** (2 cores, 8 GB) with a real Docker daemon.

</div>
<div>

## Live URLs
| | |
| --- | --- |
| Dashboard | `…-3000.app.github.dev` |
| Grafana (read-only) | `…-3001.app.github.dev` |
| API gateway | `…-8080.app.github.dev/health` |

## Problems we solved
| Problem | Fix |
| --- | --- |
| cAdvisor: no metrics (Docker 29 containerd store) | cAdvisor 0.55 via containerd socket |
| node-exporter mount fails nested | Plain `ro` mount |
| Grafana "origin not allowed" | Set public root URL |
| Ports private after restart | Re-publish on every start |

</div>
</div>

<!--
SPEAKER (Loem Kimhour) · 8:25–8:45
DEMO: open the deployed dashboard URL in a private window (no GitHub login).
Before the presentation: start the codespace and raise the idle timeout to 4 h.
Full URLs are in the report's links table.
-->


---

# Deployment flow

![w:1150](illustrations/04-cloud-deployment.png)

---

<!-- _class: divider -->
<!-- _paginate: false -->

# Part 5
## Observability

---

# Metrics: Prometheus + Grafana

<div class="cols">
<div>

## Sources (scraped every 15 s)
| Job | Gives |
| --- | --- |
| 4 services `/metrics/` | Checks, response time, API requests, Telegram |
| cAdvisor | CPU, memory **per container** |
| Node Exporter | Host CPU, memory, disk, uptime |

## Custom metrics
- `miniops_health_check_total` / `_failures_total`
- `miniops_http_response_time_seconds` (histogram)
- `miniops_api_requests_total{service,method,route,status}`
- `miniops_api_request_duration_seconds`
- `miniops_target_info{target_id,name}`
- `miniops_open_incidents`, `miniops_active_targets`
- `miniops_telegram_deliveries_total{result}`

</div>
<div>

## Grafana "MiniOps Overview": 5 rows
| Row | Reveals |
| --- | --- |
| **Overview**: targets, open incidents, failures, availability, services up, req/s | Is anything wrong *now*? |
| **Targets**: p95 response, availability, checks/min | Which app, since when |
| **MiniOps APIs**: req rate, p95 latency, 5xx per service | Is MiniOps itself healthy? |
| **Containers**: CPU %, memory | Leaks, spikes after deploy |
| **Logs**: warnings & errors | *Why* the spike happened |

✅ availability · ✅ request rate · ✅ response time · ✅ CPU · ✅ memory

</div>
</div>

<!--
SPEAKER (Panha Viraktitya) · 8:45–9:05
DEMO: open Grafana → MiniOps Overview. Point at availability and the API row.
Mention: `route` label is the template (/targets/{target_id}), not the raw path, to keep series bounded.
Dashboard and datasources are provisioned from files: no clicking needed.
-->

---

# Centralized logs: Alloy → Loki → Grafana

<div class="cols">
<div>

## Every service logs JSON, one line per event
```json
{"timestamp": "2026-11-30T09:12:04Z",
 "level": "WARNING",
 "service": "incident-service",
 "correlation_id": "check-7f3a1c",
 "message": "Service call failed",
 "attempt": 2, "max_attempts": 3}
```

## Pipeline
```text
containers ─stdout─► Docker ─socket─► Alloy
  ─push─► Loki ─► Grafana Explore / Demo Lab Logs
```

</div>
<div>

- **No code change** to ship logs: services only print to stdout
- Alloy discovers new containers **every 5 s**
- Labels: `service`, `container`, `level`, `compose_project`
- `correlation_id` stays **in the line** (not a label) → small index
- Follow one request across services:

```logql
{compose_project="miniops"}
  | json | correlation_id="check-7f3a1c"
```

## Alert rules (Prometheus)
CPU > 80 % · container mem > 85 % · host mem > 85 % · **MiniOps service down** (30 s)

</div>
</div>

<!--
SPEAKER (Panha Viraktitya) · 9:05–9:15
The correlation ID is the key idea: one ID, one query, the full story across four services.
-->


---

# Observability pipeline

![w:1150](illustrations/05-observability.png)

---

<!-- _class: divider -->
<!-- _paginate: false -->

# Part 6
## Live demo

---

# Live demo: an outage, end to end

| Step | Action | What the audience sees |
| --- | --- | --- |
| 1 | Dashboard → **Demo Lab → Outage detection & recovery → Run** | Sandbox endpoint registered as a target, first check **UP** |
| 2 | Lab switches the sandbox to answer **503** | Checks turn **DOWN**; streak 1, 2 (no incident yet: debouncing) |
| 3 | 3rd failure | **Incident opens** (CRITICAL) → notification → 📱 **Telegram alert** |
| 4 | Sandbox recovers | Next check **UP** → incident **RESOLVED** automatically → resolved alert |
| 5 | Click **Logs for this run** | One `lab-…` correlation ID across Monitoring, Target, Incident, Notification |
| 6 | Switch to **Grafana** | Failure spike and availability dip on the targets row |

**Result:** verdict **PASS** with time to detect and outage duration.

<span class="small">Backup if the network fails: `make integration` runs the same flow as an automated test (14 tests, ~20 s), or show the recorded run.</span>

<!--
SPEAKER (Ly Kimkheng) · 9:15–(demo window)
Have the dashboard, Grafana, and Telegram open in tabs BEFORE starting.
Narrate while waiting: "Check interval is short in the lab; 3 failures needed; watch the counter."
If time is short, pre-run it and show the finished run.
-->

---

# Investigating an error with logs

**Scenario (Demo Lab #7):** `docker compose stop notification-service`, then a target fails.

| Step | Where | What we find |
| --- | --- | --- |
| 1. Symptom | Dashboard | A new incident… but **no notification** |
| 2. First clue | Incident timeline | `NOTIFICATION_FAILED` |
| 3. Logs | Loki, filter by the incident's correlation ID | ① Monitoring: 3 failed checks → ② `Incident opened` → ③ Incident: `Service call failed` attempt 1/3, 2/3, 3/3 → ④ final error with the Notification URL |
| 4. Conclusion | | The **Notification Service** is down, not the Incident Service. The incident **was saved**, as designed |
| 5. Recovery | `docker compose start notification-service` | Next event delivered under a new correlation ID |

**The logs tell the story in order, across services, with one query.**

<!--
SPEAKER (Panha Viraktitya)
This directly answers the guideline: "demonstrate how centralized logs can be used to investigate an error".
-->

---

# Logs found two real bugs

| | Bug 1: slow checks | Bug 2: failed manual checks |
| --- | --- | --- |
| **Symptom** | Every health check took **~6 s** | "Check now" failed while Incident Service was stopped |
| **What logs showed** | Check start and end 6 s apart, nothing in between | Retries to `incident-service`, each taking seconds; total > gateway's 10 s limit |
| **Root cause** | SSRF check resolved internal names every time; `frontend` is on another network → **DNS timeout** on every check | A stopped container has **no DNS name**; each retry waited for another DNS timeout |
| **Fix** | **Cache** lookups (30 s hit, 5 min miss) | **Don't retry** when the host doesn't resolve |
| **Result** | **6 s → ~50 ms** per check | Manual checks answer fast during outages |

Both are now covered by unit tests. **No unit test could have found them**: they only appeared on the real Docker network.

<!--
SPEAKER (Luy Virak)
Good story: observability isn't just for demos, it found real problems.
-->

---

<!-- _class: divider -->
<!-- _paginate: false -->

# Part 7
## Testing and results

---

# Testing: three levels, three questions

| Level | Question | How | Count |
| --- | --- | --- | --- |
| **Unit & API** | Does each service work **alone**? | pytest + FastAPI TestClient; SQLite in memory; `httpx.MockTransport` fakes other services, timeouts, errors | **209** |
| **Integration** | Do the services work **together**? | Real stack in Docker, through the gateway, real Postgres and Loki | **14** |
| **Demo Lab** | Can a **person see** detection and recovery? | Browser, live stack, fault-injection sandbox | **8 scenarios** |

<div class="cols">
<div>

## Unit tests per service
| Service | Tests |
| --- | --- |
| Target (incl. SSRF) | 54 |
| Monitoring (rules, retries, scheduler) | 68 |
| Incident (state machine, idempotency) | 23 |
| Notification (dedup, Telegram, bot) | 64 |

</div>
<div>

## Main integration test
register → first check UP → 503 → **no incident below threshold** → **exactly 1 incident** at threshold → notification stored → **no duplicate** → recover → **RESOLVED** + notification → **correlation ID found in Loki from 3 services**

</div>
</div>

<!--
SPEAKER (Ly Kimkheng)
All three levels run automatically except the Demo Lab. CI runs integration tests on the full stack before publishing.
-->


---

# Testing pyramid

![w:1150](illustrations/08-testing-strategy.png)

---

# Results

<div class="cols3">
<div class="box">

<div class="big">209</div>
unit & API tests passed

</div>
<div class="box">

<div class="big">14</div>
integration tests passed on the live stack (~20 s)

</div>
<div class="box">

<div class="big">8/8</div>
Demo Lab failure scenarios passed

</div>
</div>

<div class="cols3">
<div class="box">

<div class="big">4</div>
microservices, 4 databases, 4 DB users

</div>
<div class="box">

<div class="big">5</div>
images published to GHCR on every green push

</div>
<div class="box">

<div class="big">13</div>
containers started with one command

</div>
</div>

Lint clean · Deployed on GitHub Codespaces · Checks ~50 ms after the DNS fix

<!--
SPEAKER (Ly Kimkheng)
Read the big numbers. Then hand over to Kimhour for the wrap-up.
-->

---

# Guideline checklist

| Requirement | MiniOps | ✅ |
| --- | --- | --- |
| 2–3+ microservices, clear responsibilities | 4: Target, Monitoring, Incident, Notification | ✅ |
| REST APIs + service communication | `/api/v1/*`; Monitoring→Target/Incident, Incident→Notification | ✅ |
| Each service owns its database | 4 databases, 4 users, permission-enforced | ✅ |
| Dockerfile per service + Compose | 5 Dockerfiles, 13-container Compose | ✅ |
| CI/CD runs tests and builds images | Lint → 209 unit → 14 integration → build | ✅ |
| Publish images to a registry | 5 images to GHCR | ✅ |
| Deploy to cloud | GitHub Codespaces, public HTTPS URLs | ✅ |
| Centralized logs, used to investigate an error | Alloy → Loki; outage investigation + 2 real bugs | ✅ |
| Metrics: availability, request rate, response time, CPU/memory | Prometheus + cAdvisor + Node Exporter + Grafana | ✅ |

<!--
SPEAKER (Loem Kimhour) · wrap-up
-->

---

# Lessons learned

| Lesson | Where we learned it |
| --- | --- |
| **Retries need idempotency** | Duplicate incidents before the unique index + stored incident ID |
| **Not every error should be retried** | Retrying a stopped container only multiplied DNS timeouts |
| **Missing data is not zero** | Showing 0 % CPU when Prometheus was down was misleading → `null` |
| **Label cardinality matters** | Raw paths create unbounded series → route templates |
| **Logs find bugs unit tests can't** | The 6 s DNS timeout only existed on the real network |
| **Observability needs the host** | Decided our cloud platform (VM, not PaaS) |
| **Environments differ** | Docker-in-Docker quirks → a separate override file |

<!--
SPEAKER (Loem Kimhour) · keep to ~20 s; pick two.
-->

---

# Limitations and future work

<div class="cols">
<div>

## Limitations
- **No login**: dashboard is open (local-first)
- **One Monitoring replica**: schedule in memory
- **Synchronous REST only**: no message queue
- **No migrations** (Alembic) yet
- **HTTP checks only**
- **One host** for metrics and logs
- Codespaces **stops when idle**

</div>
<div>

## Next steps
- Optional login and roles
- Email and webhook alerts
- Monitor several machines
- OpenTelemetry tracing (Tempo)
- Queue between Incident and Notification
- Alembic migrations
- Leader election → several Monitoring replicas
- Kubernetes / Helm

</div>
</div>

<!--
SPEAKER (Loem Kimhour)
Being honest about limits shows we understand the trade-offs.
-->

---

# Links

| What | Where |
| --- | --- |
| Source code | **github.com/LK-Hour/MiniCloudOps** |
| CI/CD runs | github.com/LK-Hour/MiniCloudOps/actions |
| Container images | github.com/LK-Hour?tab=packages · `ghcr.io/lk-hour/miniops-*` |
| Dashboard | miniops-deploy-5j46vpw7rq9hp66w-**3000**.app.github.dev |
| Grafana | miniops-deploy-5j46vpw7rq9hp66w-**3001**.app.github.dev |
| API gateway | miniops-deploy-5j46vpw7rq9hp66w-**8080**.app.github.dev/health |
| Docs | `docs/` → specification, report, deployment, testing, architecture |

---

<!-- _class: lead -->
<!-- _paginate: false -->

# Thank you

## Questions?

**github.com/LK-Hour/MiniCloudOps**

Group 7 · Loem Kimhour · Thornpunleu · Luy Virak · Panha Viraktitya · Ly Kimkheng

---

<!-- _class: divider -->
<!-- _paginate: false -->

# Appendix
## Backup slides for Q&A

---

# Q&A: likely questions

| Question | Short answer |
| --- | --- |
| Why not one service? | Four steps change for different reasons; one down doesn't take the rest down (failure isolation) |
| Why one Postgres container? | Ownership enforced by users and permissions; 4 containers = 4× memory for no gain at this size |
| Why REST and not a queue? | Simple, debuggable, enough for this load; retries + idempotency cover failures. Queue is future work |
| What if the Monitoring Service crashes mid-outage? | `open_incident_id` is in its database → after restart it continues the same incident, no duplicate |
| How do you avoid alert spam? | Threshold of 3 (debouncing), one incident per outage, notification dedup key |
| Why Codespaces, not AWS? | Free, real VM with Docker; PaaS can't give the Docker socket and `/proc` our agents need |
| How do you roll back? | `IMAGE_TAG=sha-<commit>` + `make deploy` |
| Is the cloud dashboard secure? | No login by design (local-first); demo data only. Login is future work |
| What does p95 mean? | 95 % of requests are faster than this value |

---

# Backup: CI/CD workflow excerpt

```yaml
build-and-publish:
  needs: [test-services, test-frontend, integration]   # nothing ships unless all tests pass
  permissions: { contents: read, packages: write }
  strategy:
    matrix:
      include:
        - { name: target-service,       context: services/target-service }
        - { name: monitoring-service,   context: services/monitoring-service }
        - { name: incident-service,     context: services/incident-service }
        - { name: notification-service, context: services/notification-service }
        - { name: frontend,             context: frontend }
  steps:
    - uses: docker/login-action@v3
      if: github.event_name != 'pull_request'
      with: { registry: ghcr.io, username: "${{ github.actor }}", password: "${{ secrets.GITHUB_TOKEN }}" }
    - uses: docker/metadata-action@v5          # latest · branch · sha-<commit> · version
    - uses: docker/build-push-action@v6
      with:
        push: ${{ github.event_name != 'pull_request' }}
        cache-from: type=gha,scope=${{ matrix.name }}
        cache-to:   type=gha,mode=max,scope=${{ matrix.name }}
```

---

# Backup: API gateway rules

| Route | Goes to |
| --- | --- |
| `/health` | Gateway itself |
| `/api/v1/targets` · `/monitoring` · `/incidents` · `/notifications` | The matching service |
| `/api/v1/targets/{id}/status` | **404**: internal only |
| `/api/docs/<service>-service.json` | That service's OpenAPI |
| `/api/v1/lab/...` | Demo sandbox |
| `/api/v1/logs/{query_range, labels, label/*/values}` | Loki, **GET only** |
| anything else | JSON 404 |

- Resolves services **at request time** → gateway stays up when a service is down
- 3 s connect / 10 s read timeout · 1 MB body limit
- Backend down → standard JSON **503**, not nginx HTML
- Generates `req-<id>` correlation ID when missing; returns exactly **one** header

---

# Backup: example curl session

```bash
# Register a target
curl -X POST http://localhost:8080/api/v1/targets -H 'Content-Type: application/json' \
  -H 'X-Correlation-ID: demo-001' \
  -d '{"name":"Demo App","target_url":"http://demo-app/","type":"http","check_interval":30}'

# Check it now
curl -X POST http://localhost:8080/api/v1/monitoring/check/<target_id>

# Open incidents and unread notifications
curl 'http://localhost:8080/api/v1/incidents?status=OPEN'
curl 'http://localhost:8080/api/v1/notifications?unread_only=true'

# SSRF attempt → 422
curl -X POST http://localhost:8080/api/v1/targets -H 'Content-Type: application/json' \
  -d '{"name":"meta","target_url":"http://169.254.169.254/","type":"http"}'

# Internal route → 404 from outside
curl -X PATCH http://localhost:8080/api/v1/targets/<id>/status
```

---

# Backup: presentation timing plan (10 min)

| Time | Section | Slides | Speaker |
| --- | --- | --- | --- |
| 0:00–1:50 | Title, team, problem, users | 1–7 | Loem Kimhour |
| 1:50–4:10 | Architecture, stack, services, why split, Target | 9–15 | Thornpunleu |
| 4:10–6:50 | Monitoring, Incident/Notification, flow, tech stack, data, communication, security | 16–26 | Luy Virak, Panha Viraktitya, Thornpunleu |
| 6:50–7:25 | Dashboard, Telegram | 27–28 | Ly Kimkheng, Panha Viraktitya |
| 7:25–8:45 | Docker, Compose, CI/CD, GHCR, deployment | 30–36 | Loem Kimhour |
| 8:45–9:15 | Metrics, logs | 38–40 | Panha Viraktitya |
| 9:15–9:50 | Live demo, log investigation, bugs found | 42–44 | Ly Kimkheng, Luy Virak |
| 9:50–10:00 | Testing, results, checklist, thanks | 46–53 | Ly Kimkheng, Loem Kimhour |

**Before presenting:** start the codespace (idle timeout 4 h) · open dashboard, Grafana, GitHub Actions, GHCR, Telegram in tabs · run `make health` · have `make integration` ready as a backup.

<span class="small">Each full-page illustration slide can be shown instead of the text slide before it, or skipped. Slides marked "backup" in the speaker notes (Scope, Target detail, API conventions, Security) can be skipped to stay inside 10 minutes.</span>
