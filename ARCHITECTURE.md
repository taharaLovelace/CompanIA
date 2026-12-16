# CompanIA — Architecture & Project Plan

> **Vision:** A *self-hosted*, *open-source* platform for commanding, orchestrating, observing, and preserving institutional memory across multiple AI agents, presented as a **2D pixel-art virtual office** (inspired by Habbo Hotel / Gather) with **live local terminal mirroring** and an **Obsidian-compatible Second Brain**.

---

## 1. Positioning & Goals

* **Initial model:** Open-Source, *Self-Hosted* (`docker compose up` + local execution), built in public (*Build in Public*).
* **Generic and extensible domain:** Users create their own "company", define departments/rooms, hierarchy (org chart), agent profiles, models/CLIs, and tools/skills. The project will ship ready-to-use templates (e.g., *Product/Tech Startup*, *Content Agency*, *Research Team*) to avoid a "blank canvas" experience.
* **Scalability & Commercial Path (future Open-Core):** Modular architecture with clean boundaries (Ports & Adapters), enabling future evolution toward a multi-tenant SaaS (real-time human collaboration, isolated cloud container executions, and a template/skill marketplace).
* **Engineering & Portfolio Focus:** Demonstrate production-grade Software Engineering (Java + Spring Boot, concurrency, WebSockets, RAG with `pgvector`, Testcontainers testing) combined with **DevSecOps** pillars (governance, auditing, sandboxing, observability, CI/CD, and IaC).

---

## 2. High-Level Architecture

The backend follows a **Modular Monolith with Hexagonal Architecture (Ports & Adapters)** — simple to operate locally for the MVP, yet structured with explicit boundaries for future extraction into independent services if needed.

```text
┌─────────────────────────────────────────────────────────────────────────┐
│  FRONTEND — apps/web (React + TypeScript + Vite)                        │
│  ┌──────────────────────────────────┐ ┌───────────────────────────────┐ │
│  │ 2D Pixel-Art World (Phaser 3)    │ │ HUD & Panels (React/Tailwind) │ │
│  │ • Maps built in Tiled (.json)    │ │ • Live terminal (xterm.js)    │ │
│  │ • Sprites + Pathfinding (A*)     │ │ • Prompt input + Thought logs │ │
│  │ • Visual Burnout bar             │ │ • Admin / Org Chart           │ │
│  │ • Meeting / War Room animations  │ │ • Meeting / War Room controls │ │
│  └────────────────┬─────────────────┘ │ • Second Brain explorer       │ │
│                   │                   └───────────────┬───────────────┘ │
└───────────────────┼───────────────────────────────────┼─────────────────┘
                    └─────────────────┬─────────────────┘
                             REST API + WebSocket
┌─────────────────────────────────────┴───────────────────────────────────┐
│  BACKEND — apps/api (Java 21 LTS + Spring Boot 3.x)                     │
│  ├── organization/   Companies, Rooms/Departments, Hierarchy, Agents    │
│  ├── runtime/        AgentRuntimePort -> LocalPtyAdapter & LlmApiAdapter│
│  ├── orchestration/  Sessions, Meetings, Delegation, War Room, Burnout  │
│  ├── knowledge/      Obsidian Vault Sync (.md) <-> Embeddings (RAG)     │
│  └── governance/     Auth (JWT + Argon2id), Audit Log, Policies, OTel   │
└───────────────┬──────────────────────┬────────────────────┬─────────────┘
                │                      │                    │
       ┌────────▼────────┐    ┌────────▼────────┐  ┌────────▼────────┐
       │ PostgreSQL 16 + │    │ Redis           │  │ ./vault (Local) │
       │ pgvector        │    │ (Pub/Sub, queues│  │ .md files +     │
       │ (Relational +   │    │ and active state│  │ [[wiki-links]]  │
       │ RAG Vectors)    │    │ management)     │  │ (Obsidian live) │
       └─────────────────┘    └─────────────────┘  └─────────────────┘
```

---

## 3. Tech Stack & Architectural Choices

| Layer | Technology | Rationale |
| :--- | :--- | :--- |
| **Frontend UI** | React + TypeScript + Vite + Tailwind CSS | Mature ecosystem, strong typing, and fast iteration for building the HUD and administrative panels. |
| **2D World** | **Phaser 3** + **Tiled** maps | Native support for pixel-art tilemaps, spritesheets, collisions, and 2D cameras — lighter and faster to build than pure 3D for a Habbo/Gather style. |
| **In-Browser Terminal** | **xterm.js** | Industry standard (used by VS Code) for rendering real-time ANSI/PTY terminals over WebSocket. |
| **Backend** | **Java 21 LTS + Spring Boot 3.x** | Dominant enterprise standard; **Virtual Threads** handle dozens of PTY streams and I/O-bound LLM calls cleanly and at scale. |
| **Local PTY Runtime** | **`pty4j`** (initial) -> Decouplable Bridge | Spawns and mirrors real local CLI sessions (Gemini CLI, Codex CLI, shell) directly on Windows/Linux/macOS. |
| **LLM API Runtime** | Gemini API & OpenAI API (via Spring AI / HTTP) | Used for structured background tasks (vacation summaries, meeting minutes, ADR extraction, embeddings) and as the foundation for a future Cloud version. |
| **Database & RAG** | **PostgreSQL 16 + `pgvector`** | Unifies relational data and vector/hybrid search in a single robust database, reducing operational complexity. |
| **Messaging / Cache** | **Redis** | Pub/Sub for real-time office events, ephemeral state management, and orchestration queues. |
| **Knowledge Base** | **Markdown Vault (Obsidian-compatible)** | Local `.md` files with YAML frontmatter and `[[wiki-links]]` that are Git-versionable and live-editable in Obsidian. |
| **Observability** | **Spring Actuator + Micrometer + Prometheus + Grafana** | Built-in JVM/HTTP/HikariCP telemetry plus custom domain metrics scraped by Prometheus and rendered in auto-provisioned Grafana dashboards (`docker compose --profile observability`). |
| **Infra & Quality** | Docker Compose, Flyway, Testcontainers, GitHub Actions, Trivy, Terraform | Reproducible environment, real integration tests, automated pipeline security scanning, and IaC for cloud evolution. |

---

## 4. Hybrid Runtime: How Terminal Mirroring Works

To avoid vendor lock-in and support both **local CLI subscriptions** and **cloud APIs**, the `runtime` module defines the `AgentRuntimePort` interface:

1. **`LocalPtyRuntimeAdapter` (Mirrored Terminal Mode):**
   * Starts or attaches to a process inside a pseudo-terminal (`PTY`) running a local CLI (e.g., `gemini`, `codex`, or a custom shell) within an authorized working directory.
   * Each session runs on a **Virtual Thread** (Java 21) reading the output stream and sending frames over WebSocket to `xterm.js` in the frontend.
   * When approaching an agent on the map, the user observes live execution and can send prompts directly to that session's `stdin`.
   * **Docker vs. Host Strategy:** During local development and MVP usage, **PostgreSQL (`pgvector`) and Redis** run via `docker-compose`, while the Java backend runs on the host so it can natively access OS-installed CLIs and authentication. In later phases, the PTY runner can be isolated as a lightweight **Host Bridge** or executed inside sandboxed containers with mounted volumes.

2. **`ApiLlmRuntimeAdapter` (Direct API Mode):**
   * Connects to Gemini and OpenAI APIs for structured workflows that require reliable JSON output and low cost: context summarization (*Vacation*), meeting minutes, War Room *post-mortems*, decision extraction, and embedding generation.

---

## 5. Core Feature Mechanics

### 5.1. Organization, Rooms, and Hierarchy
* A **Company** has **Rooms/Departments** (areas mapped on the 2D tilemap, e.g., Engineering, Product, Marketing, Meeting Room, Break Room).
* Each **Agent** has:
  * Name, sprite/avatar, assigned room/desk, role, and **hierarchical manager** (`managerAgentId`).
  * `systemPrompt` / persona, `skills`, runtime type (`LOCAL_PTY` or `API_LLM`), command/model, and budgets/limits.

### 5.2. Second Brain (Obsidian Vault + RAG)
When creating a company, the backend automatically initializes a local folder (e.g., `./vault/<company-slug>/`) that can be opened directly in **Obsidian**:

```text
vault/<company-slug>/
├── 00-Company/
│   └── Index.md                # Overview, mission, links to everything
├── 01-Agents/
│   └── <agent-slug>.md         # Role, skills, prompt, history, and handovers
├── 02-Projects/
│   └── <project-slug>/
│       ├── Index.md            # Scope, goals, status
│       ├── Decisions.md        # Project-specific decisions
│       └── Issues.md           # Problems encountered and resolutions
├── 03-Decisions/
│   └── ADR-0001-<title>.md     # Company-wide architectural/business decisions
└── 04-Incidents/
    └── war-room-<date>.md      # Emergency minutes and post-mortems
```

* **Automatic synchronization:** A `VaultSyncService` watches for `.md` file changes, splits content into chunks preserving metadata (title, tags, `[[wiki-links]]`, project), and updates embeddings in `pgvector`.
* **Agent consumption:** Before starting tasks, meetings, or post-vacation sessions, the orchestrator queries RAG and injects relevant context (past decisions, company standards, and project history).

### 5.3. Burnout & "Take a Vacation" (Context Window Management)
* Each active session tracks a `contextUsagePercent` metric (`0` to `100%`):
  * In API mode: calculated directly from real token counts returned by the provider.
  * In PTY/CLI mode: estimated by a `ContextEstimator` (CLI indicator parser where available + history volume/turn heuristics).
* **Visual feedback on the map:**
  * `0%–69%`: Normal / productive.
  * `70%–89%`: Yellow warning (agent visibly tired).
  * `90%–100%`: **Burnout** (red alert / risk of degraded responses).
* **"Take a Vacation" Flow:**
  1. Triggers a structured *handover* step summarizing: current objective, completed work, decisions made, modified files, and next steps.
  2. Saves the handover snapshot to the Vault (`01-Agents/<agent>-handovers/`).
  3. Terminates the saturated session and temporarily moves the avatar to the **Break Room**.
  4. Starts a fresh clean session (0% burnout), automatically loading the compacted handover + relevant RAG links, and returns the agent to its desk.

### 5.4. Meetings & War Room (Multi-Agent Orchestration)
* **Call a Meeting:**
  1. The user selects a topic/project and participating agents (including a "Lead"/orchestrator agent).
  2. Avatars walk to the **Meeting Room** on the 2D map.
  3. The backend creates a `MeetingSession` with shared context pulled from RAG.
  4. Agents contribute in coordinated rounds; at the end, the Lead agent breaks the plan into individual **Tasks** and delegates them to subordinates.
  5. Agents return to their desks with assigned tasks, and the **minutes + decisions** are automatically saved to the Vault.
* **War Room (Emergency):**
  1. Fires a **preemption** event (`INTERRUPT/PAUSE`) across all running sessions in the office.
  2. Activates an emergency visual state on the 2D map and immediately summons all relevant agents to the crisis room.
  3. Focuses the entire team on resolving the incident in a unified context.
  4. Upon closing the War Room, automatically generates a **Post-Mortem** in `04-Incidents/` and allows resuming prior work.

---

## 6. DevSecOps & Production Engineering Pillars

Capabilities designed into the base architecture for real security and strong engineering value:

* **Authentication & Access Control:** Single, unified authentication layer based on **Spring Security + stateless JWT** (protecting both REST endpoints and WebSocket terminal handshakes) with **Argon2id** password hashing — ensuring sensitive company data and local PTY execution remain protected even in self-hosted local deployments.
* **Execution Governance:** Explicit allowlist of permitted commands/CLIs and working directories per agent, preventing arbitrary execution outside authorized scopes.
* **Secrets Management:** API keys and credentials always live in environment variables / local secret stores — never persisted in plaintext in the database or inside `./vault`.
* **Audit Trail:** Structured, searchable log of sent prompts, executed commands, meetings, recorded decisions, and War Room events.
* **Observability:** Metrics exposed via **Spring Actuator + Micrometer (`micrometer-registry-prometheus`)** at `/actuator/prometheus`, scraped by **Prometheus** and visualized in **Grafana** with Git-versioned auto-provisioning under `infra/docker/` (optional Docker Compose `observability` profile, using `host.docker.internal` + `extra_hosts` for Windows/Linux compatibility). Metrics cover both runtime internals (JVM, Virtual Threads, HTTP latency, HikariCP pool) and custom CompanIA domain telemetry (`compania_auth_login_attempts_total`, `compania_pty_sessions_active`, `compania_agent_burnout_percent`, `compania_vacations_total`, `compania_rag_query_duration_seconds`, `compania_war_room_events_total`), alongside structured JSON logs and future OpenTelemetry tracing. The `/actuator/prometheus` endpoint is isolated/protected so metrics are never publicly exposed.
* **CI Quality & Security:** GitHub Actions running builds, unit tests, integration tests with **Testcontainers** (`postgres:16-pgvector`), and dependency/vulnerability scanning with **Trivy**.

---

## 7. Monorepo Layout

```text
CompanIA/
├── apps/
│   ├── api/                 # Backend: Java 21 + Spring Boot 3 (Modular Monolith)
│   └── web/                 # Frontend: React + TypeScript + Phaser 3 + xterm.js
├── infra/
│   ├── docker/              # Dockerfiles and observability configs
│   └── terraform/           # IaC for cloud deployment (Phase 4)
├── docs/
│   └── adr/                 # Architecture Decision Records
├── vault/                   # Default local vault (gitignored for user data)
├── docker-compose.yml       # PostgreSQL (pgvector) + Redis (+ extra services)
├── ARCHITECTURE.md          # This document
└── README.md
```

---

## 8. Phased Roadmap (Incremental Releases + Build in Public)

### Phase 1 — Foundation & Live Office with Mirrored Terminal (Core MVP)
* Monorepo setup (`apps/api`, `apps/web`, `docker-compose.yml` with Postgres+pgvector and Redis, Flyway migrations).
* Single authentication layer (**Spring Security + JWT + Argon2id** password hashing) protecting REST APIs and WebSocket sessions, keeping company data and PTY access secured even locally.
* **Observability Foundation (Prometheus + Grafana):** add `micrometer-registry-prometheus`, expose a secured/isolated `/actuator/prometheus` endpoint, add an optional `observability` profile to `docker-compose.yml`, and version initial Grafana datasource + starter dashboard provisioning under `infra/docker/` (starting with JVM/HTTP/DB metrics + `compania_auth_login_attempts_total` and `compania_pty_sessions_active`).
* CRUD for Company, Departments/Rooms, Hierarchy, and Agents + 1 ready-to-use company template.
* 2D pixel-art map in **Phaser 3** with basic agent movement and live state updates via WebSocket.
* **Local PTY Runtime (`pty4j` + WebSocket + `xterm.js`):** clicking or approaching an agent opens the live AI session terminal (Gemini CLI / Codex CLI / shell) and lets the user send prompts.
* **Showcase Milestone #1:** Short demo video showing the pixel-art office running with real live AI terminal mirroring.

### Phase 2 — Second Brain (Obsidian + RAG) & Burnout / Vacation
* Automatic creation of the Obsidian-compatible `./vault` folder structure.
* `VaultSyncService` + chunking + embedding generation (via Gemini/OpenAI API) + hybrid search in `pgvector`.
* Visual **Burnout** meter on the map + full **"Take a Vacation"** workflow (compaction/handover -> Vault -> break room -> fresh session).
* Expand Grafana dashboards with `compania_agent_burnout_percent`, `compania_vacations_total`, and `compania_rag_query_duration_seconds` metrics.
* **Showcase Milestone #2:** Split-screen demo (CompanIA + Obsidian updating notes live) + a burned-out agent taking a vacation.

### Phase 3 — Orchestration: Meetings, Delegation & War Room
* **Meeting** workflow: agents walk to the meeting room, shared RAG context, Lead agent decomposes tasks and delegates to subordinates, minutes saved to the Vault.
* **War Room** workflow: interrupt/pause active sessions, visual emergency alert across the office, joint incident resolution, and automatic *post-mortem* generation.
* Governance controls (directory/command allowlists, audit log, and basic budget/rate limits) + `compania_war_room_events_total` and orchestration metrics in Prometheus/Grafana.
* **Showcase Milestone #3:** Demo of a War Room interrupting the entire office and automatically recording the incident decision.

### Phase 4 — Enterprise Polish, Open-Source & Cloud Ready
* Additional company templates + polished onboarding documentation (`README`, ADRs in `docs/adr/`).
* Full GitHub Actions CI/CD pipeline (build, Testcontainers, Trivy security scan).
* Production observability polish: Prometheus alerting rules, refined Grafana dashboards, structured JSON logs, and OpenTelemetry distributed tracing.
* **Terraform** modules + full containerization (including remote PTY Bridge / Sandbox architecture).
* **Showcase Milestone #4:** Technical deep-dive article covering the architecture (Java 21 Virtual Threads + PTY + pgvector + Phaser) and public open-source launch.
