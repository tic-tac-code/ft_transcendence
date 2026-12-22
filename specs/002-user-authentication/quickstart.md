# User Authentication Quickstart

This guide validates the sign-up, login, logout, and current-user API behavior after the
feature is implemented. Use the accepted contract in
[contracts/authentication.md](./contracts/authentication.md) as the validation baseline.

## Prerequisites

- Node.js 24.23.0 and npm, with project dependencies installed using `npm ci`
- A configured local `.env` and reachable PostgreSQL for running the application
- Docker Compose and the existing HTTPS development origin for live smoke checks
- The accepted authentication request/response contract

## Configuration and start

1. Copy `.env.example` to `.env`, set a non-placeholder PostgreSQL password, set
   `JWT_SECRET` to a strong random signing secret, and set `AUTH_TRUSTED_ORIGIN` to the
   HTTPS origin used by the browser (locally `https://localhost`). Do not commit `.env`.
2. Ensure the implementation matches the accepted API contract's routes, fields, success
   and error payloads, password validation, and cookie behavior.
3. Start the project with `docker compose up --build`; wait for database migrations and
   the backend readiness endpoint to succeed.

## Automated verification

Run the backend HTTP/database integration suite and the standard project checks:

```sh
npm run test:integration -w backend
npm run lint
npm run typecheck
npm test
```

Expected results:

- Valid sign-up creates one account and returns no password or token.
- Invalid input returns HTTP 400; duplicate normalized email returns HTTP 409.
- Correct login sets the agreed secure cookie and permits current-user lookup.
- Unknown email, wrong password, and an account without a local password credential all
  return HTTP 401 with identical public errors.
- Missing, invalid, expired, and revoked sessions return HTTP 401 from current-user.
- Logout clears the cookie, revokes the session, and prevents later identity lookup with
  the old token.
- Cross-origin state-changing requests are rejected.

The integration suite uses an isolated PostgreSQL instance and must not delete or modify
the contributor's Compose database volume.
