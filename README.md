# Litopys

A self-hosted reading tracker: an Android app, a server that keeps the library, and an MCP endpoint so an AI agent can work with the same data.

It tracks books and rereads, pages, timed sessions, notes, goals, collections, tags and series, and shows them in a calendar and yearly stats. The interface is in English and Ukrainian. Bookmory backups can be imported.

## Server

TypeScript, Fastify, SQLite. Needs Docker.

```bash
cp server/.env.example server/.env   # set API_TOKEN and TIMEZONE
docker compose up -d --build
```

It listens on `127.0.0.1:8095`. Every request needs `Authorization: Bearer <API_TOKEN>`. The app talks plain HTTP, so reach the server over a private network such as Tailscale, or put HTTPS in front of it.

## App

Install the APK from [Releases](https://github.com/chivta/litopys/releases) (Android 8+, arm64), then enter the server address and token.

A release build reads its signing key from `app/android/key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`):

```bash
cd app && flutter build apk --release --target-platform android-arm64
```

## MCP

Streamable HTTP at `/mcp`, with the same token:

```bash
claude mcp add --transport http litopys http://127.0.0.1:8095/mcp --header "Authorization: Bearer <API_TOKEN>"
```

Agents can read and edit the library but cannot delete from it.
