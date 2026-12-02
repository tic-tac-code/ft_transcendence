# Development and Testing Setup

Everything needed to run, develop and test ft_transcendence from a clean machine. The
commands below were validated on macOS (Apple silicon) with Homebrew and Colima; Linux
notes are given where they differ.

## 1. What you need

| Tool                      | Why                                                            | Version            |
| ------------------------- | -------------------------------------------------------------- | ------------------ |
| Node.js + npm             | Local scripts, unit/integration tests, Playwright              | 24.23.0 (`.nvmrc`) |
| Docker + Compose v2       | Runs PostgreSQL, backend, frontend and Nginx                   | Docker 29, Compose 5 |
| mkcert                    | Locally trusted HTTPS certificate for `https://localhost`      | any recent         |
| Google Chrome             | Playwright runs against the `chrome` channel                   | latest             |
| openssl, python3, curl    | Used by the Compose test scripts (preinstalled on macOS/Linux) | any                |

Nginx does **not** need to be installed on the host: it runs in a container.

## 2. Install the tools

### macOS

1. Install [Homebrew](https://brew.sh) if you don't have it, then add it to your PATH:

   ```sh
   eval "$(/opt/homebrew/bin/brew shellenv zsh)"   # also add this line to ~/.zprofile
   ```

2. Install the tools. Colima is a lightweight Docker runtime; Docker Desktop works too
   (then skip `colima` and the Colima steps below).

   ```sh
   brew install mkcert docker docker-compose colima
   brew install --cask google-chrome
   ```

3. Register the Compose plugin with the Docker CLI by putting this in
   `~/.docker/config.json` (merge with any existing content):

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

5. Use Node 24.23.0, for example with [nvm](https://github.com/nvm-sh/nvm):

   ```sh
   nvm install && nvm use      # reads .nvmrc
   node -v                     # v24.23.0
   ```

### Linux

Install Docker Engine with the Compose plugin, `mkcert` (and `libnss3-tools` for browser
trust), Google Chrome and Node 24.23.0 using your distribution's packages or the vendors'
instructions.

On a fresh Linux machine or CI runner, create Chrome's NSS certificate database before
running `./scripts/dev-certs.sh`, so mkcert can install its CA into both the system and
browser trust stores:

```sh
mkdir -p "$HOME/.pki/nssdb"
# Only initialize a new database; do not overwrite an existing one.
if [ ! -f "$HOME/.pki/nssdb/cert9.db" ]; then
  certutil -N --empty-password -d "sql:$HOME/.pki/nssdb"
fi
```

## 3. Configure the project

```sh
git clone git@github.com:tic-tac-code/ft_transcendence.git
cd ft_transcendence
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
Without them Nginx refuses to start and logs `cannot load certificate`.

## 4. Run the application

```sh
docker compose up --build       # first run builds the images
```

Open <https://localhost>. Health endpoints:

```sh
curl https://localhost/api/health/live     # {"status":"ok"}
curl https://localhost/api/health/ready    # {"status":"ok"} once PostgreSQL is reachable
```

Only Nginx publishes a host port (443). PostgreSQL data lives in a named Docker volume and
survives restarts; `docker compose down -v` deletes it.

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
  so they do not touch your running stack or its data. They need no `.env` or certificates.
- `npm run test:e2e` expects the stack to be running (`docker compose up --build`) and the
  mkcert CA installed (section 3). It uses `NODE_OPTIONS=--use-system-ca` so Node trusts
  that CA. Reports go to `playwright-report/` and `test-results/` (git-ignored). It also
  runs [axe](https://github.com/dequelabs/axe-core) accessibility scans (WCAG 2.1 A/AA) on
  each page; any detected violation fails the test with the rule ID.
- `npm audit` failures usually come from a transitive dependency. Prefer upgrading the
  direct dependency; if no fixed release exists yet, pin the patched version under
  `overrides` in the root `package.json` (as done for Prisma's `effect` dependency) and
  verify the affected tool still works.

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
`--no-verify`: CI (`.github/workflows/ci.yml`) re-checks everything on every pull request:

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
| `docker: unknown command: docker compose`                  | Compose plugin not registered: see step 3 of the macOS install.                                        |
| Nginx restarts with `cannot load certificate`              | Run `./scripts/dev-certs.sh`; the files must be in `nginx/certs/`.                                     |
| Browser or Playwright reports an untrusted certificate     | Run `mkcert -install` again; restart the browser. For Node, use `--use-system-ca` (already in the script). |
| Backend exits at startup naming a setting                  | `.env` is missing a value or still has `change_me`.                                                    |
| Port 443 already in use                                    | Stop whatever uses it (another web server or stack) before `docker compose up`.                        |
| Compose test: Nginx cannot find certificate fixtures (macOS) | The Docker VM only shares your home directory. Use `npm run test:integration`, which sets `TMPDIR` under `$HOME`; if running a script directly, export `TMPDIR` to a folder inside `$HOME`. |
| `EBADENGINE` warnings from npm                             | Your Node differs from `.nvmrc`; switch with `nvm use`.                                                |
| Stale frontend after editing files                         | The frontend image copies sources at build time; rebuild with `docker compose up --build`.             |

## 8. Contributing workflow (summary)

Work on a task branch named `<module-branch>-Txxx-<slug>`, open a pull request into the
module branch, and never commit directly to `main`. Do not add `Co-authored-by` or AI
attribution trailers to commits. See [README.md](../README.md) and the Constitution in
`.specify/memory/constitution.md` for the full rules.
