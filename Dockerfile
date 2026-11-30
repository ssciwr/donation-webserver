FROM node:22-slim AS base
ENV PNPM_HOME="/pnpm"
ENV PATH="$PNPM_HOME:$PATH"
ENV CI=true
RUN npm install -g corepack@latest && corepack enable && corepack prepare pnpm@10.33.0 --activate
WORKDIR /app
COPY src/frontend/package.json src/frontend/pnpm-lock.yaml src/frontend/drizzle.config.ts  src/frontend/src/lib/server/schema.ts /app/

FROM base AS prod-deps
RUN --mount=type=cache,id=pnpm,target=/pnpm/store pnpm install --prod --frozen-lockfile

FROM base AS build
COPY src/frontend /app
RUN --mount=type=cache,id=pnpm,target=/pnpm/store pnpm install --frozen-lockfile
RUN BUILD_MODE=true pnpm run build

FROM node:22-slim
ENV PNPM_HOME="/pnpm"
ENV PATH="$PNPM_HOME:$PATH"
RUN npm install -g corepack@latest && corepack enable && corepack prepare pnpm@10.33.0 --activate
WORKDIR /app
COPY --from=build /app/node_modules /app/node_modules
COPY --from=build /app/dist /app/dist
COPY --from=build /app/package.json /app/package.json
COPY --from=build /app/drizzle.config.ts /app/drizzle.config.ts
COPY --from=build /app/start.sh /app/start.sh
COPY --from=build /app/src/lib/server/schema.ts /app/src/lib/server/schema.ts
CMD ["pnpm", "start"]
