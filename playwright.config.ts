import { defineConfig } from '@playwright/test';

// Uses the locally installed stable Chrome and keeps normal TLS verification:
// trust the local CA (see quickstart.md) instead of ignoring HTTPS errors.
export default defineConfig({
  testDir: './tests/e2e',
  use: {
    baseURL: process.env.E2E_BASE_URL ?? 'https://localhost',
    channel: 'chrome',
    ignoreHTTPSErrors: false,
  },
});
