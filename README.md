*This project has been created as part of the 42 curriculum by joafern2, rafasant, joaomigu, fragarc2, bde-luce.*

# ft_transcendence

## Description

_TBD: project name, goal, and key features._

A game-based web platform where users can log in, add friends, play a game online, and check their game statistics.

## Instructions

### Prerequisites

- Docker with Docker Compose v2
- Node.js 24.23.0 (`nvm use`) for local npm scripts and tests
- [`mkcert`](https://github.com/FiloSottile/mkcert) for a locally trusted HTTPS certificate
- Latest stable Google Chrome for browser checks

### Run the application

```bash
cp .env.example .env        # set POSTGRES_PASSWORD; "change_me" is rejected at startup
./scripts/dev-certs.sh      # optional: trusted certificate (otherwise a self-signed one is created)
docker compose up --build
```

Then open https://localhost. Nginx is the only published service and serves HTTPS only.
`.env` and the certificates are git-ignored; never commit them.

Check the backend:

```bash
curl --fail https://localhost/api/health/live    # process is running
curl --fail https://localhost/api/health/ready   # database is reachable
```

Stop with `docker compose down`. Do not add `--volumes` unless you want to delete the
local database.

### Develop and test

```bash
npm ci
npm run dev                  # API + frontend with live reload (needs a reachable PostgreSQL)
npm run lint && npm run typecheck && npm test
npm run test:integration     # backend HTTP tests, then the Compose scripts (needs Docker)
npm run test:e2e             # Playwright against https://localhost (needs the stack running)
```

New to the project? [docs/development-setup.md](docs/development-setup.md) lists every tool to install and
configure. See `specs/001-platform-foundation/quickstart.md` for the full validation guide.
For an explanation of the work completed, architecture, and tools, see
[Project Overview](docs/project-overview.md).

## Team Information

| Login | Role | Responsibilities |
|---|---|---|
| fragarc2 | Product Owner | Decides what gets built, keeps the backlog, accepts finished work |
| joafern2 | Project Manager | Runs meetings, tracks deadlines, clears blockers |
| rafasant | Tech Lead | Picks the stack, designs the architecture, reviews critical code |
| joaomigu | Developer | _TBD_ |
| bde-luce | Developer | _TBD_ |

## Project Management

- **Task board:** GitHub Projects / Issues
- **Communication:** Discord
- **Meetings:** weekly sync
- **Git workflow:** one branch per module from `main`; task branches from the module branch merge back through pull requests; the finished module is squash-merged into `main` (one commit per module) with at least 1 approval. No direct pushes to `main`; Conventional Commits

## Technical Stack

_TBD: final choices and the reasons for them._

- **Frontend:** React, Vite, Tailwind CSS
- **Backend:** NestJS (TypeScript)
- **Database:** PostgreSQL
- **Infrastructure:** Nginx (HTTPS) and Docker Compose

## Database Schema

Prisma models and committed migrations define the PostgreSQL schema. Compose
applies pending migrations before the backend starts.

| Table | Purpose and relationships |
| --- | --- |
| `app_user` | A user has a generated UUID as its sole primary key. Usernames and emails are unique regardless of case. Each user references one profile picture and one theme. |
| `profile_pic` | Stores paths for the developer-maintained avatar library. |
| `theme` | Stores theme keys. At most one theme is marked as the default. |

Users can choose only from the provided avatar library; they cannot upload
their own pictures. If no picture or theme is supplied, PostgreSQL picks a
library picture at random and selects the default theme (`basic`). The
migration supplies both defaults. Login and account deletion are separate work.

See the [Prisma schema](backend/prisma/schema.prisma) and
[migration guide](backend/prisma/README.md).

## Features List

_TBD: each feature, who worked on it, and what it does._

## Modules

_TBD: each chosen module, its points, the reason for choosing it, how it was built, and who built it._

## Individual Contributions

_TBD_

## Resources

_TBD: references (documentation, tutorials, articles)._

### AI usage

GitHub Copilot assisted with project governance, Spec Kit configuration, the Platform
Foundation specification, technical research, implementation planning, and task
generation and refinement. It also generated the initial foundation implementation:
the npm workspaces, the React/Vite and NestJS scaffolds, lint, format and test tooling,
environment validation, Prisma and database connectivity, the health endpoints, the
Nginx and Docker Compose configuration, and their tests. Copilot also assisted with the
Prisma Client integration, the proposed database design, the initial user schema
migration, and the migration guide.
Contributors remain responsible for reviewing, understanding, and verifying AI-assisted
work before submitting it, and for updating this disclosure as AI use evolves.
