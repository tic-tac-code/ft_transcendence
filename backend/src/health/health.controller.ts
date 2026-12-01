import { Controller, Get, Res } from '@nestjs/common';
import type { Response } from 'express';
import { DatabaseService } from '../database/database.service.js';

// Responses are intentionally generic: no connection details, hostnames, or secrets.
@Controller('health')
export class HealthController {
  constructor(private readonly database: DatabaseService) {}

  @Get('live')
  live() {
    return { status: 'ok' };
  }

  @Get('ready')
  async ready(@Res({ passthrough: true }) res: Response) {
    if (await this.database.isReady()) {
      return { status: 'ok' };
    }
    res.status(503);
    return { status: 'unavailable' };
  }
}
