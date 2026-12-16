# ADR-0002: Observability with Micrometer, Prometheus, and Grafana from Phase 1

* **Status:** Accepted
* **Date:** 2026-12-15

## Context

CompanIA aims to demonstrate production-grade Software Engineering and DevSecOps practices while orchestrating stateful, long-lived AI agent workloads (local PTY sessions, LLM/RAG requests, agent burnout tracking, meetings, and War Room events).

Waiting until Phase 4 to introduce observability risks treating telemetry as an afterthought and misses the opportunity to instrument every domain feature as it is built.

## Decision

1. **Spring Boot Actuator + Micrometer Prometheus Registry:**
   * Add `io.micrometer:micrometer-registry-prometheus` to `apps/api` and expose `/actuator/prometheus`.
   * Introduce this immediately after the JWT + Argon2id authentication layer in Phase 1 so every subsequent feature ships with instrumentation from day one.
2. **Optional Docker Compose Profile (`observability`):**
   * Run **Prometheus** and **Grafana** inside `docker-compose.yml` under `profiles: ["observability"]` (`docker compose --profile observability up -d`).
   * Keep `docker compose up -d` lightweight (PostgreSQL + Redis only) while allowing one-command startup of the full observability stack.
   * Configure Prometheus to scrape the host-running backend via `host.docker.internal` with `extra_hosts: ["host.docker.internal:host-gateway"]` so it works consistently on both Windows (Docker Desktop) and Linux (Ubuntu).
3. **Observability-as-Code (Auto-Provisioned Dashboards):**
   * Store Prometheus scrape configuration (`prometheus.yml`) and Grafana provisioning files (datasource YAML + dashboard JSONs) under `infra/docker/` so dashboards load automatically on first startup with zero manual UI setup.
4. **Endpoint Isolation / Security:**
   * Keep `/actuator/prometheus` isolated from unauthenticated public exposure (e.g., dedicated local management port or authenticated scrape config) in line with the project's JWT security posture.
5. **Incremental Custom Domain Metrics:**
   * **Phase 1:** JVM/Virtual Threads, HTTP latency/status, HikariCP pool, `compania_auth_login_attempts_total` (`outcome=success|failure`), and `compania_pty_sessions_active`.
   * **Phase 2:** `compania_agent_burnout_percent`, `compania_vacations_total`, and `compania_rag_query_duration_seconds`.
   * **Phase 3:** `compania_war_room_events_total` and meeting/delegation counters.
   * **Phase 4:** Alerting rules, structured JSON logs, and OpenTelemetry distributed tracing.

## Consequences

### Positive
* Every domain feature is designed with measurability and operational visibility from the start.
* Git-versioned Grafana dashboards make the repository reproducible and showcase-ready out of the box.
* Low memory overhead and zero disruption to contributors who only want to run Postgres + Redis.

### Negative / Trade-offs
* Slightly more configuration files under `infra/docker/` to maintain as new metrics are added.
* Requires keeping host-to-container networking (`host.docker.internal`) tested on both Windows and Ubuntu.
