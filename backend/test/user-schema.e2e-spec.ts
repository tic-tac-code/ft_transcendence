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

  it('assigns the seeded defaults and allows selecting an uploaded picture', async () => {
    const { appUser, profilePic } = service.client;
    const uploader = await appUser.create({
      data: { username: 'Uploader', email: 'uploader@example.test' },
      include: { profilePic: true, theme: true },
    });
    expect(uploader.profilePic).toMatchObject({ path: '/avatars/default.svg', uploadedBy: null });
    expect(uploader.theme).toMatchObject({ key: 'basic', isDefault: true });

    const uploaded = await profilePic.create({
      data: { path: '/uploads/uploader.svg', uploadedBy: uploader.id },
    });
    expect(uploaded.uploadedBy).toBe(uploader.id);

    const updated = await appUser.update({
      where: { id: uploader.id },
      data: { profilePicId: uploaded.id },
    });
    expect(updated.profilePicId).toBe(uploaded.id);

    await expect(
      service.client.$transaction(async (tx) => {
        await tx.profilePic.updateMany({
          where: { uploadedBy: null },
          data: { uploadedBy: uploader.id },
        });
        await tx.appUser.create({
          data: { username: 'NewPlayer', email: 'new-player@example.test' },
        });
      }),
    ).rejects.toMatchObject({ code: 'P2011' });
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
