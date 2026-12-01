FROM node:24.23.0-bookworm-slim

WORKDIR /app
COPY package.json package-lock.json ./
COPY frontend/package.json frontend/package.json
COPY backend/package.json backend/package.json
RUN npm ci -w frontend

COPY frontend frontend
# Vite writes temporary files next to its config and into node_modules/.vite.
RUN chown -R node:node /app

USER node
WORKDIR /app/frontend
# Vite dev server; Nginx proxies it, including the HMR WebSocket.
CMD ["npx", "vite", "--host", "0.0.0.0", "--port", "5173"]
