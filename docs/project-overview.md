# Project Overview: Work Completed So Far

This guide explains the platform foundation of ft_transcendence: what we have built,
which tools we have used, and why each part exists. For installation commands and
troubleshooting, see [Development and Testing Setup](./development-setup.md).

## 1. What we are building

The eventual product is a game-based web application with accounts, online gameplay,
friends, and statistics. The work so far establishes the **platform foundation**:
a runnable, tested base on which those product features can be developed.

The foundation provides:

- Separate frontend and backend applications in one repository.
- A responsive Home/About shell with keyboard navigation and a skip-to-content link.
- A persistent PostgreSQL database and a migration deployment step.
- One HTTPS browser origin, with Nginx routing requests to the appropriate service.
- Validated configuration and health endpoints.
- Shared build, formatting, testing, and contribution workflows.
- Documentation, local git hooks, and GitHub Actions CI.

Authentication, OAuth, friends, gameplay, match statistics, and product database models
are **not implemented by this foundation**. The development stack is not a complete
production deployment.

## 2. How the application fits together

```text
Browser: https://localhost
           |
           v
      Nginx :443
       /       \
      /         \ /api/*
 React/Vite    NestJS backend
                    |
                    v
                PostgreSQL
                    |
                Named volume
```

[Compose](../compose.yaml) starts five services:

| Service | Purpose |
| --- | --- |
| `postgres` | Runs PostgreSQL 18 and stores data in a named Docker volume. |
| `migrate` | Runs `prisma migrate deploy` once, after PostgreSQL is healthy. |
| `backend` | Runs the NestJS API after the migration job succeeds. |
| `frontend` | Runs the Vite development server serving the React application. |
| `nginx` | Exposes HTTPS on port 443 and proxies frontend/API requests. |

Only Nginx publishes a host port. The backend, frontend, and database communicate on the
internal Docker network. Nginx also proxies the WebSocket traffic for the live connection (see
[realtime.md](realtime.md)). Online gameplay is not implemented yet.
this does not mean online gameplay or a real-time backend is already implemented.

### Frontend

- **React** builds the user interface from components.
- **React Router** switches between the Home and About pages.
- **Vite** serves the application during development and bundles it for builds.
- **Tailwind CSS** supplies utility classes for styling and responsive layouts.
- **TypeScript** checks types before code is built or executed.

### Backend and database

- **Node.js** runs the JavaScript produced from TypeScript.
- **NestJS**, using Express, organizes the API into modules, controllers, and services.
- **PostgreSQL** provides persistent relational storage.
- **Prisma** supplies schema and migration tooling. There are no product models or
  migrations yet, so the migration deployment currently succeeds as a no-op.
- **Prisma Client** uses the PostgreSQL adapter and a shared connection pool
  for backend queries. The readiness check runs through that client without
  requiring any domain models.

The API exposes two distinct checks:

| Endpoint | Meaning |
| --- | --- |
| `/api/health/live` | The API process can respond: HTTP 200 with `{"status":"ok"}`. |
| `/api/health/ready` | PostgreSQL is reachable: HTTP 200 with `{"status":"ok"}`, or HTTP 503 with `{"status":"unavailable"}`. |

Environment validation rejects missing, placeholder, or malformed database settings
before startup. Diagnostics identify the setting without printing its secret value.

## 3. What each contributor sets up locally

Every contributor sets up their own checkout and development tools using the
[setup guide](./development-setup.md). You can develop on macOS, Linux, or Windows through
WSL2; delivery and evaluation are on Linux. PostgreSQL, the app services, and Nginx run
in Docker, so you do not need to install those servers directly on your machine.
On Windows, run project commands inside WSL2 rather than PowerShell or Command Prompt.

| Tool or configuration | What it does / where it belongs |
| --- | --- |
| Homebrew | Optional macOS package manager used to install development tools. Linux and WSL use their distribution's package manager. |
| Docker CLI and Compose | Build images and start the services together. Use Docker Engine on Linux; on Windows, Docker Desktop with WSL2 integration is a straightforward option. |
| Colima | Optional Docker runtime on macOS. Docker Desktop is another option; Linux uses Docker Engine and WSL can use Docker Desktop integration. |
| Node.js and npm | Run local scripts and install frontend/backend dependencies. The repository targets Node 24.23.0 via `.nvmrc` on macOS, Linux, and WSL. |
| Google Chrome | Browser used by Playwright's `chrome` channel. On Linux and WSL, install Chrome in that Linux environment for Playwright. |
| mkcert | Creates a per-developer local CA and trusted localhost certificates. Install/trust it separately on each OS environment that runs the browser tests. |
| OpenSSL, Python 3, curl | Utilities used by certificate fixtures, Compose tests, and HTTP checks; available on macOS, Linux, and WSL. |
| Nginx | The repository uses Nginx in a container; no host installation is required on macOS, Linux, or WSL. |
| PostgreSQL | Runs in a container for the normal workflow. A host installation is optional on any OS. |
| pgAdmin 4 | Optional graphical database administration tool; not part of the application or the required stack. Install it on the OS where you want to run the GUI; connect it to the container database through the opt-in, loopback-only `compose.db-tools.yaml` overlay ([setup](./development-setup.md#connecting-pgadmin-4-to-the-compose-database)). |

Run `npm ci` in your local checkout to install the repository's package dependencies
and set up Husky hooks.
The root [package manifest](../package.json) uses **npm workspaces**, so frontend and
backend share one lockfile while keeping separate dependencies and scripts.

Each contributor configures their own ignored `.env`. Nginx generates a self-signed
localhost certificate on first start if neither certificate file exists. Run mkcert
via the setup guide for trusted browser use and tests. The local CA's private key must
never be shared or committed. Node uses `--use-system-ca` during browser tests; Linux and
WSL also need an NSS database so Chrome trusts the mkcert CA. Certificate trust is
OS/environment-specific: a CA trusted in WSL is not automatically trusted by a native
Windows browser, and a CA trusted on macOS is not shared with Linux CI.

## 4. How we used GitHub Spec Kit

[GitHub Spec Kit](https://github.com/github/spec-kit) is a specification-driven
development toolkit, not a runtime dependency. It helped turn the project goals into
requirements, an implementation plan, and small tasks before writing application code.

The main workflow used was:

1. **Constitution**: establish architecture, security, quality, and contribution rules.
2. **Specify**: describe the foundation's behavior and acceptance criteria.
3. **Clarify**: resolve ambiguities in those requirements.
4. **Plan**: choose the technical approach and document the architecture.
5. **Tasks**: divide the implementation into tasks T001-T017.
6. **Analyze**: check consistency and coverage across the specification, plan, and tasks.
7. **Implement**: execute the selected tasks and validate their outcomes.

The repository also provides checklist and convergence skills for reviewing requirements
quality and identifying remaining implementation work.

| Artifact | Role |
| --- | --- |
| [Constitution](../.specify/memory/constitution.md) | Contributor-wide principles and quality gates. |
| [Specification](../specs/001-platform-foundation/spec.md) | What the foundation must do and how success is judged. |
| [Plan](../specs/001-platform-foundation/plan.md) | How the requirements map to the stack and repository structure. |
| [Research](../specs/001-platform-foundation/research.md) | Technical decisions and their rationale. |
| [Data model](../specs/001-platform-foundation/data-model.md) | Database scope and constraints for the module. |
| [Health contract](../specs/001-platform-foundation/contracts/health.md) | Expected endpoint responses. |
| [Tasks](../specs/001-platform-foundation/tasks.md) | Implementation breakdown and progress tracking. |
| [Quickstart](../specs/001-platform-foundation/quickstart.md) | Foundation-specific validation flow. |

Spec Kit commands help maintain consistency, but these are ordinary Markdown files and
can be edited directly. Related requirements, plans, and tasks should remain aligned;
constitution amendments require the governance review described in that document.
Spec Kit's optional before/after command hooks are separate from Git hooks.

## 5. How quality is checked

| Tool | Responsibility |
| --- | --- |
| ESLint | Finds code-quality issues using the shared configuration. |
| Prettier | Applies consistent formatting. |
| TypeScript compiler | Checks both workspaces and builds the backend. |
| Vitest | Runs frontend and backend tests. |
| React Testing Library, user-event, jsdom | Exercise rendering and user interactions without a full browser. |
| Supertest and NestJS testing tools | Exercise the backend through HTTP. |
| embedded-postgres | Supplies an isolated database for backend integration tests. |
| Compose integration scripts | Check startup ordering, migration failure, HTTPS certificates, exposed ports, and persistence. |
| Playwright | Exercises the real HTTPS application in Chrome, including keyboard navigation, viewport layouts, API access, and console cleanliness. |
| axe-core (`@axe-core/playwright`) | Scans the rendered pages for WCAG 2.1 A/AA accessibility violations during the Playwright run. |
| `npm audit` | Fails CI when a dependency has a known high or critical vulnerability. |
| gitleaks | Scans the full git history in CI, and optionally staged changes before each commit, for committed secrets. |
| commitlint | Validates Conventional Commit messages locally and, in CI, every pull request commit and the pull request title. |

The platform's checks have passed locally on macOS, and CI runs them on Linux, the
delivery and evaluation target. Windows/WSL setup instructions are provided, but the
environment has not been independently validated on a Windows workstation. A passing run
on one branch does not update another branch: that branch must receive the change and run
CI again. Dependabot alerts are enabled on the repository and report vulnerable
dependencies without opening automatic update pull requests.

### Git hooks versus CI

**Husky** installs the local hooks. **lint-staged** limits formatting/linting to staged
files. **commitlint** validates Conventional Commit messages.

- `pre-commit` blocks common environment/certificate filenames, runs staged checks, and,
  when gitleaks is installed, scans the staged changes for secrets. Without gitleaks it
  only warns, so the CI secret scan remains the authoritative check.
- `commit-msg` checks the commit format and rejects `Co-authored-by` trailers.
- `pre-push` blocks direct pushes to `main` and runs type checks and unit tests.

[GitHub Actions](../.github/workflows/ci.yml) runs four jobs on pushes and pull requests:
commit messages and secret scan (commitlint and gitleaks), general checks (dependency
audit, lint, formatting, types, unit tests, build, and backend integration), Compose
integration, and HTTPS Playwright tests with accessibility scans. The commit and title
linting steps run only on pull requests, and CI re-runs when a PR's title or description
is edited. Unlike local hooks, CI runs independently of a contributor's machine.

The `main` ruleset is configured to require a PR, one approval, squash merging, and all
four CI checks. GitHub reported that it was not enforced while the repository was
private on the organization's current plan; enforcement must be verified after the
planned visibility change.

## 6. Contribution workflow and next steps

The intended workflow is a module branch from `main`, task branches from that module,
and reviewed task PRs back into it. Task PRs never target `main`. The completed module
reaches `main` through a squash-merged PR whose Conventional Commit title becomes the
single commit for that module; see "Opening a pull request" in
[development-setup.md](development-setup.md) for title examples.

The foundation lets subsequent modules focus on product behavior rather than repeatedly
setting up infrastructure. Future work introduces actual product schemas, authentication,
authorization, gameplay, and social features while preserving the established tests,
HTTPS boundary, and configuration rules.

Start with [Development and Testing Setup](./development-setup.md) to reproduce the
environment, and use the module specification and task list to understand the next work.
