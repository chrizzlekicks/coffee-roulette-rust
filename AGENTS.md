# AGENTS.md

## Architecture

CoffeeRoulette is a Rust API and SolidJS/Vite single-page application backed by
PostgreSQL. Rust serves the built SPA, JSON endpoints under `/api`, and `/health`.

Authentication uses Argon2id password hashes and private, HTTP-only cookies. All
state-changing API requests require an exact `Origin` match. Matching runs from
the command line and uses a PostgreSQL transaction advisory lock.

## Development commands

```sh
bin/setup                                  # npm dependencies + PostgreSQL
bin/dev                                    # Vite on localhost:3000, Rust API on 127.0.0.1:3001
export DATABASE_URL=postgres://postgres:postgres@127.0.0.1:5432/coffee_roulette
bin/match                                  # create today's matches
```

`bin/dev` requires Bash with `wait -n`, Linux `setsid` (util-linux), and
`openssl` if `COOKIE_SECRET` is unset. Its `DATABASE_URL` export does not persist
in the invoking shell; set it there before running `bin/match`.

## Checks

Use a dedicated, disposable PostgreSQL test database: tests run migrations and
modify data. Never point them at an application or production database. API
tests fall back to `DATABASE_URL` if `TEST_DATABASE_URL` is unset, and the
matching database test is skipped if `TEST_DATABASE_URL` is unset. With the local
Compose database running, create the test database once and export its URL before
running `cargo test`:

```sh
docker compose exec -T db createdb -U postgres coffee_roulette_test
export TEST_DATABASE_URL=postgres://postgres:postgres@127.0.0.1:5432/coffee_roulette_test
```

- `cargo fmt --check`
- `cargo test`
- `npm run format:check`
- `npm run typecheck`
- `npm run build`
- `npm run lint`
- `bash tests/dev.sh`

## Important paths

- `src/` — Rust API, authentication, users, and matching
- `migrations/` — SQLx PostgreSQL migrations
- `app/javascript/` — SolidJS components, pages, and API client
- `public/` — static files copied into the Vite build
- `Dockerfile` — Node frontend build and Rust runtime image
