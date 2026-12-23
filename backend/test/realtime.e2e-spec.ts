import 'reflect-metadata';
import type { INestApplication } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import { io, type Socket } from 'socket.io-client';
import { afterEach, beforeEach, describe, expect, it } from 'vitest';
import { RealtimeModule } from '../src/realtime/realtime.module.js';

describe('realtime gateway', () => {
  let app: INestApplication;
  let ana: Socket;
  let bob: Socket;

  beforeEach(async () => {
    const moduleRef = await Test.createTestingModule({ imports: [RealtimeModule] }).compile();
    app = moduleRef.createNestApplication();
    await app.listen(0, '127.0.0.1');
    const url = await app.getUrl();
    ana = io(url);
    bob = io(url);
    await Promise.all([waitFor(ana, 'connect'), waitFor(bob, 'connect')]);
  });

  afterEach(async () => {
    ana.disconnect();
    bob.disconnect();
    await app.close();
  });

  it('sends a message from one client to another', async () => {
    const received = waitFor(bob, 'message:new');
    ana.emit('message:send', 'hello');
    expect(await received).toBe('hello');
  });
  it.each([42, '', '   ', 'a'.repeat(151)])('rejects an invalid message: %j', async (bad) => {
    let bobGotIt = false;
    bob.on('message:new', () => (bobGotIt = true));
    const reply = await ana.emitWithAck('message:send', bad);
    expect(reply).toEqual({ ok: false });
    expect(bobGotIt).toBe(false);
  });
});

function waitFor(socket: Socket, event: string): Promise<unknown> {
  return new Promise((resolve) => socket.once(event, resolve));
}
