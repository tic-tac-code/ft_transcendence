import { mkdtemp, rm } from 'node:fs/promises';
import { createServer } from 'node:net';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import EmbeddedPostgres from 'embedded-postgres';

export const TEST_CREDENTIALS = {
  user: 'fixture_user',
  password: 'fixture-password-not-a-secret',
  database: 'fixture_db',
};

async function freePort(): Promise<number> {
  return new Promise((resolve, reject) => {
    const server = createServer();
    server.once('error', reject);
    server.listen(0, '127.0.0.1', () => {
      const { port } = server.address() as { port: number };
      server.close(() => resolve(port));
    });
  });
}

// Disposable PostgreSQL instance, independent of Docker and of the developer's data.
export class TestDatabase {
  private constructor(
    private readonly server: EmbeddedPostgres,
    private readonly dir: string,
    readonly port: number,
  ) {}

  static async create(): Promise<TestDatabase> {
    const dir = await mkdtemp(join(tmpdir(), 'ft-test-pg-'));
    const port = await freePort();
    const server = new EmbeddedPostgres({
      databaseDir: join(dir, 'data'),
      user: TEST_CREDENTIALS.user,
      password: TEST_CREDENTIALS.password,
      port,
      persistent: true,
      onLog: () => undefined,
      onError: () => undefined,
    });
    await server.initialise();
    await server.start();
    await server.createDatabase(TEST_CREDENTIALS.database);
    return new TestDatabase(server, dir, port);
  }

  // Settings in the shape read by loadEnv().
  get env(): Record<string, string> {
    return {
      POSTGRES_USER: TEST_CREDENTIALS.user,
      POSTGRES_PASSWORD: TEST_CREDENTIALS.password,
      POSTGRES_DB: TEST_CREDENTIALS.database,
      POSTGRES_HOST: '127.0.0.1',
      POSTGRES_PORT: String(this.port),
    };
  }

  async start(): Promise<void> {
    await this.server.start();
  }

  async stop(): Promise<void> {
    await this.server.stop();
  }

  async destroy(): Promise<void> {
    await this.server.stop().catch(() => undefined);
    await rm(this.dir, { recursive: true, force: true });
  }
}
