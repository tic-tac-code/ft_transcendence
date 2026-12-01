FROM node:24.23.0-bookworm-slim

# Prisma's schema engine needs OpenSSL.
RUN apt-get update \
  && apt-get install -y --no-install-recommends openssl ca-certificates \
  && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY package.json package-lock.json ./
COPY backend/package.json backend/package.json
COPY frontend/package.json frontend/package.json
RUN npm ci -w backend

COPY backend backend
RUN npm run build -w backend

ENV NODE_ENV=production
USER node
WORKDIR /app/backend
CMD ["node", "dist/main.js"]
