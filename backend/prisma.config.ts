import { defineConfig } from 'prisma/config';

// Mirrors the POSTGRES_* settings validated by src/config/env.ts.
function databaseUrl(): string {
  const { POSTGRES_USER, POSTGRES_PASSWORD, POSTGRES_DB } = process.env;
  const host = process.env.POSTGRES_HOST ?? 'localhost';
  const port = process.env.POSTGRES_PORT ?? '5432';
  const credentials = `${encodeURIComponent(POSTGRES_USER ?? '')}:${encodeURIComponent(POSTGRES_PASSWORD ?? '')}`;
  return `postgresql://${credentials}@${host}:${port}/${encodeURIComponent(POSTGRES_DB ?? '')}`;
}

export default defineConfig({
  schema: 'prisma/schema.prisma',
  migrations: { path: 'prisma/migrations' },
  datasource: { url: databaseUrl() },
});
