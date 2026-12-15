# CompanIA — Project Guidelines

## Language Policy

- **All project artifacts must be written in English.** This includes:
  - Documentation (`README.md`, `ARCHITECTURE.md`, ADRs in `docs/adr/`, guides, and comments)
  - User-facing UI text, labels, placeholders, error messages, and templates
  - Source code identifiers, docstrings, comments, logs, and API schemas
  - Git commit messages, pull requests, and issue descriptions
- **Do not introduce non-English copy** into any committed file in the repository.

## Secrets & Environment

- Local secrets and runtime settings live in `.env` (gitignored). Keep `.env.example` updated with safe placeholder values whenever new environment variables are introduced.
- Never commit API keys, credentials, or personal vault contents under `vault/`.
