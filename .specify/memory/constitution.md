# ft_transcendence Constitution

## Core Principles

### I. Secure and Privacy-Conscious by Default
All browser-to-service traffic MUST use HTTPS, and browser real-time connections MUST use
WSS. Credentials and secrets MUST remain out of version control; local secrets belong in
the git-ignored `.env`, with required variable names documented in the committed
`.env.example`. Passwords MUST be salted and hashed with Argon2id. The backend MUST
authenticate and authorize HTTP requests and WebSocket events, and MUST protect
cookie-based sessions against cross-site request forgery. These rules protect accounts
and user data across every entry point.

### II. Server-Authoritative, Race-Safe Realtime
Clients MUST send gameplay inputs rather than trusted positions, outcomes, or scores.
The backend MUST enforce game rules and authorization, and MUST handle concurrent actions,
disconnects, reconnects, and duplicate result submissions safely. Completed match results
MUST be persisted consistently, using database constraints and transactions where needed.
This keeps shared state fair and reliable when clients or connections behave unexpectedly.

### III. Validate at Trust Boundaries
Every form MUST be validated in the frontend for usability and independently in the
backend for enforcement. The backend MUST validate incoming HTTP and WebSocket data and
reject invalid or unauthorized operations; frontend validation MUST NOT be treated as a
security control. This prevents malformed or untrusted input from corrupting shared state.

### IV. Test Observable Behavior
Changes MUST include focused tests at the boundaries they affect: game-rule unit tests,
API and database integration tests, and browser tests for critical user flows. Changes
MUST pass the applicable project checks before merge. The application MUST run in the
latest Chrome without JavaScript console warnings or errors. Testing these contracts
catches failures at the interfaces users and other components depend on.

### V. Simple, Modular Architecture
The application MUST remain a modular frontend/backend/database system with clear
ownership of responsibilities. Game rules MUST remain independently testable rather than
coupled to NestJS or Socket.IO. New infrastructure, services, or abstractions MUST be
justified by a demonstrated requirement; speculative complexity is not a reason to add
them. This keeps the project understandable and practical to maintain.

## Architecture and Product Constraints

- The baseline stack is TypeScript, a React + Vite single-page application, NestJS with
  its Express adapter, PostgreSQL, Prisma migrations, Socket.IO, Tailwind CSS, and Nginx.
- Docker Compose MUST start the application with one documented command. Nginx MUST serve
  the frontend and proxy HTTPS API and WebSocket traffic; internal container traffic may
  use plain HTTP.
- The backend MUST use PostgreSQL-backed sessions with Secure, HttpOnly, SameSite
  cookies. Password login and 42 OAuth MUST establish the same application session.
- The interface MUST be responsive and accessible. Before the first user-facing product
  release, Privacy Policy and Terms of Service pages MUST contain real project-specific
  content and be reachable from the interface. A technical foundation module MAY defer
  these pages only if its implementation plan records them as a release gate. Placeholder
  legal text MUST NOT satisfy this requirement.
- Module choices remain subject to the project backlog and evaluation requirements;
  architecture choices alone do not claim a module as complete.

## Development Workflow and Quality Gates

- Work MUST be organized into modules, following as closely as practical the selected
  module list in `docs/ft_transcendence_kickoff.md`. A module represents a user-story- or
  epic-scale outcome and MAY contain multiple tasks.
- Each module MUST have one module branch created from `main`. Each task MUST be developed
  on its own task branch created from its module branch, then submitted as a pull request
  into that module branch. Once all tasks in a module are complete, the module branch MUST
  be submitted as a pull request to `main`. Direct pushes to `main` are not permitted.
  Every pull request requires at least one approval.
- The pull request from a module branch to `main` MUST be squash-merged so that each module
  lands on `main` as a single Conventional Commit, keeping the history of `main` linear
  and readable. Task pull requests into a module branch are not squashed by this rule.
- Commits MUST use Conventional Commits. Shared ESLint and Prettier configuration MUST be
  used for code quality and formatting.
- The repository MUST provide shared git hooks, installed automatically by `npm ci`, that
  block secret and certificate files, enforce Conventional Commits, and run lint and
  format checks on staged files. Hooks are a local safety net: contributors MUST NOT
  bypass them (for example with `--no-verify`), and they do not replace CI.
- A CI workflow MUST run lint, format, type checks, unit and integration tests, and the
  end-to-end smoke test on every pull request. Pull requests MUST NOT be merged while
  required CI checks fail, and `main` MUST be protected so that this and the approval
  requirement above are enforced by the platform.
- Pull requests MUST describe the behavior changed and provide relevant verification
  evidence. Reviewers MUST check applicable tests, security boundaries, and conformance
  with this Constitution before approving.
- Contributors MUST understand code they submit, including AI-assisted code. AI use MUST
  be disclosed in the README in accordance with the project requirements.

## Governance

This Constitution governs project decisions and supersedes conflicting development
guidance. Amendments MUST be proposed in a pull request with their rationale, impact, and
any required follow-up work. At least one person other than the author MUST approve an
amendment before it is merged.

The version uses semantic versioning: MAJOR for backward-incompatible governance changes,
MINOR for new principles or materially expanded requirements, and PATCH for clarifications
and non-semantic refinements. Every amendment MUST update the version and last-amended
date. Compliance MUST be reviewed during planning and pull-request review; a deviation
requires an explicit rationale and approval through the amendment process.

**Version**: 1.4.0 | **Ratified**: 2026-12-01 | **Last Amended**: 2026-12-01
