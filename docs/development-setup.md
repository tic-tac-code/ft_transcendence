# Development and Testing Setup

Everything needed to run, develop and test ft_transcendence from a clean machine. The
project is developed on macOS, Linux, and Windows through WSL2, and is delivered and
evaluated on Linux. Use the OS-specific notes below; on Windows, run project commands
inside WSL rather than a native Windows shell.

## 1. What you need

Every contributor needs to complete this setup on the machine or WSL2 environment they
work in. Follow the install steps for your OS, then install the project dependencies,
create your own `.env` and trusted localhost certificates, and verify the app locally.
GitHub Actions runs checks separately; it does not set up your machine.

| Tool                   | Why                                                           | Version            |
| ---------------------- | ------------------------------------------------------------- | ------------------ |
| Git                    | Clones the repository and runs the local contribution hooks  | any recent         |
| Node.js + npm          | Local scripts, unit/integration tests, Playwright             | 24.23.0 (`.nvmrc`) |
| Docker + Compose v2    | Runs PostgreSQL, backend, frontend and Nginx                  | Docker 29, Compose 5 |
| mkcert                 | Locally trusted HTTPS certificate for `https://localhost`     | any recent         |
| Google Chrome          | Playwright runs against the `chrome` channel                  | latest             |
| openssl, Python 3, curl | Used by the Compose test scripts; available on Linux/WSL/macOS | any                |

Nginx does **not** need to be installed on the host: it runs in a container. PostgreSQL
also runs in Docker for the normal workflow. These instructions were exercised on macOS
and Linux CI; the Windows instructions use WSL2 and Docker Desktop's WSL integration.

For an explanation of the architecture, completed work, and development tools, see
[Project Overview](./project-overview.md).

## 2. Install the tools

### macOS

1. Install [Homebrew](https://brew.sh) if you don't have it, then add it to your PATH.
   Apple silicon:

   ```sh
   eval "$(/opt/homebrew/bin/brew shellenv zsh)"   # also add this line to ~/.zprofile
   ```

   Intel Macs use `/usr/local/bin/brew` instead of `/opt/homebrew/bin/brew`.

2. Install the tools. Colima is a lightweight Docker runtime; Docker Desktop is an
   alternative (then skip `colima` and its startup step).

   ```sh
   brew install mkcert docker docker-compose colima
   brew install --cask google-chrome
   ```

3. If using the Homebrew Docker CLI, register the Compose plugin by putting this in
   `~/.docker/config.json` (merge with any existing content; Intel Homebrew commonly
   uses `/usr/local/lib/docker/cli-plugins`):

   ```json
   { "cliPluginsExtraDirs": ["/opt/homebrew/lib/docker/cli-plugins"] }
   ```

4. Start the Docker runtime and check it:

   ```sh
   colima start
   docker info && docker compose version
   ```

   Colima does not start automatically after a reboot; run `colima start` again
   (or `brew services start colima`).

### Linux

Install Node.js 24.23.0, Docker Engine with the Compose plugin, `mkcert`, Google Chrome,
`libnss3-tools`, OpenSSL, Python 3, and curl using your distribution's packages or the
vendors' instructions. On Debian/Ubuntu, the browser certificate utility package is
`libnss3-tools`.

On a fresh Linux machine, create Chrome's NSS certificate database before running
`./scripts/dev-certs.sh`, so mkcert can install its CA into the system and Chrome trust
stores:

```sh
mkdir -p "$HOME/.pki/nssdb"
if [ ! -f "$HOME/.pki/nssdb/cert9.db" ]; then
  certutil -N --empty-password -d "sql:$HOME/.pki/nssdb"
fi
```

For the CI runner, the workflow installs and initializes these dependencies itself.

### Windows (WSL2)

Use a Linux distribution such as Ubuntu under WSL2; the project scripts and Docker
workflow target a Linux shell. Install WSL2 and [VS Code's WSL extension](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-wsl),
then open the repository from inside WSL (for example, keep it under `~/src/` rather than
`/mnt/c/` for better filesystem performance).

Recommended Docker setup:

1. Install Docker Desktop for Windows and enable its WSL2 engine.
2. In Docker Desktop settings, enable WSL integration for the Linux distribution you use.
3. From the WSL terminal, verify `docker info` and `docker compose version`. Do not install
   a second Docker daemon inside WSL when using Docker Desktop integration.
4. Inside WSL, install Node.js 24.23.0, mkcert, Google Chrome for Linux, `libnss3-tools`,
   OpenSSL, Python 3, and curl using the Linux instructions above. WSLg can display Linux
   GUI applications such as Chrome; use that Chrome for the Playwright `chrome` channel.
5. Initialize `$HOME/.pki/nssdb` as shown in the Linux section before generating the
   development certificate.

Run all `npm`, `docker`, `mkcert`, and `./scripts/...` commands from the WSL terminal.
WSL2 forwards localhost ports, so the app should be available at `https://localhost`.
Use certificates generated and trusted inside WSL for the Linux Chrome tests. A native
Windows browser has a separate certificate trust store; it may report the WSL-issued
development certificate as untrusted.

## 3. Configure the project

```sh
git clone git@github.com:tic-tac-code/ft_transcendence.git
cd ft_transcendence
```

Switch to your working branch before continuing. Use Node.js 24.23.0 on whichever OS
you develop on. If you use [nvm](https://github.com/nvm-sh/nvm), run
`nvm install && nvm use` from the repository root to read `.nvmrc`. Then run:

```sh
npm ci                          # install all workspace dependencies
cp .env.example .env            # then edit .env
```

In `.env`, set `POSTGRES_USER`, `POSTGRES_PASSWORD` and `POSTGRES_DB`. Values that are
empty or left as `change_me` are rejected at backend startup. `.env` is git-ignored: never
commit it. The authentication and OAuth variables are not needed yet.

Create the trusted local certificate (this prompts for your password once, to add the
mkcert development CA to the system trust store):

```sh
./scripts/dev-certs.sh
```

It writes `nginx/certs/localhost.pem` and `nginx/certs/localhost-key.pem`, both git-ignored.
If you skip this, Nginx creates a self-signed certificate in `nginx/certs/` on first start, so
`docker compose up --build` still works; the browser warns about it and the Playwright tests
need the trusted one. To switch later, run the script and restart Nginx
(`docker compose restart nginx`).

## 4. Run the application

```sh
docker compose up --build       # first run builds the images
```

Open <https://localhost>. Health endpoints:

```sh
curl https://localhost/api/health/live     # {"status":"ok"}
curl https://localhost/api/health/ready    # {"status":"ok"} once PostgreSQL is reachable
```

For the self-signed fallback, add `--cacert nginx/certs/localhost.pem` to each `curl`
command to trust just that certificate for the request.

Only Nginx publishes a host port (443). PostgreSQL data lives in a named Docker volume and
survives restarts; `docker compose down -v` deletes it. To browse the database with
pgAdmin 4, see [section 9](#connecting-pgadmin-4-to-the-compose-database).

For live-reload development without containers, use `npm run dev` (needs a PostgreSQL
instance matching your `.env` with `POSTGRES_HOST=localhost`).

## 5. Run the checks

| Command                    | What it covers                                                  | Needs Docker? |
| -------------------------- | --------------------------------------------------------------- | ------------- |
| `npm run lint`             | ESLint                                                          | no            |
| `npm run format:check`     | Prettier                                                        | no            |
| `npm run typecheck`        | TypeScript, both workspaces                                     | no            |
| `npm test`                 | Frontend and backend unit tests                                 | no            |
| `npm run build`            | Type-check and build both workspaces                            | no            |
| `npm run test:integration` | Backend HTTP tests (embedded PostgreSQL), then Compose scripts  | yes           |
| `npm run test:e2e`         | Playwright browser flow against `https://localhost`             | yes, stack running |
| `npm audit --audit-level=high` | Known high/critical vulnerabilities in dependencies         | no            |

Notes:

- The backend integration tests download an embedded PostgreSQL on first run.
- The Compose scripts (`tests/integration/*.sh`) use isolated projects, ports and volumes,
  so they do not touch your running stack or its data. They need no `.env` or certificates
  and verify that an empty, writable certificate directory supports first-start HTTPS.
- `npm run test:e2e` expects the stack to be running (`docker compose up --build`) and the
  mkcert CA installed (section 3). It uses `NODE_OPTIONS=--use-system-ca` so Node trusts
  that CA. Reports go to `playwright-report/` and `test-results/` (git-ignored). It also
  runs [axe](https://github.com/dequelabs/axe-core) accessibility scans (WCAG 2.1 A/AA) on
  each page; any detected violation fails the test with the rule ID.
- `npm audit` failures usually come from a transitive dependency. Prefer upgrading the
  direct dependency; if no fixed release exists yet, pin the patched version under
  `overrides` in the root `package.json` (as done for Prisma's `effect` dependency) and
  verify the affected tool still works.
- Prisma 7.10.1 pins a `mysql2` version affected by
  [GHSA-f763-mv98-7rv9](https://github.com/advisories/GHSA-f763-mv98-7rv9).
  The root override pins the patched driver for that Prisma version without changing
  the app's PostgreSQL adapter. Remove the override when upgrading to a Prisma release
  that already includes a patched driver.

## 6. Git hooks and CI

`npm ci` installs [Husky](https://typicode.github.io/husky/) git hooks automatically (the
`prepare` script). They are a fast local safety net, not the enforcement:

| Hook         | What it does                                                                              |
| ------------ | ----------------------------------------------------------------------------------------- |
| `pre-commit` | Refuses `.env`, `*.pem`, `*.key`, `*.crt`; scans staged content with gitleaks (if installed); runs ESLint and Prettier on staged files |
| `commit-msg` | Enforces Conventional Commits (commitlint) and rejects `Co-authored-by` trailers          |
| `pre-push`   | Refuses pushes to `main`; runs `npm run typecheck` and `npm test`                         |

[gitleaks](https://github.com/gitleaks/gitleaks) detects secrets (API keys, tokens,
private keys) inside file contents, which the filename check cannot. Installing it is
recommended but optional; without it the hook prints a warning and CI still scans:

- macOS: `brew install gitleaks`
- Linux / WSL2: download the `linux_x64` archive from the
  [gitleaks releases](https://github.com/gitleaks/gitleaks/releases), extract it, and
  move the `gitleaks` binary onto your `PATH` (e.g. `/usr/local/bin`).

If it reports a false positive, do not bypass the hook; ask a reviewer and, if agreed, add
an allowlist entry in a `.gitleaks.toml`. A real secret that reached a commit must be
rotated, not just deleted.

If hooks do not run after cloning, run `npm run prepare`. Do not bypass them with
`--no-verify`: CI (`.github/workflows/ci.yml`) re-checks everything on every pull request,
including when its title or description is edited:

| CI job                                              | What it checks                                                                                       |
| --------------------------------------------------- | ---------------------------------------------------------------------------------------------------- |
| Commit messages and secret scan                     | commitlint on every PR commit and on the PR title (the squash-merge message), no `Co-authored-by` trailers, gitleaks over the git history |
| Lint, types, unit and backend integration tests     | `npm audit --audit-level=high`, lint, format, types, unit tests, build, backend integration tests      |
| Compose integration scripts                         | Startup ordering, migration failure, certificates, published ports, persistence                       |
| Playwright smoke test over HTTPS                    | Browser flow, keyboard navigation, layouts, axe accessibility scans, API through Nginx                |

Commit body lines over 100 characters only produce a warning; header rules are errors.
A newly published advisory can make `npm audit` fail on a PR that did not change
dependencies; fix it as described in section 5 rather than ignoring it. Repository
admins should also enable **Dependabot alerts** (Settings → Advanced Security, called "Code security" on some plans) so new
advisories are reported between pull requests; automatic Dependabot update PRs are not
used, because PRs into `main` must come from module branches.
Maintainers should additionally enable branch protection on `main` (pull request required,
1 approval, required CI checks, squash merging only).

## 7. Troubleshooting

| Symptom                                                    | Cause and fix                                                                                          |
| ---------------------------------------------------------- | ------------------------------------------------------------------------------------------------------ |
| `Cannot connect to the Docker daemon`                      | Docker runtime not running: `colima start` (or start Docker Desktop).                                  |
| `docker: unknown command: docker compose`                  | Install/enable the Compose plugin for your OS; on macOS with Homebrew see step 3 above.                |
| Nginx restarts with `cannot load certificate`              | A file in `nginx/certs/` is invalid: delete both `.pem` files to get a self-signed one, or run `./scripts/dev-certs.sh`. |
| Browser or Playwright reports an untrusted certificate     | Run `mkcert -install` again; restart the browser. For Node, use `--use-system-ca` (already in the script). |
| Backend exits at startup naming a setting                  | `.env` is missing a value or still has `change_me`.                                                    |
| Port 443 already in use                                    | Stop whatever uses it (another web server or stack) before `docker compose up`.                        |
| Compose test: Nginx cannot find certificate fixtures (macOS) | The Colima VM only shares your home directory. Use `npm run test:integration`, which sets `TMPDIR` under `$HOME`; if running a script directly, export `TMPDIR` to a folder inside `$HOME`. |
| Docker commands fail in WSL2                                | Start Docker Desktop and enable WSL integration for the active distribution.                           |
| Chrome in WSL reports an untrusted certificate              | Install `libnss3-tools`, initialize WSL's NSS database, then rerun `./scripts/dev-certs.sh`.            |
| `EBADENGINE` warnings from npm                             | Your Node differs from `.nvmrc`; switch with `nvm use`.                                                |
| Stale frontend after editing files                         | The frontend image copies sources at build time; rebuild with `docker compose up --build`.             |

## 8. Contributing workflow (summary)

Work on a task branch named `<module-branch>-Txxx-<slug>`, open a pull request into the
module branch, and never commit directly to `main`. Do not add `Co-authored-by` or AI
attribution trailers to commits. See [README.md](../README.md) and the Constitution in
`.specify/memory/constitution.md` for the full rules.

### Opening a pull request

- **Target branch:** a task branch always targets its module branch (for example
  `001-platform-foundation`). Only the module branch opens a pull request into `main`, and
  that one is squash-merged once the module is complete.
- **Title:** CI lints the title with commitlint, because a squash merge uses it as the
  commit message. Use `<type>: <summary>` in lower case, without a trailing period:
  - Task PR: `docs: describe the new quality gates in the project overview (T020)`
  - Module PR into `main`: `feat: implement platform foundation module`
- **Replace generated titles:** GitHub and GitKraken pre-fill the title from the branch
  name (for example `001 platform foundation t020 ...`), which fails the check. Rewrite it
  before creating the PR.
- **Description:** fill in the template's _What_ and _How to test_ sections, including the
  commands you ran and their results, and tick only the checklist items that apply.
- **Fixing a failed title check:** edit the title; CI re-runs automatically on the edit.
  The **Re-run jobs** button reuses the old title, so it does not help here.

## 9. Optional database tools, VS Code extensions, and Spec Kit

### PostgreSQL and pgAdmin 4

- [PostgreSQL downloads](https://www.postgresql.org/download/) provide platform-specific
  installers. Some installers bundle pgAdmin; otherwise use
  [pgAdmin 4 downloads](https://www.pgadmin.org/download/).
- PostgreSQL is the database server; pgAdmin 4 is a graphical tool for browsing databases,
  running SQL, and administering the server.
- A host PostgreSQL installation is useful for `npm run dev` outside Docker, but is
  **not required** for the Compose workflow. pgAdmin is optional and is not installed
  by the project's scripts.
- By default the Compose database does not publish any host port. For a quick terminal
  session, no port is needed: `docker compose exec postgres psql -U <POSTGRES_USER> -d
  <POSTGRES_DB>`.

### Connecting pgAdmin 4 to the Compose database

pgAdmin runs on your machine, outside the Docker network, so it can only reach the
container if PostgreSQL publishes a host port. The opt-in
[`compose.db-tools.yaml`](../compose.db-tools.yaml) overlay does that, bound to
`127.0.0.1` only, so the database is never reachable from other machines. The default
`docker compose up` (which is what CI, the tests, and the evaluation use) is unchanged.

1. Start the stack with the overlay (add `--build` as usual when sources changed):

   ```sh
   docker compose -f compose.yaml -f compose.db-tools.yaml up -d
   docker compose ps postgres      # PORTS shows 127.0.0.1:5432->5432/tcp
   ```

   If a host PostgreSQL already uses port 5432, set another port in `.env`, e.g.
   `POSTGRES_HOST_PORT=5433`, and use that port below.

2. In pgAdmin 4: **Object Explorer → right-click Servers → Register → Server…**

   | Tab        | Field                 | Value                                              |
   | ---------- | --------------------- | -------------------------------------------------- |
   | General    | Name                  | `ft_transcendence (local)` (any label)             |
   | Connection | Host name/address     | `127.0.0.1`                                        |
   | Connection | Port                  | `5432` (or your `POSTGRES_HOST_PORT`)              |
   | Connection | Maintenance database  | value of `POSTGRES_DB` in your `.env`              |
   | Connection | Username              | value of `POSTGRES_USER` in your `.env`            |
   | Connection | Password              | value of `POSTGRES_PASSWORD` in your `.env`        |
   | Parameters | SSL mode              | `prefer` (traffic never leaves your machine)        |

   Only tick **Save password?** if your OS account is private to you; pgAdmin stores it
   in its own configuration, outside the repository.

3. Expand **Databases → `<POSTGRES_DB>` → Schemas → public → Tables**. Once the migration
   service succeeds, this includes the [application tables](../README.md#database-schema)
   and Prisma's `_prisma_migrations` history.

4. To close the port again, restart without the overlay:
   `docker compose up -d` (Compose removes the published port from the container).

Per-OS notes:

- **macOS (Colima)**: Colima forwards published ports to the Mac, so a pgAdmin installed
  on macOS connects to `127.0.0.1` as above.
- **Linux**: works as above with native Docker.
- **Windows (WSL2)**: with Docker Desktop, ports published by containers are reachable
  from Windows at `127.0.0.1`, so pgAdmin for Windows connects as above. A pgAdmin
  installed inside WSL also works. If the connection is refused from Windows, run the
  same `docker compose ps` check from WSL and confirm Docker Desktop's WSL integration is on.

**Viewing versus changing the schema.** Use pgAdmin freely to inspect tables, run queries,
and edit *data* in your local database. Do **not** make lasting *schema* changes (tables,
columns, indexes, constraints) through pgAdmin: every other contributor, CI, and the
evaluation environment build the database only from the Prisma migrations, so manual
changes would exist on your machine alone and cause migration drift. Follow the
[Prisma migration guide](../backend/prisma/README.md) to create and verify migrations.
Prototype in pgAdmin if useful, then reset with `docker compose down -v` (this deletes
your local data) and re-apply the migrations.

### Recommended VS Code extensions

These are editor conveniences, not prerequisites for building or testing:

| Extension | Purpose |
| --- | --- |
| [TypeScript Native Preview](https://marketplace.visualstudio.com/items?itemName=TypeScriptTeam.native-preview) | Experimental native TypeScript tooling. Optional; it does not replace the project's pinned TypeScript compiler or CI checks. |
| [Pretty TypeScript Errors](https://marketplace.visualstudio.com/items?itemName=yoavbls.pretty-ts-errors) | Makes TypeScript diagnostics easier to read. |
| [Prettier](https://marketplace.visualstudio.com/items?itemName=esbenp.prettier-vscode) | Formats code using the repository's Prettier configuration. |
| [Material Icon Theme](https://marketplace.visualstudio.com/items?itemName=PKief.material-icon-theme) | Adds recognizable file and folder icons. |
| [GitLens](https://marketplace.visualstudio.com/items?itemName=eamodio.gitlens) | Helps inspect Git history, blame, and changes. |

### GitHub Spec Kit

[GitHub Spec Kit](https://github.com/github/spec-kit) supports the specification,
planning, and task workflow used in this repository. It is not needed to run the app.
The project includes its templates, scripts, and agent skills; see
[Project Overview](./project-overview.md#4-how-we-used-github-spec-kit) for their roles,
and the upstream documentation for installation and usage.
