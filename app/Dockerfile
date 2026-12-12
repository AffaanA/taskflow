# syntax=docker/dockerfile:1

ARG NODE_IMAGE=node:24-alpine@sha256:0b019592717d952c939500c73f855a8441f7b6d0b9ad4b4cdcaf086c7de477c4
# ---------- Stage 1: install ALL dependencies (needed to compile) ----------
FROM ${NODE_IMAGE} AS deps
WORKDIR /app
# Copy only the dependency files first, so this layer is cached
# until package.json or package-lock.json changes
COPY package.json package-lock.json ./
RUN --mount=type=cache,target=/root/.npm npm ci

# ---------- Stage 2: compile TypeScript to JavaScript ----------
FROM deps AS build
COPY tsconfig.json ./
COPY src ./src
RUN npm run build

# ---------- Stage 3: production dependencies only ----------
FROM ${NODE_IMAGE} AS prod-deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN --mount=type=cache,target=/root/.npm npm ci --omit=dev --ignore-scripts

# ---------- Stage 4: final runtime image ----------
FROM ${NODE_IMAGE} AS runtime
ENV NODE_ENV=production
WORKDIR /app

# Files stay owned by root: the app can read its code but not modify it
COPY --from=prod-deps /app/node_modules ./node_modules
COPY --from=build /app/dist ./dist
COPY package.json ./
COPY migrations ./migrations

# Run as the unprivileged "node" user that comes with the official image
USER node

EXPOSE 3000

HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 \
  CMD ["node", "-e", "fetch('http://localhost:3000/health').then(r => process.exit(r.ok ? 0 : 1)).catch(() => process.exit(1))"]

# Exec form: node runs as PID 1 and receives SIGTERM directly → graceful shutdown
CMD ["node", "dist/index.js"]
