import {
  MessageBody,
  SubscribeMessage,
  WebSocketGateway,
  WebSocketServer,
} from '@nestjs/websockets';
import type { Server } from 'socket.io';

@WebSocketGateway()
export class RealtimeGateway {
  @WebSocketServer()
  private readonly server!: Server;

  @SubscribeMessage('message:send')
  handleMessage(@MessageBody() text: string): void {
    this.server.emit('message:new', text);
  }
}
