# Platform Foundation Quickstart

This guide describes the expected validation flow for the foundation module. The
commands become runnable as the corresponding setup tasks add the Compose and npm
scripts.

## Prerequisites

- Docker with Docker Compose v2
- Node.js 24.23.0 for local npm scripts
- Latest Chrome for browser verification
- `mkcert` for a trusted local HTTPS certificate

## Configure and start

1. Copy `.env.example` to `.env` and set the local database values. Do not commit `.env`.
2. Install the local development CA and create certificates for localhost:

   ```sh
   mkcert -install
   mkdir -p nginx/certs
   mkcert -cert-file nginx/certs/localhost.pem \
     -key-file nginx/certs/localhost-key.pem localhost 127.0.0.1 ::1
   ```

3. Start the application:

   ```sh
   docker compose up --build
   ```

4. Confirm process and dependency readiness:

   ```sh
   curl --fail https://localhost/api/health/live
   curl --fail https://localhost/api/health/ready
   ```

5. Open `https://localhost` in Chrome. Verify the page is responsive and keyboard
   usable, with no JavaScript console warnings or errors.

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
- Use temporary certificate fixtures to verify missing/malformed files prevent HTTPS
  serving with actionable diagnostics and expired/hostname-mismatched certificates fail
  normal TLS verification.
- Inspect rendered Compose port mappings and probe HTTP to verify Nginx HTTPS is the
  only host-published service. Run these checks in isolated test projects without
  editing contributor configuration or removing their data.

## Stop

```sh
docker compose down
```

Do not add `--volumes` when verifying persistence; removing the named volume deletes
the local database state.

## Planned project checks

T003 will install and configure Vitest, React Testing Library, Supertest, NestJS testing
utilities, and Playwright. It will provide root scripts for `npm run lint`,
`npm run typecheck`, `npm test`, `npm run test:integration`, and `npm run test:e2e`.
`test:integration` runs the Compose startup and persistence scripts sequentially. Run
these checks before the module branch is reviewed into `main`.

Before browser verification, install npm dependencies with `npm ci` and ensure the
latest stable Google Chrome is installed and up to date. If Chrome is missing, install
it with `npx playwright install chrome` after T003 provides the Playwright dependency.
Trust the local CA in the browser test environment; the Playwright `chrome` channel
must use normal certificate validation without `ignoreHTTPSErrors` or insecure browser
flags. Record the Chrome version with the browser-test result. T003 supplies
`playwright.config.ts` and workspace-specific Vitest configuration; no application
test tooling exists yet at this planning stage.
