import { spawnSync } from 'node:child_process';
import { resolve } from 'node:path';
import { beforeAll, describe, expect, it } from 'vitest';

const backendDir = resolve(import.meta.dirname, '..');
const SENTINEL = 'sentinel-secret-7c21';

const validSettings = {
  POSTGRES_USER: 'fixture_user',
  POSTGRES_PASSWORD: SENTINEL,
  POSTGRES_DB: 'fixture_db',
  // Unused: startup fails before any connection when configuration is invalid.
  PORT: '0',
};

// Runs the compiled entry point with a clean environment, i.e. the real startup path.
function startBackend(settings: Record<string, string | undefined>) {
  const env: Record<string, string> = { PATH: process.env.PATH ?? '' };
  for (const [key, value] of Object.entries(settings)) {
    if (value !== undefined) env[key] = value;
  }
  return spawnSync(process.execPath, ['dist/main.js'], {
    cwd: backendDir,
    env,
    encoding: 'utf8',
    timeout: 20_000,
  });
}

describe('startup configuration', () => {
  beforeAll(() => {
    const build = spawnSync('npm', ['run', 'build'], { cwd: backendDir, encoding: 'utf8' });
    expect(build.status, build.stdout + build.stderr).toBe(0);
  }, 120_000);

  it.each([
    ['absent', { POSTGRES_DB: undefined }, 'POSTGRES_DB'],
    ['empty', { POSTGRES_USER: '' }, 'POSTGRES_USER'],
    ['an unchanged placeholder', { POSTGRES_PASSWORD: 'change_me' }, 'POSTGRES_PASSWORD'],
    ['malformed', { POSTGRES_PORT: `not-a-port-${SENTINEL}` }, 'POSTGRES_PORT'],
  ])('refuses to start when a setting is %s', (_label, override, setting) => {
    const result = startBackend({ ...validSettings, ...override });
    const output = `${result.stdout}${result.stderr}`;

    expect(result.status).toBe(1);
    expect(output).toContain(setting);
    expect(output).not.toContain(SENTINEL);
    expect(output).not.toContain('not-a-port');
  });
});
