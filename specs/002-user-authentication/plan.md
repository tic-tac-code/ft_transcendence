# Implementation Plan: User Authentication

**Module Branch**: `module/authentication` (created from `main`) | **Date**: 2026-12-20 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `/specs/002-user-authentication/spec.md`

## Summary

Add a same-origin authentication API for account creation, login, logout, and current-user
lookup. Keep the account identifier independent of its login method. Store local
password credentials as a separate account-linked record using Argon2id, and issue a
short-lived JWT in a Secure, HttpOnly, SameSite cookie. Persist provider-neutral
sessions in PostgreSQL so logout can revoke them before JWT expiry. The screen
implementer has tacitly accepted the API contract, as reported by the user; use
[contracts/authentication.md](./contracts/authentication.md) as the implementation baseline.

## Implementation Phases

The phases below are ordered by dependency. Develop the individual tasks on task
branches from `module/authentication`, following the repository branch workflow. OAuth
and OpenID Connect are explicitly excluded from these phases.

### Phase 0 - Contract and scope (Complete)

- Use the accepted routes and payloads in
  [contracts/authentication.md](./contracts/authentication.md).
- Keep local sign-up email/password, JWT cookie sessions, and the four API operations in
  scope. Preserve a provider-neutral account ID and session boundary for future logins.
- Do not add OAuth callbacks, provider credentials, external-identity linking, or
  provider-token storage.

**Exit check**: Contract is accepted; no API-shape decision blocks implementation.

### Phase 1 - Persistence and security configuration

- Add Prisma models and a committed migration for `Account`, `PasswordCredential`, and
  revocable `AuthSession`. Keep account identity independent from its local password
  credential; allow an optional account email while requiring it for local sign-up.
- Add backend configuration validation for a strong `JWT_SECRET` and the trusted
  application origin. Update `.env.example` and Compose backend environment wiring
  without exposing either value to frontend assets.
- Add request-validation and cookie parsing support, plus the shared exact-origin and
  Fetch Metadata checks for state-changing auth routes.
- Extend the isolated integration database setup to apply the new migration.

**Exit check**: Fresh test databases migrate successfully; invalid auth configuration
fails clearly; unique email and credential/session relations are enforced.

### Phase 2 - Sign-up

- Implement `POST /api/auth/signup` with the accepted DTO and field rules.
- Normalize email consistently, hash passwords with Argon2id (at least OWASP's
  researched baseline), then create the account and password credential atomically.
- Map database uniqueness conflicts—including concurrent duplicate attempts—to HTTP
  409. Return HTTP 400 for invalid input and never return or log password material.
- Add integration coverage for success, malformed/missing values, normalized duplicate
  addresses, and concurrency.

**Exit check**: Valid sign-up returns the agreed safe user response; invalid and
duplicate requests return the agreed 400/409 responses without partial records.

### Phase 3 - Login and session issuance

- Implement `POST /api/auth/login` using the accepted email/password payload.
- Verify Argon2id credentials asynchronously. Use a dummy hash verification when the
  account or local credential is absent so unknown-email, wrong-password, and
  passwordless-account cases share HTTP 401 and the same public error shape.
- Create an `AuthSession`, sign a limited-lifetime JWT with validated claims, and issue
  it only as the accepted `__Host-session` cookie (`Secure`, `HttpOnly`,
  `SameSite=Lax`, `Path=/`, one-hour lifetime).
- Add integration checks for 200, uniform 401 responses, cookie flags/expiry, and no
  token or credential in response bodies or logs.

**Exit check**: A valid local account receives a browser session; every invalid login
variant is indistinguishable to the client.

### Phase 4 - Current user, logout, and session enforcement

- Implement session verification against both the JWT and its active PostgreSQL row.
- Implement `GET /api/auth/me` with the accepted safe identity response and 401 behavior
  for absent, malformed, tampered, expired, or revoked sessions.
- Implement `POST /api/auth/logout` to revoke the current session and clear the cookie
  with matching attributes; repeated logout must remain safe.
- Enforce and test the shared origin/Fetch Metadata checks on state-changing
  authentication routes.

**Exit check**: Logout prevents reuse of the previous token; current-user and CSRF
integration scenarios pass.

### Phase 5 - Full verification and developer handoff

- Run backend integration tests against isolated PostgreSQL, then the relevant root
  lint, typecheck, unit-test, and build checks.
- Start the Compose stack and smoke-test all four routes through HTTPS using throwaway
  credentials; do not use or delete contributor database data during tests.
- Update the development/API documentation with the agreed contract, required
  environment settings, and safe local test flow.
- Confirm no provider-specific behavior or secrets leaked into the local-auth module.

**Exit check**: Acceptance scenarios pass, documentation matches the contract, and the
module is ready for review.

## Technical Context

**Language/Version**: TypeScript; Node.js 24.23.0 LTS; TypeScript 5.9 or newer

**Primary Dependencies**: Existing NestJS 12 with Express, Prisma ORM 7, PostgreSQL 18,
Vitest, Supertest, and embedded PostgreSQL test support; add `argon2`, `jose`,
`cookie-parser`, `class-validator`, and `class-transformer`.

**Storage**: PostgreSQL 18 via the existing Prisma schema and migrations; add
provider-neutral account, local password credential, and revocable session records.

**Testing**: Vitest unit tests for input normalization, hash verification, and
authentication logic; Supertest HTTP/database integration tests using the existing
isolated embedded PostgreSQL helper; root lint, typecheck, and unit-test scripts.

**Target Platform**: Existing Docker Compose application and HTTPS origin on contributor
workstations; latest Chrome for any browser-level verification.

**Project Type**: Web application with separate frontend and backend packages;
this feature implements backend API behavior and its contract, not the sign-up/login UI.

**Performance Goals**: No product throughput or latency target is specified. Password
hashing must use a reviewed Argon2id cost profile and asynchronous/native implementation
so authentication does not block the Node.js event loop.

**Constraints**: Same-origin HTTPS; JWT only in a Secure, HttpOnly, SameSite cookie;
database-backed revocation; CSRF protection on state-changing auth requests; uniform
wrong-login errors; never log or return credentials, hashes, or tokens. A stable,
provider-neutral account ID and session abstraction must not depend on email or password
as the identity key. Use the accepted contract as the source of truth. OAuth/OIDC flows
and account linking, password recovery, and profile management are outside this module.

**Scale/Scope**: Authentication for the existing application and contributor team;
horizontal scaling, account recovery, and third-party OAuth are outside this feature.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Requirement | Result | Plan |
|---|---|---|
| Browser-to-service traffic uses HTTPS; secrets remain private | Pass | Keep the API behind the existing HTTPS Nginx origin. Add and validate a strong `JWT_SECRET` and `AUTH_TRUSTED_ORIGIN` in ignored `.env`; keep the signing secret out of frontend variables, responses, and logs. |
| PostgreSQL-backed cookie sessions; Secure, HttpOnly, SameSite; same application session for password and 42 OAuth | Pass | Store one revocable session row per login behind a provider-neutral session service. Future OAuth/OIDC flows must call the same session issuer and use the same first-party cookie. |
| Passwords use salted Argon2id hashes | Pass | Use the project-mandated Argon2id algorithm with library-managed salts and reviewed cost settings; never persist plaintext passwords. |
| Validate at trust boundaries and protect cookie sessions against CSRF | Pass | Validate every request in the backend; add same-origin checks for state-changing auth routes alongside `SameSite=Lax`. |
| Test observable behavior at API/database boundaries | Pass | Cover all specified success, failure, cookie, expiry, revocation, and non-disclosure cases through isolated HTTP/database tests. |
| Server-authoritative gameplay and match persistence | Not applicable | This module adds no gameplay or match state. |
| Responsive UI and release legal pages | Not applicable to this API-only feature | Screen implementation is not part of this feature; existing product release gates remain in force. |
| Simple modular architecture | Pass | Add one auth module to the existing backend and real Prisma migrations; no auth microservice, Redis, or speculative abstraction. |

No constitutional exception is requested. The database-backed session lookup is required
for immediate logout revocation and the constitution's PostgreSQL-backed session rule.

## Future OAuth/OIDC compatibility (out of scope)

- Keep the internal account ID and PostgreSQL-backed application session provider-neutral.
  Future password, 42 OAuth, and OIDC logins must establish this same application session
  and cookie rather than exposing provider tokens to the browser.
- Add external identities in a later module, keyed by stable `(issuer, subject)` values;
  never use email as the external identity key or automatically link an account solely
  from an email match.
- Use Authorization Code flow with PKCE and state for external providers. For OIDC,
  additionally validate issuer, audience, ID-token signature, and nonce. OAuth 2.0
  providers without OIDC need a provider-specific adapter and a trusted profile endpoint;
  do not assume they issue ID tokens or support OIDC nonce semantics.
- Never auto-link accounts solely because emails match. Require an authenticated,
  confirmed account-linking flow or a separately approved verification policy, especially
  because this module does not verify local sign-up email ownership.
- Provider access/refresh tokens are not application sessions. Store them only if a
  later feature needs provider API access, and then protect them as credentials.
- If an external provider supplies no verified email, the later module must decide
  whether to collect and verify one or allow an email-less account. No provider flow,
  callback, client secret, or provider token storage is introduced by this module.

## Project Structure

### Documentation (this feature)

```text
specs/002-user-authentication/
├── spec.md
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── authentication.md
├── checklists/
│   └── requirements.md
└── tasks.md             # Created later by /speckit-tasks
```

### Source Code (repository root)
```text
backend/
├── src/
│   ├── auth/                 # Local auth module and provider-neutral session service
│   ├── config/               # JWT secret and origin configuration validation
│   └── database/             # Existing Prisma database service
├── prisma/
│   ├── schema.prisma         # Account, password credential, and session models
│   └── migrations/           # Committed auth schema migration
└── test/
    ├── auth.e2e-spec.ts      # HTTP/database contract and security integration tests
    └── support/
        └── test-database.ts  # Existing isolated embedded PostgreSQL support
frontend/
└── (No UI changes in this API feature; consume the agreed contract in a screen task.)
```

**Structure Decision**: Keep authentication inside the existing NestJS backend and
PostgreSQL database. Separate local password credentials from the stable account record;
make the session service accept an account ID rather than password-specific data. This
small modeling choice allows a future external identity to reuse the account and
application session without implementing OAuth now. No provider adapter, OAuth
callback, or extra service is introduced.

## Complexity Tracking

| Added component or complexity | Why needed | Simpler alternative rejected because |
|---|---|---|
| Separate local credential record and PostgreSQL-backed session lookup | A confirmed future external-login feature needs an account that can exist without a password credential; session storage also enables immediate logout revocation and satisfies the constitution. | Keeping a required password hash directly on the account would force provider-only accounts to invent password data or require a schema refactor. |
