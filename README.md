# CoffeeRoulette

CoffeeRoulette matches active users for coffee and shows their match history. It uses Rust, SolidJS, and PostgreSQL.

## Development

Requirements: Node.js 22+, Rust 1.88+, Docker, Bash with `wait -n`, Linux
`setsid` (util-linux), and `openssl` unless `COOKIE_SECRET` is set.

```sh
bin/setup
bin/dev
```

`bin/setup` starts PostgreSQL. Open http://localhost:3000 exactly. Vite proxies
`/api` and `/health` to Rust at 127.0.0.1:3001; no frontend build is needed.
Press Ctrl+C to stop both servers.

`bin/dev` overrides `BIND_ADDR`, `APP_ORIGIN`, and `APP_ENV`; you can override
`DATABASE_URL`. Unless you export `COOKIE_SECRET`, it generates a new one on
each run, logging users out on restart. If localhost doesn't connect, check that
it resolves to a loopback address used by your browser (normally 127.0.0.1 or ::1).

To create daily matches, set `DATABASE_URL` in the shell running `bin/match`;
the value exported by `bin/dev` does not persist in your shell:

```sh
export DATABASE_URL=postgres://postgres:postgres@127.0.0.1:5432/coffee_roulette
bin/match
```

## Rust-only serving

Build the frontend and set the required environment variables to serve the SPA
from Rust without Vite:

```sh
npm run build
export DATABASE_URL=postgres://postgres:postgres@127.0.0.1:5432/coffee_roulette
export APP_ENV=development
export COOKIE_SECRET=$(openssl rand -base64 64)
export APP_ORIGIN=http://localhost:3000
export BIND_ADDR=127.0.0.1:3000
cargo run -- serve
```

Open http://localhost:3000. Rust needs the built `dist` directory to serve the SPA.

## Docker production

Build with `docker build -t coffee-roulette .`. The image builds the frontend and
serves the SPA and API on port 3000. Set `DATABASE_URL`, `APP_ORIGIN`, and a
64-byte `COOKIE_SECRET`. Production cookies are Secure, so use HTTPS (for example,
behind a TLS-terminating reverse proxy) and set `APP_ORIGIN` to the public HTTPS
origin, such as `https://coffee.example.com`.

## Checks

Use a dedicated, disposable PostgreSQL test database: tests run migrations and
modify data. Never use an application or production database. API tests fall
back to `DATABASE_URL` if `TEST_DATABASE_URL` is unset; the matching database test
is skipped if it is unset.

With the local Compose database running, create the test database once and export
its URL before running checks:

```sh
docker compose exec -T db createdb -U postgres coffee_roulette_test
export TEST_DATABASE_URL=postgres://postgres:postgres@127.0.0.1:5432/coffee_roulette_test
cargo fmt --check
cargo test
npm run format:check
npm run typecheck
npm run build
npm run lint
bash tests/dev.sh
```

## API

- `POST /api/users` — sign up
- `POST /api/session` / `DELETE /api/session` — log in and out
- `GET /api/me` / `PATCH /api/me` — current profile and updates
- `GET /api/matches` — current user's match history
- `GET /health` — health check
