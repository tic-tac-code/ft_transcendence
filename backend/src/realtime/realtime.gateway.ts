import {
  MessageBody,
  SubscribeMessage,
  WebSocketGateway,
  WebSocketServer,
} from '@nestjs/websockets';
import type { Server } from 'socket.io';

const MAX_LENGTH = 150;

@WebSocketGateway()
export class RealtimeGateway {
  @WebSocketServer()
  private readonly server!: Server;

  @SubscribeMessage('message:send')
  handleMessage(@MessageBody() text: unknown): { ok: boolean } {
    if (typeof text !== 'string' || text.trim() === '' || text.length > MAX_LENGTH) {
      return { ok: false };
    }
    this.server.emit('message:new', text);
    return { ok: true };
  }
}
