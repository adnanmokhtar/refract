# Domain scope vocabulary (authoritative)

The words that show where a domain's code lives. `scripts/scope-domain-rules.sh` compares them, at Phase 4.2, with the module names recorded in `.claude/_extracted-codebase.md`, and points the domain's rule at those real folders.

**Whole words of module names, never a glob guessed from the domain's name.** `**/*ai*` also matches `domain/`, and `**/*tenant*` matched half of one real repository. `ai-provider-settings` splits into `ai`, `provider`, `settings`; `domain` does not hold the word `ai`.

Every domain rule ships broad `paths:`, marked `paths-origin: pack-default-<sha8>`. A match replaces that default. `paths:` the owner wrote are never touched. Two safety rules:

1. **No module matches: the broad default stays.** A rule pointed at a folder that does not exist would never load.
2. **The matches cover more than `SCOPE_MAX_SHARE` (default 40%) of the modules: the broad default stays.** The concern is everywhere.

Adding a domain: a row here with its rule file, and no word so common that it matches unrelated modules.

## Table

| domain | rule file(s) | module-name tokens |
|---|---|---|
| ab-testing | ab-testing-discipline.md | experiment, experiments, ab, abtest, variant, variants, split |
| admin | admin-backoffice-discipline.md | admin, backoffice, console |
| ai | ai-cost-discipline.md | ai, llm, prompt, prompts, openai, anthropic, embedding, embeddings |
| analytics | analytics-tracking-discipline.md | analytics, tracking, telemetry, stats |
| audit-log | audit-log-discipline.md | audit, auditlog, activity |
| auth | auth-discipline.md | auth, authentication, authorization, login, session, sessions, rbac, permission, permissions |
| background-jobs | job-design.md | job, jobs, queue, queues, worker, workers, cron, scheduler |
| caching | caching-discipline.md | cache, caching, redis |
| compliance | data-retention.md | compliance, retention, gdpr, privacy, consent |
| data-pipeline | data-pipeline-discipline.md | pipeline, pipelines, etl, warehouse, ingestion |
| document-generation | document-generation-discipline.md | pdf, docx, invoice, invoices, document, documents |
| event-sourced | event-sourcing-discipline.md | eventstore, aggregate, aggregates, projection, projections, saga |
| feature-flags | flag-discipline.md | flag, flags, toggle, toggles, unleash, launchdarkly |
| file-upload | upload-safety.md | upload, uploads, attachment, attachments, storage |
| forms | forms-discipline.md | form, forms |
| i18n | i18n-localization-discipline.md | i18n, locale, locales, translation, translations, intl |
| import | import-ingest-discipline.md | import, imports, csv, xlsx |
| integrations | integrations-sync-discipline.md | integration, integrations, connector, connectors |
| ledger | ledger-integrity-discipline.md | ledger, journal, ledgers, posting, postings |
| media-processing | media-processing-discipline.md | media, image, images, video, videos, thumbnail, transcode |
| moderation | moderation-discipline.md | moderation, moderate, abuse |
| multi-tenant | multi-tenancy.md | tenant, tenants, tenancy, subscriber, subscribers |
| notifications | notification-discipline.md | notification, notifications, notify, mailer, sms, push |
| payment | payment-idempotency.md | payment, payments, billing, checkout, invoice, invoices, subscription, subscriptions, plan, plans |
| public-api | public-api-discipline.md | openapi, swagger, publicapi |
| rate-limiting | rate-limit-discipline.md | ratelimit, throttle, throttling, quota |
| real-time | realtime-discipline.md | realtime, websocket, websockets, socket, sockets, sse, pubsub, broadcast |
| reporting | reporting-export-discipline.md | report, reports, reporting, export, exports |
| scheduling | scheduling-discipline.md | schedule, scheduling, booking, bookings, appointment, appointments, availability |
| search | search-discipline.md | search, elasticsearch, opensearch, algolia, indexing |
| settings | settings-config-discipline.md | setting, settings, preference, preferences |
| streaming-delivery | streaming-delivery-discipline.md | streaming, hls, cdn, delivery |
| subscriptions | subscription-billing-discipline.md | subscription, subscriptions, plan, plans, entitlement, entitlements |
| webhook | webhook-signature-verification.md | webhook, webhooks, callback, callbacks |
| workflow | workflow-discipline.md | workflow, workflows, statemachine, approval, approvals |
