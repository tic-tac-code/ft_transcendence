import 'reflect-metadata';
import type { INestApplication } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import request from 'supertest';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { AppModule } from '../src/app.module.js';
import { configureApp } from '../src/app.setup.js';
import { APP_ENV } from '../src/config/config.module.js';
import { loadEnv } from '../src/config/env.js';
import { TEST_CREDENTIALS, TestDatabase } from './support/test-database.js';

describe('health endpoints', () => {
  let database: TestDatabase;
  let app: INestApplication;

  beforeAll(async () => {
    database = await TestDatabase.create();
    const moduleRef = await Test.createTestingModule({ imports: [AppModule] })
      .overrideProvider(APP_ENV)
      .useValue(loadEnv(database.env))
      .compile();
    app = moduleRef.createNestApplication();
    configureApp(app);
    await app.init();
  }, 120_000);

  afterAll(async () => {
    await app?.close();
    await database?.destroy();
  }, 60_000);

  it('GET /api/health/live returns 200 {"status":"ok"}', async () => {
    const res = await request(app.getHttpServer()).get('/api/health/live').expect(200);
    expect(res.body).toEqual({ status: 'ok' });
  });

  it('GET /api/health/ready returns 200 {"status":"ok"} when the database is available', async () => {
    const res = await request(app.getHttpServer()).get('/api/health/ready').expect(200);
    expect(res.body).toEqual({ status: 'ok' });
  });

  describe('when the database is unavailable', () => {
    beforeAll(async () => {
      await database.stop();
    }, 60_000);

    it('GET /api/health/ready returns 503 {"status":"unavailable"} without internals', async () => {
      const res = await request(app.getHttpServer()).get('/api/health/ready').expect(503);
      expect(res.body).toEqual({ status: 'unavailable' });
      const raw = JSON.stringify(res.body) + res.text;
      expect(raw).not.toContain(TEST_CREDENTIALS.password);
      expect(raw).not.toContain('127.0.0.1');
    });

    it('GET /api/health/live still returns 200 independent of database health', async () => {
      const res = await request(app.getHttpServer()).get('/api/health/live').expect(200);
      expect(res.body).toEqual({ status: 'ok' });
    });

    it('GET /api/health/ready recovers once database connectivity returns', async () => {
      await database.start();
      const deadline = Date.now() + 30_000;
      let status = 0;
      while (Date.now() < deadline) {
        status = (await request(app.getHttpServer()).get('/api/health/ready')).status;
        if (status === 200) break;
        await new Promise((resolve) => setTimeout(resolve, 500));
      }
      expect(status).toBe(200);
    }, 60_000);
  });
});
