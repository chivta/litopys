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

### Google sign-in

Optional, through [Authentik](https://goauthentik.io) with Google as a login source. Create two public OAuth2 clients, `litopys` (redirect `litopys://oauth2-callback`) and `litopys-mcp` (the redirects of your MCP clients), and limit both applications to your own account, because anyone they admit gets the whole library. Then set `OIDC_BASE_URL` and `PUBLIC_URL` as in `server/.env.example`.

## App

Install the APK from [Releases](https://github.com/chivta/litopys/releases) (Android 8+, arm64), then enter the server address and sign in with Google or the token.

A release build reads its signing key from `app/android/key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`):

```bash
cd app && flutter build apk --release --target-platform android-arm64
```

## MCP

Streamable HTTP at `/mcp`, with the same token:

```bash
claude mcp add --transport http litopys http://127.0.0.1:8095/mcp --header "Authorization: Bearer <API_TOKEN>"
```

With Google sign-in set up, leave out the header and the client opens the sign-in page; its client id is `litopys-mcp`.

Deleted books, reads, notes and collections stay in the database with `deleted_at` set and are hidden everywhere; clear it to restore one.

Agents can read and edit the library and delete books, but not single notes, reads or collections.
