import { execFile } from 'node:child_process';
import { promisify } from 'node:util';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { loadEnv } from '../src/config/env.js';
import { DatabaseService } from '../src/database/database.service.js';
import { TestDatabase } from './support/test-database.js';

describe('initial user migration', () => {
  let database: TestDatabase;
  let service: DatabaseService;

  beforeAll(async () => {
    database = await TestDatabase.create();
    await promisify(execFile)('npm', ['run', 'migrate:deploy'], {
      cwd: new URL('../', import.meta.url),
      env: { ...process.env, ...database.env },
      timeout: 60_000,
    });
    service = new DatabaseService(loadEnv(database.env));
  }, 90_000);

  afterAll(async () => {
    try {
      await service?.onModuleDestroy();
    } finally {
      await database?.destroy();
    }
  });

  it('assigns the seeded defaults and allows selecting another library picture', async () => {
    const { appUser, profilePic } = service.client;
    const user = await appUser.create({
      data: { username: 'NewPlayer', email: 'new-player@example.test' },
      include: { profilePic: true, theme: true },
    });
    expect(user.profilePic.path).toBe('/avatars/default.svg');
    expect(user.theme).toMatchObject({ key: 'basic', isDefault: true });

    const alternate = await profilePic.create({
      data: { path: '/avatars/alternate.svg' },
    });
    const updated = await appUser.update({
      where: { id: user.id },
      data: { profilePicId: alternate.id },
    });
    expect(updated.profilePicId).toBe(alternate.id);
  });

  it('removes uploader metadata from the deployed profile picture table', async () => {
    const columns = await service.client.$queryRaw<{ column_name: string }[]>`
      SELECT column_name FROM information_schema.columns
      WHERE table_schema = 'public' AND table_name = 'profile_pic'
      ORDER BY ordinal_position
    `;
    expect(columns.map(({ column_name }) => column_name)).toEqual(['id', 'path']);
  });

  it('rejects case variants of existing usernames and emails independently', async () => {
    const { appUser } = service.client;
    await appUser.create({ data: { username: 'Player', email: 'Player@example.test' } });

    await expect(
      appUser.create({ data: { username: 'PLAYER', email: 'different@example.test' } }),
    ).rejects.toMatchObject({ code: 'P2002' });
    await expect(
      appUser.create({ data: { username: 'Different', email: 'player@EXAMPLE.TEST' } }),
    ).rejects.toMatchObject({ code: 'P2002' });
  });

  it('rejects a second default theme', async () => {
    await expect(
      service.client.theme.create({ data: { key: 'other', isDefault: true } }),
    ).rejects.toMatchObject({ code: 'P2002' });
  });
});
