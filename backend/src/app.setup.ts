import type { INestApplication } from '@nestjs/common';

// Shared by the real entry point and tests so both use the same routing prefix.
export function configureApp(app: INestApplication): void {
  app.setGlobalPrefix('api');
}
