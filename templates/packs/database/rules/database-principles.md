---
paths:
  - "**/*.{ts,tsx,mts,cts,js,jsx,mjs,cjs,vue,svelte,astro}"
  - "**/*.{py,pyi,rb,php,go,rs,java,kt,kts,scala,groovy,cs,fs,vb,swift,m,mm,dart}"
  - "**/*.{ex,exs,erl,hrl,clj,cljs,cljc,hs,ml,elm,lua,pl,pm,r,R,jl,zig,nim,cr,c,h,cc,cpp,cxx,hpp}"
  - "**/*.{sql,prisma,graphql,gql,proto}"
  - "**/*.{html,htm,css,scss,sass,less,styl,pcss}"
  - "**/*.{erb,haml,slim,hbs,handlebars,ejs,njk,liquid,twig,cshtml,razor,jinja,jinja2,j2,mustache,pug,mjml,tex}"
  - "**/*.{yml,yaml,json,jsonc,json5,toml,ini,cfg,conf,properties,xml,env,plist,gradle}"
  - "**/migrations/**"
  - "**/migrate/**"
  - "**/alembic/versions/**"
  - "**/prisma/migrations/**"
  - "**/db/migrate/**"
paths-origin: pack-default-6d96769b
name: database-principles
description: Database Principles
kind: rule
pack: database
severity: must
applies-to: database-track, every-code-writing-task-in-database
---

# Database Principles

> **Hard rule.** The schema changes only through reviewed migrations, never `synchronize`, `db push` or `create_all` in production. Every list has a `LIMIT`. Every rule the data must keep lives in the database. No network call inside a transaction.

## Must

- **Keys:** UUID v7 or 64-bit, never 32-bit. References are real foreign keys, `ON DELETE` stated, with an index that starts with them (Postgres makes none; InnoDB does).
- **Unique** for every value the code treats as unique, in its scope (tenant, letter case, soft delete). A check in code loses the race.
- **Types:** instants with a zone (MySQL: `DATETIME(6)`, always UTC); money per `THR-MONEY` (DATA-9); `NOT NULL` by default; CHECK for states and ranges.
- **Queries:** bound parameters only. Tenant and soft-delete filters on every custom one. Only the columns used. One read for a list, never one per row.
- **Contended values:** an atomic update, row lock or version check; locks in one order; retry the whole transaction. Every statement uses the transaction's own handle.
- **Connections:** one bounded pool per process, `pool × instances` under the server's limit; statement, lock and idle-in-transaction timeouts all set. A read that must see a fresh write goes to the primary.
- **Migrations:** name the lock the engine takes, set a lock timeout, build indexes online, split breaking changes across releases, ship a `down`.
- **Indexes:** equality columns, then range or sort; each earns its write cost. Never drop one behind a unique rule or foreign key.
- **Personal data:** a declared retention period and a working erasure path.
- **Backups:** a restore is tested on a schedule; an untested backup does not exist.
- **Text search** on a large table: the engine's own index, ranked. Never a leading wildcard.

Method: the matching `ai/patterns/` file. Syntax: `.claude/references/<engine>.md`. Checked by `/db-audit`, closed by `/db-fix`, graded by `@schema-reviewer`.
