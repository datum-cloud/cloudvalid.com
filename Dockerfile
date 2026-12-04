FROM node:26.14.0-alpine3.24@sha256:0b8e30cad39525bc7475b098af04fae90f37a981945a51bc129288087ec9129f AS dependencies
WORKDIR /app
# Node 26 ships no corepack, so install the pnpm that package.json's
# packageManager pins. Dependency install scripts stay off.
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
RUN npm install -g "$(node -p 'require("./package.json").packageManager.split("+")[0]')" --no-audit --no-fund && \
    pnpm install --frozen-lockfile --prod=false --ignore-scripts

# Build stage: build, then drop dev dependencies for the production image
FROM dependencies AS build
COPY . .
RUN pnpm build && \
    pnpm prune --prod --ignore-scripts

# Development stage
FROM dependencies AS development
COPY . .
ENV NODE_ENV=development
ENV HOST=0.0.0.0
ENV PORT=4321
EXPOSE 4321
CMD ["pnpm", "run", "dev"]

# Production stage
FROM node:26.14.0-alpine3.24@sha256:0b8e30cad39525bc7475b098af04fae90f37a981945a51bc129288087ec9129f AS production
WORKDIR /app

ENV NODE_ENV=production
ENV HOST=0.0.0.0
ENV PORT=4321

COPY --from=build /app/package.json ./package.json
COPY --from=build /app/node_modules ./node_modules
COPY --from=build /app/dist ./dist
COPY --from=build /app/server.mjs ./server.mjs

EXPOSE 4321
CMD ["node", "./server.mjs"]
