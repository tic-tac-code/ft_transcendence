import { afterEach, describe, expect, it } from 'vitest';
import type { AppEnv } from '../config/env.js';
import { DatabaseService } from './database.service.js';

const env: AppEnv = {
  port: 3000,
  // Port 1 refuses connections, simulating an unavailable database.
  database: { host: '127.0.0.1', port: 1, user: 'u', password: 'pw', name: 'd' },
};

describe('DatabaseService', () => {
  let service: DatabaseService | undefined;

  afterEach(async () => {
    await service?.onModuleDestroy();
  });

  it('reports not ready when the database is unreachable', async () => {
    service = new DatabaseService(env);
    await expect(service.isReady()).resolves.toBe(false);
  });
});
