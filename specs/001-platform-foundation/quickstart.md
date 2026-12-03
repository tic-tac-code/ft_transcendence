# Platform Foundation Quickstart

This guide describes the validation flow for the foundation module.

## Prerequisites

- Docker with Docker Compose v2
- Node.js 24.23.0 for local npm scripts
- Latest Chrome for browser verification
- `mkcert` for a trusted local HTTPS certificate

## Configure and start

1. Copy `.env.example` to `.env` and set the local database values. Do not commit `.env`.
2. Install the local development CA and create certificates for localhost:

   ```sh
   ./scripts/dev-certs.sh
   ```

   This runs `mkcert -install` and writes `nginx/certs/localhost.pem` and
   `nginx/certs/localhost-key.pem`, which are git-ignored. This step is optional: without
   it, Nginx creates a self-signed certificate on first start and the browser shows a warning.

3. Start the application:

   ```sh
   docker compose up --build
   ```

4. Confirm process and dependency readiness. If you skipped step 2, add
   `--cacert nginx/certs/localhost.pem` to each `curl` command to trust the fallback
   certificate for that request only.

   ```sh
   curl --fail https://localhost/api/health/live
   curl --fail https://localhost/api/health/ready
   ```

5. Open `https://localhost` in Chrome. If you skipped step 2, accept the browser's
   certificate warning for the self-signed certificate. Verify the page is responsive
   and keyboard usable, with no JavaScript console warnings or errors.

## Verify persistence and configuration handling

- Run the integration test that writes isolated test data, restarts the services without
  removing the named database volume, and confirms the data remains.
- Run the configuration test with a required setting omitted; startup must fail with an
  actionable message and must not print the setting's value.
- Confirm `.env` and local certificate/key files are ignored by Git.
- Verify the initial migration deployment job succeeds with no domain migrations, and
  repeat startup succeeds without schema changes. Do not create application models
  solely to make the smoke check pass.
- Exercise absent, empty, unchanged-placeholder, and malformed required settings using
  synthetic secrets; assert non-secret errors identify the setting and prevent startup.
- Delay database readiness and verify the migration job waits for it, then the backend
  waits for successful migration deployment. A failed migration job must prevent backend
  startup.
- Verify the Compose startup tests generate a fallback certificate from an empty,
  writable mount and load the frontend and readiness endpoint over HTTPS. The tests
  also confirm that missing files in a read-only mount and malformed files prevent HTTPS
  serving, and that expired or hostname-mismatched certificates fail TLS verification.
- Inspect rendered Compose port mappings and probe HTTP to verify Nginx HTTPS is the
  only host-published service. Run these checks in isolated test projects without
  editing contributor configuration or removing their data.

## Stop

```sh
docker compose down
```

Do not add `--volumes` when verifying persistence; removing the named volume deletes
the local database state.

## Project checks

Install dependencies with `npm ci`, then use the root scripts:

| Command                    | Purpose                                                              |
| -------------------------- | -------------------------------------------------------------------- |
| `npm run dev`              | Build the backend, then run API and frontend with live reload        |
| `npm run build`            | Type-check and build both workspaces                                 |
| `npm run lint`             | ESLint across the repository                                         |
| `npm run format:check`     | Prettier check (`npm run format` rewrites files)                     |
| `npm run typecheck`        | TypeScript checks for both workspaces                                |
| `npm test`                 | Vitest unit tests (frontend with Testing Library, backend `src/`)    |
| `npm run test:integration` | Backend HTTP tests in `backend/test/`, then Compose scripts in sequence |
| `npm run test:e2e`         | Playwright browser smoke flow against `https://localhost`            |

`test:integration` runs the Compose startup and persistence scripts sequentially because
they share Docker resources. Run these checks before the module branch is reviewed into
`main`.

### Browser verification

Install the latest stable Google Chrome, or run `npx playwright install chrome`. Trust the
local CA with `mkcert -install`; `playwright.config.ts` uses the `chrome` channel with
normal certificate validation (`ignoreHTTPSErrors` is disabled) and must not use
insecure browser flags. Record the Chrome version with the browser-test result.
Set `E2E_BASE_URL` to test a different HTTPS origin.
