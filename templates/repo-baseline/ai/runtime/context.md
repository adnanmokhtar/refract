# Runtime context — project-specific gotchas
<!-- refract:registry — rows are added as work happens; an empty one is its correct state, not an unwritten stub -->

THIS project's quirks; general rules are in `.claude/rules/`. Add an entry when debugging ends at one, date it if it will expire, delete it when it no longer applies.

## Categories

### Build + dev

- <e.g., "Run `pnpm dev` from `/api`, not workspace root — workspace-level run starts wrong port">
- <e.g., "Hot reload doesn't pick up changes to `prisma/schema.prisma` — restart server after schema edits">

### Database

- <e.g., "`migrations/0042_add_phone_index.sql` was applied manually in prod (out-of-band) — TypeORM thinks it's pending. Mark resolved in `migrations` table">
- <e.g., "Row-level security (RLS) is enabled on `tenants` table — test with `SET app.current_tenant = 'X'` or queries return empty">

### External APIs

- <e.g., "The provider retries a failed webhook — the handler MUST be idempotent and answer before its timeout">
- <e.g., "Stripe does not guarantee the order of its events — don't rely on it">

### Background jobs

- <e.g., "BullMQ workers don't pick up jobs in dev unless `REDIS_HOST=localhost` is set explicitly (default `redis://redis` is for Docker)">

### Production-only quirks

- <e.g., "DNS TTL for `*.ourapp.com` is 1h — DNS changes propagate slowly; plan for it">
- <e.g., "Cloudflare strips `X-Forwarded-For` header in some configs; rely on `CF-Connecting-IP` instead">

### Things that look broken but aren't

- <e.g., "First request after deploy is slow (Lambda cold-start); not a bug">
- <e.g., "TypeScript shows error on `req.user` even though it's typed in `Request` augmentation — ts-server bug; restart language server">
