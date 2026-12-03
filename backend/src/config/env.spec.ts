import { describe, expect, it } from 'vitest';
import { EnvValidationError, loadEnv } from './env.js';

const SENTINEL = 'sentinel-secret-9f3a';

const valid = {
  POSTGRES_USER: 'transcendence',
  POSTGRES_PASSWORD: SENTINEL,
  POSTGRES_DB: 'transcendence',
};

function failure(source: Record<string, string | undefined>): EnvValidationError {
  try {
    loadEnv(source);
  } catch (error) {
    expect(error).toBeInstanceOf(EnvValidationError);
    return error as EnvValidationError;
  }
  throw new Error('expected loadEnv to throw');
}

describe('loadEnv', () => {
  it('returns typed settings with defaults for valid input', () => {
    expect(loadEnv(valid)).toEqual({
      port: 3000,
      database: {
        host: 'localhost',
        port: 5432,
        user: 'transcendence',
        password: SENTINEL,
        name: 'transcendence',
      },
    });
  });

  it('accepts explicit host and ports', () => {
    const env = loadEnv({
      ...valid,
      POSTGRES_HOST: 'postgres',
      POSTGRES_PORT: '5433',
      PORT: '4000',
    });
    expect(env.database.host).toBe('postgres');
    expect(env.database.port).toBe(5433);
    expect(env.port).toBe(4000);
  });

  it.each([
    ['POSTGRES_USER', 'missing'],
    ['POSTGRES_PASSWORD', 'missing'],
    ['POSTGRES_DB', 'missing'],
  ])('reports %s as %s when absent', (setting, problem) => {
    const source: Record<string, string | undefined> = { ...valid };
    delete source[setting];
    expect(failure(source).issues).toEqual([{ setting, problem }]);
  });

  it('reports empty and whitespace-only values', () => {
    const error = failure({ ...valid, POSTGRES_USER: '', POSTGRES_DB: '   ' });
    expect(error.issues).toEqual([
      { setting: 'POSTGRES_USER', problem: 'empty' },
      { setting: 'POSTGRES_DB', problem: 'empty' },
    ]);
  });

  it('rejects the unchanged example placeholder', () => {
    expect(failure({ ...valid, POSTGRES_PASSWORD: 'change_me' }).issues).toEqual([
      { setting: 'POSTGRES_PASSWORD', problem: 'placeholder' },
    ]);
  });

  it.each(['abc', '0', '70000', '12.5', '-1'])('rejects malformed port %s', (value) => {
    expect(failure({ ...valid, POSTGRES_PORT: value }).issues).toEqual([
      { setting: 'POSTGRES_PORT', problem: 'malformed' },
    ]);
  });

  it('rejects a malformed database name', () => {
    expect(failure({ ...valid, POSTGRES_DB: 'bad name;drop' }).issues).toEqual([
      { setting: 'POSTGRES_DB', problem: 'malformed' },
    ]);
  });

  it('never exposes values in error messages', () => {
    const error = failure({
      ...valid,
      POSTGRES_USER: `bad user ${SENTINEL}`,
      POSTGRES_PORT: SENTINEL,
      PORT: SENTINEL,
    });
    expect(error.message).not.toContain(SENTINEL);
    expect(JSON.stringify(error.issues)).not.toContain(SENTINEL);
    expect(error.message).toContain('POSTGRES_USER');
    expect(error.message).toContain('POSTGRES_PORT');
  });

  it('does not leak a valid password when other settings are invalid', () => {
    const error = failure({ ...valid, POSTGRES_PORT: 'abc' });
    expect(error.message).not.toContain(SENTINEL);
  });
});
