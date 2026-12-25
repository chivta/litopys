FROM node:24-slim AS base
WORKDIR /app
ENV DATA_DIR=/data
RUN mkdir /data && chown node:node /data
# better-sqlite3 ships prebuilt binaries; its install script would compile from source.
COPY package.json package-lock.json ./

FROM base AS dev
RUN npm ci --ignore-scripts
COPY tsconfig.json ./
COPY src ./src
COPY drizzle ./drizzle
USER node
CMD ["npm", "run", "dev"]

FROM base AS builder
RUN npm ci --ignore-scripts
COPY tsconfig.json tsconfig.build.json ./
COPY src ./src
RUN npm run build

FROM base AS production
ENV NODE_ENV=production
RUN npm ci --omit=dev --ignore-scripts && npm cache clean --force
COPY --from=builder /app/dist ./dist
COPY drizzle ./drizzle
USER node
CMD ["node", "dist/main.js"]
