[![Deploy on Railway](https://railway.com/button.svg)](https://railway.com/deploy/pocketone?referralCode=HxrUPo&utm_medium=integration&utm_source=template&utm_campaign=generic)

# Deploy and Host PocketOne with Railway

PocketOne is an MIT-licensed community fork of PocketBase: a realtime backend in a single binary with a SQLite database, auth, file storage and an admin dashboard. On top of PocketBase it adds async server-side JavaScript and TypeScript hooks, server-rendered pages, point-in-time restore, `pocketone deploy` for shipping code to a running app, API tokens, an MCP endpoint for AI agents, and bulk mail.

## About Hosting PocketOne

This template runs the official PocketOne release binary in one Railway service with a persistent volume mounted at `/pb`. Everything the app writes lives there: the database in `pb_data` (with continuous point-in-time replication on by default), plus `pb_hooks`, `pb_migrations`, `pb_pages` and `pb_public` beside it. Railway handles HTTPS at its edge, and PocketOne serves plain HTTP on port 8090. An admin (superuser) account is created from the template's variables on first boot, and app settings are encrypted with a generated key. Health checks hit `/api/health`.

## Common Use Cases

- A backend for web and mobile apps: auth, a REST and realtime API, and file uploads, with no other services to run
- Internal tools and admin panels built on collections, with server-rendered pages from `pb_pages`
- Prototypes and MVPs that you develop locally with `pocketone dev` and push live with `pocketone deploy`
- A data backend that AI agents can query and manage through PocketOne's MCP endpoint
- Migrating an existing PocketBase app to a host with automatic HTTPS and point-in-time restore

## Dependencies for PocketOne Hosting

- A Railway volume (included in the template, mounted at `/pb`)
- Nothing else: no external database, cache or object storage is needed

### Deployment Dependencies

- PocketOne: https://pocketone.dev
- Documentation: https://pocketone.dev/docs
- Source code: https://github.com/pocketonehq/pocketone
- Releases: https://github.com/pocketonehq/pocketone/releases

### Implementation Details

After the deploy finishes, open `https://<your-domain>/_/` and sign in with `SUPERUSER_EMAIL` and `SUPERUSER_PASSWORD` (find the password in the service's Variables tab).

To ship hooks, migrations and pages from your machine:

```bash
brew install pocketonehq/tap/pocketone        # or: curl -fsSL https://pocketone.dev/install.sh | sh
pocketone link https://<your-domain>          # adds the remote and signs in as the superuser
pocketone deploy                              # uploads pb_hooks, pb_migrations, pb_pages and pb_public
```

Your deployed code is written to the volume, so it survives restarts and redeploys.

| Variable | Purpose |
| --- | --- |
| `SUPERUSER_EMAIL` | Email for the admin account. Required. |
| `SUPERUSER_PASSWORD` | Admin password, generated at deploy. Change it and redeploy to reset the password. |
| `PB_ENCRYPTION_KEY` | 32-character key that encrypts app settings. Generated at deploy. Don't change or remove it after the first boot, or the stored settings can't be read. |
| `PORT` | The port PocketOne listens on. Keep it at 8090 unless you also change the domain's target port. |
| `APP_URL` | The app's public URL, used in email links, the SES/SNS endpoint and MCP. Defaults to the Railway domain. Applied on every start; leave it empty to manage it in the dashboard. |
| `SENDER_ADDRESS`, `SENDER_NAME`, `APP_NAME` | Optional. The From address and name on outgoing mail, and the app's name. |
| `SMTP_HOST`, `SMTP_PORT`, `SMTP_USERNAME`, `SMTP_PASSWORD`, `SMTP_TLS` | Optional. Your mail provider's SMTP details. Without SMTP, verification and password-reset emails aren't sent. |

The app also trusts Railway's `X-Real-IP` header on first boot, so logs and rate limits see real client IPs instead of Railway's proxy.

To upgrade PocketOne, change `POCKETONE_VERSION` in the Dockerfile of your copy of the repo and redeploy. PocketOne is in alpha, so read the release notes before upgrading. Run a single replica only: SQLite is not shared across instances.

## Why Deploy PocketOne on Railway?

Railway is a singular platform to deploy your infrastructure stack. Railway will host your infrastructure so you don't have to deal with configuration, while allowing you to vertically and horizontally scale it.

By deploying PocketOne on Railway, you are one step closer to supporting a complete full-stack application with minimal burden. Host your servers, databases, AI agents, and more on Railway.
