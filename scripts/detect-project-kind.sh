#!/usr/bin/env bash
# detect-project-kind.sh — which PROJECT KINDS does this target actually have?
#
# Prints a space-separated set drawn from: browser server mobile cli
# Prints `any` when nothing resolves — an undetectable repo must not be silently stripped of
# half its artifacts. See templates/packs/_project-kind.md for the contract and the measured
# defect that motivated it (49,450 bytes of browser-only content installed on a headless API).
#
# Usage: detect-project-kind.sh <target-repo>
set -uo pipefail
export LC_ALL=C

# Symlink-resolved: ~/.claude/scripts/<name> links into this repo (CONTRIBUTING § 2a).
_ss="${BASH_SOURCE[0]}"
while [ -L "$_ss" ]; do _sd="$(cd -P "$(dirname "$_ss")" && pwd)"; _ss="$(readlink "$_ss")"; case "$_ss" in /*) ;; *) _ss="$_sd/$_ss" ;; esac; done
SCRIPTS_DIR="$(cd -P "$(dirname "$_ss")" && pwd)"; unset _ss _sd
. "$SCRIPTS_DIR/_repo-shape.sh"

TARGET="${1:-.}"
[ -d "$TARGET" ] || { echo "any"; exit 0; }
TARGET="$(cd "$TARGET" && pwd -P)"
PKG="$TARGET/package.json"
KINDS=""

# The manifests whose dependencies count: the root's, and in a workspace (pnpm / turbo / nx /
# npm workspaces) every member's. A monorepo root declares build tooling only, so reading it
# alone classified a repo holding a React app and a NestJS API as `server` — and every caller
# (study-existing, pack-coverage-scan, the review matrix, /audit) then declined its browser rows.
PKGS=""
[ -f "$PKG" ] && PKGS="$PKG"
while IFS= read -r _wpkg; do
  [ -n "$_wpkg" ] && PKGS="$PKGS
$_wpkg"
done < <(workspace_pkg_jsons "$TARGET")

has_dep() {
  local p
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    grep -qE "\"($1)\"[[:space:]]*:" "$p" 2>/dev/null && return 0
  done <<EOF_PKGS
$PKGS
EOF_PKGS
  return 1
}
# `find -print -quit` stops at the first hit and writes nothing after it. The earlier
# `find | head -1 | grep -q .` returned 141 under pipefail whenever there was MORE than one
# match (find takes SIGPIPE once head has closed): a repo with many .tsx files read as having none.
# Run from the target, so a non-member segment (test/, fixtures/, docs/, examples/) is matched
# inside the repo only — never because the repo itself sits under a directory called `test`.
src_hit() {
  [ -n "$(cd "$TARGET" && find . -maxdepth 6 -type f \( -name "$1" \) \
    -not -path '*/node_modules/*' -not -path '*/.git/*' -not -path '*/dist/*' \
    -not -path '*/build/*' -not -path '*/.claude/*' \
    -not -path '*/test/*' -not -path '*/tests/*' -not -path '*/__tests__/*' \
    -not -path '*/fixtures/*' -not -path '*/__fixtures__/*' -not -path '*/e2e/*' \
    -not -path '*/docs/*' -not -path '*/doc/*' -not -path '*/examples/*' -not -path '*/example/*' \
    -not -path '*/samples/*' -print -quit 2>/dev/null)" ]
}

# The directories whose own manifests count: the root and every workspace member (declared, or
# found one or two levels down when nothing is declared — an `api/` with a pyproject beside a `web/`).
DIRS="$TARGET"
while IFS= read -r _d; do
  [ -n "$_d" ] && DIRS="$DIRS
$_d"
done < <(workspace_member_dirs "$TARGET")
any_dir() {  # <test-function> → 0 when it holds for the root or any member directory
  local d
  while IFS= read -r d; do
    [ -n "$d" ] && "$1" "$d" && return 0
  done <<EOF_DIRS
$DIRS
EOF_DIRS
  return 1
}
server_manifest() {  # <dir>
  local d="$1"
  grep -qE '(^|["'"'"'[:space:]])(fastapi|django|Django|flask|Flask)([<>=~!;[:space:]"'"'"'[]|$)' \
      "$d/requirements.txt" "$d/pyproject.toml" 2>/dev/null \
   || { [ -f "$d/Gemfile" ] && grep -q "'rails'" "$d/Gemfile" 2>/dev/null; } \
   || { [ -f "$d/composer.json" ] && grep -q 'laravel/framework' "$d/composer.json" 2>/dev/null; } \
   || grep -q 'spring-boot' "$d/pom.xml" "$d/build.gradle" "$d/build.gradle.kts" 2>/dev/null \
   || { [ -f "$d/go.mod" ] && grep -qE 'gin-gonic|labstack/echo|gofiber|chi-router' "$d/go.mod" 2>/dev/null; } \
   || { [ -f "$d/mix.exs" ] && grep -q 'phoenix' "$d/mix.exs" 2>/dev/null; } \
   || { [ -f "$d/Dockerfile" ] && grep -qE '^[[:space:]]*EXPOSE[[:space:]]+[0-9]' "$d/Dockerfile" 2>/dev/null; } \
   || [ -f "$d/manage.py" ] || [ -f "$d/artisan" ]
}
mobile_manifest() {  # <dir>
  [ -f "$1/pubspec.yaml" ] || [ -f "$1/android/build.gradle" ]
}

# ---- browser ----
if has_dep 'react|vue|@angular/core|svelte|solid-js|astro|nuxt|next|@remix-run/react' \
   || src_hit '*.vue' || src_hit '*.tsx' || src_hit '*.jsx' || src_hit '*.svelte' \
   || src_hit 'index.html'; then
  KINDS="$KINDS browser"
fi

# ---- server ----
if has_dep '@nestjs/core|express|fastify|koa|@hapi/hapi' || any_dir server_manifest; then
  KINDS="$KINDS server"
fi

# ---- mobile ----
# react-native-web and expo-router are web too; `react-native` / `expo` as a dependency of a
# workspace member is the mobile signal, as it is at the root.
if has_dep 'react-native|expo' || any_dir mobile_manifest || src_hit '*.xcodeproj'; then
  KINDS="$KINDS mobile"
fi

# ---- cli ----
if { [ -f "$PKG" ] && grep -q '"bin"[[:space:]]*:' "$PKG" 2>/dev/null; } \
   || grep -q 'console_scripts\|\[project.scripts\]' "$TARGET/setup.py" "$TARGET/pyproject.toml" 2>/dev/null \
   || { [ -f "$TARGET/go.mod" ] && [ -d "$TARGET/cmd" ]; }; then
  KINDS="$KINDS cli"
fi

KINDS="$(printf '%s' "$KINDS" | sed 's/^[[:space:]]*//')"
[ -z "$KINDS" ] && KINDS="any"
printf '%s\n' "$KINDS"
