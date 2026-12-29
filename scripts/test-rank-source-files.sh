#!/usr/bin/env bash
# test-rank-source-files.sh — pin the ranking that replaced depth-4 truncation.
#
# The claim being locked is not "the ranker runs". It is that on the layout the old cap was
# worst at — a workspace where every meaningful file sits below depth 4 — the ranker selects
# what depth truncation deletes, and drops what depth truncation keeps. Case 1 asserts exactly
# that inversion, because a ranking that merely differs from depth order proves nothing.
#
# Usage: test-rank-source-files.sh [--quiet]
# Exit:  0 all assertions hold / 1 one did not

set -uo pipefail
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ${OSTYPE:-} != msys ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
export LC_ALL=C

_ss="${BASH_SOURCE[0]}"
while [ -L "$_ss" ]; do _sd="$(cd -P "$(dirname "$_ss")" && pwd)"; _ss="$(readlink "$_ss")"; case "$_ss" in /*) ;; *) _ss="$_sd/$_ss" ;; esac; done
REPO_ROOT="$(cd -P "$(dirname "$_ss")/.." && pwd)"; unset _ss _sd
RANK="$REPO_ROOT/scripts/rank-source-files.py"

QUIET=0
[ "${1:-}" = "--quiet" ] && QUIET=1
pass=0; fail=0
ok()   { pass=$((pass+1)); [ $QUIET -eq 0 ] && echo "  ok    $1"; return 0; }
bad()  { fail=$((fail+1)); echo "  FAIL  $1"; return 0; }
assert_eq() { [ "$2" = "$3" ] && ok "$1" || bad "$1 — expected '$3', got '$2'"; }

command -v python3 >/dev/null 2>&1 || { echo "SKIP  rank-source-files (needs python3)"; exit 0; }

echo "=== test-rank-source-files ==="

# ---------- fixture: a workspace whose every real file is at depth 5+ ------------------------
W=$(mktemp -d)
mkdir -p "$W/packages/core/src/shared" "$W/packages/orders/src/modules" \
         "$W/packages/billing/src/modules" "$W/packages/api/src/routes" "$W/tools"
echo 'export class Money {}'          > "$W/packages/core/src/shared/money.ts"
echo 'export const now = () => 0;'    > "$W/packages/core/src/shared/clock.ts"
for p in orders billing; do
  cat > "$W/packages/$p/src/modules/service.ts" <<EOF
import { Money } from "../../../core/src/shared/money";
import { now } from "../../../core/src/shared/clock";
import express from "express";
EOF
done
cat > "$W/packages/api/src/routes/index.ts" <<'EOF'
import { o } from "../../../orders/src/modules/service";
import { b } from "../../../billing/src/modules/service";
import { Money } from "../../../core/src/shared/money";
EOF
echo 'export const scratch = 1;' > "$W/tools/oneoff.ts"

top=$(python3 "$RANK" "$W" --format list | head -1)
assert_eq "the most widely imported file ranks first" "$top" "packages/core/src/shared/money.ts"

last=$(python3 "$RANK" "$W" --format list | tail -1)
assert_eq "the file nothing imports and that imports nothing ranks last" "$last" "tools/oneoff.ts"

# THE inversion: depth-4 keeps exactly tools/oneoff.ts and drops the other five.
sel=$(python3 "$RANK" "$W" --limit 5 --format list)
if grep -q 'tools/oneoff.ts' <<<"$sel"; then
  bad "a top-5 budget must not spend a slot on the only file depth-4 would have kept"
else
  ok "top-5 excludes the depth-2 throwaway that depth truncation kept"
fi
deep=$(printf '%s\n' "$sel" | awk -F/ 'NF>4' | wc -l | tr -d ' ')
assert_eq "all 5 selected files sit below depth 4, where truncation deleted them" "$deep" "5"

# ---------- the hub/root split, and that an entry point survives it --------------------------
three=$(python3 "$RANK" "$W" --limit 3 --format list)
if grep -q 'packages/api/src/routes/index.ts' <<<"$three"; then
  ok "a 3-file budget still reserves a slot for the entry point (root band)"
else
  bad "the root band lost its reserved slot — entry points are invisible to in-degree alone"
fi

# ---------- a bare package specifier must contribute nothing ---------------------------------
unres=$(python3 "$RANK" "$W" --format json | python3 -c 'import json,sys; print(json.load(sys.stdin)["unresolved_specifiers"])')
[ "$unres" -ge 2 ] && ok "bare package imports counted as unresolved, not resolved to a guess" \
                    || bad "expected the 2 'express' imports to be unresolved, got $unres"

# ---------- determinism ----------------------------------------------------------------------
a=$(python3 "$RANK" "$W" --format list); b=$(python3 "$RANK" "$W" --format list)
assert_eq "two runs agree exactly (no set-iteration order leaking into the rank)" "$a" "$b"

# ---------- python: absolute AND relative resolution ------------------------------------------
P=$(mktemp -d); mkdir -p "$P/src/core" "$P/src/orders"
echo 'class Money: pass' > "$P/src/core/money.py"
printf 'from src.core.money import Money\n'                     > "$P/src/orders/service.py"
printf 'from ..core.money import Money\nimport src.orders.service\n' > "$P/src/orders/api.py"
ptop=$(python3 "$RANK" "$P" --format list | head -1)
assert_eq "python: dotted and relative imports both resolve" "$ptop" "src/core/money.py"

# ---------- tests are excluded from the census unless asked -----------------------------------
mkdir -p "$W/packages/core/src/shared/__tests__"
echo 'import { Money } from "../money";' > "$W/packages/core/src/shared/__tests__/money.test.ts"
n_no=$(python3 "$RANK" "$W" --format list | wc -l | tr -d ' ')
n_yes=$(python3 "$RANK" "$W" --include-tests --format list | wc -l | tr -d ' ')
[ "$n_yes" -gt "$n_no" ] && ok "test files are excluded by default, included on --include-tests" \
                         || bad "--include-tests changed nothing ($n_no vs $n_yes)"

# ---------- tsconfig `paths`: a RENAMING alias resolves, and only from the config -------------
# The case that motivated this: a NestJS-shaped monorepo where `@app/database/*` maps to
# `libs/database/src/*`. No sigil rule can undo that — `@app` looks exactly like a scoped npm
# package — so before the config was read, every such import was dropped as external. On the repo
# that surfaced it, 3,487 real internal edges were missing, 39% of everything reported unresolved.
A=$(mktemp -d); mkdir -p "$A/libs/database/src" "$A/apps/api/src"
echo 'export class Base {}'                       > "$A/libs/database/src/base.entity.ts"
echo 'export const CONN = 1;'                     > "$A/libs/database/src/index.ts"
printf 'import { Base } from "@app/database/base.entity";\nimport { CONN } from "@app/database";\nimport express from "express";\n' \
                                                  > "$A/apps/api/src/service.ts"

# (a) with NO tsconfig the alias is a package name — dropped, never guessed at.
before=$(python3 "$RANK" "$A" --format json | python3 -c 'import json,sys; print(json.load(sys.stdin)["unresolved_specifiers"])')
assert_eq "no tsconfig: a renaming alias is dropped, not guessed" "$before" "3"

# (b) with the config present, both alias forms resolve and only `express` stays unresolved.
cat > "$A/tsconfig.json" <<'JSON'
{
  // a comment, and a trailing comma below: tsconfig files really look like this
  "compilerOptions": {
    "baseUrl": ".",
    "paths": {
      "@app/database": ["libs/database/src"],
      "@app/database/*": ["libs/database/src/*"],
    }
  }
}
JSON
after=$(python3 "$RANK" "$A" --format json | python3 -c 'import json,sys; print(json.load(sys.stdin)["unresolved_specifiers"])')
assert_eq "tsconfig paths read: only the real package is left unresolved" "$after" "1"
top=$(python3 "$RANK" "$A" --format list | head -1)
assert_eq "the aliased target is now the top hub" "$top" "libs/database/src/base.entity.ts"

# (c) a specifier no rule declares stays unresolved — reading the table is not licence to invent.
printf 'import { X } from "@app/nowhere/x";\n' > "$A/apps/api/src/other.ts"
undecl=$(python3 "$RANK" "$A" --format json | python3 -c 'import json,sys; print(json.load(sys.stdin)["unresolved_specifiers"])')
assert_eq "an alias prefix with no rule is still dropped" "$undecl" "2"

# (d) a corrupt config must degrade to the old behaviour, never crash.
echo '{ this is not json' > "$A/tsconfig.json"
if python3 "$RANK" "$A" --format list >/dev/null 2>&1; then
  ok "an unparseable tsconfig degrades silently instead of failing the run"
else
  bad "an unparseable tsconfig crashed the ranker"
fi

# ---------- jest moduleNameMapper: the REGEX table, only where it converts exactly ------------
# A monorepo commonly declares the same mapping twice — tsconfig `paths` for the compiler, jest
# `moduleNameMapper` for the test runner. A project with only the latter had no alias table at all.
# The shapes taken are the ones that convert without inventing anything: `^pfx(|/.*)$ -> tgt/$1`
# and `^pfx$ -> tgt`. A key using any other regex feature is SKIPPED, not approximated.
J=$(mktemp -d); mkdir -p "$J/libs/database/src" "$J/apps/api/src"
echo 'export class Base {}'  > "$J/libs/database/src/base.entity.ts"
printf 'import { Base } from "@app/database/base.entity";\nimport x from "lodash";\n' \
                             > "$J/apps/api/src/service.ts"
cat > "$J/package.json" <<'JSON'
{
  "name": "fixture",
  "jest": {
    "moduleNameMapper": {
      "^@app/database(|/.*)$": "<rootDir>/libs/database/src/$1",
      "^(.*)\\.(css|less)$": "identity-obj-proxy"
    }
  }
}
JSON
jm=$(python3 "$RANK" "$J" --format json | python3 -c 'import json,sys; print(json.load(sys.stdin)["unresolved_specifiers"])')
assert_eq "moduleNameMapper resolves the alias; only the real package is unresolved" "$jm" "1"
jtop=$(python3 "$RANK" "$J" --format list | head -1)
assert_eq "the mapped target is the top hub" "$jtop" "libs/database/src/base.entity.ts"

# ---------- a JS-declared alias is DISCLOSED, never scraped -----------------------------------
# vite/webpack aliases live in JavaScript. Reading them means executing JS; a regex scrape would
# be a guess, and a guessed alias in the boundary hook refuses legitimate writes. So the file is
# reported and its edges stay missing — a disclosed blind spot can be worked around.
cat > "$J/vite.config.ts" <<'VITE'
export default { resolve: { alias: { '@app': '/libs' } } }
VITE
warn=$(python3 "$RANK" "$J" --format list 2>&1 | grep -c 'NOT READ')
assert_eq "a JS alias config is reported as unread, not silently ignored" "$warn" "1"
# Match on the DISCLOSURE line only. `vite.config.ts` is itself a .ts file and so appears in the
# census; grepping the whole output for its name passed while nothing was disclosed at all.
named=$(python3 "$RANK" "$J" --format list 2>&1 | grep 'NOT READ' | grep -c 'vite.config.ts')
assert_eq "the disclosure names the file" "$named" "1"

# ---------- the stock tsconfig: `"@/*": ["src/*"]` next to a block comment -------------------
# A regex comment-stripper has no idea it is inside a string, so the `/*` in the alias KEY opened
# a block comment that ran to the next real `*/` and swallowed compilerOptions. The file then
# failed to parse and degraded to "declares no aliases" — silently, on the single most common
# tsconfig in the TS ecosystem. Both halves have to be present for the bug to appear.
V=$(mktemp -d)
mkdir -p "$V/src/components"
cat > "$V/tsconfig.json" <<'JSON'
{
  "compilerOptions": {
    "baseUrl": ".",
    "paths": { "@/*": ["src/*"] },
    /* Linting */
    "strict": true
  }
}
JSON
echo 'export const t = 1;' > "$V/src/components/token.ts"
echo 'import { t } from "@/components/token";' > "$V/src/main.ts"
ar=$(python3 "$RANK" "$V" --format json 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin)["alias_rules"])')
assert_eq "a paths key containing /* does not eat the block comment after it" "$ar" "1"

# ---------- single-file components are source, not opaque assets ------------------------------
# `.ts` alone covered under half the files of the first real Vue app this was run on. A component
# that imports a token file is an edge; without it the hub ranking is drawn from a minority of
# the codebase. Only the <script> block is read — a template string or a <style> `@import` must
# not become a specifier.
cat > "$V/src/components/Button.vue" <<'VUE'
<template><a href="./not-an-import.ts">@/components/decoy</a></template>
<script setup lang="ts">
import { t } from "@/components/token";
import Card from "./Card.vue";
</script>
<style>@import "./theme.css";</style>
VUE
echo '<script setup lang="ts">import { t } from "@/components/token";</script>' > "$V/src/components/Card.vue"
vtop=$(python3 "$RANK" "$V" --format list 2>/dev/null | head -1)
assert_eq "a .vue importer makes the token file the top hub" "$vtop" "src/components/token.ts"
vimp=$(python3 "$RANK" "$V" --format json 2>/dev/null \
  | python3 -c 'import json,sys; r=[x for x in json.load(sys.stdin)["rows"] if x["path"]=="src/components/Card.vue"][0]; print(r["importers"], r["imports"])')
assert_eq "Button.vue -> Card.vue resolves, and Card.vue imports exactly one file" "$vimp" "1 1"
vdec=$(python3 "$RANK" "$V" --format json 2>/dev/null \
  | python3 -c 'import json,sys; r=[x for x in json.load(sys.stdin)["rows"] if x["path"]=="src/components/Button.vue"][0]; print(r["imports"])')
assert_eq "the template href and the <style> @import are not read as specifiers" "$vdec" "2"
rm -rf "$V"

# ---------- Dart: `package:<self>` is an edge, `package:<other>` is not ----------------------
# The distinction exists only in pubspec.yaml's `name`. Without it every package: line is either
# all edges (wrong: flutter/ is not in this repo) or none (wrong: the app's own lib/ is).
D=$(mktemp -d)
mkdir -p "$D/lib/src/core/theme" "$D/lib/src/features"
printf 'name: tenant_app
description: x
' > "$D/pubspec.yaml"
echo 'class AppColors {}' > "$D/lib/src/core/theme/app_colors.dart"
cat > "$D/lib/src/features/home_screen.dart" <<'DART'
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:tenant_app/src/core/theme/app_colors.dart';
part 'home_screen.g.dart';
DART
echo '// generated' > "$D/lib/src/features/home_screen.g.dart"
dtop=$(python3 "$RANK" "$D" --format list 2>/dev/null | head -1)
assert_eq "the theme file a package:<self> import names is the top hub" "$dtop" "lib/src/core/theme/app_colors.dart"
dun=$(python3 "$RANK" "$D" --format json 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin)["unresolved_specifiers"])')
assert_eq "dart: and a third-party package: are unresolved, not guessed into edges" "$dun" "2"
dpart=$(python3 "$RANK" "$D" --format json 2>/dev/null \
  | python3 -c 'import json,sys; r=[x for x in json.load(sys.stdin)["rows"] if x["path"]=="lib/src/features/home_screen.g.dart"][0]; print(r["importers"])')
assert_eq "a part file is a dependent of the library that declares it" "$dpart" "1"

# A pubspec whose name does not match makes the SAME line unresolvable — proving the edge came
# from the declared package name and not from a `package:` prefix rule.
printf 'name: something_else
' > "$D/pubspec.yaml"
dun2=$(python3 "$RANK" "$D" --format json 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin)["unresolved_specifiers"])')
assert_eq "package:<other> is dropped once pubspec renames the package" "$dun2" "3"
rm -rf "$D"

# ---------- a file-based router is disclosed, not silently counted as "no dependents" ---------
# On a real Nuxt storefront 19 of 19 files under pages/ had zero importers and every zero was
# CORRECT — the router reaches them by path. The number is right; the way it reads is the danger.
# The disclosure needs BOTH a framework config and its route dir, so a bare pages/ folder in a
# project with no such config must stay silent.
N=$(mktemp -d)
mkdir -p "$N/pages" "$N/composables"
echo 'export const useX = () => 1;' > "$N/composables/useX.ts"
echo '<script setup lang="ts">import { useX } from "../composables/useX";</script>' > "$N/pages/index.vue"
q=$(python3 "$RANK" "$N" --format list 2>&1 | grep -c 'NOT AN EDGE SOURCE')
assert_eq "a pages/ dir with no framework config discloses nothing" "$q" "0"

echo 'export default {}' > "$N/nuxt.config.ts"
d=$(python3 "$RANK" "$N" --format list 2>&1 | grep -c 'NOT AN EDGE SOURCE: nuxt')
assert_eq "nuxt.config.ts plus pages/ discloses the router" "$d" "1"
dn=$(python3 "$RANK" "$N" --format list 2>&1 | grep 'NOT AN EDGE SOURCE' | grep -c 'pages/')
assert_eq "the disclosure names the directory it found" "$dn" "1"
# The disclosure must not invent a directory the project does not have.
ds=$(python3 "$RANK" "$N" --format list 2>&1 | grep 'NOT AN EDGE SOURCE' | grep -c 'server/api/')
assert_eq "a route dir that is absent is not named" "$ds" "0"
rm -rf "$N"

# ---------- a monorepo: per-app `paths`, a base config, and workspace `exports` ---------------
# The shape that read 0 alias rules and left 21,101 specifiers unresolved on a real NestJS + React
# monorepo (2026-10-15): no root tsconfig.json, only tsconfig.base.json; `@/*` declared in
# apps/web/tsconfig.json; `@acme/contracts/<sub>` exported from packages/contracts as BUILD output
# (./dist/<sub>/index.d.ts) that the package's own tsconfig maps back to src/ via outDir/rootDir;
# and ESM-style `./x.js` specifiers that name `./x.ts`.
M=$(mktemp -d)
mkdir -p "$M/apps/web/src/lib" "$M/apps/web/src/pages" "$M/apps/api/src/orders" \
         "$M/packages/contracts/src/orders" "$M/packages/contracts/src/vocab"
printf 'packages:\n  - "apps/*"\n  - packages/*   # members\n' > "$M/pnpm-workspace.yaml"
echo '{ "compilerOptions": { "strict": true } }' > "$M/tsconfig.base.json"
cat > "$M/apps/web/tsconfig.json" <<'JSON'
{ "extends": "../../tsconfig.base.json",
  "compilerOptions": { "baseUrl": ".", "paths": { "@/*": ["src/*"] } } }
JSON
echo '{ "extends": "../../tsconfig.base.json", "compilerOptions": { "baseUrl": "./" } }' > "$M/apps/api/tsconfig.json"
echo '{ "name": "@acme/web" }' > "$M/apps/web/package.json"
echo '{ "name": "@acme/api" }' > "$M/apps/api/package.json"
cat > "$M/packages/contracts/package.json" <<'JSON'
{ "name": "@acme/contracts",
  "exports": {
    ".":          { "types": "./dist/index.d.ts", "import": "./dist/esm/index.js" },
    "./orders":   { "types": "./dist/orders/index.d.ts", "default": "./dist/orders/index.js" },
    "./vocab/*":  { "types": "./dist/vocab/*.d.ts" },
    "./blocked":  null
  } }
JSON
echo '{ "extends": "../../tsconfig.base.json", "compilerOptions": { "outDir": "./dist", "rootDir": "./src" } }' \
  > "$M/packages/contracts/tsconfig.build.json"
echo 'export * from "./orders/index.js";'        > "$M/packages/contracts/src/index.ts"
echo 'export const ORDER = 1;'                   > "$M/packages/contracts/src/orders/index.ts"
echo 'export const COLORS = 1;'                  > "$M/packages/contracts/src/vocab/colors.ts"
echo 'export const fmt = 1;'                     > "$M/apps/web/src/lib/fmt.ts"
printf 'import { fmt } from "@/lib/fmt";\nimport { ORDER } from "@acme/contracts/orders";\nimport { COLORS } from "@acme/contracts/vocab/colors";\nimport "./page.css";\nimport React from "react";\n' \
                                                 > "$M/apps/web/src/pages/home.tsx"
printf 'import { ORDER } from "@acme/contracts";\nimport { x } from "src/orders/x";\nimport { y } from "@acme/contracts/blocked";\n' \
                                                 > "$M/apps/api/src/orders/service.ts"
echo 'export const x = 1;'                       > "$M/apps/api/src/orders/x.ts"
mj=$(python3 "$RANK" "$M" --format json 2>/dev/null)
mval() { printf '%s' "$mj" | python3 -c "import json,sys; d=json.load(sys.stdin); $1"; }
assert_eq "per-app tsconfig paths are read (root has only tsconfig.base.json)" \
  "$(mval 'print(d["alias_rules"])')" "1"
assert_eq "workspace members are read from pnpm-workspace.yaml" \
  "$(mval 'print(",".join(d["workspace_packages"]))')" "@acme/api,@acme/contracts,@acme/web"
assert_eq "@/ resolves inside apps/web, not at the repo root" \
  "$(mval 'print([r["importers"] for r in d["rows"] if r["path"]=="apps/web/src/lib/fmt.ts"][0])')" "1"
assert_eq "an exports subpath (dist .d.ts) maps back to src through outDir/rootDir" \
  "$(mval 'print([r["importers"] for r in d["rows"] if r["path"]=="packages/contracts/src/orders/index.ts"][0])')" "2"
assert_eq "a pattern export (./vocab/*) resolves the star" \
  "$(mval 'print([r["importers"] for r in d["rows"] if r["path"]=="packages/contracts/src/vocab/colors.ts"][0])')" "1"
assert_eq "the package root export resolves (types -> src/index.ts)" \
  "$(mval 'print([r["importers"] for r in d["rows"] if r["path"]=="packages/contracts/src/index.ts"][0])')" "1"
assert_eq "baseUrl alone makes src/orders/x resolvable from apps/api" \
  "$(mval 'print([r["importers"] for r in d["rows"] if r["path"]=="apps/api/src/orders/x.ts"][0])')" "1"
# ./orders/index.js inside contracts names orders/index.ts — counted in the 2 importers above.
assert_eq "unresolved is split: react external, page.css asset, a null-blocked export local" \
  "$(mval 'k=d["unresolved_kinds"]; print(k["external"], k["asset"], k["local"])')" "1 1 1"
# A CHILD `paths` replaces the parent's — TypeScript never merges the two tables.
cat > "$M/tsconfig.base.json" <<'JSON'
{ "compilerOptions": { "baseUrl": ".", "paths": { "@old/*": ["packages/contracts/src/*"] } } }
JSON
printf 'import { ORDER } from "@old/orders";\n' > "$M/apps/web/src/lib/legacy.ts"
assert_eq "a child tsconfig paths table replaces the base one (no merge)" \
  "$(python3 "$RANK" "$M" --format json 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin)["unresolved_kinds"]["external"])')" "2"
# A Next app inside a workspace is disclosed with its real path.
mkdir -p "$M/apps/web/app" && echo 'module.exports = {}' > "$M/apps/web/next.config.js"
mr=$(python3 "$RANK" "$M" --format list 2>&1 | grep 'NOT AN EDGE SOURCE: next' | grep -c 'apps/web/app/')
assert_eq "a file-based router inside a workspace app is disclosed with its path" "$mr" "1"
# --ts-wrapper: the scratch tsconfig a read-only dependency-cruiser run needs (no extends, absolute
# baseUrl and paths, workspace exports mapped to source).
wj=$(python3 "$RANK" "$M" --ts-wrapper apps/web 2>/dev/null)
wv() { printf '%s' "$wj" | python3 -c "import json,sys,os; d=json.load(sys.stdin); co=d['compilerOptions']; $1"; }
assert_eq "--ts-wrapper has no extends and an absolute baseUrl" \
  "$(wv 'print("extends" in d, os.path.isabs(co["baseUrl"]))')" "False True"
assert_eq "--ts-wrapper writes @/* as an absolute path into apps/web/src" \
  "$(wv 'print(co["paths"]["@/*"][0].endswith("apps/web/src/*") and os.path.isabs(co["paths"]["@/*"][0]))')" "True"
assert_eq "--ts-wrapper maps a workspace export to its source file" \
  "$(wv 'print(co["paths"]["@acme/contracts/orders"][0].endswith("packages/contracts/src/orders/index.ts"))')" "True"
rm -rf "$M"

# ---------- the `@/` fallback with no config tries the importer's package first ---------------
F=$(mktemp -d); mkdir -p "$F/apps/web/src/lib" "$F/src/lib"
echo '{ "name": "web" }'        > "$F/apps/web/package.json"
echo 'export const a = 1;'      > "$F/apps/web/src/lib/a.ts"
echo 'export const a = 2;'      > "$F/src/lib/a.ts"
echo 'import { a } from "@/lib/a";' > "$F/apps/web/src/main.ts"
assert_eq "@/ with no tsconfig resolves under the importer's package src/, not the root's" \
  "$(python3 "$RANK" "$F" --format list 2>/dev/null | head -1)" "apps/web/src/lib/a.ts"
rm -rf "$F"

# ---------- statement-level type-only erasure on emitted edges ---------------------------------
# A cycle that closes only through `import type` never runs; a JSDoc `@import` line is a comment.
# Each emitted edge carries a label: '' value · 'type' every statement erased · 'dynamic' import().
Y=$(mktemp -d); mkdir -p "$Y/src"
printf 'import type { B } from "./b";\nexport const a = 1;\n'                      > "$Y/src/a.ts"
printf 'import { type A } from "./a";\nimport { c } from "./c";\nexport type B = 1;\n' > "$Y/src/b.ts"
printf 'import { a } from "./a";\nexport type { B } from "./b";\nexport const c = 1;\n' > "$Y/src/c.ts"
printf 'import { a } from "./a";\nexport type { A2 } from "./a";\n' > "$Y/src/e.ts"
printf '/**\n * @import import { a } from "./a";\n */\n// import { c } from "./c";\nexport const d = () => import("./c");\n' > "$Y/src/d.ts"
python3 "$RANK" "$Y" --emit-edges "$Y/e.tsv" 2>/dev/null
lab() { awk -F'\t' -v a="$1" -v b="$2" '$2==a && $3==b {print ($4=="" ? "value" : $4)}' "$Y/e.tsv"; }
assert_eq "import type -> label type"                    "$(lab src/a.ts src/b.ts)" "type"
assert_eq "{ type A } only -> label type"                 "$(lab src/b.ts src/a.ts)" "type"
assert_eq "export type { B } from -> label type"           "$(lab src/c.ts src/b.ts)" "type"
assert_eq "a value import AND a type re-export of one file -> value" "$(lab src/e.ts src/a.ts)" "value"
assert_eq "a plain named import -> value"                 "$(lab src/c.ts src/a.ts)" "value"
assert_eq "import() only -> label dynamic"                "$(lab src/d.ts src/c.ts)" "dynamic"
assert_eq "a JSDoc @import / commented import is no edge" "$(lab src/d.ts src/a.ts)" ""
rm -rf "$Y"

# ---------- a solution-style tsconfig (the stock Vite template) --------------------------------
S=$(mktemp -d); mkdir -p "$S/src/lib"
echo '{ "files": [], "references": [{ "path": "./tsconfig.app.json" }, { "path": "./tsconfig.node.json" }] }' > "$S/tsconfig.json"
echo '{ "compilerOptions": { "baseUrl": ".", "paths": { "~lib/*": ["src/lib/*"] } }, "include": ["src"] }' > "$S/tsconfig.app.json"
echo '{ "compilerOptions": {} }' > "$S/tsconfig.node.json"
echo 'export const a = 1;' > "$S/src/lib/a.ts"
echo 'import { a } from "~lib/a";' > "$S/src/main.ts"
assert_eq "a same-dir reference (tsconfig.app.json) supplies the paths table" \
  "$(python3 "$RANK" "$S" --format list 2>/dev/null | head -1)" "src/lib/a.ts"
rm -rf "$S"

rm -rf "$W" "$P" "$A" "$J"
echo "----"
echo "rank-source-files: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
