# Project brief

ft_transcendence (subject v21.2) is a 4–5 person full-stack web app of our own choosing: we must meet a fixed mandatory core, then earn 14 points from modules. Pong is no longer required.

## Mandatory core — missing any item means rejection

| Area | Requirement |
| --- | --- |
| Architecture | Frontend, backend and database; database schema with clear relations |
| Deployment | Docker/Podman, starts with one command |
| Transport | HTTPS for every connection to the backend (internal container traffic may be plain) |
| Secrets | Git-ignored `.env` plus a committed `.env.example` |
| Browser | Latest Chrome, zero JS warnings or errors in the console |
| Auth | Email + password sign-up and login, passwords hashed and salted |
| Validation | Every form validated on frontend and backend |
| UI | Responsive and accessible, built with a CSS framework |
| Multi-user | Many users at once, no race conditions, real-time updates where relevant |
| Legal pages | Privacy Policy and Terms of Service with real content, linked (e.g. footer) |
| Git | Meaningful commits from every member, fair split of work |

At evaluation every member must explain the whole project and their part, and may be asked to make a small live code change. AI use is allowed only for code we fully understand, and the README must say how we used it.

## Scoring

- 14 points required: Major module = 2, Minor = 1.
- A broken or incomplete module scores 0, so aim for 17–19.
- Bonus counts only after 14 are validated, capped at +5.
- Dependencies: every gaming module and Game stats need a game; Advanced chat needs basic chat; SSR excludes ICP blockchain.

## Cheap points — they overlap with mandatory work

| Module | Type | Pts |
| --- | --- | --- |
| Frontend + backend framework | Major | 2 |
| Standard user management | Major | 2 |
| User interaction (chat, profiles, friends) | Major | 2 |
| Real-time / WebSockets | Major | 2 |
| ORM | Minor | 1 |
| OAuth 2.0 (42) | Minor | 1 |
| **Total** |  | **10** |

## Two directions that work

| Direction | Add on top of the 10 | Total |
| --- | --- | --- |
| A. Game-based | Web game (2), Remote players (2), AI opponent (2), Tournament (1), Game stats (1), 2FA (1) | 19 |
| B. Non-game (workspace, forum, LMS…) | Organization system (2), Advanced permissions (2), Notifications (1), File upload (1), Advanced search (1) | 17 |

Avoid unless someone really wants to learn them: WAF/ModSecurity + Vault, ELK, Prometheus/Grafana, blockchain, full WCAG 2.1 AA. They are infrastructure-heavy and fragile at evaluation.

## Roles

With 5 people: a dedicated Product Owner, PM / Scrum Master and Tech Lead, plus 2 developers. Everyone writes code; the role is an extra hat. Roles go in the README. Rule of thumb: the PO decides what and why, the Tech Lead decides how, the PM handles when and who.

| Role | Decides | Responsibilities | Good fit |
| --- | --- | --- | --- |
| Product Owner (PO) | What gets built and why | Owns the vision; keeps the backlog covering the mandatory list and 14+ points; sets priorities; tests and accepts finished work against the subject; presents the product at evaluation | Detail-oriented, cares about UX; often also owns the README and legal pages |
| PM / Scrum Master | When and who | Runs the weekly sync; tracks progress and deadlines; clears blockers between people; flags failing modules early; keeps the board and chat alive | Organised, good at following up |
| Tech Lead / Architect | How it's built | Picks the stack; designs the architecture, DB schema and Docker layout; sets code rules (structure, linting, branches); reviews critical code; unblocks technical problems | Most experienced, or most motivated to learn the whole system |

---

# ft_transcendence — Kickoff Meeting Checklist

_Last updated: Nov 26, 2026 (after the kickoff meeting)_

Work through the six blocks in order; each depends on the one before. Budget about 2 hours, and if the idea isn't settled, stop and book a second meeting.

## Before the meeting (everyone)

- [x] Read the subject: the mandatory part and the module list
- [x] Bring 1–2 project ideas
- [x] Note what you already know: languages, frameworks, Docker, SQL, git
- [x] Note what you want to learn
- [x] Note how many hours a week you can give

## Block 1 — Team (~20 min)

Everyone codes; the roles are extra hats. With 5 people the subject expects a dedicated PO, PM and Tech Lead plus 2 developers.

| Member (intra) | GitHub | Knows already | Wants to learn | Hours / week | Role |
| --- | --- | --- | --- | --- | --- |
| joafern2 | joafern22 | N/A | N/A | 20 | PM |
| rafasant | shishudy | C# / Typescript / Angular | Ruby on Rails | 20 | TL |
| joaomigu | joao-luizi | C# / JavaScript | N/A | 15 | Dev |
| fragarc2 | BigBagsty | nextJS | N/A | 20 | PO |
| bde-luce | bde-luce | Python | N/A | 10 | Dev |

- [x] Skills and availability round done (table filled)
- [x] Product Owner chosen — decides what gets built, keeps the backlog, accepts finished work
- [x] PM / Scrum Master chosen — runs meetings, tracks deadlines, clears blockers
- [x] Tech Lead chosen — picks the stack, designs the architecture, reviews critical code
- [x] Team commitments agreed: hours per week, reply time on chat, what happens if someone falls behind

## Block 2 — Product (~30 min)

Pitch the ideas, vote, and pick something everyone is motivated by.

- [x] Project idea chosen

  Idea: Game
- [x] Game-based or not decided (this opens or closes the gaming modules)

  Answer: Game based
- [x] Core user story written in one sentence

  “Users can login, add friends, play a game online, check game statistics”
- [x] First-version scope agreed: the smallest app that meets the mandatory part
- [x] Mandatory requirements checked against the idea:
  - [x] Frontend + backend + database
  - [x] Email/password sign-up and login (hashed, salted)
  - [x] Multiple users at once, with real-time updates where relevant
  - [x] Frontend and backend validation on every form
  - [x] Privacy Policy and Terms of Service pages with real content
  - [x] Responsive UI with a CSS framework

## Block 3 — Modules (~30 min)

You need 14 points (Major = 2, Minor = 1). Aim for 17–19, because a broken module scores 0 and bonus is capped at +5. The first six rows overlap with mandatory work and are worth 10 points.

> **Provisional:** modules marked *yes* are the current plan, not a commitment. Any of them can be dropped later, as long as the total stays at 14 or more.

| Module | Type | Pts | Needs first | Keep? |
| --- | --- | --- | --- | --- |
| Frontend + backend framework | Major | 2 | — | yes |
| ORM | Minor | 1 | — | yes |
| Standard user management | Major | 2 | — | yes |
| User interaction (chat, profiles, friends) | Major | 2 | — | yes |
| Real-time / WebSockets | Major | 2 | — | yes |
| OAuth 2.0 (42) | Minor | 1 | — | yes |
| Public API | Major | 2 | — | yes |
| Notification System | Minor | 1 | — | yes |
| Server Side Rendering | Minor | 1 | — | maybe |
| Custom Design System | Minor | 1 | — | yes |
| Advanced search | Minor | 1 | — | yes |
| Support for multiple languages | Minor | 1 | — | maybe |
| Support for different browsers | Minor | 1 | — | maybe |
| Game statistics & Game history | Minor | 1 | Game | yes |
| User activity analitics | Minor | 1 | — | yes |
| AI Opponents | Major | 2 | Game | maybe |
| Content moderation AI | Minor | 1 | — | maybe |
| Implement WAF/ModSecurity | Major | 2 | — | maybe |
| Implement a web game | Major | 2 | — | yes |
| Remote players | Major | 2 | Game | yes |
| Multiplayer game | Major | 2 | Game | yes |
| Game customization | Minor | 1 | Game | maybe |
| Spectator mode | Minor | 1 | Game | yes |
| **Total (yes)** | — | 24 | — | — |

**Profile pictures:** The team provides an avatar library. Users get a default
from the library and can change it by selecting another provided picture.
Custom profile-picture uploads are out of scope. Verify this scope against the
evaluation requirements before counting points for standard user management.

- [x] Module list agreed, total between 17 and 19
- [x] Dependencies checked (gaming modules and Game stats need a game; Advanced chat needs basic chat; SSR excludes ICP)
- [x] Modules ruled out written down so nobody drifts into them

  Ruled out:
- [x] Priority order agreed: mandatory → cheap modules → product modules → bonus

## Block 4 — Tech stack (~20 min, Tech Lead leads)

Chosen stack: TypeScript across the frontend and backend, with a React SPA and a modular NestJS backend. This builds on the team's JavaScript/TypeScript experience and avoids introducing extra languages or infrastructure without a concrete need.

| Layer | Options | Choice |
| --- | --- | --- |
| Language | TypeScript everywhere (recommended) / mixed | TypeScript frontend and backend |
| Frontend framework | React / Vue / Svelte | React + Vite (SPA) |
| Routing | React Router / framework routing | React Router |
| CSS framework | Tailwind / MUI / Bootstrap | Tailwind CSS; do not mix with Bootstrap |
| Backend framework | NestJS / Fastify / Django | NestJS with the default Express adapter |
| Database | PostgreSQL / MariaDB / other | PostgreSQL |
| ORM | Prisma / TypeORM / Django ORM | Prisma, including schema migrations |
| Real-time | Socket.IO / native WebSockets | Socket.IO for chat, matchmaking and gameplay |
| Game rendering | Canvas 2D / game engine | Canvas 2D for a simple 2D game; revisit once the game is defined |
| Authentication | Sessions / token-based auth | PostgreSQL-backed server sessions; Argon2id password hashing; backend-managed 42 OAuth |
| Reverse proxy + HTTPS | Nginx / Caddy | Nginx, including WebSocket proxying |
| Containers | Docker Compose / Podman Compose | Docker Compose: Nginx, backend and database; frontend assets served by Nginx |
| Testing | Unit / integration / browser tests | Vitest for frontend and game rules; NestJS backend integration tests; Playwright for browser flows |
| Code quality | ESLint + Prettier | Shared ESLint and Prettier configuration |

- [x] Every row has a choice
- [x] Everyone agrees to learn the parts of the stack they don't know

### Architecture and implementation decisions

- **One backend, not microservices:** organize NestJS into auth, users, friendships, chat, matchmaking, games, statistics and notifications modules. Do not add Redis, a message broker or Kubernetes without a demonstrated need.
- **One public origin:** the browser connects to Nginx over HTTPS/WSS. Nginx serves the compiled React assets and proxies `/api` and `/socket.io` to NestJS. NestJS connects to PostgreSQL over the internal container network. A separate frontend runtime container is not required in production.
- **Server-authoritative gameplay:** clients send inputs, not trusted positions or scores. The backend runs the game rules and broadcasts state; the frontend renders and interpolates updates. Keep game rules independent of NestJS and Socket.IO so they can be unit-tested.
- **Reliable game lifecycle:** explicitly handle disconnects, reconnects and duplicate result submissions. Persist completed match results rather than every frame, using database constraints and transactions where needed. Socket.IO does not solve synchronization or race conditions automatically.
- **Authentication and authorization:** use Secure, HttpOnly, SameSite session cookies with appropriate CSRF protection and origin checks. Password login and 42 OAuth create the same application session. Authenticate and authorize WebSocket events as well as HTTP requests.
- **Validation:** validate frontend forms and enforce backend DTO validation with NestJS validation pipes. Never rely on frontend validation alone.
- **UI consistency:** build reusable components and design tokens on top of Tailwind. Using Tailwind alone does not establish completion of the Custom Design System module.
- **Scope:** skip Next.js/SSR initially. Revisit only if the SSR module is deliberately prioritized; the stack itself does not guarantee module points.
- **Verification:** cover game rules with unit tests, API/database behavior with integration tests, and critical login-to-game flows with browser tests.

## Block 5 — Ownership (~15 min)

Every person needs real backend work and visible features: the git history and the README's contribution section are graded.

> **Pending:** not decided at the kickoff. Águas (PM) will propose owners and reviewers this week, for review at the next meeting on 02/12/2026.

| Area / module | Owner | Backup reviewer |
| --- | --- | --- |
| Skeleton (week 1): Docker, HTTPS, DB connection + Frontend + backend framework, ORM |  |  |
| Auth: Standard user management, OAuth 2.0 (42) |  |  |
| Frontend shell: Custom Design System |  |  |
| Real-time / WebSockets, User interaction (chat, profiles, friends), Notification System |  |  |
| Core game: Implement a web game, Remote players, Multiplayer game |  |  |
| Game extras: Game statistics & history, Spectator mode |  |  |
| Data: Public API, Advanced search, User activity analitics |  |  |
| README, Privacy Policy, Terms of Service |  |  |

- [ ] Every row has an owner and a backup reviewer
- [ ] Each member owns at least one backend piece and one visible feature

## Block 6 — Ways of working (~15 min, PM leads)

| Decision | Options | Choice |
| --- | --- | --- |
| Task board | GitHub Projects/Issues (recommended) / Trello / Notion | GitHub Projects |
| Team chat | Discord / Slack | Discord |
| Meeting rhythm | e.g. weekly sync, fixed day and time | weekly |
| Git workflow | Feature branches + PRs into main; no direct pushes | yes |
| Review rule | ≥1 approval per PR; | yes |
| Commit messages | Conventional Commits (feat:, fix:, docs:) | yes |
| Code style | ESLint + Prettier, shared config | ESLint + Prettier, shared config |
| AI-use policy | 42 guidelines | yes |

**Milestones**

| Milestone | Target date |
| --- | --- |
| Skeleton running (one command, HTTPS, DB) | 10/12/2026 |
| Mandatory part done (14 points) | 25/02/2027 |
| Bonus modules + README final | 25/02/2027 |
| Final deadline | 25/04/2027 |

- [x] Every decision above has a choice
- [x] Every milestone has a date

## Leave the meeting with

- [x] Roles written down (Block 1 table)
- [x] Project idea in one sentence
- [x] Module list and point total
- [x] Stack chosen
- [ ] An owner for each area
- [x] Task board and chat channel created, everyone invited
- [ ] Git repo created, everyone has push access
- [x] Week-1 tasks assigned (skeleton first)
- [x] Next meeting date set

  Next meeting: 02/12/2026

## Week 1 tasks

| Task | Owner |
| --- | --- |
| Create Repository | Águas |
| Finish stack | Rafael |
| Atribute Ownership | Águas |
| Setup group dashboard | Águas / Rafa / Francisco |
| Build context files for AI use | Águas |
