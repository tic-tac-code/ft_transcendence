---

description: "Task list for the Platform Foundation module"
---

# Tasks: Platform Foundation

**Input**: Design documents from `/specs/001-platform-foundation/`

**Module Branch**: `001-platform-foundation`, created from `main`. Every task gets a
dedicated task branch from the latest module branch and a pull request back to that
module branch. Do not implement multiple tasks on one task branch.

**Tests**: Every behavior-changing task MUST include focused tests and pass applicable
checks before its task PR merges into the module branch. The five test tasks in User
Story 1 extend that coverage at broader integration boundaries; they do not postpone
the first tests until after implementation merges. All required coverage in `spec.md`
must pass before the module is complete. Test-first development is not required.

**Organization**: One P1 story covers the runnable foundation: local startup, HTTPS,
database readiness and persistence, safe configuration, and the accessible initial
application shell.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Tasks on distinct files with no dependencies may proceed in parallel.
- **[Story]**: User-story tasks use `[US1]`.
- Every task names the exact paths it creates or updates.

## Phase 1: Setup

**Purpose**: Establish the project workspaces and shared development tooling.

- [X] T001 Create the root npm workspace manifest, lockfile, and Node version pin in
  `package.json`, `package-lock.json`, and `.nvmrc`.
- [X] T002 Scaffold the React/Vite frontend with Tailwind CSS and the NestJS/Express
  backend packages in `frontend/package.json`, `frontend/vite.config.ts`,
  `frontend/src/index.css`, `backend/package.json`, and `backend/src/`.
- [X] T003 Add shared lint, format, type-check, and test scripts in `package.json` and
  configure ESLint/Prettier in `eslint.config.mjs` and `.prettierrc.json`. Install test
  dependencies in `package.json`, `frontend/package.json`, and `backend/package.json`,
  updating `package-lock.json`: Vitest for both workspaces, React Testing Library,
  user-event, jest-dom, and jsdom for frontend tests, NestJS testing utilities and
  Supertest for backend integration tests, and Playwright at the root. Configure
  `frontend/vitest.config.ts`, `frontend/test/setup.ts`, `backend/vitest.config.ts`,
  and `playwright.config.ts`, including test discovery, frontend DOM setup, and NestJS
  decorator compilation. Provide `npm run lint`, `npm run typecheck`, `npm test`,
  `npm run test:integration`, and `npm run test:e2e`; run Compose startup and persistence
  scripts sequentially through `test:integration`. Use Playwright's `chrome` channel
  with HTTPS error bypass disabled; document browser installation, local CA trust, and
  latest-Chrome verification in `specs/001-platform-foundation/quickstart.md`.

---

## Phase 2: Foundational

**Purpose**: Establish database, configuration, proxy, and service startup before the
initial application story is integrated.

- [X] T004 [P] Configure the model-free Prisma schema and Prisma 7 connection config in
  `backend/prisma/schema.prisma` and `backend/prisma.config.ts`, and PostgreSQL
  connectivity in `backend/src/database/database.module.ts`. Declare dependencies in
  `backend/package.json` and update `package-lock.json`. Use the PostgreSQL driver for
  the model-free readiness query; do not require a generated Prisma model client.
  Document the initial no-op migration deployment in
  `specs/001-platform-foundation/data-model.md`: do not create fake domain models or
  empty SQL migrations. Later domain modules add real schema changes as committed
  migrations under `backend/prisma/migrations/`.
- [X] T005 [P] Validate required foundation environment variables without logging their
  values in `backend/src/config/env.ts` and update the committed example in
  `.env.example`. Include focused validation tests in
  `backend/src/config/env.spec.ts` for valid input and absent, empty, placeholder, and
  malformed required settings. Verify actionable errors do not expose synthetic secret
  values, and run these tests before this task PR merges.
- [X] T006 [P] Configure Nginx HTTPS, same-origin `/api` routing, Vite HMR proxying, and
  future WebSocket upgrade handling in `nginx/conf.d/default.conf`; add the local
  certificate helper in `scripts/dev-certs.sh`.
- [ ] T007 Configure root Compose services, PostgreSQL health check and named volume,
  one-shot migration service, and dependency ordering in `compose.yaml`; add service
  images in `backend/Dockerfile` and `frontend/Dockerfile` and ignore build inputs in
  `.dockerignore`. Run `prisma migrate deploy` even when no domain migrations exist;
  that initial no-op must complete successfully before backend startup. Propagate
  migration failures rather than masking them. Include and run the initial focused
  startup checks in `tests/integration/compose-startup.sh` before this task PR merges:
  delayed database readiness must hold the migration job, successful deployment must
  precede backend startup, and a failed migration job must prevent backend startup.
  Inspect service states and migration results without depending on the health
  endpoints added in T008. Use an isolated Compose project, bounded waits, and
  non-secret diagnostics; T013 later expands this script.
- [X] T008 Implement safe liveness and database-readiness endpoints matching
  `specs/001-platform-foundation/contracts/health.md` in
  `backend/src/health/health.controller.ts` and
  `backend/src/health/health.module.ts`. Include focused HTTP integration tests in
  `backend/test/health.e2e-spec.ts` for the exact contract status codes and bodies,
  database unavailability, and liveness remaining independent of database health.
  Provide an isolated test database fixture independent of later test tasks, and run
  these tests before this task PR merges.
- [X] T009 Document prerequisites, local certificate setup, one-command startup, and
  health checks in `README.md` and `specs/001-platform-foundation/quickstart.md`.
  Maintain the README's AI-use disclosure as implementation progresses, accurately
  identifying assisted work and contributor responsibility for reviewing,
  understanding, and verifying it.

**Checkpoint**: Compose can start the foundation, complete the migration deployment
step (initially a no-op), and report backend readiness before the user-story acceptance
work is considered complete.

---

## Phase 3: User Story 1 - Start the Application Foundation (Priority: P1) 🎯 MVP

**Goal**: A contributor can start the stack with one documented command and use the
initial page through a secure browser origin.

**Independent Test**: From a clean checkout with valid local configuration and trusted
localhost certificates, start Compose, confirm both health endpoints, verify database
availability and persistence, and use the responsive initial page in Chrome without
browser-side warnings or errors.

### Implementation for User Story 1

- [X] T010 [US1] Build the responsive, keyboard-accessible initial application shell
  with Tailwind CSS in `frontend/src/App.tsx` and `frontend/src/index.css`. Include
  focused Vitest and React Testing Library tests for rendering, accessible navigation,
  and keyboard activation in `frontend/src/App.test.tsx`, and run them before this
  task PR merges.

### Tests for User Story 1

- [X] T011 [P] [US1] Extend the existing Vitest and React Testing Library suite in
  `frontend/src/App.test.tsx` with full keyboard focus traversal and navigation
  interaction coverage across the initial shell. Reuse T010's rendering and keyboard
  activation tests instead of duplicating them; browser layout coverage belongs to T015.
- [X] T012 [P] [US1] Extend backend integration coverage in
  `backend/test/health.e2e-spec.ts` and `backend/test/config.e2e-spec.ts`. Verify
  readiness recovers after database connectivity returns and exercise the real startup
  configuration path with absent, empty, unchanged-placeholder, and malformed settings.
  Assert invalid configuration prevents startup, identifies the setting, and exposes
  no synthetic sentinel secrets in errors or captured logs. Reuse T005's validator
  tests and T008's HTTP contract tests rather than duplicating their assertions.
- [X] T013 [US1] Extend the Compose startup smoke test from T007 in
  `tests/integration/compose-startup.sh` that verifies HTTPS health endpoints, a
  successful initial no-op migration deployment, and repeat startup without schema
  changes. Delay database readiness and assert migration/backend startup ordering;
  surface a failed migration job without starting the backend. Verify missing files
  in a read-only mount and malformed files prevent HTTPS serving with an actionable
  diagnostic, and expired/mismatched certificates fail normal TLS verification.
  Assert no plaintext HTTP, frontend,
  backend, or database host ports are published; only Nginx HTTPS is public. Inspect
  rendered Compose ports as well as probing HTTP. Use isolated Compose projects and
  temporary configuration/certificate fixtures; do not change contributor files.
  Bound waits and report non-secret diagnostics on failure.
- [X] T014 [US1] Add a persistence test that writes isolated test data, restarts
  services without deleting the named volume, and verifies the data remains in
  `tests/integration/persistence.sh`. Use an isolated test database and a disposable
  test-only table; do not add a product entity or remove the contributor's volume.
- [X] T015 [US1] Add a Playwright smoke flow for HTTPS, keyboard navigation, narrow and
  wide viewports, and browser-console cleanliness in `tests/e2e/foundation.spec.ts`.
  Run against latest installed stable Chrome through `playwright.config.ts`, retain
  normal certificate validation, and fail on JavaScript console warnings/errors and
  uncaught page errors.

**Checkpoint**: The foundation is ready when the one-command startup and every listed
test pass from a clean checkout.

---

## Phase 4: Polish & Cross-Cutting Concerns

**Purpose**: Validate the documented workflow and preserve the team's local data.

- [X] T016 Validate the setup and test commands in `specs/001-platform-foundation/quickstart.md`
  and align any corrected commands in `README.md`.
- [X] T017 Verify `.env`, local certificate files, and generated artifacts are
  ignored by `.gitignore` and `.dockerignore`.
- [X] T018 Document cross-platform (macOS, Linux, Windows/WSL2) contributor onboarding in
  `docs/development-setup.md` and `docs/project-overview.md`, and add the opt-in,
  loopback-only `compose.db-tools.yaml` overlay for connecting pgAdmin 4 to the Compose
  database without changing the default published ports.
- [X] T019 Add quality gates: a CI job linting every pull request commit and title with
  commitlint, rejecting `Co-authored-by` trailers, and scanning git history with gitleaks;
  an optional gitleaks staged scan in `.husky/pre-commit`; `npm audit --audit-level=high`
  in CI; and axe WCAG 2.1 A/AA scans in `tests/e2e/foundation.spec.ts`. Document them in
  `docs/development-setup.md`.
- [X] T020 Describe the T019 quality gates (commitlint in CI, gitleaks, `npm audit`, axe
  accessibility scans, Dependabot alerts, and the fourth required CI check) in
  `docs/project-overview.md`.
- [X] T021 Re-run CI when a pull request is edited (`edited` trigger in
  `.github/workflows/ci.yml`) and document pull request targets, Conventional Commit
  titles, and the template in `docs/development-setup.md` and `docs/project-overview.md`.
- [X] T022 Support one-command startup without pre-generated certificates. Generate a
  fallback localhost certificate in `nginx/entrypoint.d/40-default-cert.sh` and verify
  first-start HTTPS in `tests/integration/compose-startup.sh`. Keep trusted certificates
  for browser checks and document both startup paths.

---

## Parallel Example: User Story 1

After T010 and T008 have merged, these independent test tasks touch separate files and
can be developed in parallel on separate task branches. Their prerequisite PRs already
include passing focused tests; these tasks add broader coverage:

```text
T011: frontend/src/App.test.tsx
T012: backend/test/health.e2e-spec.ts, backend/test/config.e2e-spec.ts
```

Compose-backed checks T013-T015 share running services and must be run sequentially.

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: T002 depends on T001; T003 depends on T001 and T002.
- **Foundational (Phase 2)**: T004-T006 depend on T002 and T003 and can run in
  parallel. T007 depends on T004-T006. T008 depends on T004-T005. T009 depends on
  T007 and T008.
- **User Story 1 (Phase 3)**: T010 depends on T002 and T006. T011 depends on T010.
  T012 depends on T008. T013 depends on T007-T009. T014 depends on T007 and T013.
  T015 depends on T009, T010, and T013.
- **Polish (Phase 4)**: T016-T017 follow successful completion of the story checks.
  T018 depends on T009 and T016.
  T019 depends on T015 and the existing CI workflow.
  T020 depends on T018 and T019.
  T021 depends on T019 and T020.
  T022 depends on T009 and T013.

### Task-Branch Integration

Each task branch is created from the latest `001-platform-foundation` module branch.
Dependent tasks start only after prerequisite task pull requests have merged into that
module branch. Independent `[P]` tasks may be developed from the same module-branch
revision when they touch separate files; merge their pull requests before starting
dependent work.

Before merging each task PR, include focused tests for any behavior it changes, run
those tests and the applicable available lint/type-check/build checks, and record the
commands and results in the PR. A later test task is not a substitute for this gate.
Run broader integration/browser checks when their required components exist; do not
claim an unavailable check passed. Documentation-only tasks need no runtime tests.
Implementation and tests may be written in either order within the same task branch.

### Parallel Opportunities

- T004, T005, and T006 can proceed in parallel after T001-T003 are complete.
- T011 and T012 can proceed in parallel after their respective implementation tasks.
- T013-T015 exercise shared Compose services and must not run concurrently.

---

## Implementation Strategy

### MVP First

1. Complete Setup and Foundational phases.
2. Complete User Story 1 and run all five required test tasks.
3. Validate the quickstart and ignored local secrets/certificates.

### Incremental Delivery

This module contains one independently testable P1 story. Keep its tasks in separate
task branches and merge each approved pull request into the module branch before starting
dependent work. Submit the completed module branch to `main` only after all checks pass.

## Notes

- Task branches are not created by `/speckit-tasks`; contributors create them from the
  module branch and submit PRs back to it.
- The task list plans work only. It does not create implementation files or run tests.
- No gameplay, authentication, user-domain entities, legal text, Redis, or
  microservices are included.
