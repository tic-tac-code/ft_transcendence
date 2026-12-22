# Tasks: User Authentication - Phase 1

**Input**: Phase 1 design documents under `specs/002-user-authentication/`

**Scope**: This file decomposes only Phase 1 (persistence and security configuration),
as requested. Phases 2–5 are intentionally not taskified yet.

**Branching**: Each implementation task gets its own task branch created from
`module/authentication` and is submitted to that module branch by pull request.
No branches or commits are created by this plan.

**Commit style**: Every implementation task proposes a Conventional Commit subject.
Task PRs merge into the module branch without requiring squash; the completed module PR
to `main` is squash-merged according to the project constitution.

## Phase 1: Persistence and Security Configuration

**Goal**: Establish provider-neutral account/session persistence, validated auth
configuration, request-origin protection, and an isolated migration test setup before
implementing sign-up or login behavior.

### Tasks

- [X] T001 [P] Add provider-neutral `Account`, `PasswordCredential`, and `AuthSession` Prisma models in `backend/prisma/schema.prisma`, and create the initial migration under `backend/prisma/migrations/`. Resolve the constraints from `data-model.md`: `Account.id` is a stable generated identity, `Account.email` is nullable/canonical/unique when present, and `Account.createdAt` is database-generated; `PasswordCredential.accountId` is a unique foreign key, `PasswordCredential.passwordHash` stores only encoded Argon2id output, and `PasswordCredential.createdAt` is database-generated; `AuthSession.id` is unique and unguessable, `AuthSession.accountId` references and indexes its owner, `AuthSession.expiresAt` matches JWT expiry, `AuthSession.revokedAt` is nullable until revocation, and `AuthSession.createdAt` is database-generated. **Commit:** `feat(auth): add provider-neutral account schema`
- [ ] T002 [P] Extend `backend/src/config/env.ts` and `backend/src/config/env.spec.ts` to require and validate a high-entropy `JWT_SECRET` and an exact HTTPS `AUTH_TRUSTED_ORIGIN`; errors must identify the setting without revealing its value. Update `.env.example`, `compose.yaml` (backend only), and `docs/development-setup.md` with the new configuration and safe local setup instructions. **Commit:** `feat(auth): validate JWT and trusted-origin settings`
- [ ] T003 Add reusable same-origin protection for authentication mutations in `backend/src/auth/origin.guard.ts` with focused tests in `backend/src/auth/origin.guard.spec.ts`; reject missing or mismatched `Origin` and cross-site `Sec-Fetch-Site` values. Configure cookie parsing in `backend/src/main.ts` and `backend/src/app.setup.ts`, adding `cookie-parser` and its typings in `backend/package.json` and `package-lock.json`. Keep the guard ready for the auth routes introduced in Phase 2; do not add login endpoints here. Depends on T002. **Commit:** `feat(auth): add origin and cookie support`
- [ ] T004 Extend `backend/test/support/test-database.ts` and add `backend/test/support/prisma-migrations.ts` to deploy committed Prisma migrations against the disposable PostgreSQL instance, never the contributor's Compose database. Add `backend/test/auth-persistence.e2e-spec.ts` to verify a fresh database migrates and that the account-email uniqueness, one-to-one password credential, and session-owner constraints are enforced. Depends on T001. **Commit:** `test(auth): prepare isolated database for auth migrations`
- [ ] T005 Run the Phase 1 verification gates using the scripts in `package.json` and `backend/package.json`: auth configuration tests, origin-guard tests, backend integration tests, `npm run lint`, `npm run typecheck`, `npm test`, and Compose configuration validation. Record exact commands and results in the task PR; do not commit generated test output.

## Dependencies and Parallel Execution

```text
T001 ───────────────► T004 ──┐
                            ├──► T005
T002 ───────────────► T003 ──┘
```

- Start T001 (`module/authentication-T001-auth-persistence`) and T002
  (`module/authentication-T002-auth-config`) in parallel from `module/authentication`;
  their implementation files are disjoint.
- After their respective prerequisites are merged into `module/authentication`, T003
  (`module/authentication-T003-auth-origin-cookie`) and T004
  (`module/authentication-T004-auth-test-database`) can proceed in parallel; they touch
  separate runtime and test-support areas.
- T005 is a final verification step after T001–T004 are integrated. It is not a
  separate implementation commit.
- Each commit subject above follows Conventional Commits (`type(scope): description`).
  Keep each PR focused on its corresponding task and include its verification evidence.

## Phase 1 Exit Criteria

- A fresh isolated PostgreSQL database accepts the migration and enforces the declared
  account, credential, and session constraints.
- Missing, empty, weak, or malformed auth configuration fails clearly without disclosing
  secret values; the configured application origin is HTTPS and exact-match validated.
- The backend receives auth configuration without exposing it to frontend build assets
  or the migration service.
- Origin protection rejects untrusted mutation requests, and cookie parsing is available
  to the upcoming auth routes.
- Focused tests and the applicable repository checks pass.
