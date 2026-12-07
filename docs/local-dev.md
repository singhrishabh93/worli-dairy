# Local development

## Prerequisites
- Node 20+ and pnpm 10 (`corepack enable`)
- PostgreSQL 16 (local) — or any Postgres connection string in `apps/api/.env`

## Database (local Postgres via Homebrew)

```bash
# start
brew services start postgresql@16
# create the database (first time only)
createdb worli_dairy
# stop (cleanup)
brew services stop postgresql@16
```

`apps/api/.env` points at it:

```
DATABASE_URL=postgresql://<you>@localhost:5432/worli_dairy?schema=public
```

For production we only swap `DATABASE_URL` for the Neon connection string.

## API

```bash
pnpm install
pnpm --filter @worli/api migrate      # apply migrations
pnpm --filter @worli/api seed         # seed demo data
pnpm --filter @worli/api dev          # http://localhost:8080
pnpm --filter @worli/api test         # unit tests
```

## Cleanup (when finished for the day)

```bash
brew services stop postgresql@16
killall caffeinate 2>/dev/null; echo "cleanup done"
# power off entirely:
# sudo shutdown -h now
```
