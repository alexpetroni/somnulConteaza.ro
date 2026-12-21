# syntax=docker/dockerfile:1
# Somnul Contează on adapter-node. Two images come out of this file:
#
#   runtime (default)  the server: build/ + production node_modules, non-root.
#   tools              the full workspace for the operator commands (db:migrate,
#                      storage:init, seed:base, user:create, launch:check …).
#
# No configuration is baked in: every variable is read at runtime
# (.env.example, DEPLOYMENT.md §2). Local stack: docker-compose.app.yml.

FROM node:24-bookworm-slim AS base
ENV COREPACK_ENABLE_DOWNLOAD_PROMPT=0 COREPACK_HOME=/opt/corepack
WORKDIR /app
COPY package.json ./
# The pnpm version comes from package.json's packageManager field.
RUN corepack enable && corepack install && chmod -R a+rX /opt/corepack
COPY pnpm-lock.yaml pnpm-workspace.yaml .npmrc ./
COPY packages/formcomp/package.json packages/formcomp/

# --ignore-scripts: the `prepare` hooks need the sources, which are not copied
# yet; `pnpm build` packages formcomp itself.
FROM base AS prod-deps
RUN --mount=type=cache,id=pnpm-store,target=/pnpm/store \
	pnpm install --prod --frozen-lockfile --ignore-scripts --store-dir /pnpm/store --package-import-method=copy

FROM base AS tools
RUN --mount=type=cache,id=pnpm-store,target=/pnpm/store \
	pnpm install --frozen-lockfile --ignore-scripts --store-dir /pnpm/store --package-import-method=copy
COPY . .
# Reported by /api/health. vite.config.ts reads the commit from this variable
# when there is no git checkout (.git stays out of the build context).
ARG GIT_COMMIT=
RUN VERCEL_GIT_COMMIT_SHA="$GIT_COMMIT" DEPLOY_TARGET=node pnpm build

FROM node:24-bookworm-slim AS runtime
ENV NODE_ENV=production PORT=3000
WORKDIR /app
COPY package.json ./
COPY --from=prod-deps /app/node_modules ./node_modules
COPY --from=tools /app/build ./build
USER node
EXPOSE 3000
# Liveness only; /api/health/ready also checks the database and the bucket.
HEALTHCHECK --interval=10s --timeout=5s --start-period=20s --retries=5 \
	CMD ["node", "-e", "fetch(`http://127.0.0.1:${process.env.PORT}/api/health`).then((r) => process.exit(r.ok ? 0 : 1), () => process.exit(1))"]
CMD ["node", "build/index.js"]
