# Data Model: Platform Foundation

This module introduces no product-domain entities. User, friendship, chat, game, and
statistics data belong to their respective later modules.

## Persistence boundary

- PostgreSQL is the shared relational store.
- Prisma schema and committed migrations are owned by the backend package.
- The foundation schema contains no domain models. The initial `prisma migrate deploy`
  step is a successful no-op; no fake domain tables or empty SQL migrations are added.
  Later domain modules commit real migrations under `backend/prisma/migrations/`.
  Verify successful deployment on a fresh database and repeat startup without changes.
  Run it with `npm run migrate:deploy -w backend`; against a database with no migrations
  it reports "No pending migrations to apply" and exits 0, and it exits non-zero when
  the database is unreachable.
- A named Compose volume retains the database directory across service restarts.
- The database is reachable only from the internal Compose network by default.
- Readiness checks use a database connection check and do not expose credentials or
  connection details. Initially this query uses the PostgreSQL driver without depending
  on a generated Prisma model client.

## Test-only persistence data

The persistence verification uses isolated test data to prove that database state
survives a restart. It must not add fake product entities to the initial application
schema or delete the contributor's persistent development volume during cleanup.
