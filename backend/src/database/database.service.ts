import { Inject, Injectable, Logger, OnModuleDestroy } from '@nestjs/common';
import pg from 'pg';
import { APP_ENV } from '../config/config.module.js';
import type { AppEnv } from '../config/env.js';

@Injectable()
export class DatabaseService implements OnModuleDestroy {
  private readonly logger = new Logger(DatabaseService.name);
  private readonly pool: pg.Pool;

  constructor(@Inject(APP_ENV) env: AppEnv) {
    this.pool = new pg.Pool({
      host: env.database.host,
      port: env.database.port,
      user: env.database.user,
      password: env.database.password,
      database: env.database.name,
      max: 5,
      connectionTimeoutMillis: 2000,
    });
    // Idle clients can emit errors when the database restarts; log without crashing.
    this.pool.on('error', () => this.logger.warn('Idle database client error'));
  }

  // Model-free readiness check using the PostgreSQL driver, not a generated Prisma client.
  async isReady(): Promise<boolean> {
    try {
      await this.pool.query('SELECT 1');
      return true;
    } catch {
      this.logger.warn('Database readiness check failed');
      return false;
    }
  }

  async onModuleDestroy(): Promise<void> {
    await this.pool.end();
  }
}
