# MiniOps: A Lightweight Microservices Monitoring Platform

**Comprehensive Project Report**

| | |
| --- | --- |
| Course | DevOps, Year 4 Term 1, CADT (CS G2 Gen10) |
| Team | Group 7 |
| Project | MiniOps (repository `MiniCloudOps`) |
| Version | 1.0 (all ten roadmap phases complete) |
| Date | December 2026 |

---

## Table of contents

1. [Team and contributions](#1-team-and-contributions)
2. [Project links](#2-project-links)
3. [Executive summary](#3-executive-summary)
4. [Problem, users and scope](#4-problem-users-and-scope)
5. [Requirements and how MiniOps meets them](#5-requirements-and-how-minops-meets-them)
6. [System architecture](#6-system-architecture)
7. [The four microservices in detail](#7-the-four-microservices-in-detail)
8. [Service-to-service communication](#8-service-to-service-communication)
9. [Data management](#9-data-management)
10. [API design conventions](#10-api-design-conventions)
11. [Security](#11-security)
12. [Frontend dashboard](#12-frontend-dashboard)
13. [Telegram alerts and bot](#13-telegram-alerts-and-bot)
14. [Containerization](#14-containerization)
15. [CI/CD pipeline](#15-cicd-pipeline)
16. [Cloud deployment](#16-cloud-deployment)
17. [Observability: metrics, logs and alerts](#17-observability-metrics-logs-and-alerts)
18. [Investigating errors with centralized logs](#18-investigating-errors-with-centralized-logs)
19. [Testing strategy and results](#19-testing-strategy-and-results)
20. [Project timeline](#20-project-timeline)
21. [Challenges and lessons learned](#21-challenges-and-lessons-learned)
22. [Limitations](#22-limitations)
23. [Future work](#23-future-work)
24. [Conclusion](#24-conclusion)
25. [Appendices](#appendices)

> Figures 2–9 were generated with Gemini Notebook from this report and checked against the code. The project mind map is in `illustrations/09-mind-map.json`.

---

## 1. Team and contributions

<!-- CONFIRM: the role for each member below follows roster order. Change it to match who actually did what. -->

| Member | Role | Main contribution |
| --- | --- | --- |
| Loem Kimhour | DevOps & Observability Engineer, team lead | Docker Compose stack, CI/CD pipeline, GHCR publishing, Codespaces deployment, Prometheus, Grafana, Loki/Alloy |
| Thornpunleu | Backend Engineer 1 | Target Service: target registration, validation, SSRF protection |
| Luy Virak | Backend Engineer 2 | Monitoring Service: scheduler, health checks, incident rules, Prometheus queries |
| Panha Viraktitya | Backend Engineer 3 | Incident Service and Notification Service, Telegram alerts |
| Ly Kimkheng | Frontend Engineer | React dashboard, Demo Lab, API integration |

Every member can explain the overall architecture, the main workflow (register → check → incident → notify → resolve) and their own part of it.

## 2. Project links

| What | Where |
| --- | --- |
| Source code | https://github.com/LK-Hour/MiniCloudOps |
| CI/CD pipeline runs | https://github.com/LK-Hour/MiniCloudOps/actions |
| Container images (GHCR) | https://github.com/LK-Hour?tab=packages |
| Image names | `ghcr.io/lk-hour/miniops-target-service`, `miniops-monitoring-service`, `miniops-incident-service`, `miniops-notification-service`, `miniops-frontend` |
| Deployed dashboard (GitHub Codespaces) | https://miniops-deploy-5j46vpw7rq9hp66w-3000.app.github.dev |
| Deployed Grafana (read-only, no login) | https://miniops-deploy-5j46vpw7rq9hp66w-3001.app.github.dev |
| Deployed API gateway | https://miniops-deploy-5j46vpw7rq9hp66w-8080.app.github.dev/health |
| Specification | `docs/MiniCloudOps.md` |
| Deployment guide | `docs/DEPLOYMENT.md` |
| Testing guide | `docs/TESTING.md` |
| Architecture diagram | `docs/architecture.svg` |

> The codespace stops after it has been idle. If a URL does not answer, restart the codespace from github.com/codespaces; it redeploys on start and keeps the same URLs.

---

## 3. Executive summary

MiniOps is a small, self-hosted platform that watches web applications and tells you when they break. You register an application's URL. MiniOps checks it on a schedule, records every result, and opens an incident when the application fails several checks in a row. It sends a notification to the dashboard and, if configured, to Telegram. When the application recovers, MiniOps resolves the incident on its own.

The platform is built as **four FastAPI microservices**:

| Service | Job |
| --- | --- |
| Target | Keeps the list of monitored applications |
| Monitoring | Checks them and decides when an incident starts and ends |
| Incident | Keeps the incident record and its history |
| Notification | Tells people, on the dashboard and in Telegram |

Each service has its **own PostgreSQL database and database user**. They talk to each other only over REST.

Around the services sits a full DevOps toolchain:

- **Docker Compose** runs 13 containers (14 with the demo sandbox) with one command.
- **GitHub Actions** lints the code, runs 209 unit tests and 14 integration tests on the full stack, builds 5 images and publishes them to the **GitHub Container Registry**.
- **GitHub Codespaces** hosts the deployed stack in the cloud, using the published images.
- **Prometheus, cAdvisor, Node Exporter and Grafana** show availability, request rate, response time, CPU and memory.
- **Grafana Alloy and Loki** collect every container's logs in one place. A correlation ID lets one request be followed across all four services.

Results on the final version:

| Check | Result |
| --- | --- |
| Unit and API tests | 209 passed (Target 54, Monitoring 68, Incident 23, Notification 64) |
| Integration tests on the live stack | 14 passed, about 20 s |
| Demo Lab failure scenarios | 8 of 8 passed |
| Lint (`ruff`) | Clean |

---

## 4. Problem, users and scope

### 4.1 The problem

Students and small teams often run several applications at once: an API, a website, a background worker. When one of them stops answering, they usually learn about it from a user. Professional tools exist, but they do not fit this group well:

- **Hosted suites** (Datadog, New Relic) cost money and need an account.
- **A self-built Prometheus + Alertmanager stack** takes days to configure.
- Both **hide the basic mechanics** (how a check works, when an alert fires, how an incident is tracked) that a learner needs to see.

### 4.2 The solution

MiniOps gives the core of uptime monitoring in one small package:

1. **Register** an application's URL.
2. **Check** it on a schedule: UP or DOWN, plus response time.
3. **Open an incident** after 3 failed checks in a row (configurable). One outage opens exactly one incident.
4. **Notify** on the dashboard and, optionally, in Telegram.
5. **Resolve** the incident automatically when the application recovers.

Container CPU and memory, centralized logs and Grafana dashboards come with it. `make up` starts everything on one machine.

### 4.3 Intended users

| User | What they get |
| --- | --- |
| Developers | Know when their API or site is down before users do |
| DevOps learners | A working, readable example of checks, incidents, metrics and logs |
| System administrators | One view of application health and container resources |
| Small teams | Shared incident tracking with acknowledge and resolve, and phone alerts through Telegram |

### 4.4 Scope of version 1

**In scope:** HTTP health checks, incident lifecycle, notifications (dashboard and Telegram), container and host metrics, centralized logs, a web dashboard, automated tests, image publishing and cloud deployment.

**Out of scope:** user accounts and login, Kubernetes, managed cloud services (AWS, Azure, GCP), distributed tracing, monitoring several machines.

---

## 5. Requirements and how MiniOps meets them

This table maps every requirement in the course guideline to where MiniOps meets it.

| Guideline requirement | How MiniOps meets it | Evidence |
| --- | --- | --- |
| 2–3 or more independent microservices, each with a clear responsibility | 4 services: Target, Monitoring, Incident, Notification | `services/*`, §7 |
| REST APIs, and services that communicate | Every service exposes `/api/v1/...`. Monitoring calls Target and Incident; Incident calls Notification; Notification's bot calls Target, Monitoring and Incident | §8, §10, Appendix A |
| Each service owns its data and database | 4 databases (`target_db`, `monitoring_db`, `incident_db`, `notification_db`), 4 database users, no shared tables | `database/init.sh`, §9 |
| A Dockerfile per service, Docker Compose to run locally | 4 service Dockerfiles plus a multi-stage frontend Dockerfile; `docker-compose.yml` with 13 containers | §14 |
| CI/CD pipeline that runs tests and builds images | GitHub Actions: lint → unit tests → integration tests → build | `.github/workflows/ci-cd.yml`, §15 |
| Publish images to a container registry | 5 images to GHCR, tagged `latest`, branch, `sha-<commit>`, version | §15 |
| Deploy to a cloud or hosting platform | GitHub Codespaces cloud VM, pulling the published images | `.devcontainer/`, §16 |
| Centralized logging, used to investigate an error | Alloy → Loki → Grafana; JSON logs with correlation IDs; two real bugs found this way | §17.3, §18 |
| Metrics: availability, request rate, response time, CPU or memory | Prometheus + cAdvisor + Node Exporter; Grafana dashboard with all of these | §17.1, §17.2 |
| All links listed in the report | Source, pipeline, images, deployed URLs | §2 |

---

## 6. System architecture

![MiniOps architecture](architecture.svg)

*Figure 1. Architecture. The browser loads the React dashboard. The dashboard calls one nginx API gateway, which routes to the four FastAPI services. Each service owns a database in a shared PostgreSQL container. Green arrows are REST calls between services. Prometheus, Loki, Alloy and Grafana observe the stack. GitHub Actions builds the images and publishes them to GHCR.*

![Figure 2. Detailed architecture: edge and internal networks, database per service, observability band and CI/CD band](illustrations/01-architecture.png)

*Figure 2. Detailed architecture: edge and internal networks, database per service, observability band and CI/CD band.*


### 6.1 Layers

| Layer | Components | Network |
| --- | --- | --- |
| Edge (published to the host) | `frontend` (nginx serving React, port 3000), `gateway` (nginx, port 8080) | `public` (gateway also on `internal`) |
| Business services (not published) | `target-service`, `monitoring-service`, `incident-service`, `notification-service` (all on port 8000 inside the network) | `internal` |
| Data (not published) | `postgres` with four databases | `internal` |
| Observability | `prometheus` (9090), `grafana` (3001), `loki`, `alloy`, `cadvisor`, `node-exporter` | `internal` (Prometheus and Grafana also `public`) |
| Demo sandbox (optional) | `demo-app`, started with `make demo` | `internal` |

Two Docker networks keep the inside separate from the outside. The browser can reach only the frontend, the gateway, Grafana and Prometheus. PostgreSQL and the four services have no published ports.

### 6.2 Why these four services

The application is split along the four steps of the monitoring workflow. Each step changes for different reasons and fails in different ways.

| Service | Single reason to change | If it is down |
| --- | --- | --- |
| Target | Rules for what can be monitored (validation, SSRF) | The scheduler skips one round. Nothing crashes, nothing is lost |
| Monitoring | How checks run and when incidents open | No new checks. Existing incidents and notifications stay readable |
| Incident | The incident state machine and its history | Monitoring keeps checking, retries 3 times, and reports the incident on the next check |
| Notification | Delivery channels (dashboard, Telegram) | Incidents are still saved. The timeline records `NOTIFICATION_FAILED` |

This split shows **failure isolation**: one service going down degrades a single feature instead of the whole platform. The Demo Lab proves each row of this table on the live stack.

### 6.3 The main workflow, step by step

```text
┌──────────┐ 1. GET due targets  ┌──────────┐
│Monitoring│────────────────────►│  Target  │
│ Service  │◄─── PATCH status ───│ Service  │
└────┬─────┘  (internal only)    └──────────┘
     │ 2. GET target URL (5 s timeout)
     ▼
 Monitored app ── 2xx/3xx = UP · anything else = DOWN
     │
     │ 3. after 3 DOWN in a row: POST /api/v1/incidents
     ▼
┌──────────┐ 4. POST /api/v1/notifications ┌──────────────┐
│ Incident │──────────────────────────────►│ Notification │──► Telegram
│ Service  │      (background task)        │   Service    │
└──────────┘                               └──────────────┘
     ▲
     └── 5. first UP: PATCH /incidents/{id}/status → RESOLVED → INCIDENT_RESOLVED notification
```

1. Every 5 s the Monitoring Service's scheduler asks the Target Service for enabled targets and starts a check for each one that is due (each target has its own `check_interval`, default 30 s).
2. It re-validates the URL against the SSRF rules, sends `GET` with a 5 s timeout and does not follow redirects. A 2xx or 3xx answer is **UP**. A 4xx, 5xx, timeout, DNS failure or connection error is **DOWN**.
3. It saves the result in `health_checks`, updates `target_states` (status, consecutive failures), and reports the status to the Target Service with `PATCH /api/v1/targets/{id}/status`.
4. At the 3rd failure in a row it calls `POST /api/v1/incidents` with a `context` (target name, URL, failure kind, status code, streak, last 5 checks). The incident ID is stored in `target_states.open_incident_id`, so the same outage never opens a second incident, even after a restart.
5. The Incident Service saves the incident, records `CREATED` in its timeline, and calls the Notification Service in a background task. The Notification Service stores the notification (deduplicated by incident and event) and sends it to Telegram.
6. The first successful check calls `PATCH /api/v1/incidents/{id}/status` with `RESOLVED`. That produces an `INCIDENT_RESOLVED` notification with the downtime.

Every request in this chain carries the same `X-Correlation-ID` header (`check-…` for scheduled checks), so the whole path can be found in the logs with one query.

![Figure 3. One outage end to end, across the four services, tied together by one correlation ID](illustrations/02-request-flow.png)

*Figure 3. One outage end to end, across the four services, tied together by one correlation ID.*


---

## 7. The four microservices in detail

All four services share one internal layout, so a developer who knows one knows them all:

```text
services/<name>/app/
├── main.py            FastAPI app, /health, /health/ready, /metrics
├── routes.py          API endpoints
├── schemas.py         Pydantic request and response models
├── models.py          SQLAlchemy tables
├── db.py              Engine, sessions, readiness check
├── config.py          Settings from environment variables
├── logging_config.py  JSON logs with correlation IDs
├── middleware.py      Correlation ID and request logging
├── errors.py          Standard error responses
└── http_client.py     Calls to other services with retry and backoff
```

### 7.1 Target Service

**Responsibility.** Register and manage the applications to monitor, and decide which URLs are safe to monitor.

**Data (`target_db`).**

| Table | Main columns |
| --- | --- |
| `targets` | `id` (UUID), `name` (unique, case-insensitive), `target_url`, `type` (`http` or `docker`), `check_interval` (seconds), `enabled`, `status` (`UP`, `DOWN`, `UNKNOWN`), `created_at`, `updated_at` |
| `target_configurations` | `target_id` (FK), `key`, `value`: extra settings per target |

**Endpoints** (base `/api/v1/targets`):

| Method and path | Purpose |
| --- | --- |
| `POST /` | Register a target (201). URL validated, SSRF-checked |
| `GET /` | List targets, filter by `enabled`, paginate |
| `GET /{id}` | One target |
| `PUT /{id}` | Update a target |
| `DELETE /{id}` | Delete (204) |
| `PATCH /{id}/enable`, `PATCH /{id}/disable` | Turn monitoring on or off |
| `PATCH /{id}/status` | **Internal**: the Monitoring Service reports UP/DOWN. The gateway returns 404 for it from outside |

**Key design points.**

- **SSRF protection** (`app/url_safety.py`) refuses URLs that point at loopback, link-local, cloud metadata (`169.254.169.254`), MiniOps's own containers (by name or by IP), or that embed credentials. Every resolved address is checked, not only the first.
- **DNS caching.** Internal host lookups are cached (30 s for hits, 5 min for misses). Without this, each registration and check waited about 6 s for a DNS timeout.
- **Names are unique** regardless of case, so "Shop API" and "shop api" cannot both exist.

### 7.2 Monitoring Service

**Responsibility.** Run the scheduler and the health checks, count consecutive failures, decide when an incident opens or resolves, and read container and host metrics from Prometheus for the dashboard.

**Data (`monitoring_db`).**

| Table | Main columns |
| --- | --- |
| `health_checks` | `target_id`, `status` (`UP`/`DOWN`), `status_code`, `response_time_ms` (null when no answer), `error`, `checked_at`. Kept 7 days, pruned hourly |
| `target_states` | `target_id` (PK), `status`, `consecutive_failures`, `last_checked_at`, `last_response_time_ms`, `open_incident_id` |

**Endpoints** (base `/api/v1/monitoring`):

| Method and path | Purpose |
| --- | --- |
| `POST /check/{target_id}` | Run a check now |
| `GET /targets` | Every target's state and latest checks, in one query (for the dashboard) |
| `GET /targets/{id}/status` | Current state of one target |
| `GET /targets/{id}/history` | Recent checks |
| `GET /targets/{id}/timeseries` | Response-time series for charts |
| `GET /targets/{id}/resources` | Container CPU and memory history for the target |
| `GET /timeseries` | Check series for all targets |
| `GET /infrastructure` | Host CPU, memory, disk, uptime; per-container CPU and memory; MiniOps service status; firing Prometheus alerts |
| `GET /infrastructure/history` | Host and container usage over time |
| `GET /config` | The monitoring policy in effect (read-only) |
| `GET /health`, `GET /metrics` | Monitoring health and metrics views |

**Configuration** (environment variables):

| Setting | Default | Meaning |
| --- | --- | --- |
| `SCHEDULER_TICK_SECONDS` | 5 | How often the scheduler looks for due targets |
| `DEFAULT_CHECK_INTERVAL_SECONDS` | 30 | Interval for a new target |
| `CHECK_TIMEOUT_SECONDS` | 5 | Timeout for one request to a monitored app |
| `FAILURE_THRESHOLD` | 3 | Failures in a row before an incident opens |
| `RESPONSE_TIME_THRESHOLD_MS` | 2000 | Above this, a "Slow response" warning is logged |
| `MAX_CONCURRENT_CHECKS` | 10 | Checks running at the same time |
| `HISTORY_RETENTION_DAYS` | 7 | How long check results are kept |

**Key design points.**

- **Debouncing.** One failed check does not open an incident. A single success resets the counter. This stops alert noise from a brief network blip.
- **One incident per outage.** `open_incident_id` is stored with the target's state, so repeated failures and service restarts never open a duplicate.
- **Failure classification.** Each failed check gets a `failure_kind`: `timeout`, `dns`, `connection`, `tls`, `protocol`, `http_4xx`, `http_5xx` or `blocked`. The alert uses it to explain the likely cause.
- **SSRF checked again before every request,** so a DNS name that later points somewhere internal is still blocked. Redirects are never followed, and proxy environment variables are ignored.
- **Per-target locks and a semaphore** stop two checks of the same target running at once and cap total concurrency.
- **Missing metrics are `null`, never `0`.** If Prometheus is down, the API says `metrics_available: false` instead of showing a fake 0 % CPU.
- **Resolving on disable or delete.** Disabling or deleting a target resolves its open incident.

### 7.3 Incident Service

**Responsibility.** Keep the incident record, its state machine and its timeline, and ask the Notification Service to tell people.

**Data (`incident_db`).**

| Table | Main columns |
| --- | --- |
| `incidents` | `id`, `target_id`, `title`, `severity` (`CRITICAL`, `WARNING`, `INFO`), `status` (`OPEN`, `ACKNOWLEDGED`, `RESOLVED`), `description`, `created_at`, `resolved_at`. A partial unique index allows **one unresolved incident per target** |
| `incident_events` | `incident_id` (FK), `event_type` (`CREATED`, `ACKNOWLEDGED`, `RESOLVED`, `NOTIFICATION_SENT`, `NOTIFICATION_FAILED`), `message`, `created_at` |

**Endpoints** (base `/api/v1/incidents`):

| Method and path | Purpose |
| --- | --- |
| `POST /` | Open an incident. If one is already active for the target, returns the existing one (idempotent) |
| `GET /` | List, filter by status and target |
| `GET /{id}` | One incident |
| `PATCH /{id}/status` | Acknowledge or resolve, with an optional note |
| `GET /{id}/history` | Timeline of events |

**State machine.**

```text
        ┌──────────────► ACKNOWLEDGED ──────┐
OPEN ───┤                                   ├──► RESOLVED  (final)
        └───────────────────────────────────┘
```

- Status only moves forward. `RESOLVED` cannot be reopened. A wrong move returns 422 and lists the allowed moves.
- Repeating the current status is a no-op, so a retried "resolve" is safe.
- The incident is saved **before** the notification is attempted. If the Notification Service is down, the incident still exists and its timeline records `NOTIFICATION_FAILED`.
- The `context` from the Monitoring Service is passed on to the notification as `details` (with `started_at`, `resolved_at`, `duration_seconds`). It is not stored, and it is limited to 8 000 bytes.

![Figure 4. Incident lifecycle: debouncing, the forward-only state machine, idempotency guarantees and timeline events](illustrations/06-incident-lifecycle.png)

*Figure 4. Incident lifecycle: debouncing, the forward-only state machine, idempotency guarantees and timeline events.*


### 7.4 Notification Service

**Responsibility.** Store one notification per incident event, track read state, and deliver to Telegram. It also runs the Telegram bot.

**Data (`notification_db`).**

| Table | Main columns |
| --- | --- |
| `notifications` | `incident_id`, `event_type`, `severity`, `channel`, `title`, `message`, `delivery_status`, `read`, `dedup_key` (unique), `created_at` |

**Endpoints** (base `/api/v1/notifications`):

| Method and path | Purpose |
| --- | --- |
| `POST /` | Create a notification. A repeat for the same incident and event returns the stored one with 200 instead of 201 |
| `GET /` | List, filter by unread and by incident |
| `GET /{id}` | One notification |
| `PATCH /{id}/read` | Mark as read |
| `GET /channels` | Which channels are on (dashboard, Telegram) |
| `POST /channels/telegram/test` | Send a test message |

**Key design points.**

- **Deduplication** by a unique `dedup_key` built from the incident and the event. A retried call never creates a second notification and never sends a second Telegram message.
- **Store first, deliver in the background.** A slow or unreachable Telegram never delays or fails the API call.
- **The bot token is never logged.** A unit test checks this.

---

## 8. Service-to-service communication

### 8.1 Who calls whom

| Caller | Callee | Call | Why |
| --- | --- | --- | --- |
| Monitoring | Target | `GET /api/v1/targets?enabled=true` | Find targets to check |
| Monitoring | Target | `PATCH /api/v1/targets/{id}/status` | Report UP/DOWN |
| Monitoring | Incident | `POST /api/v1/incidents` | Open an incident at the threshold |
| Monitoring | Incident | `PATCH /api/v1/incidents/{id}/status` | Resolve on recovery |
| Monitoring | Prometheus | `GET /api/v1/query`, `query_range` | Container and host metrics |
| Incident | Notification | `POST /api/v1/notifications` | Notify on create and resolve |
| Notification | Telegram API | `sendMessage`, `getUpdates` | Alerts and bot commands |
| Notification (bot) | Target, Monitoring, Incident | Read-only `GET`s, plus `check` and acknowledge | Answer `/status`, `/targets`, `/check`, Acknowledge button |

All calls are synchronous REST over the `internal` Docker network, using Docker's DNS (`http://target-service:8000`).

### 8.2 One shared HTTP client

Every service uses the same `http_client.request_with_retry`:

| Behaviour | Detail |
| --- | --- |
| Timeout | 5 s per request |
| Retries | Up to 3 attempts, only on network errors and 5xx responses |
| Backoff | Exponential: 0.5 s, then 1 s |
| No retry when the host does not resolve | A container that is stopped has no DNS name. Retrying only adds DNS timeouts |
| Correlation ID | The current request's ID is forwarded in `X-Correlation-ID` |
| Proxy settings | Ignored (`trust_env=False`), so traffic never leaves through a system proxy |

4xx answers are returned to the caller, which decides what they mean. For example, a 404 from the Target Service means the target was deleted.

### 8.3 Idempotency: retries never duplicate

Retries are only safe if repeating a call has no extra effect. MiniOps makes every retried call idempotent:

| Call | Repeated call returns |
| --- | --- |
| `POST /incidents` for a target that already has an active incident | The existing incident |
| `PATCH /incidents/{id}/status` with the current status | The incident, unchanged |
| `POST /notifications` for an incident event already stored | The stored notification, status 200 |

### 8.4 Behaviour under failure

| Down | What happens | Recovery |
| --- | --- | --- |
| Monitored app | Checks record DOWN; incident after the threshold | First UP resolves it |
| Target Service | Scheduler skips the round, changes nothing | Next tick works normally |
| Incident Service | 3 attempts, then a warning; the check result is still stored | The next failing check reports the incident |
| Notification Service | Incident saved; `NOTIFICATION_FAILED` in its timeline | Next event is delivered |
| Prometheus | `metrics_available: false`; CPU and memory `null` | Values return automatically |
| PostgreSQL | `/health/ready` fails; standard 503 error body | Services reconnect |

![Figure 5. Failure isolation, the shared HTTP client, and idempotency that makes retries safe](illustrations/07-failure-isolation.png)

*Figure 5. Failure isolation, the shared HTTP client, and idempotency that makes retries safe.*


---

## 9. Data management

### 9.1 Database per service

One PostgreSQL 16 container holds four databases. `database/init.sh` runs once, when the volume is first created, and for each service:

```sql
CREATE USER :"user" WITH PASSWORD :'password';
CREATE DATABASE :"db" OWNER :"user";
REVOKE ALL ON DATABASE :"db" FROM PUBLIC;
```

| Database | Owner user | Used only by |
| --- | --- | --- |
| `target_db` | `target_svc` | Target Service |
| `monitoring_db` | `monitoring_svc` | Monitoring Service |
| `incident_db` | `incident_svc` | Incident Service |
| `notification_db` | `notification_svc` | Notification Service |

Each service's connection string uses its own user, so **PostgreSQL itself** stops one service from reading another's tables. This is the "database per service" pattern, enforced by permissions rather than by convention.

### 9.2 References across services

Services refer to each other's records by **ID only**. An incident stores a `target_id`, and a notification stores an `incident_id`, but there are no foreign keys across databases. When a service needs data it does not own, it asks the owner over REST.

### 9.3 Why one PostgreSQL container

Four separate PostgreSQL containers would use four times the memory for no gain at this scale. One container with four databases and four users keeps data ownership strict while staying light enough to run on a laptop or a 2-core cloud VM. Splitting them later needs only a different `DATABASE_URL` per service.

### 9.4 Persistence and retention

| Data | Volume | Retention |
| --- | --- | --- |
| PostgreSQL | `postgres-data` | Health checks 7 days; everything else kept |
| Prometheus | `prometheus-data` | 7 days |
| Loki | `loki-data` | 7 days (168 h) |
| Grafana | `grafana-data` | Kept |

`make down` keeps the volumes. `make clean` deletes them.

---

## 10. API design conventions

Every service follows the same rules, so the API feels like one product.

| Convention | Detail |
| --- | --- |
| Versioned paths | Everything under `/api/v1/...` |
| Validation | Pydantic models. Bad input gets **422** with one error per field |
| Standard error body | `{"error": {"code", "message", "details", "correlation_id"}}` for every error, including the gateway's own 404 and 503 |
| Health | `GET /health` (liveness), `GET /health/ready` (database reachable) |
| Metrics | `GET /metrics/` in Prometheus format |
| Correlation ID | `X-Correlation-ID` accepted, generated when missing, returned in the response, forwarded on outbound calls |
| Documentation | Each service publishes OpenAPI at `/openapi.json`. The gateway serves it at `/api/docs/<service>-service.json` and the dashboard renders it as an API reference |
| Configuration | Environment variables only. No secrets in code or logs |

Example error:

```json
{
  "error": {
    "code": 422,
    "message": "Request validation failed",
    "details": [{"field": "body.target_url", "message": "URL must use http or https"}],
    "correlation_id": "req-4f1c9a2e"
  }
}
```

### 10.1 The API gateway

`gateway/nginx.conf` is the single public entry point:

| Route | Goes to |
| --- | --- |
| `/health` | The gateway itself |
| `/api/v1/targets` | Target Service |
| `/api/v1/monitoring` | Monitoring Service |
| `/api/v1/incidents` | Incident Service |
| `/api/v1/notifications` | Notification Service |
| `/api/v1/targets/{id}/status` | **Blocked** (404): internal route |
| `/api/docs/<service>-service.json` | That service's OpenAPI document |
| `/api/v1/lab/...` | Demo sandbox (only with `make demo`) |
| `/api/v1/logs/{query_range,labels,label/<name>/values}` | Loki, **GET only** |
| anything else | Standard JSON 404 |

Other gateway behaviour:

- Docker's DNS is resolved **at request time**, so the gateway starts and stays up even when a service is down.
- 3 s connect timeout, 10 s read timeout, 1 MB body limit.
- A backend that is down or times out returns the standard JSON 503 instead of nginx's HTML page.
- It generates a correlation ID (`req-<request_id>`) when the client sends none, and returns exactly one `X-Correlation-ID` header.

---

## 11. Security

| Risk | Control |
| --- | --- |
| **SSRF**: using the monitor to reach internal systems | Target Service refuses loopback, link-local, cloud metadata, MiniOps container names and IPs, unusual schemes, and embedded credentials. Monitoring Service re-checks before every request and never follows redirects. `SSRF_ALLOW_PRIVATE_NETWORKS=false` allows public addresses only |
| Calling internal-only endpoints from outside | Gateway returns 404 for `PATCH /targets/{id}/status`; services have no published ports |
| Writing to the log store from the browser | Gateway exposes only three Loki read endpoints, GET only |
| Secrets in source control | Passwords and the Telegram token only in `.env`, which git ignores. Codespaces generates random passwords on first start |
| Secrets in logs | The Telegram token is never logged (tested) |
| Cross-service data access | One database user per service with rights on its own database only |
| Container privileges | Service containers run as a non-root user (UID 10001); the demo app runs as `nobody` with a read-only filesystem |
| Database exposure | PostgreSQL is on the internal network only, never published |
| Unwanted Telegram users | The bot answers only `TELEGRAM_CHAT_ID`; other chats are ignored and logged |

**Known limit.** The dashboard has no login by design, because MiniOps is local-first. In the cloud deployment it is public, so it should only hold demo data. An optional login is listed in future work.

---

## 12. Frontend dashboard

**Stack.** React 18, Vite, TanStack Query (polling and caching), Framer Motion (transitions), Lucide icons, bundled Public Sans font. The production build is served by nginx from a multi-stage Docker image.

### 12.1 Pages

| Page | Shows | Actions |
| --- | --- | --- |
| Overview | Targets up, open incidents, average response time, unread notifications; health strip per target; host CPU, memory, disk | Click through to any item |
| Targets | Status, consecutive failures, response time, trend, last check | Add, edit, delete, enable, disable, check now. Drawer with response chart, container CPU and memory, check history |
| Incidents | Active, open, acknowledged, resolved, with duration | Drawer with timeline; acknowledge, resolve |
| Notifications | Grouped by day, unread marked | Mark read (opens the incident), mark all read |
| Infrastructure | Host usage and uptime, firing alerts, service status, per-container CPU and memory | Sort containers |
| Demo Lab | Scenarios, Microservices, Logs, CI/CD tabs | Run experiments, search logs, view pipeline runs |
| Documentation | Guides and an API reference generated from each service's live OpenAPI | Copy example `curl` commands |
| Settings | Theme, animations, refresh interval, start page, desktop alerts, Telegram status, monitoring policy (read-only) | Send a test alert, reset preferences |
| About | Version, build commit, live status of every component, architecture, stack, team | Links to Grafana and Prometheus |

### 12.2 Behaviour

- Data refreshes every 5 s (adjustable or paused) and pauses while the browser tab is hidden.
- The sidebar shows **Live**, **Degraded** (hover shows which API is failing), **Offline** or **Paused**.
- Each panel fails on its own; one broken API does not blank the page.
- Missing metrics show as "no data", never as 0.
- `Ctrl K` / `⌘ K` opens a command palette that searches pages, targets, incidents and docs. Keys `1`–`9` switch pages. Every page has its own URL (`#/incidents/<id>`).
- Light and dark themes; responsive down to phone width.

### 12.3 Demo Lab

The Demo Lab shows the platform working against the **live stack**, not mocks.

**Scenarios tab: eight experiments.** Each states a hypothesis, runs live steps, checks assertions, shows every request, and ends with a pass or fail verdict and measurements (time to detect, outage duration).

| # | Scenario | Proves |
| --- | --- | --- |
| 1 | Outage detection & recovery | Down → incident → notification → recovered → resolved |
| 2 | Alert debouncing | Fewer than 3 failures opens no incident; one success resets the count |
| 3 | Latency & timeouts | Slow but in time is UP with a warning; past 5 s is a timeout |
| 4 | Intermittent errors | A flaky app opens incidents only for real streaks, never duplicates |
| 5 | Idempotency & state machine | Repeated calls are safe; status only moves forward |
| 6 | Security guardrails | SSRF targets, invalid input and internal routes are refused |
| 7 | Notification Service outage | Incidents still saved; `NOTIFICATION_FAILED` recorded |
| 8 | Incident Service outage | Monitoring retries without crashing, then catches up |

Every request of a run carries one correlation ID (`lab-…`), so **Logs for this run** shows the run crossing every service.

The sandbox (`demo-app/lab.py`) is a standard-library Python app. Its endpoints can be switched to fail, slow down or flake through `/api/v1/lab/endpoints/{name}`.

**Other tabs:** *Microservices* (live service map; per service: purpose, guarantees, dependencies, what happens when it is down, owned tables, live CPU and memory, endpoints, configuration, metrics, recent logs), *Logs* (search Loki by service, level, text and correlation ID, with a volume chart and live tail), *CI/CD* (the pipeline from the workflow file, colored with live GitHub Actions results).

---

## 13. Telegram alerts and bot

Telegram is optional. With `TELEGRAM_BOT_TOKEN` and `TELEGRAM_CHAT_ID` set in `.env`, every new incident and every recovery is sent to a chat.

### 13.1 Alert content

```text
🔴 CRITICAL · Incident opened

Shop API is unavailable

Target    Shop API
URL       http://shop-api:8000/health
Failure   HTTP 503 · Service Unavailable
Response  12 ms
Streak    3 failed checks in a row (threshold 3)
Checked   every 30 s
Failing   16:16:34 +07 · 16 Nov (1 min 30 s ago)

📊 Latest checks (newest first)
✗ 503  ✗ 503  ✗ 503  ✓ 200

🔎 Likely cause
The app reports itself unavailable: overloaded, in maintenance,
or a dependency it needs is down.

🛠 What to check
• The app's error logs at the time of the check
• Its dependencies (database, cache, other services)
• Recent deploys or configuration changes

🆔 Incident 1610583c · Open in MiniOps
```

- **Severity sets sound.** CRITICAL and WARNING make a sound; INFO and RESOLVED arrive silently.
- **Likely cause and what to check** depend on the failure kind (timeout, DNS, connection refused, TLS, protocol, SSRF block) and, for HTTP errors, the exact code (500, 502, 503, 504, 401, 403, 404, 405, 429).
- **The resolved message** shows the downtime and the start and end times.
- Times use `ALERT_TIMEZONE` (for example `Asia/Phnom_Penh`).

### 13.2 Bot commands

| Command | Does |
| --- | --- |
| `/status` | Targets up/down/paused, open incidents, service health, what is down now |
| `/menu`, `/start` | Main menu with buttons |
| `/targets` | Every target, worst first; tap for details and **Check now** |
| `/incidents` | Active incidents with **Ack** and **Resolve** buttons |
| `/check <name>` | Run a check now (partial name match) |
| `/services` | Readiness of the four services |
| `/quiet 30`, `/quiet off` | Silence sound for up to 24 h; alerts still arrive |
| `/help` | The list |

Alerts carry **Acknowledge**, **Check now** and **Status** buttons. Acknowledging records who did it ("Acknowledged in Telegram by Kim").

**Why long polling.** MiniOps runs locally, so Telegram cannot reach it with a webhook. The Notification Service long-polls Telegram instead. Commands sent while MiniOps was down are not answered late. Usage is counted in `miniops_telegram_commands_total`, deliveries in `miniops_telegram_deliveries_total{result}`.

---

## 14. Containerization

### 14.1 Dockerfiles

**Service image** (same for all four):

```dockerfile
FROM python:3.12-slim
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 PIP_NO_CACHE_DIR=1
WORKDIR /app
COPY requirements.txt .
RUN pip install -r requirements.txt        # cached layer: changes rarely
COPY app ./app                             # changes often: copied last
RUN useradd --create-home --uid 10001 appuser
USER appuser                               # non-root
EXPOSE 8000
HEALTHCHECK --interval=15s --timeout=3s --start-period=10s --retries=3 \
  CMD python -c "...urlopen('http://localhost:8000/health')..."
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000", "--no-access-log"]
```

Choices and why:

| Choice | Reason |
| --- | --- |
| `python:3.12-slim` | Small image with the exact Python version tested in CI |
| Requirements copied before code | Dependency layer is reused when only code changes |
| Non-root user | A compromised process cannot change the image |
| `HEALTHCHECK` using Python | No need to install `curl` in the image |
| `--no-access-log` | Our middleware already logs each request as JSON with its correlation ID |
| `.dockerignore` | Keeps tests, caches and virtual environments out of the image |

**Frontend image** is multi-stage: `node:20-alpine` runs `npm ci` and `npm run build`; `nginx:1.27-alpine` serves only the built files. The final image has no Node.js and no source code. The `GIT_SHA` build argument records the commit, shown on the About page.

### 14.2 Docker Compose

`docker-compose.yml` defines the whole stack:

| Group | Containers | Image |
| --- | --- | --- |
| Services | target, monitoring, incident, notification | Built locally or pulled from GHCR |
| Edge | gateway, frontend | `nginx:1.27-alpine`, `miniops-frontend` |
| Data | postgres | `postgres:16-alpine` |
| Metrics | prometheus, cadvisor, node-exporter | `prom/prometheus:v2.55.1`, `cadvisor:v0.49.1`, `node-exporter:v1.8.2` |
| Logs | loki, alloy | `grafana/loki:3.2.1`, `grafana/alloy:v1.4.3` |
| Dashboards | grafana | `grafana/grafana:11.3.0` |
| Demo (profile `demo`) | demo-app | `python:3.12-slim`, read-only, user `nobody` |

Features used:

- **YAML anchor** `x-service-defaults` gives the four services the same restart policy, network and dependency without repetition.
- **Healthcheck-based startup:** services wait for `postgres: condition: service_healthy`.
- **Restart policy** `unless-stopped` on everything.
- **Two networks:** `internal` for services and data, `public` for the edge.
- **Named volumes** for PostgreSQL, Prometheus, Loki and Grafana.
- **Every image has both `build:` and `image:`**, so the same file builds from source (`make up`) or pulls the published images (`make deploy`). `IMAGE_TAG` picks the version.
- **Profiles:** `demo` adds the sandbox only when asked.
- **Pinned versions** for every third-party image, so builds are repeatable.

### 14.3 Makefile commands

| Command | Does |
| --- | --- |
| `make env` | Creates `.env` from `.env.example` |
| `make up` | Builds from source and starts the stack |
| `make demo` | Same plus the sandbox |
| `make deploy` | Pulls images from GHCR, starts without building, runs the health check |
| `make health` | Waits until the gateway and all four services are ready |
| `make test` | Unit tests for every service |
| `make integration` | Integration tests against the running stack |
| `make lint` | `ruff check services tests` |
| `make logs s=<service>` | Follow one service's logs |
| `make down` / `make clean` | Stop / stop and delete data |

---

## 15. CI/CD pipeline

File: `.github/workflows/ci-cd.yml`. It runs on every push and pull request to `main` and `develop`, on `v*` tags, and on demand.

### 15.1 Jobs

```text
                    ┌─► Test target-service ───────┐
                    ├─► Test monitoring-service ───┤
validate ───────────┼─► Test incident-service ─────┼─► integration (full stack) ─┐
(ruff, compose)     ├─► Test notification-service ─┘                            ├─► build & publish ×5
                    └─► Build frontend ─────────────────────────────────────────┘
```

| Job | What it does | Fails the build when |
| --- | --- | --- |
| **validate** | `ruff check services tests`; `docker compose config -q` | Lint error or invalid Compose file |
| **test-services** (matrix ×4, parallel) | `pip install -r requirements-dev.txt && pytest -q` per service, with pip cache | Any unit test fails |
| **test-frontend** | `npm ci && npm run build` with npm cache | The frontend does not build |
| **integration** | Starts the real stack with `docker compose --profile demo up --build --wait`, runs `tests/integration`, prints service logs on failure, always tears down | Any end-to-end test fails |
| **build-and-publish** (matrix ×5) | Buildx with GitHub Actions layer cache; logs in to GHCR; pushes on push events only | An image does not build |

### 15.2 Image tags

Tags come from `docker/metadata-action`:

| Tag | When | Use |
| --- | --- | --- |
| `latest` | Default branch | What `make deploy` pulls by default |
| `<branch>` | Any branch push | Test a branch |
| `sha-<commit>` | Every push | Exact version; used for rollback |
| `<version>` | `v*` tags | Releases |

### 15.3 Safeguards

- **Publishing depends on every test job.** A commit that breaks a test never becomes an image.
- **Pull requests build but do not push.** They prove the images build without publishing them.
- **Least privilege:** the workflow has `contents: read`; only the publish job gets `packages: write`. It uses the built-in `GITHUB_TOKEN`, with no stored password.
- **Concurrency:** a newer push to the same branch cancels the older run.
- **`fail-fast: false`** in the matrices, so one failing service does not hide the results of the others.

![Figure 6. The CI/CD pipeline from push to publish, image tags and rollback](illustrations/03-cicd-pipeline.png)

*Figure 6. The CI/CD pipeline from push to publish, image tags and rollback.*


---

## 16. Cloud deployment

### 16.1 Platform choice

MiniOps is deployed to **GitHub Codespaces**, a cloud Linux VM (2 cores, 8 GB) with its own Docker daemon.

| Option | Why not, or why |
| --- | --- |
| Render, Railway, Fly.io (PaaS) | Run one container per app and give no Docker socket or host `/proc` and `/sys`. Alloy (log collection), cAdvisor and Node Exporter (metrics) would not work |
| AWS, Azure, GCP VMs | Would work, but need a paid account or credit card |
| **GitHub Codespaces** | A real VM with Docker-in-Docker, free (120 core-hours a month on the free plan, about 60 h at this size), and connected to the same repository and registry |

### 16.2 How it works

```text
push to main ──► GitHub Actions: lint → tests → integration → build → publish to GHCR
                                                                         │
codespace start ──► .devcontainer/start.sh ──► make deploy ◄─────────────┘
                     │ writes .env (random     │ docker compose pull     (images from GHCR)
                     │ passwords, first start) │ docker compose up -d --no-build
                     │                         │ scripts/healthcheck.sh
                     └► publish-ports.sh: dashboard, Grafana and gateway get public HTTPS URLs
```

| File | Role |
| --- | --- |
| `.devcontainer/devcontainer.json` | VM size, Docker-in-Docker, SSH, Python, forwarded ports, start hooks |
| `.devcontainer/start.sh` | Creates `.env` with random passwords on first start, copies Telegram secrets, runs `make deploy`, prints the URLs |
| `.devcontainer/compose.codespaces.yml` | Overrides: Grafana public URL and anonymous read-only access, newer cAdvisor for Docker's containerd image store, node-exporter mount that works in a nested container |
| `.devcontainer/publish-ports.sh` | Makes ports 3000, 3001 and 8080 public |

**Nothing is built in the VM.** It runs exactly the images CI tested and published.

![Figure 7. Deployment flow on GitHub Codespaces](illustrations/04-cloud-deployment.png)

*Figure 7. Deployment flow on GitHub Codespaces.*


### 16.3 Operations

| Task | How |
| --- | --- |
| First deploy | GitHub → Code → Codespaces → Create codespace on main; about 3–5 minutes |
| Redeploy after a new push | `make deploy` in the codespace (or `gh codespace ssh`) |
| Roll back | Set `IMAGE_TAG=sha-<commit>` in `.env`, run `make deploy` |
| Verify | `scripts/healthcheck.sh`: gateway `/health` and each service's `/health/ready` |
| Keep it running for a demo | Raise the idle timeout to 4 h in GitHub settings |
| Fallback | `make deploy` on a laptop plus `cloudflared tunnel --url http://localhost:3000` |

### 16.4 Deployment problems solved

| Problem | Cause | Fix |
| --- | --- | --- |
| cAdvisor showed no container metrics | Codespaces runs Docker 29 with the containerd image store, which cAdvisor 0.49 cannot read | Override to cAdvisor 0.55.1 pointed at containerd's socket |
| Node Exporter failed to start | `rslave` mount propagation does not work in a nested container | Plain read-only mount in the override |
| Grafana rejected logins ("origin not allowed") | Grafana did not know its public HTTPS URL behind the proxy | Set `GF_SERVER_ROOT_URL` from the codespace name |
| URLs went private after a restart | Port visibility reset | `publish-ports.sh` runs on every start and attach |

---

## 17. Observability: metrics, logs and alerts

### 17.1 Metrics collection

Prometheus scrapes every 15 s:

| Job | Target | Provides |
| --- | --- | --- |
| `miniops-services` | The four services at `/metrics/` | Custom MiniOps metrics; a `service` label is added by relabeling |
| `cadvisor` | `cadvisor:8080` | CPU and memory per container |
| `node-exporter` | `node-exporter:9100` | Host CPU, memory, disk, uptime |
| `prometheus` | itself | Self-monitoring |

**Custom metrics:**

| Metric | Type | Labels | From |
| --- | --- | --- | --- |
| `miniops_health_check_total` | Counter | `target_id` | Monitoring |
| `miniops_health_check_failures_total` | Counter | `target_id` | Monitoring |
| `miniops_http_response_time_seconds` | Histogram | `target_id` | Monitoring |
| `miniops_target_info` | Gauge (=1) | `target_id`, `name` | Monitoring: joins IDs to names |
| `miniops_active_targets` | Gauge | | Monitoring |
| `miniops_open_incidents` | Gauge | | Monitoring |
| `miniops_api_requests_total` | Counter | `service`, `method`, `route`, `status` | Every service |
| `miniops_api_request_duration_seconds` | Histogram | `service`, `method`, `route` | Every service |
| `miniops_telegram_deliveries_total` | Counter | `result` | Notification |
| `miniops_telegram_commands_total` | Counter | `command` | Notification |

`route` is the route **template** (`/api/v1/targets/{target_id}`), never the raw path. This keeps the number of time series bounded no matter how many targets exist.

### 17.2 Grafana dashboard

Grafana is provisioned from files: the Prometheus and Loki data sources and the **MiniOps Overview** dashboard load automatically, with no manual setup.

| Row | Panels | What it reveals |
| --- | --- | --- |
| **Overview** | Active targets, open incidents, check failures (5 m), availability (1 h), MiniOps services up, API requests/s | Is anything wrong right now? |
| **Monitored targets** | Response time p95, availability (5 m window), health checks per minute, by target name | Which application is slow or failing, and since when |
| **MiniOps APIs** | Request rate, p95 latency, 5xx errors, per service | Whether MiniOps itself is healthy and how loaded it is |
| **Containers** | CPU %, memory per container | Resource use; leaks or spikes after a deploy |
| **Logs** | Warnings and errors from Loki | The reason behind a spike in the panels above |

Example queries behind the panels:

```promql
# Availability over the last hour, by target name
(1 - sum by (target_id) (increase(miniops_health_check_failures_total[1h]))
      / sum by (target_id) (increase(miniops_health_check_total[1h])))
  * on (target_id) group_left (name) miniops_target_info

# p95 response time of monitored targets
histogram_quantile(0.95, sum by (le, target_id) (rate(miniops_http_response_time_seconds_bucket[5m])))

# Request rate per MiniOps service
sum by (service) (rate(miniops_api_requests_total[1m]))
```

**Coverage of the guideline's metrics:**

| Required | Where |
| --- | --- |
| Availability | Overview and Monitored targets rows |
| Request rate | API requests/s, request rate by service |
| Response time | p95 for targets and for MiniOps APIs |
| CPU / memory | Containers row; Infrastructure page in the dashboard |

### 17.3 Centralized logging

**Format.** Every service writes one JSON object per line:

```json
{"timestamp": "2026-11-30T09:12:04.551Z", "level": "WARNING", "service": "incident-service",
 "correlation_id": "check-7f3a1c", "message": "Service call failed",
 "url": "http://notification-service:8000/api/v1/notifications", "attempt": 2, "max_attempts": 3}
```

**Pipeline.**

```text
containers ──stdout──► Docker ──socket──► Grafana Alloy ──push──► Loki ──query──► Grafana Explore
                                          (labels: service,                     Dashboard → Demo Lab → Logs
                                           container, level,
                                           compose_project)
```

- Alloy discovers containers through the Docker socket every 5 s, so new containers are picked up quickly.
- It labels each line with `service`, `container`, `compose_project`, and parses `level` from the JSON.
- `correlation_id` stays inside the line, not as a label, to keep Loki's index small. It is filtered at query time:

```logql
{compose_project="miniops"} | json | correlation_id="check-7f3a1c"
```

- **No service code changed to ship logs.** Services only print to stdout.

### 17.4 Alert rules

`infrastructure/prometheus/alert-rules.yml` (demonstration thresholds):

| Alert | Condition | For | Severity |
| --- | --- | --- | --- |
| `HighContainerCpu` | Container CPU > 80 % | 1 m | warning |
| `HighContainerMemory` | Container memory > 85 % of its limit | 1 m | warning |
| `HighHostMemory` | Host memory > 85 % | 1 m | warning |
| `MiniOpsServiceDown` | A MiniOps service fails its scrape | 30 s | critical |

Firing alerts appear on the dashboard's Infrastructure page. Application incidents (a monitored app is down) go through the incident workflow and Telegram.

![Figure 8. The metrics and logs pipelines](illustrations/05-observability.png)

*Figure 8. The metrics and logs pipelines.*


---

## 18. Investigating errors with centralized logs

### 18.1 Demonstrated investigation: Notification Service outage

1. **Trigger.** The Demo Lab's "Notification Service outage" scenario asks for `docker compose stop notification-service`, then breaks a sandbox target.
2. **Symptom.** The dashboard shows a new incident, but no notification arrives.
3. **First clue.** The incident's timeline shows `NOTIFICATION_FAILED`.
4. **Logs.** Searching Loki for that incident's correlation ID shows the whole story in order:
   - Monitoring Service: three failed checks of the target;
   - Monitoring Service: `Incident opened`;
   - Incident Service: `Service call failed`, attempt 1 of 3, then 2, then 3, with the Notification Service URL;
   - Incident Service: the final error.
5. **Conclusion.** The cause is the stopped Notification Service, not the Incident Service. The incident was still saved, as designed.
6. **Recovery.** Restart the service and run a check; the next notification is delivered under a new correlation ID.

### 18.2 Real bugs found with logs during development

| Bug | What the logs showed | Root cause | Fix |
| --- | --- | --- | --- |
| Every health check took about 6 s | Checks starting and finishing 6 s apart, with nothing in between | The SSRF check resolved MiniOps's internal host names on every check. One (`frontend`) is on another network and never resolves, so each check waited for a DNS timeout | Cache lookups (30 s hits, 5 min misses). A check now takes about 50 ms |
| Manual checks failed while the Incident Service was stopped | Retries to `incident-service` each taking seconds; total past the gateway's 10 s limit | A stopped container's DNS name does not resolve; each retry waited for another DNS timeout | A host name that does not resolve is final, not retried |

Both fixes are now covered by unit tests.

---

## 19. Testing strategy and results

### 19.1 Test levels

| Level | Question | Tools | Runs | Count |
| --- | --- | --- | --- | --- |
| Static | Is the code and config valid? | `ruff`, `docker compose config`, `vite build` | CI, `make lint` | — |
| Unit and API | Does each service behave correctly alone? | pytest, FastAPI `TestClient`, SQLite in memory, `httpx.MockTransport` | CI, `make test` | 209 |
| Integration | Do the services work together through the gateway? | pytest against the real stack with PostgreSQL and Loki | CI, `make integration` | 14 |
| Demo Lab | Can a person see detection, investigation and recovery? | Browser, live stack | By hand | 8 scenarios |

### 19.2 Unit and API tests (209, all passing)

Each service is tested with no Docker and no network. SQLite replaces PostgreSQL, created fresh per test. Calls to other services, Prometheus and Telegram go through `httpx.MockTransport`, so each test decides what the other side answers, including timeouts and errors.

| Service | Tests | Covers |
| --- | --- | --- |
| Target | 54 | Validation, CRUD, pagination, duplicate names, enable/disable, status updates, error format, **SSRF** (loopback, link-local, metadata, MiniOps containers, credentials, every resolved address, DNS caching), request metrics |
| Monitoring | 68 | UP/DOWN rules (2xx/3xx up; 5xx, timeout, DNS down; no redirects), SSRF before each request, **incident rules** (threshold, no duplicates, reset on success, resolve on recovery), retries and backoff, no retry on missing hosts, scheduler intervals, Target Service outage, Prometheus parsing (`null` not `0`), failure classification |
| Incident | 23 | Validation, one active incident per target, state machine, idempotent resolve, timeline, saved when Notification is down, context forwarding |
| Notification | 64 | Validation, deduplication, read state, filters, **Telegram** (off by default, sent once, HTML escaping, failure never fails the API, token never logged), **alert templates** per failure kind and HTTP code, **bot commands** and buttons, chat restriction |

Every service also passes shared checks: `/health`, correlation IDs echoed or generated, `/metrics/`, and the standard error body.

### 19.3 Integration tests (14, all passing, about 20 s)

| Test | Shows |
| --- | --- |
| `test_gateway_is_healthy` | The gateway is up |
| `test_every_service_answers_from_its_database` (×4) | Each service and its own database answer through the gateway |
| `test_target_lifecycle` | Register, read, update, delete |
| `test_invalid_target_is_rejected` | 422 with one error per field |
| `test_ssrf_targets_are_blocked` (×3) | Cloud metadata, loopback and MiniOps's own database are refused |
| `test_log_api_is_read_only` | The gateway's Loki proxy refuses writes |
| `test_healthy_target_is_reported_up_to_the_target_service` | Monitoring → Target status reporting |
| `test_failure_creates_incident_and_notification_then_recovers` | **The main workflow** |
| `test_slow_target_is_reported_down` | A response slower than the timeout is a failure |

The main workflow test:

1. Register a target pointing at a sandbox endpoint; wait for its first check (UP).
2. Make the endpoint return 503. Below the threshold: DOWN checks, no incident.
3. At the threshold: exactly one `CRITICAL` incident.
4. An `INCIDENT_CREATED` notification is stored.
5. More failures open no second incident.
6. The endpoint recovers: the incident becomes `RESOLVED`, and an `INCIDENT_RESOLVED` notification is stored. The timeline records each step.
7. **Logs:** Loki holds lines from the Monitoring, Incident and Notification services with the test's correlation ID.

Each test uses its own correlation ID (`it-…`) and deletes what it creates. If the stack is not running, tests are skipped with a message.

### 19.4 Results

| Suite | Result |
| --- | --- |
| Unit and API | **209 passed** |
| Integration | **14 passed** (about 20 s) |
| Demo Lab | **8 of 8** scenarios passed |
| Lint | Clean |

![Figure 9. Testing pyramid and results](illustrations/08-testing-strategy.png)

*Figure 9. Testing pyramid and results.*


---

## 20. Project timeline

| Date (2026) | Milestone |
| --- | --- |
| 14 Nov | Repository created |
| 15 Nov | Target Service and project skeleton |
| 16 Nov | Shared HTTP client, logging, request metrics; SSRF DNS cache; Monitoring Service scheduler and incident rules |
| 17–20 Nov | Incident lifecycle and timeline; deduplicated notifications and Telegram alerts; Demo Lab sandbox and gateway routes |
| 20–25 Nov | Per-service Prometheus labels and rebuilt Grafana dashboard; dashboard and Demo Lab; integration tests in CI |
| 25–30 Nov | Report, slides, testing guide, architecture diagram; Alloy 5 s discovery; Telegram bot and alert templates |
| 1 Dec | Cloud deployment on GitHub Codespaces; cAdvisor and sshd fixes; deployed URLs in the report |

Roadmap phases, all complete: planning → foundation → microservices → integration → containerization → monitoring → logging → CI/CD → deployment → validation.

---

## 21. Challenges and lessons learned

| Challenge | What we learned |
| --- | --- |
| Duplicate incidents when the Monitoring Service retried or restarted | Retries must be paired with **idempotency**. A unique index plus storing the incident ID in the target state made "report this outage" safe to repeat |
| A slow check traced to DNS | **Logs with timings** found a bug no unit test could, because it only appeared on the real Docker network |
| Retrying a stopped container | **Not every error should be retried.** A missing DNS name is final; retrying only multiplies the delay |
| Showing 0 % CPU when Prometheus was down | **Missing data is not zero.** `null` and "no data" are honest; 0 misleads |
| Too many time series from raw URL paths | **Label cardinality matters.** Use the route template, not the path |
| Monitoring tools on a PaaS | Observability agents need the **host** (Docker socket, `/proc`, `/sys`). That decided the deployment platform |
| Docker-in-Docker quirks (containerd store, mount propagation) | **Environments differ.** An override file kept the main Compose file clean |
| Testing distributed behaviour | **Three test levels** answer three different questions; the Demo Lab made failures visible to people, not only to CI |

---

## 22. Limitations

- **No authentication.** The dashboard and API are open. Fine on localhost; in the cloud demo, the data is demo-only.
- **One Monitoring Service replica.** The schedule and per-target locks live in memory. Two replicas would check targets twice.
- **Synchronous REST only.** A message queue would decouple Incident and Notification further.
- **No schema migrations.** Table changes during development required recreating volumes. Alembic would fix this.
- **HTTP checks only.** No TCP, ping or keyword checks yet.
- **One host.** Metrics and logs come from the machine running the stack.
- **Codespaces is not always-on.** It stops when idle and must be restarted before a demo.

## 23. Future work

| Idea | Benefit |
| --- | --- |
| Optional login and roles | Safe to expose the dashboard publicly |
| Email and webhook alerts | More channels beside Telegram |
| Monitoring several machines | Agents on other hosts feeding the same Prometheus and Loki |
| OpenTelemetry tracing (Tempo) | See timing of each hop, not only the logs |
| Message queue between Incident and Notification | Delivery survives longer outages |
| Alembic migrations | Upgrade without losing data |
| Leader election for the scheduler | Run several Monitoring replicas |
| Kubernetes manifests or Helm chart | Scale and self-heal beyond one VM |

## 24. Conclusion

MiniOps meets every requirement of the project guideline:

- **Four independent microservices** with clear responsibilities, each with its own REST API and its own database and database user.
- **Real service-to-service communication** with timeouts, retries, backoff, idempotency and correlation IDs.
- **A Dockerfile per service** and **one Compose file** for 13 containers.
- **A CI/CD pipeline** that lints, runs 209 unit tests and 14 integration tests on the full stack, then builds and **publishes 5 images to GHCR**.
- **A cloud deployment** on GitHub Codespaces that runs exactly the published images.
- **Centralized logging** with Alloy and Loki, used to investigate a demonstrated outage and to find two real bugs.
- **Metrics dashboards** covering availability, request rate, response time, CPU and memory.

Beyond the requirements, the project shows *why* these practices matter: failure isolation between services, honest handling of missing data, and logs that tell the story of one request from end to end.

---

## Appendices

### Appendix A. Full API reference

| Service | Method | Path | Notes |
| --- | --- | --- | --- |
| Gateway | GET | `/health` | Gateway liveness |
| Target | POST | `/api/v1/targets` | 201 |
| Target | GET | `/api/v1/targets` | `?enabled=`, pagination |
| Target | GET | `/api/v1/targets/{id}` | |
| Target | PUT | `/api/v1/targets/{id}` | |
| Target | DELETE | `/api/v1/targets/{id}` | 204 |
| Target | PATCH | `/api/v1/targets/{id}/enable` | |
| Target | PATCH | `/api/v1/targets/{id}/disable` | |
| Target | PATCH | `/api/v1/targets/{id}/status` | Internal; 404 through the gateway |
| Monitoring | POST | `/api/v1/monitoring/check/{target_id}` | Check now |
| Monitoring | GET | `/api/v1/monitoring/targets` | All states |
| Monitoring | GET | `/api/v1/monitoring/targets/{id}/status` | |
| Monitoring | GET | `/api/v1/monitoring/targets/{id}/history` | |
| Monitoring | GET | `/api/v1/monitoring/targets/{id}/timeseries` | |
| Monitoring | GET | `/api/v1/monitoring/targets/{id}/resources` | Container CPU/memory |
| Monitoring | GET | `/api/v1/monitoring/timeseries` | |
| Monitoring | GET | `/api/v1/monitoring/infrastructure` | Host, containers, services, alerts |
| Monitoring | GET | `/api/v1/monitoring/infrastructure/history` | |
| Monitoring | GET | `/api/v1/monitoring/config` | Policy |
| Incident | POST | `/api/v1/incidents` | Idempotent per target |
| Incident | GET | `/api/v1/incidents` | `?status=`, `?target_id=` |
| Incident | GET | `/api/v1/incidents/{id}` | |
| Incident | PATCH | `/api/v1/incidents/{id}/status` | Forward-only |
| Incident | GET | `/api/v1/incidents/{id}/history` | Timeline |
| Notification | POST | `/api/v1/notifications` | Deduplicated |
| Notification | GET | `/api/v1/notifications` | `?unread_only=`, `?incident_id=`, `limit`, `offset` |
| Notification | GET | `/api/v1/notifications/{id}` | |
| Notification | PATCH | `/api/v1/notifications/{id}/read` | |
| Notification | GET | `/api/v1/notifications/channels` | |
| Notification | POST | `/api/v1/notifications/channels/telegram/test` | |
| All services | GET | `/health`, `/health/ready`, `/metrics/`, `/openapi.json` | Internal network |

### Appendix B. Example session with curl

```bash
# Register a target
curl -s -X POST http://localhost:8080/api/v1/targets \
  -H 'Content-Type: application/json' -H 'X-Correlation-ID: demo-001' \
  -d '{"name":"Demo App","target_url":"http://demo-app/","type":"http","check_interval":30}'

# Check it now
curl -s -X POST http://localhost:8080/api/v1/monitoring/check/<target_id>

# See incidents and notifications
curl -s 'http://localhost:8080/api/v1/incidents?status=OPEN'
curl -s 'http://localhost:8080/api/v1/notifications?unread_only=true'

# Try an SSRF target: refused with 422
curl -s -X POST http://localhost:8080/api/v1/targets -H 'Content-Type: application/json' \
  -d '{"name":"meta","target_url":"http://169.254.169.254/","type":"http"}'

# Internal route: 404 from outside
curl -s -X PATCH http://localhost:8080/api/v1/targets/<id>/status
```

### Appendix C. Environment variables

| Variable | Default | Purpose |
| --- | --- | --- |
| `GHCR_OWNER`, `IMAGE_TAG` | —, `latest` | Which images to pull |
| `GATEWAY_PORT`, `FRONTEND_PORT`, `GRAFANA_PORT`, `PROMETHEUS_PORT` | 8080, 3000, 3001, 9090 | Published ports |
| `POSTGRES_USER`, `POSTGRES_PASSWORD` | | Superuser for the init script |
| `<SERVICE>_DB_USER`, `<SERVICE>_DB_PASSWORD` | | One user per service database |
| `DEFAULT_CHECK_INTERVAL_SECONDS` | 30 | Check interval for new targets |
| `FAILURE_THRESHOLD` | 3 | Failures before an incident |
| `RESPONSE_TIME_THRESHOLD_MS` | 2000 | Slow-response warning |
| `SSRF_ALLOW_PRIVATE_NETWORKS` | true | Allow private addresses |
| `LOG_LEVEL` | INFO | Log verbosity |
| `GRAFANA_ADMIN_USER`, `GRAFANA_ADMIN_PASSWORD` | admin | Grafana login |
| `TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHAT_ID` | empty | Telegram alerts (optional) |
| `ALERT_TIMEZONE` | UTC | Time zone in alerts |
| `TELEGRAM_COMMANDS_ENABLED` | true | Bot commands on or off |

### Appendix D. Repository structure

```text
.
├── frontend/                 React dashboard (Vite) + nginx config + Dockerfile
├── gateway/nginx.conf        API gateway routes
├── services/
│   ├── target-service/       app/, tests/, Dockerfile, requirements*.txt
│   ├── monitoring-service/
│   ├── incident-service/
│   └── notification-service/
├── infrastructure/
│   ├── prometheus/           prometheus.yml, alert-rules.yml
│   ├── grafana/              provisioning/ + dashboards/miniops-overview.json
│   ├── loki/loki-config.yml
│   └── alloy/config.alloy
├── database/init.sh          Four databases, four users
├── demo-app/lab.py           Sandbox with fault injection
├── tests/integration/        End-to-end tests against the running stack
├── scripts/healthcheck.sh    Post-deploy verification
├── .devcontainer/            Codespaces cloud deployment
├── .github/workflows/        CI/CD pipeline
├── docs/                     Specification, reports, slides, testing, diagram
├── docker-compose.yml
├── Makefile
└── .env.example
```

### Appendix E. Glossary

| Term | Meaning |
| --- | --- |
| Target | An application registered for monitoring |
| Health check | One request to a target, with result UP or DOWN |
| Incident | A recorded outage of a target, from first threshold failure to recovery |
| Debouncing | Waiting for several failures in a row before alerting |
| Idempotent | Safe to repeat: the second call has no extra effect |
| Correlation ID | An ID carried by every call that belongs to one request, used to find it in logs |
| SSRF | Server-Side Request Forgery: tricking a server into calling internal addresses |
| GHCR | GitHub Container Registry |
| p95 | The value 95 % of requests are faster than |
| Cardinality | The number of distinct time series a metric creates |
