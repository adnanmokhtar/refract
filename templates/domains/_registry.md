# Technical-signal (domain) registry

The one list of **technical signals** `/setup-project` knows: concerns seen in the code that cut across a product (payment, webhook, search). What the product *is* lives in `templates/business-domains/`; the maker's discipline is a track, in `templates/packs/`.

Each `templates/domains/<key>/` ships `rules/`, `ai-patterns/`, `commands/`, `lenses/` and `_version.json`.

## Registry (implemented)

| Key | Detection signal | What it ships |
|---|---|---|
| `ab-testing` | experiment SDKs (Optimizely / Statsig / GrowthBook / Split / LaunchDarkly experiments), assignment / bucketing, exposure logging, variant configs | Deterministic assignment, exposure-logged, server-authoritative, mutual-exclusion, no peeking |
| `admin` | admin route namespaces / guards (`/admin`, `role=admin` / `is_staff`), impersonation / act-as, back-office frameworks (AdminJS / react-admin / Forest / Django admin) | Granular-capability, least-privilege, audited actions, safe impersonation, reauth for destructive ones |
| `ai` | LLM SDKs, prompt templates, embeddings DBs, agent frameworks | LLM calls, prompt-injection, evals, cost |
| `analytics` | product-analytics SDKs (Segment / Amplitude / Mixpanel / PostHog / GA), `track()` / `capture()` call-sites, event schemas / data layer | Typed tracking plan, consent, PII kept out, idempotent events; analytics is not the audit-log |
| `audit-log` | append-only audit / activity tables, who-did-what records, immutable event trail | Append-only, tamper-evident trail; coverage and integrity check |
| `auth` | auth libs (passport / next-auth / devise / spring-security), JWT/session middleware, password hashing (argon2/bcrypt), OAuth/OIDC clients, guards/RBAC | Sign-in and session rules, RBAC, access-control (IDOR) audit |
| `background-jobs` | bull / sidekiq / celery / temporal / agenda / cron | Job design, retry, idempotency |
| `caching` | cache clients (Redis / Memcached), CDN / `Cache-Control` / `ETag` config, `@Cacheable` / react-query / SWR | Cache-aside, stampede protection, tenant in the key, clear on write, TTL, fail-open |
| `compliance` | references to HIPAA / GDPR / PCI / SOC2 in code/docs/CI | Compliance-aware logging, PII and retention |
| `data-pipeline` | ETL frameworks (Airflow / Dagster / dbt / Spark / Beam), batch / backfill jobs, CDC, warehouse loads | Idempotent, checkpointed, schema-validated, backfill-safe runs; backfill isolation, watermark, DLQ quarantine |
| `document-generation` | PDF/DOCX libs (puppeteer / wkhtmltopdf / pdfkit / react-pdf), invoice/contract/statement templates, print stylesheets | Sandboxed render, injection and SSRF block, resource-cap, legal output, signed delivery |
| `event-sourced` | event-store / CQRS infra / projections | Aggregates, projections and their rebuild |
| `feature-flags` | LaunchDarkly / Unleash / Flagsmith / homegrown gates | Adding, using and removing a flag |
| `file-upload` | multipart endpoints, S3/GCS SDKs, virus-scan hooks | Upload flow, AV-scan, content-type allowlist |
| `forms` | form libs (react-hook-form / formik / zod / vee-validate), `<form>` handlers, validation schemas, multipart posts, captcha | Server-side validation, CSRF, idempotent submission, no mass assignment, rate-limit |
| `i18n` | i18n libs (i18next / react-intl / formatjs / vue-i18n / gettext), locale catalogs, ICU messages, `t()` call-sites, `Accept-Language` | Message catalog, plurals, locale negotiation, RTL, coverage check |
| `import` | bulk CSV/XLSX upload+parse endpoints, batch insert/upsert, parse libs (papaparse / xlsx / csv-parse), ingest jobs | Streamed parse, per-row checks, idempotent upsert, partial-failure policy, cross-tenant write, formula-injection, bounded-size |
| `integrations` | third-party SDKs (Salesforce / HubSpot / Slack / QuickBooks), OAuth-to-vendor clients, sync jobs, connector configs, stored vendor tokens | Encrypted per-tenant credentials, rate-aware retry with backoff, circuit-breaker, idempotent sync, reconcile |
| `ledger` | journal/entries tables, double-entry, balance columns, wallet/credits, debit/credit transactions | Append-only, immutable, balanced entries, reversing-entries, idempotent posting, overspend-locked, reconciled |
| `media-processing` | image/video toolchains (sharp / ImageMagick / ffmpeg), transcode / thumbnail jobs, CDN image pipelines, EXIF handling | Magic-byte check, resource limits, codec hardening, EXIF strip, async transcode, signed delivery |
| `moderation` | report/flag tables, moderation queues, content-scanning (Perspective / Hive / Rekognition), ban/suspend, profanity/CSAM hooks | Scan before serve, illegal-content report, audited action, appeal, reporter PII shield |
| `multi-tenant` | tenant_id columns / row-level-security / per-tenant DB | Tenant isolation rule and pattern, leak audit |
| `notifications` | email/SMS/push providers, template engines | Templates and channels, preferences, one send per event |
| `payment` | Stripe / Paddle / Adyen / PSP SDKs, webhook signatures | PCI-aware flow, idempotency, reconcile |
| `public-api` | public/versioned routes (`/v1`), OpenAPI specs, API-key auth, published SDKs, deprecation/rate-limit headers | Versioned contract, DTO not model, scoped-hashed-keys, pagination, deprecation, idempotent-POST |
| `rate-limiting` | rate-limit middleware (express-rate-limit / @nestjs/throttler / rack-attack), Redis token buckets, 429 handlers | Algorithm, shared counter, limiter pattern |
| `real-time` | websockets / SSE / WebRTC / pub-sub | Connection lifecycle, sign-in, backpressure |
| `reporting` | report/export endpoints, CSV/XLSX generation, BI/analytics queries, scheduled report jobs | Async, streaming, read-replica report generation; tenant scope; query profile |
| `scheduling` | calendar / availability / appointment tables, RRULE / iCal, slot generation, recurrence, timezone handling | UTC and zone, RRULE, DST, no-double-book, conflict-free slots |
| `search` | Elasticsearch / Algolia / Typesense / Meilisearch / pgvector | Indexing, relevance, access filter |
| `settings` | settings/preferences tables, config services, org/user settings UIs, env+db config merge | Typed schema, precedence, encrypt secrets, scoped cache, audit-changes |
| `streaming-delivery` | HLS/DASH/CMAF manifests (`.m3u8`/`.mpd`), media-segment serving, `EXT-X-KEY` / DRM license endpoints, byte-range/`206` handlers, hls.js / Shaka / fluent-ffmpeg packaging-to-deliver, segment encryption/decryption (AES-128 / SAMPLE-AES / CENC) | Manifests, ranges, adaptive bitrate; entitlement-gate, key-custody, cleartext containment |
| `subscriptions` | Stripe Billing / Paddle / Chargebee subscriptions, plan/price tables, recurring invoices, dunning | Billing lifecycle, server-derived entitlements, proration, dunning |
| `webhook` | endpoints labelled "webhook", signature verification, replay-protection | Signature check, replay and repeat protection, idempotency |
| `workflow` | app-level state machines (xstate / aasm / spring-statemachine), status columns with transitions, approval flows | Transition table, guarded, idempotent, audited moves, optimistic lock, saga compensation |

## Registry (cataloged but generate-on-detection)

Reserved keys with no folder. When a project shows one, the run researches it and writes the files into the project, never into `~/.claude/templates/`. In brackets: the implemented domain it must not repeat.

- **Infrastructure:** `event-driven` (broker topology; not `workflow`, `event-sourced`), `workflow-orchestration` (Temporal, Step Functions; not `workflow`), `mlops` (not `ai`, `data-pipeline`), `gitops`, `desktop-apps`, `developer-portal`
- **Content and engagement:** `comments` (`moderation`, `real-time`), `reviews-ratings` (`moderation`), `content-versioning` (`audit-log`), `taxonomy`, `activity-feed` (`notifications`, `real-time`), `recommendations` (`ai`, `analytics`), `onboarding`, `cms` (`workflow`)
- **Identity and commerce:** `user-team-management` (`auth`, `multi-tenant`), `api-keys` (`public-api`), `invoicing` (`payment`, `document-generation`), `tax` (`payment`), `gamification`

## Reviewer and lens per domain (Phase 6)

A reviewer reads `.claude/lenses/<key>-review.md` when its brief names it. Each domain's `_version.json` decides; this is a copy to read.

| Reviewer | Pack | Domains |
|---|---|---|
| `code-reviewer` | code-quality | `ab-testing`, `analytics`, `feature-flags`, `forms`, `ledger`, `payment`, `settings`, `subscriptions`, `workflow` |
| `security-auditor` | security | `admin`, `ai`, `audit-log`, `auth`, `compliance`, `document-generation`, `file-upload`, `media-processing`, `moderation`, `multi-tenant`, `public-api`, `rate-limiting`, `webhook` |
| `operability-reviewer` | delivery | `background-jobs`, `event-sourced`, `integrations`, `notifications`, `real-time`, `scheduling`, `streaming-delivery` |
| `performance-reviewer` | delivery | `caching`, `search` |
| `schema-reviewer` | database | `data-pipeline`*, `import`*, `reporting`* |
| `ux-reviewer` | ui-ux | `i18n`* |

`*` falls back to `code-reviewer` when that pack is not installed.

## Maintenance

- **Add:** the folder with its four kinds and `_version.json` (`reviewer`, `lens`), a row above, a row in `_scope-vocabulary.md`.
- **Rename:** never in place. Add the new key; mark the old one `deprecated: true`, `replaced_by: <new-key>`.
- **Promote:** move the key from the second list to the first.

## Relevance Filter

`commands/setup-project.md` Appendix B decides which signals matter to a project; Phase 4.4 applies only those.
