# Implementation Plan: Platform Foundation

**Module Branch**: `001-platform-foundation` (created from `main`) | **Date**: 2026-12-01 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `/specs/001-platform-foundation/spec.md`

## Summary

Provide a single-origin, HTTPS-first development foundation that contributors can start
with one Docker Compose command. Nginx fronts a React/Vite frontend and a NestJS backend;
PostgreSQL provides persistent storage, and a Prisma migration deployment step gates
backend startup. It is initially a no-op because this module defines no domain schema.
Authentication and product workflows remain in later modules.

## Technical Context

**Language/Version**: TypeScript; Node.js 24.23.0 LTS; TypeScript 5.9 or newer

**Primary Dependencies**: React, Vite, Tailwind CSS, NestJS with Express, Prisma ORM 7,
Nginx, Docker Compose v2, npm workspaces

**Storage**: PostgreSQL 18 with Prisma migrations and a named Compose volume

**Testing**: Vitest for frontend and backend tests, React Testing Library, Supertest
for backend HTTP integration, and Playwright for HTTPS browser smoke tests. T003 owns
dependencies and runner setup in `frontend/vitest.config.ts`, `frontend/test/setup.ts`,
`backend/vitest.config.ts`, and `playwright.config.ts`. Browser tests use the `chrome`
channel with latest stable Chrome and normal certificate validation, not an HTTPS
error bypass.

**Target Platform**: Docker Compose v2 on contributor workstations; latest Chrome

**Project Type**: Web application with separate frontend and backend packages

**Performance Goals**: No throughput target for this foundation module. Services must
become ready after their declared dependencies are ready.

**Constraints**: One documented startup command; HTTPS at the browser boundary; no host
database port; ignored local secrets; Prisma migration deployment completes before
backend startup, initially without domain migrations; no authentication or product
workflows in this module.

**Scale/Scope**: Local development foundation for a 4–5 person team. Production
high-availability and horizontal scaling are out of scope.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Requirement | Result | Plan |
|---|---|---|
| Browser-to-service traffic uses HTTPS; real-time traffic uses WSS | Pass | Nginx is the only host-published service and terminates HTTPS. No real-time endpoint is introduced; future WebSocket proxying will use WSS. |
| Secrets stay out of version control | Pass | Use the existing ignored `.env` pattern and committed `.env.example`; validate configuration without printing values. |
| One-command Compose startup and persistent database | Pass | Compose coordinates database health, one-shot migrations, backend, frontend, and Nginx; a named volume retains database state. |
| Focused tests and applicable checks | Pass | Add frontend, backend/database, startup, persistence, configuration, and browser checks from the spec. |
| Responsive and accessible interface | Pass | The initial shell is responsive and keyboard accessible; browser verification includes narrow and wide viewports. |
| Password hashing, sessions, and form validation | Not applicable to this module | Authentication and forms are explicitly out of scope; later auth work must meet the Constitution. |
| Server-authoritative gameplay and race-safe match persistence | Not applicable to this module | No gameplay or match data is introduced. |
| Real Privacy Policy and Terms of Service | Deferred to a user-facing module | This technical shell does not invent legal content. The pages must be completed and linked before product release. |
| Modular architecture and simplicity | Pass | Keep one modular NestJS backend; add no Redis, message broker, or separate services. |

No constitutional exception is requested. Deferred requirements remain release
requirements for the modules that introduce the relevant product behavior.

## Project Structure

### Documentation (this feature)

```text
specs/001-platform-foundation/
├── spec.md
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── health.md
└── tasks.md
```

### Source Code (repository root)

```text
backend/
├── prisma/
│   └── schema.prisma      # No domain models; migrations added by later modules
├── src/
├── test/
└── Dockerfile
frontend/
├── public/
├── src/
├── test/
└── Dockerfile
nginx/
├── conf.d/
├── entrypoint.d/          # Fallback certificate generation for first start
└── certs/                 # Local-only HTTPS certificates and keys
tests/
└── e2e/
compose.yaml
package.json               # npm workspace scripts
package-lock.json
.dockerignore
```

**Structure Decision**: Keep `frontend/` and `backend/` as separate npm workspaces
under one root lockfile. Keep the Prisma schema and migrations with the backend.
Nginx and Compose configuration stay at the repository root. End-to-end tests live in
`tests/e2e/`; no shared runtime package or additional service is introduced.

## Complexity Tracking

No Constitution violations or additional architectural projects are proposed. A
one-shot migration service is justified to gate backend startup on successful migration
deployment. Initially there are no domain migrations to apply; subsequent modules
commit real migrations under `backend/prisma/migrations/`. Until models exist, backend
readiness uses a PostgreSQL driver connection query rather than depending on a generated
Prisma model client.
