# Research: Platform Foundation

**Date**: 2026-12-01

This module uses the stack selected in the kickoff document and limits research to
choices needed for the runnable foundation.

## Decisions

### Runtime and package management

- Use Node.js 24 LTS, pinning 24.23.0 consistently in local tooling and container
  images. NestJS CLI generators require Node 24.15 or newer on the 24 line; Prisma ORM
  7 supports Node 24; Vite's documented minimum is lower. Node 24.23.0 satisfies all
  three constraints.
- Use npm workspaces and one root lockfile. This reuses npm shipped with Node and avoids
  requiring contributors to install a second package manager.
- Use the stable Prisma ORM 7 line rather than Prisma ORM 8, which is a release
  candidate as of this plan. Recheck supported versions when dependencies are pinned.
- Use PostgreSQL 18, which is listed as supported by Prisma ORM 7.
- Use Debian-based Node images rather than Alpine for the first iteration. Prisma
  requires compatible OpenSSL and libc runtime libraries; Debian slim avoids adding
  Alpine-specific native-binary troubleshooting. Keep image versions explicit and
  update them deliberately.

### Service startup and migrations

- Compose must wait for PostgreSQL health before running the migration job. The backend
  starts only after the one-shot migration service completes successfully.
- Use a PostgreSQL `pg_isready` health check and Compose dependency conditions rather
  than fixed sleep delays; readiness is more reliable when startup timing varies.
- Use committed Prisma migration files. The Compose migration job runs `prisma migrate
  deploy`; developers create new migrations with `prisma migrate dev` when domain
  modules introduce real schema changes. This foundation defines no domain models:
  initial deployment must be a successful no-op, not a fake domain table or an empty SQL
  migration. Verify both fresh-database and repeat startup through the Compose test.
- Use a PostgreSQL driver connection query for initial readiness without requiring a
  generated Prisma model client. Keep Prisma configured for later domain migrations.
- Keep PostgreSQL on the internal Compose network with a named data volume. Do not
  publish its port to the host by default.

### HTTPS, proxying, and local development

- Nginx is the only published application service and terminates HTTPS on port 443.
  Internal traffic between Nginx, frontend, backend, and database may use the Compose
  network.
- Use a locally trusted development certificate (for example, generated with
  [mkcert](https://github.com/FiloSottile/mkcert)) for browser verification. Mount the
  local certificate directory read-write so Nginx can generate a self-signed localhost
  certificate if both files are absent. Existing files are left untouched; never commit
  certificates or private keys.
- Route the frontend and `/api` through the same HTTPS origin. The local Vite server
  supports development reload; its WebSocket upgrade must pass through the proxy. Keep
  the Nginx WebSocket upgrade pattern ready for the later Socket.IO module without
  introducing a socket service in this module.
- Do not publish an HTTP browser entry point. `docker compose up --build` is the documented
  startup command; local CA setup is only required for a browser-trusted certificate.

### Configuration and health

- Continue the existing `.env` / `.env.example` convention. Validate required runtime
  settings when the backend starts and return actionable errors without echoing values.
  Only values needed by the foundation are required; OAuth and authentication secrets
  remain optional until their feature modules are implemented.
- Add liveness and readiness endpoints. Readiness reports only a generic status and
  reflects database availability; it must not expose connection details or secrets.
- Ensure frontend build-time variables contain no secrets. Do not publish database
  credentials or private certificates to frontend assets.

### Tests

- Use Vitest for frontend and backend tests, consistent with the Vite stack and current
  NestJS ESM project setup. Use React Testing Library for UI behavior, Supertest for
  backend HTTP integration, and Playwright for the HTTPS browser smoke flow.
- Test Compose startup ordering, migration completion, database persistence across
  restart, configuration errors, and the initial page in the required Chrome browser.
- T003 supplies Vitest runner configuration, frontend DOM setup, NestJS decorator
  compilation, Supertest, and Playwright dependencies. Use Playwright's `chrome`
  channel against latest stable Chrome, trusting the local CA instead of disabling TLS
  verification.
- Include absent, empty, placeholder, and malformed settings, delayed database
  readiness, migration failure, fallback certificate generation, and missing/invalid
  certificate failures. Verify only Nginx HTTPS is host-published and that startup
  errors/logs do not disclose sentinel secrets.
- Keep test data isolated from contributor data; do not make test cleanup delete the
  persistent development volume.

## Alternatives considered

| Decision | Alternative | Reason not selected |
|---|---|---|
| Node 24 LTS | Node 26 LTS | Prisma ORM 7's documented runtime support includes Node 24 but not Node 26; Prisma ORM 8 remains a release candidate. |
| Debian-based Node images | Alpine Node images | Alpine can work, but Prisma's OpenSSL/libc requirements add avoidable first-setup risk. |
| Health checks and dependency conditions | Fixed startup sleeps or retry loops only | Compose supports health-based and successful-completion dependencies, which express readiness directly. |
| Local trusted certificate for browser verification | Validate browser behavior using the self-signed fallback | A trusted local certificate avoids browser warnings and matches the Chrome acceptance criteria. |
| npm workspaces | Separate package managers per app | A single npm lockfile simplifies onboarding and reproducibility. |
| One modular backend | Microservices, Redis, or a message broker | No demonstrated foundation requirement justifies the extra services. |

## References

- [Node.js release status](https://nodejs.org/en/about/previous-releases)
- [NestJS first steps and runtime requirements](https://docs.nestjs.com/first-steps)
- [Prisma ORM 7 system requirements](https://www.prisma.io/docs/orm/v7/reference/system-requirements)
- [Prisma ORM release status](https://www.prisma.io/docs/orm/release-status)
- [Prisma ORM 7 supported databases](https://www.prisma.io/docs/orm/v7/reference/supported-databases)
- [Vite getting started](https://vite.dev/guide/)
- [Vite server options](https://vite.dev/config/server-options)
- [Docker Compose startup order and health checks](https://docs.docker.com/compose/how-tos/startup-order/)
- [Prisma `migrate deploy`](https://www.prisma.io/docs/cli/v7/migrate/deploy)
- [Nginx WebSocket proxying](https://nginx.org/en/docs/http/websocket.html)
- [NestJS configuration](https://docs.nestjs.com/techniques/configuration)
- [NestJS health checks](https://docs.nestjs.com/reliability/terminus)
- [mkcert](https://github.com/FiloSottile/mkcert)
