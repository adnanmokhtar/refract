#!/usr/bin/env bash
# detect-tracks.sh — signal-driven pack scoping for /setup-project.
#
# Reads <target>/package.json, manifest files, top-level dirs, sibling
# V1/V2 layout, and emits ONLY the packs that apply to this project.
#
# Replaces the "scan all 17 packs when no tracks declared" fallback that
# pollutes frontend projects with backend/database/devops/mobile content.
#
# TWO sources, unioned:
#   1. DEPENDENCY + LAYOUT SIGNALS — matched by package FAMILY, never by one
#      exact name. Package names move (`bull` -> `bullmq`, `ioredis` -> `keyv`,
#      `aws-sdk` -> `@aws-sdk/client-*`) and an exact-name test silently stops
#      firing the day they do.
#   2. ALREADY-INSTALLED PACK ARTIFACTS — a pack whose own files are on disk is
#      in scope whether or not its dependency signal still matches. Without this
#      an installed pack goes unrecorded and its files rot unreconciled. See the
#      "Already-installed packs (seed from disk)" block near the end.
#
# Usage:
#   detect-tracks.sh <target-repo> [--write] [--quiet]
#
# Flags:
#   --write   — write detected tracks into <target>/.claude/codebase-profile.md
#               under a managed `## Tracks (auto-detected)` block. Idempotent.
#   --quiet   — suppress signal trace; only emit final track list.
#
# Output:
#   stdout — one track per line (alphabetical)
#   stderr — signal trace ("found vue → frontend", etc.) unless --quiet
#
# Exit codes:
#   0 — clean
#   1 — target missing
#   2 — usage error

set -euo pipefail
# Windows: jq ends its lines with CRLF there, unless told not to.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || ! type -P jq >/dev/null || if command jq -bn 1 >/dev/null 2>&1; then jq() { command jq -b "$@"; }; else jq() { command jq "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"; }; fi # -b came in 1.7
export LC_ALL=C

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <target-repo> [--write] [--quiet]" >&2
  exit 2
fi

TARGET="$1"; shift

# shellcheck source=/dev/null
. "$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_repo-shape.sh"

WRITE=0
SELECTED=0
QUIET=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --write) WRITE=1; shift ;;
    --selected) SELECTED=1; shift ;;
    --quiet) QUIET=1; shift ;;
    *)       echo "unknown arg: $1" >&2; exit 2 ;;
  esac
done

[[ -d "$TARGET" ]] || { echo "ERR: target not found: $TARGET" >&2; exit 1; }

# NOTE: returns 0 even when quiet — a bare `[[…]] && echo` would yield exit 1
# under `set -e` when QUIET=1 and abort the whole run on the first trace call.
trace() { [[ $QUIET -eq 0 ]] && echo "  • $*" >&2; return 0; }
add()   { TRACKS+=("$1"); }

declare -a TRACKS=()
# ---------- Universal tracks (always applicable) ----------
# `security` is ALWAYS-ON. templates/phases/phase-2-profile.md § 2.6.a and
# templates/phases/phase-4.0-preflight.md § minimum-artifacts Rule 1 both say so in as many
# words ("These are the four tracks every project gets, full stop"), but this list omitted it
# and the track was only ever added on an auth/crypto DEPENDENCY signal. When that signal did
# not fire the track was never selected, pack-coverage-scan.sh never scanned it, and it could
# not emit a single gap row — so every security gate reported green while 0 of 18 security
# artifacts were installed. Measured on a live multi-tenant seller portal handling bearer
# tokens, refresh rotation and payment configuration: 0/6 agents, 0/4 commands, 0/1 rules,
# 0/3 ai-patterns, 0/4 skills. A track that cannot produce a gap row is not a default, it is
# an absence.
# FIVE, as those pages and templates/packs/_registry.md say. `business` and `testing` stood here too,
# so a repo with no test and no money in it got both packs whole; each now needs its signal, below.
trace "universal: delivery, security, code-quality, learning, documentation"
# `delivery` is ALWAYS-ON and FIRST: it owns the bare /add-feature (the cross-stack run orchestrator,
# architecture proposal Phase 4); phase-4.2 applies tracks in this order, so a stack pack's
# add-feature.md lands beside it as the add-feature.<stack>.md lane preset, never in its place.
add delivery
add security
add code-quality
add learning
add documentation

# ---------- Read package.json once if it exists ----------
PKG="$TARGET/package.json"
PKG_DEPS=""
# All declared deps + devDeps + peerDeps as a single space-joined string for grep.
# jq-first: the awk parser below silently returns ZERO keys on minified/compact
# JSON (no per-line braces to anchor on). Fall back to awk only when jq is
# missing OR jq yields nothing (e.g. malformed JSON jq couldn't parse).
parse_pkg_deps() {
  if command -v jq >/dev/null 2>&1; then
    jq -r '[(.dependencies//{}|keys[]),(.devDependencies//{}|keys[]),(.peerDependencies//{}|keys[])] | .[]' "$1" 2>/dev/null
  fi
}
parse_pkg_deps_awk() {
  awk '
    /"(dependencies|devDependencies|peerDependencies)"[[:space:]]*:/ { in_block=1; next }
    in_block && /^[[:space:]]*}/ { in_block=0; next }
    in_block && /"[^"]+"[[:space:]]*:/ {
      gsub(/^[[:space:]]*"/, "")
      sub(/"[[:space:]]*:.*$/, "")
      print
    }
  ' "$1" 2>/dev/null
}
_read_pkg_deps() {
  local out
  out=$(parse_pkg_deps "$1" | tr '\n' ' ')
  [[ -n "${out// /}" ]] || out=$(parse_pkg_deps_awk "$1" | tr '\n' ' ')
  printf '%s ' "$out"
}

if [[ -f "$PKG" ]]; then
  PKG_DEPS=$(_read_pkg_deps "$PKG")
fi

# ---------- Monorepo: the root package.json is not where the frameworks live ----------
# A turbo / pnpm / npm / yarn / nx / lerna workspace root declares BUILD TOOLING and
# nothing else — eslint, prettier, turbo, typescript. Reading only the root therefore
# classified a real monorepo holding a React+Vite+Tailwind app and a NestJS+Fastify API
# as having NO frontend, NO backend and NO ui-ux, and it took the ten universal/seeded
# tracks instead. Measured on that repo: 0 of the 3 correct stack tracks detected.
#
# So when a workspace marker is present, fold every workspace package's deps into
# PKG_DEPS. Union, never replacement: the root's own deps still count, and a
# single-package repo is untouched because none of these markers exist.
# Shape resolution lives in scripts/_repo-shape.sh so detect-mcp.sh and every later caller
# answer identically; adding a layout there teaches all of them at once.
_ws_found=0
while IFS= read -r _wpkg; do
  [[ -n "$_wpkg" ]] || continue
  PKG_DEPS="$PKG_DEPS$(_read_pkg_deps "$_wpkg")"
  _ws_found=$((_ws_found + 1))
done < <(workspace_pkg_jsons "$TARGET")
[[ $_ws_found -gt 0 ]] && trace "monorepo workspace: folded deps from $_ws_found package.json file(s) below the root"

has_dep() {
  [[ " $PKG_DEPS " == *" $1 "* ]]
}

has_dep_prefix() {
  [[ " $PKG_DEPS " == *" $1"* ]]
}

# ---------- Frontend ----------
FRONTEND=0
MOBILE=0
if has_dep vue || has_dep_prefix '@vue/' || has_dep react || has_dep_prefix '@types/react' \
   || has_dep '@angular/core' || has_dep svelte || has_dep solid-js || has_dep qwik \
   || has_dep next || has_dep nuxt || has_dep remix || has_dep preact \
   || has_dep '@nuxtjs/' || [[ -f "$TARGET/vite.config.ts" || -f "$TARGET/vite.config.js" ]] \
   || [[ -f "$TARGET/next.config.js" || -f "$TARGET/next.config.mjs" ]] \
   || [[ -f "$TARGET/svelte.config.js" || -f "$TARGET/angular.json" ]] \
   || [[ -d "$TARGET/src/components" || -d "$TARGET/src/pages" || -d "$TARGET/src/views" ]]; then
  FRONTEND=1
  trace "frontend signals → frontend"
  add frontend
fi

# ---------- Backend ----------
BACKEND=0
if has_dep express || has_dep fastify || has_dep koa || has_dep '@nestjs/core' \
   || has_dep hapi || has_dep restify || has_dep '@hapi/hapi'; then
  BACKEND=1
  trace "node backend framework → backend"
  add backend
fi
# Python backend
# Precedence: `A || B && C` binds as `A || (B && C)` — the old form let the
# grep gate the requirements.txt branch only. Group the requirement-file checks
# explicitly. grep is case-insensitive (-i) and NOT line-anchored, so pinned/
# extras specs like "Django==4.2" or "fastapi[all]" still match. Cover
# requirements.txt, pyproject.toml, and Pipfile as dependency sources.
PY_BACKEND_RE='(django|fastapi|flask|tornado|starlette)'
if [[ -f "$TARGET/manage.py" ]] \
   || { [[ -f "$TARGET/requirements.txt" ]] && grep -qiE "$PY_BACKEND_RE" "$TARGET/requirements.txt" 2>/dev/null; } \
   || { [[ -f "$TARGET/pyproject.toml" ]] && grep -qiE "$PY_BACKEND_RE" "$TARGET/pyproject.toml" 2>/dev/null; } \
   || { [[ -f "$TARGET/Pipfile" ]] && grep -qiE "$PY_BACKEND_RE" "$TARGET/Pipfile" 2>/dev/null; }; then
  BACKEND=1
  trace "python backend → backend"
  add backend
fi
# Go backend
if [[ -f "$TARGET/go.mod" ]] && grep -qE '(gin|echo|fiber|chi|net/http)' "$TARGET/go.mod" 2>/dev/null; then
  BACKEND=1
  trace "go backend → backend"
  add backend
fi
# Ruby backend
if [[ -f "$TARGET/Gemfile" ]] && grep -qE "rails|sinatra|grape" "$TARGET/Gemfile" 2>/dev/null; then
  BACKEND=1
  trace "ruby backend → backend"
  add backend
fi
# PHP backend
if [[ -f "$TARGET/composer.json" ]] && grep -qE '"laravel/|"symfony/|"slim/' "$TARGET/composer.json" 2>/dev/null; then
  BACKEND=1
  trace "php backend → backend"
  add backend
fi

# ---------- Database ----------
HAS_DB=0
if [[ -d "$TARGET/migrations" || -d "$TARGET/db/migrate" || -d "$TARGET/prisma" \
      || -d "$TARGET/alembic" ]] \
   || [[ -f "$TARGET/knexfile.js" || -f "$TARGET/knexfile.ts" \
         || -f "$TARGET/prisma/schema.prisma" || -f "$TARGET/alembic.ini" \
         || -f "$TARGET/schema.sql" ]] \
   || has_dep prisma || has_dep '@prisma/client' || has_dep sequelize || has_dep typeorm \
   || has_dep drizzle-orm || has_dep mikro-orm || has_dep mongoose || has_dep knex \
   || has_dep_prefix '@mikro-orm/' || has_dep pg || has_dep mysql2 || has_dep better-sqlite3 \
   || has_dep kysely || has_dep objection || has_dep '@supabase/supabase-js'; then
  trace "DB tooling → database"
  add database
  HAS_DB=1
fi

# The block above reads npm alone, so a Laravel, Django, Spring, Go or Rails backend with a
# database got no database pack — and with it no schema-reviewer, no /add-migration and no
# database-principles rule. Each ecosystem's own manifest and migration layout, read here.
DB_MANIFEST=0
if [[ -d "$TARGET/database/migrations" || -d "$TARGET/src/main/resources/db/migration" \
      || -d "$TARGET/src/main/resources/db/changelog" ]] \
   || find "$TARGET" -maxdepth 4 -path '*/migrations/0001_*.py' -not -path '*/node_modules/*' -print -quit 2>/dev/null | grep -q . \
   || { [[ -f "$TARGET/composer.json" ]] && grep -qE '"(laravel/framework|doctrine/orm|doctrine/dbal|illuminate/database)"' "$TARGET/composer.json" 2>/dev/null; } \
   || ( for f in requirements.txt pyproject.toml Pipfile; do [[ -f "$TARGET/$f" ]] && grep -qiE '(^|[^a-z])(django|sqlalchemy|sqlmodel|psycopg|asyncpg|pymysql|peewee|tortoise-orm|alembic)([^a-z]|$)' "$TARGET/$f" 2>/dev/null && exit 0; done; exit 1 ) \
   || { [[ -f "$TARGET/go.mod" ]] && grep -qE '(gorm\.io|jmoiron/sqlx|jackc/pgx|entgo\.io|lib/pq|go-sql-driver/mysql|uptrace/bun)' "$TARGET/go.mod" 2>/dev/null; } \
   || ( for f in pom.xml build.gradle build.gradle.kts; do [[ -f "$TARGET/$f" ]] && grep -qE '(spring-boot-starter-data-jpa|spring-boot-starter-jdbc|hibernate|flyway|liquibase|mybatis|jooq)' "$TARGET/$f" 2>/dev/null && exit 0; done; exit 1 ) \
   || { [[ -f "$TARGET/Gemfile" ]] && grep -qE "gem ['\"](rails|activerecord|pg|mysql2|sequel)['\"]" "$TARGET/Gemfile" 2>/dev/null; }; then
  DB_MANIFEST=1
fi
if [[ "$DB_MANIFEST" -eq 1 ]]; then
  trace "DB layout / non-npm ORM → database"
  add database
  HAS_DB=1
fi

# ---------- DevOps ----------
DEVOPS=0
if [[ -f "$TARGET/Dockerfile" || -f "$TARGET/docker-compose.yml" || -f "$TARGET/docker-compose.yaml" \
      || -f "$TARGET/Makefile" ]] \
   || [[ -d "$TARGET/.github/workflows" ]] \
   || [[ -f "$TARGET/.gitlab-ci.yml" || -f "$TARGET/.circleci/config.yml" ]]; then
  DEVOPS=1
  trace "CI / container → devops"
  add devops
fi

# ---------- Infrastructure ----------
if compgen -G "$TARGET/*.tf" >/dev/null 2>&1 \
   || [[ -d "$TARGET/terraform" || -d "$TARGET/pulumi" || -d "$TARGET/infra" \
         || -d "$TARGET/k8s" || -d "$TARGET/kubernetes" \
         || -f "$TARGET/cdk.json" || -f "$TARGET/Pulumi.yaml" \
         || -f "$TARGET/kustomization.yaml" || -f "$TARGET/skaffold.yaml" ]]; then
  trace "IaC manifest → infrastructure"
  add infrastructure
fi

# ---------- Mobile ----------
if [[ -d "$TARGET/ios" && -d "$TARGET/android" ]] \
   || [[ -f "$TARGET/pubspec.yaml" ]] \
   || [[ -f "$TARGET/app.json" && -f "$TARGET/expo-env.d.ts" ]] \
   || has_dep react-native || has_dep '@capacitor/core' || has_dep '@ionic/core' \
   || has_dep expo; then
  MOBILE=1
  trace "mobile signals → mobile"
  add mobile
fi

# ---------- UI/UX (any project with a UI surface — web OR mobile) ----------
# Placed after Mobile because it depends on both flags.
#
# This was `if [[ $FRONTEND -eq 1 ]]` and silently excluded every Flutter /
# React-Native / Expo app, which contradicted the pack it gates: /redesign and
# /art-direct both declare "Frontend / mobile only" in their own Stack scope,
# and /polish's mobile route is documented as dispatching platform-conventions-audit
# "PLUS reused frontend skills". The pack advertised mobile; the detector denied it,
# so a Flutter app with a full token layer and a shared widget library got no
# design-system tooling at all. A mobile app has tokens, spacing and type scales,
# states, contrast and text direction exactly like a web app — the pack's content is
# platform-agnostic, and forking a parallel mobile-design pack would reproduce the
# very split templates/packs/ui-ux/ai-patterns/design-systems.md exists to prevent.
if [[ $FRONTEND -eq 1 || $MOBILE -eq 1 ]]; then
  if has_dep tailwindcss || has_dep '@emotion/react' || has_dep styled-components \
     || has_dep '@radix-ui/react-slot' || has_dep '@headlessui/react' \
     || has_dep '@mui/material' || has_dep '@chakra-ui/react' || has_dep mantine \
     || has_dep_prefix '@mantine/' || has_dep bootstrap || has_dep bulma \
     || has_dep primevue || has_dep_prefix 'primevue' \
     || has_dep '@storybook/vue3' || has_dep '@storybook/react' \
     || [[ -d "$TARGET/.storybook" ]]; then
    trace "ui library / design system → ui-ux"
    add ui-ux
  elif [[ $MOBILE -eq 1 ]]; then
    trace "mobile UI surface — adding ui-ux (tokens, states, contrast and direction are not web-only)"
    add ui-ux
  else
    trace "frontend without explicit UI library — adding ui-ux anyway (every UI project benefits)"
    add ui-ux
  fi
fi

# ---------- Observability ----------
if has_dep_prefix '@sentry/' || has_dep_prefix '@opentelemetry/' \
   || has_dep datadog-metrics || has_dep dd-trace \
   || has_dep pino || has_dep winston || has_dep bunyan \
   || has_dep prom-client; then
  trace "telemetry / logging libs → observability"
  add observability
fi

# ---------- Performance ----------
# TWO signal classes, not one. The shipped test looked only for FRONTEND perf
# tooling (Lighthouse / LHCI) plus a bare `benchmark/` dir, so a server whose
# whole architecture is a latency decision — a Redis cache in front of the DB, a
# throttler on the edge, a queue moving work off the request path — scored zero
# and the pack stayed undetected while its rules sat installed on disk.
PERF=0
# 1. Explicit perf / benchmark / load-test tooling, any tier.
if has_dep '@lhci/cli' || has_dep lighthouse || has_dep lighthouse-ci \
   || has_dep clinic || has_dep_prefix '@clinic/' || has_dep 0x \
   || has_dep autocannon || has_dep k6 || has_dep_prefix '@k6io/' \
   || has_dep artillery || has_dep_prefix 'artillery-' || has_dep loadtest \
   || has_dep benchmark || has_dep tinybench || has_dep mitata \
   || has_dep why-is-node-running \
   || [[ -f "$TARGET/.lighthouserc.json" || -f "$TARGET/.lighthouserc.js" \
         || -f "$TARGET/.lighthouserc.yml" || -f "$TARGET/lighthouserc.js" ]] \
   || [[ -d "$TARGET/benchmark" || -d "$TARGET/benchmarks" \
         || -d "$TARGET/load-tests" || -d "$TARGET/loadtest" ]]; then
  PERF=1
  trace "perf / benchmark / load-test tooling → performance"
fi
# 2. Server-side latency machinery. A cache, a rate limiter or a throttler is
# installed BECAUSE throughput and tail latency are being managed. Matched by
# FAMILY, not exact name: `keyv` / `@keyv/redis` / `cache-manager` /
# `@nestjs/cache-manager` are the indirections that keep `ioredis` — the only
# cache name the old test knew — out of package.json entirely.
if has_dep ioredis || has_dep redis || has_dep_prefix '@redis/' \
   || has_dep keyv || has_dep_prefix '@keyv/' \
   || has_dep cache-manager || has_dep_prefix 'cache-manager-' \
   || has_dep_prefix '@nestjs/cache-manager' \
   || has_dep memcached || has_dep memjs \
   || has_dep_prefix '@nestjs/throttler' || has_dep express-rate-limit \
   || has_dep rate-limiter-flexible || has_dep_prefix '@fastify/rate-limit' \
   || has_dep koa-ratelimit || has_dep_prefix '@upstash/ratelimit'; then
  PERF=1
  trace "cache / rate-limit / throttle layer → performance"
fi
# 3. Non-node perf tooling — same widening, other manifests.
if { [[ -f "$TARGET/requirements.txt" ]] && grep -qiE '(locust|pytest-benchmark|py-spy|scalene|memray)' "$TARGET/requirements.txt" 2>/dev/null; } \
   || { [[ -f "$TARGET/pyproject.toml" ]] && grep -qiE '(locust|pytest-benchmark|py-spy|scalene|memray)' "$TARGET/pyproject.toml" 2>/dev/null; } \
   || { [[ -f "$TARGET/go.mod" ]] && grep -qiE '(pprof|vegeta|k6)' "$TARGET/go.mod" 2>/dev/null; }; then
  PERF=1
  trace "python / go perf tooling → performance"
fi
if [[ $PERF -eq 1 ]]; then
  add performance
elif [[ $FRONTEND -eq 1 ]]; then
  # Every shipped UI benefits from a perf budget (Core Web Vitals / bundle size),
  # exactly like ui-ux above — don't gate the pack behind Lighthouse already being
  # wired (chicken-and-egg: you need the pack to know you should add Lighthouse).
  trace "frontend without explicit perf tooling — adding performance anyway (every UI ships with a perf budget)"
  add performance
elif [[ $HAS_DB -eq 1 ]]; then
  # A project with a database is exactly where a per-row query, a re-read or a usually-empty
  # poll costs the most, and the full gate's performance review needs this pack to
  # run at all. Keyed on the database alone: BACKEND is never set for a Spring/JPA or a stdlib Go
  # service, and those got the database pack but no performance review.
  trace "a database — adding performance (the standards gate's performance review runs from it)"
  add performance
fi

# ---------- Testing, business: from the file names ----------
# Testing: a test file, a test folder or a runner's config. Business: a file or folder named for
# money, orders, tenants or a domain model. Names are enough: both packs read the code themselves.
_paths=$(find "$TARGET" -maxdepth 7 \( -name node_modules -o -name .git -o -name vendor -o -name dist -o -name build -o -name .venv \
           -o -name venv -o -name .claude -o -path "$TARGET/ai" -o -name coverage \) -prune -o -type f -print 2>/dev/null \
         | sed "s|^$TARGET/||" || true)
if grep -qE '(^|/)(tests?|__tests__|specs?|e2e|cypress)/|[._-](test|spec|cy)\.[a-z]+$|(^|/)test_[^/]*\.py$|_test\.(go|py|dart|exs)$|_spec\.rb$|Tests?\.(java|kt|cs|php)$|(^|/)(jest|vitest|playwright|cypress|karma)\.config\.|(^|/)(pytest\.ini|phpunit\.xml|conftest\.py)' <<<"$_paths" \
   || has_dep jest || has_dep vitest || has_dep mocha || has_dep '@playwright/test' || has_dep cypress; then
  trace "tests or a test runner → testing"
  add testing
fi
if grep -qiE '(^|/)(domain|entities|models?)/|\.(entity|aggregate|model)\.[a-z]+$|(^|[/._-])(billing|invoices?|payments?|orders?|pricing|prices?|subscriptions?|wallets?|ledgers?|checkout|refunds?|payouts?|tenants?|accounting)([/._-]|$)|(billing|invoice|payment|order|pricing|subscription|wallet|ledger|tenant)[a-z]*\.(java|kt|cs|rb|php|swift|dart|py|go)$' <<<"$_paths"; then
  trace "domain model, money or tenant files → business"
  add business
fi
unset _paths

# ---------- AI engineering ----------
# A product that calls an LLM. There was no rule at all until 2026-10-19, so the pack was never
# selected. MEASURED on a real NestJS monorepo with an 18-tool assistant and credit-metered order
# extraction: it calls an OpenAI-compatible gateway over raw HTTP and declares no provider SDK, so
# a dependency-only rule still misses it — the wire lane below is what sees it. The lanes match
# detect-signals.sh `llm_usage_detected` and the ai-engineering pack's llm-sites.py, every one
# word-bounded (`cohere` inside "coherence" is not a provider). `/v1/messages` alone is an SMS API;
# a bare `max_tokens` is a token bucket; tests and fixtures never count.
AI_EV=""
if has_dep openai || has_dep '@anthropic-ai/sdk' || has_dep ai || has_dep_prefix '@ai-sdk/' \
   || has_dep langchain || has_dep_prefix '@langchain/' || has_dep llamaindex \
   || has_dep '@google/genai' || has_dep '@google/generative-ai' || has_dep '@mistralai/mistralai' \
   || has_dep cohere-ai || has_dep ollama || has_dep '@modelcontextprotocol/sdk' || has_dep '@openai/agents' \
   || has_dep '@aws-sdk/client-bedrock-runtime'; then
  AI_EV="LLM SDK / framework / MCP SDK dependency"
fi
_ai_py='^[[:space:]]*"?(openai|anthropic|langchain[a-z_-]*|langgraph|llama-index[a-z_-]*|llama_index|google-genai|google-generativeai|mistralai|cohere|ollama|litellm|mcp|openai-agents)[[:space:]]*([=<>~!;,"[]|$)'
if [[ -z "$AI_EV" ]]; then
  while IFS= read -r _m; do
    [[ -n "$_m" ]] || continue
    if grep -v '^[[:space:]]*#' "$_m" 2>/dev/null | grep -qE "$_ai_py"; then AI_EV="LLM SDK in ${_m#"$TARGET"/}"; break; fi
  done < <(find -L "$TARGET" -maxdepth 4 \( -name node_modules -o -name .git -o -name .venv -o -name vendor \) -prune -o -type f \( -name pyproject.toml -o -name 'requirements*.txt' \) -print 2>/dev/null | head -50)
fi
if [[ -z "$AI_EV" && -f "$TARGET/go.mod" ]] && grep -qE 'github\.com/(openai/openai-go|sashabaranov/go-openai|anthropics/anthropic-sdk-go|tmc/langchaingo)|google\.golang\.org/genai' "$TARGET/go.mod" 2>/dev/null; then
  AI_EV="LLM SDK in go.mod"
fi
_ai_grep() {  # $1 = ERE; source files under the target, tests and fixtures excluded; prints matching files
  grep -rlE --include='*.ts' --include='*.tsx' --include='*.mts' --include='*.js' --include='*.jsx' --include='*.mjs' \
    --include='*.py' --include='*.go' --include='*.rb' --include='*.java' --include='*.kt' --include='*.cs' --include='*.php' \
    --exclude-dir=node_modules --exclude-dir=.git --exclude-dir=dist --exclude-dir=build --exclude-dir=vendor --exclude-dir=.venv \
    --exclude-dir=test --exclude-dir=tests --exclude-dir=__tests__ --exclude-dir=spec --exclude-dir=e2e --exclude-dir=fixtures \
    --exclude-dir=__fixtures__ --exclude-dir=mocks --exclude-dir=__mocks__ --exclude-dir=testdata --exclude-dir=.claude --exclude-dir=ai \
    --exclude='*.spec.*' --exclude='*.test.*' --exclude='test_*.py' --exclude='*_test.go' -- "$1" "$TARGET" 2>/dev/null || true
}
if [[ -z "$AI_EV" ]]; then
  _f="$(_ai_grep '/chat/completions|/v1/responses|:(stream)?generateContent' | head -1)"
  [[ -n "$_f" ]] && AI_EV="LLM endpoint in ${_f#"$TARGET"/} (no SDK)"
fi
if [[ -z "$AI_EV" ]]; then
  while IFS= read -r _f; do
    [[ -n "$_f" ]] || continue
    if grep -qE '/v1/messages' "$_f" 2>/dev/null && grep -qE 'max_tokens|anthropic-version' "$_f" 2>/dev/null; then
      AI_EV="Messages API wire shape in ${_f#"$TARGET"/}"; break
    fi
    if grep -qE "role['\"]?[[:space:]]*:[[:space:]]*['\"](system|developer|tool|assistant)['\"][[:space:]]*[,}]" "$_f" 2>/dev/null; then
      AI_EV="LLM wire shape in ${_f#"$TARGET"/} (body key + role literal, no SDK)"; break
    fi
  done < <(_ai_grep "(max_tokens|max_completion_tokens|tool_choice|response_format|stream_options)['\"]?[[:space:]]*[:=]|/v1/messages" | head -200)
fi
if [[ -n "$AI_EV" ]]; then
  trace "$AI_EV → ai-engineering"
  add ai-engineering
fi
unset _ai_py _m _f

# ---------- Security ----------
SEC=0
if has_dep_prefix '@auth/' || has_dep next-auth || has_dep passport \
   || has_dep '@passport/local' || has_dep jsonwebtoken || has_dep jose \
   || has_dep helmet || has_dep '@nestjs/jwt' || has_dep argon2 || has_dep bcrypt; then
  SEC=1
  trace "auth / crypto libs → security"
  add security
fi

# ---------- Distributed systems ----------
# Matched by PACKAGE FAMILY, not by exact name. The shipped test named exactly
# three things — `bullmq`, `ioredis`, `aws-sdk` — and a live NestJS API missed
# all three by one rename each: it ships `bull@4` (the v3/v4 line bullmq
# succeeded), `keyv` + `@keyv/redis` (the indirection over ioredis) and
# `@aws-sdk/client-s3` (the v3 split of the `aws-sdk` v2 monolith). Result:
# distributed-systems undetected on a repo that already had the pack installed.
# Each group below is the current name PLUS its predecessors and the
# platform-equivalent clients that carry the same concern.
DIST=0
# Brokers + streaming.
if has_dep kafkajs || has_dep_prefix '@confluentinc/kafka' || has_dep node-rdkafka \
   || has_dep amqplib || has_dep amqp-connection-manager || has_dep rhea \
   || has_dep_prefix '@golevelup/nestjs-rabbitmq' \
   || has_dep nats || has_dep_prefix '@nats-io/' \
   || has_dep mqtt || has_dep_prefix 'pulsar-client' || has_dep zeromq; then
  DIST=1
  trace "message broker client → distributed-systems"
fi
# Background job queues — `bull` and `bullmq` are the SAME concern, and a Nest
# repo declares the wrapper (`@nestjs/bull` / `@nestjs/bullmq`), not the core.
if has_dep bull || has_dep bullmq || has_dep bee-queue || has_dep kue \
   || has_dep agenda || has_dep agenda-rest || has_dep bree || has_dep graphile-worker \
   || has_dep_prefix '@nestjs/bull' || has_dep_prefix '@taskforcesh/'; then
  DIST=1
  trace "background job queue → distributed-systems"
fi
# Shared cache / coordination store. `ioredis` was already an accepted signal;
# these are the same signal wearing its current names.
if has_dep ioredis || has_dep redis || has_dep_prefix '@redis/' \
   || has_dep keyv || has_dep_prefix '@keyv/' \
   || has_dep cache-manager || has_dep_prefix 'cache-manager-' \
   || has_dep_prefix '@nestjs/cache-manager' \
   || has_dep memcached || has_dep memjs || has_dep etcd3 || has_dep node-zookeeper-client; then
  DIST=1
  trace "shared cache / coordination store → distributed-systems"
fi
# Workflow engines + microservice transports — explicit cross-process boundaries.
if has_dep_prefix '@temporalio/' || has_dep_prefix '@camunda' || has_dep conductor-client \
   || has_dep_prefix '@nestjs/microservices' || has_dep_prefix '@grpc/' \
   || has_dep grpc || has_dep moleculer || has_dep seneca || has_dep_prefix 'dapr-client'; then
  DIST=1
  trace "workflow engine / microservice transport → distributed-systems"
fi
# Managed-cloud SDKs. `aws-sdk` (v2) was already accepted and bundled every
# service in one package, so the v3 `@aws-sdk/client-*` split is matched at the
# same breadth — plus the GCP / Azure equivalents that were never covered.
if has_dep 'aws-sdk' || has_dep_prefix '@aws-sdk/' || has_dep_prefix '@aws-lite/' \
   || has_dep_prefix '@google-cloud/' || has_dep_prefix '@azure/'; then
  DIST=1
  trace "managed-cloud service SDK → distributed-systems"
fi
# Non-node equivalents — same widening, other manifests.
if { [[ -f "$TARGET/requirements.txt" ]] && grep -qiE '(celery|kombu|dramatiq|arq|rq-scheduler|pika|aiokafka|confluent-kafka|temporalio|nats-py)' "$TARGET/requirements.txt" 2>/dev/null; } \
   || { [[ -f "$TARGET/pyproject.toml" ]] && grep -qiE '(celery|kombu|dramatiq|arq|rq-scheduler|pika|aiokafka|confluent-kafka|temporalio|nats-py)' "$TARGET/pyproject.toml" 2>/dev/null; } \
   || { [[ -f "$TARGET/go.mod" ]] && grep -qiE '(segmentio/kafka-go|confluentinc/confluent-kafka-go|nats-io|streadway/amqp|rabbitmq/amqp091|go-redis|temporal)' "$TARGET/go.mod" 2>/dev/null; } \
   || { [[ -f "$TARGET/Gemfile" ]] && grep -qiE '(sidekiq|resque|shoryuken|karafka|bunny)' "$TARGET/Gemfile" 2>/dev/null; }; then
  DIST=1
  trace "python / go / ruby messaging or queue library → distributed-systems"
fi
if [[ -d "$TARGET/services" && -d "$TARGET/events" ]]; then
  DIST=1
  trace "services/ + events/ layout → distributed-systems"
fi
if [[ $DIST -eq 1 ]]; then
  add distributed-systems
fi

# ---------- Data engineering ----------
# Warehouse / analytics-engineering discipline: dimensional modelling, transformation
# layering, data contracts, quality assertions, backfill safety. Distinct from `database`
# (OLTP schema/queries) and from the `data-pipeline` technical signal (movement correctness).
if [[ -f "$TARGET/dbt_project.yml" ]] \
   || [[ -d "$TARGET/dags" || -d "$TARGET/models/staging" || -d "$TARGET/warehouse" ]] \
   || [[ -f "$TARGET/sqlmesh.yaml" || -f "$TARGET/meltano.yml" ]] \
   || has_dep '@dbt-labs/dbt-core' || has_dep '@dagster-io/dagit' \
   || { [[ -f "$TARGET/requirements.txt" ]] && grep -qiE '(dbt-core|apache-airflow|dagster|prefect|pyspark|apache-beam|sqlmesh|meltano)' "$TARGET/requirements.txt" 2>/dev/null; } \
   || { [[ -f "$TARGET/pyproject.toml" ]] && grep -qiE '(dbt-core|apache-airflow|dagster|prefect|pyspark|apache-beam|sqlmesh|meltano)' "$TARGET/pyproject.toml" 2>/dev/null; }; then
  trace "warehouse / transformation / orchestration tooling → data-engineering"
  add data-engineering
fi

# ---------- FinOps ----------
# Cost as a reviewed engineering dimension. Gated on infrastructure-as-code, because
# without provisioned resources there is no meaningful spend to attribute, and without
# IaC there is nowhere for tag enforcement or a pre-merge cost estimate to attach.
if compgen -G "$TARGET/*.tf" >/dev/null 2>&1 \
   || [[ -d "$TARGET/terraform" || -d "$TARGET/pulumi" || -d "$TARGET/infra" ]] \
   || [[ -f "$TARGET/cdk.json" || -f "$TARGET/Pulumi.yaml" ]] \
   || [[ -f "$TARGET/infracost.yml" || -f "$TARGET/.infracost.yml" ]]; then
  trace "infrastructure-as-code → finops (spend is provisioned here)"
  add finops
else
  # A paid API with no IaC (finops IR-7, 2026-10-19): an LLM gateway, an SMS provider or a geocoder
  # is spend nobody provisioned in Terraform. The lanes match detect-signals.sh `paid_api_detected`:
  # a per-call paid SDK (a payment SDK is per transaction and does not count), the ai-engineering
  # evidence above, a provider host literal, or a base-URL name that carries a billed category.
  PAID_EV=""
  if has_dep twilio || has_dep '@sendgrid/mail' || has_dep postmark || has_dep mailgun.js \
     || has_dep_prefix '@vonage/' || has_dep messagebird || has_dep_prefix '@googlemaps/' || has_dep_prefix '@mapbox/'; then
    PAID_EV="per-call paid SDK dependency"
  elif [[ -n "$AI_EV" ]]; then
    PAID_EV="LLM usage ($AI_EV)"
  else
    _f="$(_ai_grep '(^|[^A-Za-z0-9.-])(api\.openai\.com|api\.anthropic\.com|openrouter\.ai|api\.twilio\.com|api\.sendgrid\.com|api\.mailgun\.net|api\.postmarkapp\.com|maps\.googleapis\.com|api\.mapbox\.com|rest\.nexmo\.com|api\.vonage\.com)([^A-Za-z0-9.-]|$)|(^|[^A-Za-z0-9_])[A-Z0-9_]*(LLM|OPENAI|ANTHROPIC|GEMINI|MISTRAL|OPENROUTER|COHERE|MODEL_GATEWAY|AI_GATEWAY|SMS|TWILIO|VONAGE|NEXMO|SENDGRID|MAILGUN|POSTMARK|WHATSAPP|GEOCOD(E|ER|ING)|GOOGLE_MAPS|MAPBOX)_[A-Z0-9_]*(BASE_URL|API_URL|API_BASE|GATEWAY_URL|ENDPOINT_URL|API_HOST)([^A-Za-z0-9_]|$)' | head -1)"
    [[ -n "$_f" ]] && PAID_EV="paid provider host / billed-category base URL in ${_f#"$TARGET"/}"
  fi
  if [[ -n "$PAID_EV" ]]; then
    trace "$PAID_EV → finops (paid API, no IaC)"
    add finops
  fi
  unset PAID_EV _f
fi

# ---------- Product ----------
# Problem framing, requirement quality, research synthesis, launch judgement. Signalled by
# product artifacts the team maintains OUTSIDE the framework, plus this pack's own output
# directory — not by stack, which says nothing about whether requirements are written down
# or written well.
#
# Deliberately NOT signals — `ai/project-goals.md`, `ai/users-and-personas.md` and
# `ai/roadmap.md` are written by /setup-project Phase 4.7b, and `ai/roadmap/plan.md` by
# /roadmap. Keying on them would fire `product` on every repo that has run either command
# once, which is always-on for the installed base wearing a detector's clothes. Content-
# gating does not rescue them either: 4.7b populates those files from extraction, so a
# non-stub copy is ordinary framework output, not evidence of a product practice.
if [[ -d "$TARGET/ai/product" || -d "$TARGET/docs/prd" || -d "$TARGET/docs/product" ]] \
   || [[ -f "$TARGET/PRD.md" || -f "$TARGET/ROADMAP.md" ]]; then
  trace "product artifacts (briefs / PRDs / research) → product"
  add product
fi

# ---------- Migration ----------
parent_dir=$(dirname "$TARGET")
target_name=$(basename "$TARGET")
v1_candidate=""
case "$target_name" in
  *-v2|*-V2|*-new|*-rewrite|*-next)
    v1_candidate="${target_name%-*}"
    ;;
esac
if [[ -n "$v1_candidate" && -d "$parent_dir/$v1_candidate" ]]; then
  trace "sibling V1 layout: $parent_dir/$v1_candidate exists → migration"
  add migration
elif [[ -d "$TARGET/ai/migration" ]] || [[ -d "$TARGET/v1" && -d "$TARGET/v2" ]] \
     || [[ -d "$TARGET/legacy" && -d "$TARGET/new" ]]; then
  trace "in-repo migration layout → migration"
  add migration
fi

# ---------- Already-installed packs (seed from disk) ----------
# A pack whose OWN artifacts are already installed is in scope by definition.
# Nothing in the framework writes `.claude/_pack-manifest.md`, so the only record
# that a pack was ever installed is the files themselves. That makes a purely
# signal-driven detector lossy in one direction: the moment a dependency is
# renamed out from under a signal (see the de-aliasing in the two blocks above),
# the pack silently drops out of scope and its installed files rot — never
# scanned by pack-coverage-scan.sh, never reconciled by study-existing.sh, never
# refreshed. Observed on a real repo: `.claude/rules/distributed-principles.md`
# and `.claude/rules/performance-principles.md` present on disk while every
# subsequent detection returned neither track.
#
# Seeding is deliberately conservative — it recovers packs, it does not invent them:
#   * only a file whose target-relative path belongs to EXACTLY ONE pack counts as
#     a signature (`.claude/rules/code-quality.md` ships in several packs and so
#     proves nothing about which one is installed);
#   * a pack needs >= 2 distinct signature hits, so one stray hand-copied file
#     cannot drag a whole pack into scope.
# Degrades to a no-op when the templates tree is not resolvable (script invoked
# from a copy without its sibling `templates/`).
# Symlink-resolved: ~/.claude/scripts/<name> links into this repo, so an unresolved
# BASH_SOURCE puts this dir at ~/.claude/scripts and every sibling asset below resolves only
# if it too was linked (see CONTRIBUTING § "Scripts run from two places").
# Gate: lint-setup-contracts.sh Rule 10.
_ss="${BASH_SOURCE[0]}"
while [ -L "$_ss" ]; do _sd="$(cd -P "$(dirname "$_ss")" && pwd)"; _ss="$(readlink "$_ss")"; case "$_ss" in /*) ;; *) _ss="$_sd/$_ss" ;; esac; done
SELF_DIR="$(cd -P "$(dirname "$_ss")" && pwd)"; unset _ss _sd
PACKS_DIR="$SELF_DIR/../templates/packs"
# HISTORY — `find` below used to run WITHOUT -L, and that made this whole block dead through
# the only supported invocation path. `~/.claude/scripts` is a real directory of per-file
# symlinks, so `pwd -P` resolves SELF_DIR there rather than into the repo; PACKS_DIR then
# points at `~/.claude/templates/packs`, which IS a symlink. `[[ -d ]]` passes (test follows
# symlinks) so the block ran, and `find` returned ZERO files (find does not follow the
# argument symlink without -L) so the signature map was silently EMPTY. Measured: the
# documented invocation yielded 9 tracks and the real-path invocation yielded 10 — `backend`
# was dropped from a repo carrying 5 substantial backend-pack artifacts, which is precisely
# the rot this seed was written to prevent. Canonicalise the directory AND pass -L, so
# neither a symlinked scripts dir nor a symlinked packs dir can blind the seed again.
PACKS_DIR="$(cd "$PACKS_DIR" 2>/dev/null && pwd -P || printf '%s' "$PACKS_DIR")"

if [[ -d "$PACKS_DIR" ]] && [[ -d "$TARGET/.claude" || -d "$TARGET/ai/patterns" ]]; then
  # path<TAB>pack for every pack-owned artifact, in TARGET-relative form.
  pack_sig_map=$(
    { find -L "$PACKS_DIR" -type f -name '*.md' -not -path '*/_examples/*' 2>/dev/null || true; } \
    | awk '
        {
          n = split($0, a, "/")
          base = a[n]
        }
        base ~ /^_/ { next }
        base == "README.md" || base == "CHANGELOG.md" || base == "STACK.md" { next }
        {
          idx = 0
          # last "packs" component wins — the repo itself may live under a dir of
          # that name (…/Projects/packs/claude-config/templates/packs/…).
          for (i = 1; i <= n; i++) if (a[i] == "packs") idx = i
          if (idx == 0 || idx + 2 > n) next
          pk = a[idx+1]; kind = a[idx+2]
          if (kind == "rules" || kind == "agents" || kind == "commands") {
            if (n != idx + 3) next
            printf ".claude/%s/%s\t%s\n", kind, base, pk
          } else if (kind == "skills" && base == "SKILL.md" && n == idx + 4) {
            printf ".claude/skills/%s/SKILL.md\t%s\n", a[idx+3], pk
            printf ".claude/skills/%s.md\t%s\n", a[idx+3], pk
          } else if (kind == "ai-patterns") {
            if (n != idx + 3) next
            printf "ai/patterns/%s\t%s\n", base, pk
          }
        }' \
    | sort -u \
    | awk -F'\t' '{ c[$1]++; own[$1] = $2 } END { for (k in c) if (c[k] == 1) printf "%s\t%s\n", k, own[k] }' \
    || true
  )

  seeded_packs=""
  if [[ -n "$pack_sig_map" ]]; then
    seeded_packs=$(
      printf '%s\n' "$pack_sig_map" \
      | while IFS=$'\t' read -r rel pk; do
          [[ -n "$rel" && -n "$pk" && -e "$TARGET/$rel" ]] && printf '%s\n' "$pk"
        done \
      | sort | uniq -c | awk '$1 >= 2 { print $2 }' || true
    )
  fi

  if [[ -n "$seeded_packs" ]]; then
    while IFS= read -r pk; do
      [[ -z "$pk" ]] && continue
      already=0
      for t in "${TRACKS[@]}"; do
        [[ "$t" == "$pk" ]] && { already=1; break; }
      done
      if [[ $already -eq 0 ]]; then
        # A DISK SEED MAY NOT CONTRADICT THE CODE.
        #
        # This seed exists so a track a project genuinely uses is not dropped when its
        # dependency signal is subtle. It is not a licence to install a pack the codebase has
        # no referent for. MEASURED, on a live Vue 3 SPA with no server and no database: the
        # `backend` track was seeded purely because backend-pack artifacts were already on
        # disk — themselves installed by an earlier run of this same seed — and the run then
        # installed 12 more backend artifacts, including ai/patterns/transaction-boundary.md
        # ("One INSERT/UPDATE is already atomic", isolation levels, row locking) into a
        # frontend with no database. The seed is self-reinforcing: once one artifact lands,
        # the track is selected forever, and every run widens the mistake.
        #
        # So: where this script computed an explicit signal for a track and that signal came
        # back ZERO — no dependency, no framework marker, no directory — the disk seed is
        # REFUSED and says so. The seed still fires for every track this script never formed
        # an opinion about, which is the case it was written for.
        _seed_contradicted=""
        case "$pk" in
          backend)  [[ "${BACKEND:-0}"  -eq 0 ]] && _seed_contradicted="no backend framework, no manage.py, no server dependency" ;;
          frontend) [[ "${FRONTEND:-0}" -eq 0 ]] && _seed_contradicted="no frontend framework and no src/{components,pages,views}" ;;
          security) [[ "${SEC:-0}"      -eq 0 ]] && _seed_contradicted="no auth/crypto/secrets dependency or marker" ;;
        esac
        if [[ -n "$_seed_contradicted" ]]; then
          trace "REFUSED disk seed → $pk: artifacts are installed but $_seed_contradicted. A pack the code has no referent for is not a track; the artifacts already on disk stay, nothing new is installed."
          continue
        fi
        trace "pack artifacts already installed in target → $pk (seeded from disk, not from a dependency signal)"
        add "$pk"
      fi
    done <<< "$seeded_packs"
  fi
fi

# ---------- Post-condition: frontend ⇒ ui-ux (Phase 6 OD-7) ----------
# The ux-reviewer role and its a11y lens ship in ui-ux; accessibility-auditor (frontend) has no
# other a11y reviewer to fall back to. So whatever branch selected frontend — a dependency, a
# directory, a disk seed — ui-ux comes with it. The ui-ux block above already covers today's
# branches; this line keeps a future branch from selecting frontend alone.
_has_fe=0; _has_ux=0
for t in "${TRACKS[@]}"; do
  [[ "$t" == "frontend" ]] && _has_fe=1
  [[ "$t" == "ui-ux" ]] && _has_ux=1
done
if [[ $_has_fe -eq 1 && $_has_ux -eq 0 ]]; then
  trace "frontend selected → ui-ux (the a11y and design-system lenses live there; OD-7)"
  add ui-ux
fi

# ---------- De-duplicate + sort ----------
unique_sorted=$(printf '%s\n' "${TRACKS[@]}" | sort -u)

# ---------- A refresh never installs a pack the project has not selected ----------
# MEASURED on a real refresh: preflight's `--write` added two tracks the project had never selected
# (an LLM endpoint read as ai-engineering, a paid API as finops), and the study then installed 39
# files and a rule whose default `paths:` matched every source file. A detected track is a
# PROPOSAL once the project has a track list: with --write or --selected, the answer is the
# project's own tracks plus the always-on ones, and anything else detected is listed for a person
# (the profile's managed block and the decisions ledger), never installed by the refresh.
UNIVERSAL_TRACKS="delivery security code-quality learning documentation"
PROPOSED=""
_profile="$TARGET/.claude/codebase-profile.md"
if [[ ( $WRITE -eq 1 || $SELECTED -eq 1 ) && -f "$_profile" ]] \
   && grep -qE '^[[:space:]]*-?[[:space:]]*track:' "$_profile" 2>/dev/null; then
  _have=$(grep -E '^[[:space:]]*-?[[:space:]]*track:' "$_profile" | sed -E 's/.*track:[[:space:]]+([a-z0-9-]+).*/\1/' | sort -u)
  _sel=$( { printf '%s\n' "$_have"; printf '%s\n' $UNIVERSAL_TRACKS; } | { grep -v '^$' || true; } | sort -u)
  PROPOSED=$(comm -23 <(printf '%s\n' "$unique_sorted") <(printf '%s\n' "$_sel") || true)
  unique_sorted="$_sel"
  if [[ -n "$PROPOSED" ]]; then
    [[ $QUIET -eq 0 ]] && echo "  ! detected but not selected (a person decides): $(printf '%s ' $PROPOSED)" >&2
  fi
fi

if [[ $QUIET -eq 0 ]]; then
  echo "" >&2
  echo "Detected $(echo "$unique_sorted" | wc -l | tr -d ' ') track(s):" >&2
fi
echo "$unique_sorted"

# ---------- Optionally write into codebase-profile.md ----------
if [[ $WRITE -eq 1 ]]; then
  PROFILE="$TARGET/.claude/codebase-profile.md"
  if [[ ! -f "$PROFILE" ]]; then
    [[ $QUIET -eq 0 ]] && echo "  ! codebase-profile.md not found at $PROFILE — skipping --write" >&2
    exit 0
  fi

  # Managed block. Replace if already present; append otherwise.
  block_start='<!-- detect-tracks:start -->'
  block_end='<!-- detect-tracks:end -->'
  block_body=$(printf '%s\n' "$unique_sorted" | sed 's/^/- track: /')
  if [[ -n "$PROPOSED" ]]; then
    block_body="$block_body"$'\n'$(printf '%s\n' "$PROPOSED" | sed 's/^/- proposed-track: /; s/$/ (detected, not selected — add a `- track:` line to take it)/')
    _ledger="$TARGET/.claude/_refresh-decisions.md"
    [[ -f "$_ledger" ]] || printf '# Refresh decisions ledger (M35)\n\n---\n' > "$_ledger"
    for _p in $PROPOSED; do
      grep -qF "\`track/$_p\` →" "$_ledger" 2>/dev/null && continue
      printf -- '- `track/%s` → PROPOSED (%s) — detected on this project and not selected: DECISION FOR THE PERSON — add `- track: %s` to .claude/codebase-profile.md to install the pack; the refresh installed nothing of it\n' \
        "$_p" "$(date +%Y-%m-%d)" "$_p" >> "$_ledger"
    done
  fi
  managed_block=$(cat <<MGD
$block_start
## Tracks (auto-detected by scripts/detect-tracks.sh)

$block_body
$block_end
MGD
)

  if grep -qF "$block_start" "$PROFILE" 2>/dev/null; then
    # Replace existing managed block. No perl: `perl -i -pe 'BEGIN{local $/}'`
    # does NOT slurp (the -p loop still reads line-by-line, so a multi-line
    # block never refreshes on macOS). Pass the replacement body to awk via a
    # FILE + getline — NOT `-v body=…`, which errors ("newline in string") on
    # BSD awk when the value contains embedded newlines.
    before_md5=$(md5 -q "$PROFILE" 2>/dev/null || md5sum "$PROFILE" 2>/dev/null | awk '{print $1}')
    body_file=$(mktemp "${TMPDIR:-/tmp}/refract.XXXXXX")
    printf '%s\n' "$managed_block" > "$body_file"
    tmp=$(mktemp "${TMPDIR:-/tmp}/refract.XXXXXX")
    awk -v start="$block_start" -v end="$block_end" -v bodyfile="$body_file" '
      $0 ~ start {
        while ((getline line < bodyfile) > 0) print line
        close(bodyfile)
        in_block=1; next
      }
      in_block && $0 ~ end { in_block=0; next }
      !in_block { print }
    ' "$PROFILE" > "$tmp"
    rm -f "$body_file"
    # Assert on the CANDIDATE, then only replace the file when the bytes differ.
    #
    # This used to `mv` unconditionally and then notice the no-op by comparing md5s — it printed
    # "already up to date" about a file it had just rewritten. The bytes were identical but the
    # MTIME moved, and this file's mtime is load-bearing: `audit-setup.sh` C2f measures the six
    # ai/ knowledge files against it as the extraction substrate. So every `run-preflight.sh`
    # made all six read STALE against an extraction that had not changed, and the only way to
    # clear that is to re-derive or `touch` them — the exact habit C2f exists to forbid, and
    # re-deriving walks into C2n charging every replaced line as KNOWLEDGE_LOSS. Measured on a
    # real Nuxt repo: 6 spurious STALE_KNOWLEDGE errors with `git diff` on the substrate empty.
    after_md5=$(md5 -q "$tmp" 2>/dev/null || md5sum "$tmp" 2>/dev/null | awk '{print $1}')
    if ! grep -qF "$block_start" "$tmp" 2>/dev/null; then
      rm -f "$tmp"
      echo "  ✗ ERR: managed tracks block lost while rewriting $PROFILE — file left untouched" >&2
      exit 1
    fi
    if [[ "$before_md5" == "$after_md5" ]]; then
      rm -f "$tmp"
      [[ $QUIET -eq 0 ]] && echo "  = managed tracks block already up to date in $PROFILE" >&2
    else
      mv "$tmp" "$PROFILE"
      [[ $QUIET -eq 0 ]] && echo "  ✓ updated managed tracks block in $PROFILE" >&2
    fi
  else
    printf '\n%s\n' "$managed_block" >> "$PROFILE"
    [[ $QUIET -eq 0 ]] && echo "  ✓ appended managed tracks block to $PROFILE" >&2
  fi
fi

exit 0
