# Environment quirks (local-dev specifics)
<!-- refract:registry — rows are added as work happens; an empty one is its correct state, not an unwritten stub -->

What fails in dev or CI and works in production, or the reverse. Add an entry when one costs you more than 30 minutes; setup steps belong in `README.md`.

## Local dev setup

### Ports
- Default ports used: <list>
- Conflicts with macOS services (e.g., AirPlay uses 5000): <workaround>

### Docker / docker-compose
- <e.g., "`docker-compose up` requires Docker memory ≥4GB; default 2GB causes Postgres OOM">
- <e.g., "Volumes don't sync on Windows + WSL2 by default; use `:cached` flag">

### Database
- <e.g., "Postgres uses `host.docker.internal` from container; `localhost` from host. `.env.example` defaults to container view.">

### Redis
- <e.g., "Redis without password works locally; prod requires AUTH. `REDIS_URL` must include password segment.">

### Authentication
- <e.g., "OAuth callback won't work without `localhost.crt` cert. Run `pnpm setup:cert` first.">
- <e.g., "Stripe webhooks need ngrok in dev: `pnpm dev:tunnel`">

## OS-specific

### macOS
- <gotchas>

### Linux
- <gotchas>

### Windows / WSL2
- <gotchas>

## IDE quirks

- <e.g., "VS Code TypeScript server runs out of memory on large monorepo — set `typescript.tsserver.maxTsServerMemory: 8192` in workspace settings">

## CI quirks

- <e.g., "GitHub Actions runners use UTC; tests dependent on local TZ may fail. Set `TZ=UTC` in workflow env.">
