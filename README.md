# CompanIA

**A 2D pixel-art virtual office for commanding, orchestrating, observing, and preserving institutional memory across AI agents.**

> An *open-source*, *self-hosted* platform that turns multi-agent AI management into a spatial experience inspired by Habbo Hotel / Gather — featuring **live local terminal mirroring (`xterm.js` + PTY)**, an **Obsidian-compatible Second Brain (`pgvector`)**, **Burnout / Vacation** (visual context window management), **Meetings**, and **War Room**.

For full architectural details, modular design, and the phased roadmap, see [ARCHITECTURE.md](./ARCHITECTURE.md).

---

## Monorepo Structure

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
├── vault/                   # Local Obsidian-compatible vault
├── docker-compose.yml       # PostgreSQL 16 (pgvector) + Redis
├── ARCHITECTURE.md          # Architectural blueprint and roadmap
└── .env.example             # Reference environment variables
```

---

## Prerequisites (Local Development)

* **Docker & Docker Compose** (for PostgreSQL `pgvector` + Redis)
* **Java 21 LTS** + Maven (or Maven Wrapper)
* **Node.js 20+** + npm

---

## Running Locally

1. **Configure environment variables:**
   ```powershell
   Copy-Item .env.example .env
   ```

2. **Start local infrastructure (PostgreSQL + pgvector and Redis):**
   ```powershell
   docker compose up -d
   ```

3. **Start the backend (Java 21 + Spring Boot):**
   ```powershell
   cd apps/api
   .\mvnw.cmd spring-boot:run
   ```
   *(On Linux/macOS, run `./mvnw spring-boot:run`.)*
   * Health check: `http://localhost:8080/actuator/health`

4. **Start the frontend (React + Phaser 3 + xterm.js):**
   ```powershell
   cd apps/web
   npm install
   npm run dev
   ```
   * Open: `http://localhost:5173`

---

## Architecture Decision Records (ADRs)

* [ADR-0001: Modular Monolith in Java 21 and Hybrid Runtime (Local PTY + LLM API)](./docs/adr/0001-modular-monolith-and-hybrid-runtime.md)
* [ADR-0002: Observability with Micrometer, Prometheus, and Grafana from Phase 1](./docs/adr/0002-observability-prometheus-grafana.md)

---

## License

Licensed under the [Apache License 2.0](./LICENSE).
