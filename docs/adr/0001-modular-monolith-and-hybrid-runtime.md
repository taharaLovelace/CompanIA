# ADR-0001: Modular Monolith in Java 21 and Hybrid Runtime (Local PTY + LLM API)

* **Status:** Accepted
* **Date:** 2026-12-13

## Context

CompanIA needs to orchestrate multiple AI agents simultaneously, mirror real local terminal sessions (such as Gemini CLI and Codex CLI) in real time to the browser, maintain a Second Brain synchronized with Markdown files (Obsidian) + vector search (`pgvector`), and provide governance and auditing.

The project starts *self-hosted* and *open-source*, prioritizing development productivity, architectural clarity, and the ability to scale into a commercial model (SaaS / Open-Core) in the future.

## Decision

1. **Modular Monolith with Hexagonal Architecture (Ports & Adapters):**
   * The backend (`apps/api`) is organized into internal modules with explicit boundaries: `organization`, `runtime`, `orchestration`, `knowledge`, and `governance`.
   * Avoids premature microservices complexity while preserving the decoupling needed for future extraction (especially the `runtime` module).
2. **Java 21 LTS + Spring Boot 3 with Virtual Threads:**
   * Continuous streaming of multiple PTY processes and HTTP calls to LLM providers is predominantly *I/O-bound*.
   * Virtual Threads (`spring.threads.virtual.enabled=true`) deliver high concurrency with clean imperative code, avoiding the cognitive overhead of reactive programming (WebFlux).
3. **Hybrid Runtime behind the `AgentRuntimePort` interface:**
   * **`LocalPtyRuntimeAdapter`**: runs local CLIs inside pseudo-terminals (PTY) and streams bidirectional I/O over WebSocket to `xterm.js` in the frontend.
   * **`ApiLlmRuntimeAdapter`**: calls LLM APIs (Gemini / OpenAI) for structured background tasks ("vacation" summarization, meeting minutes, post-mortems, and RAG embeddings).
4. **2D Frontend in React + TypeScript + Phaser 3:**
   * Phaser 3 renders the 2D pixel-art office (Tiled tilemaps + sprites), while React manages the HUD, embedded terminal (`xterm.js`), org chart, and control panels.

## Consequences

### Positive
* Simple local onboarding (`docker compose up` only for Postgres `pgvector` and Redis).
* Supports existing local CLI subscriptions without coupling the domain to a single provider.
* Solid foundation to evolve `LocalPtyRuntimeAdapter` into a remote *PTY Bridge* or sandboxed cloud containers.

### Negative / Trade-offs
* In local PTY mode, the *Burnout* (context usage) metric does not receive exact token counts from every CLI and relies on CLI-specific parsers and heuristics.
* The backend must run on the host during local development to access CLIs and credentials installed in the user's operating system.
