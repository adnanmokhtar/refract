#!/usr/bin/env bash
# test-anchor-citations.sh — fixture suite for the ONE line apply-anchors.sh writes into every
# artifact it touches: `> Cite-able sources: <manifests>, top-level: <dirs>.`
#
# WHY THIS SUITE EXISTS. That line is the only project-specific fact most artifacts carry, and
# it is written unconditionally over whatever was there before. On a live Vue 3 SPA the picker
# cited `.husky/`, `.husky/_/`, `.playwright-mcp/` and `new-architecture-standalone/` — between
# them 1 git-tracked file and 0 source files — into 118 of 118 artifacts, replacing
# `src/assets src/components src/composables`, and the run logged the overwrite as "Stale
# citations repaired: 94". The identical code path on a NestJS monorepo picked `apps/`,
# `apps/master/`, `apps/tenant/` and looked correct, which is why the defect survived every
# copy-based test: it is LAYOUT-dependent. Alphabetical order agreed with source density in one
# repo and disagreed in the other.
#
# Two independent failures had to line up, so this suite pins both:
#   § 1  the picker took the first four survivors in ALPHABETICAL order and broke at the cap,
#        so a dot-directory that sorts early beat the source tree that sorts late.
#   § 2  the staleness test split the existing citation on commas only, so the older
#        space-separated form read as one unresolvable token — every artifact carrying it was
#        declared stale and overwritten with the bad value from § 1.
#   § 3  the monorepo layout that looked fine must STILL look fine (no-regression).
#   § 4  a citation that genuinely does not resolve must still be repaired — the fix must not
#        buy safety by turning the repair off.
#   § 12 a profile correction re-anchors the five facet lines (and nothing else); a 2nd run is a no-op.
#   § 13 the anchor header names no framework-only path; a legacy header is migrated in place.
#   § 14 a corrupt marker set (nested, duplicate, unpaired) is reported and never written to.
#   § 15 a log, a doc, a mock or a test is never cited as evidence; only source files count.
#   § 16 --check writes nothing, needs no Phase-0 scan, exits 1 on a stale facet and 0 when current.
#   § 17 --only <kind> limits the run; an unknown kind is refused.
#   § 18 the idioms line names real declarations with their paths, never a heading; no block cites
#        an extract file, and an older block that does is flagged by --check and fixed by --apply.
#   § 19 a facet line a person wrote is kept and listed; one the generator wrote is re-derived.
#   § 20 the leak scan walks the tree once and decides each token once, with the same verdicts;
#        § 20b a `worktrees` directory in the source is searched, only `.claude/worktrees` is pruned.
#
# Everything runs under mktemp -d. Nothing is written outside it.
#
# Usage: test-anchor-citations.sh [--quiet]
# Exit:  0 all fixtures pass / 1 a fixture failed
set -uo pipefail
export LC_ALL=C

# Symlink-resolved: ~/.claude/scripts/<name> links into this repo (see CONTRIBUTING
# § "Scripts run from two places"). Gate: lint-setup-contracts.sh Rule 10.
_ss="${BASH_SOURCE[0]}"
while [ -L "$_ss" ]; do _sd="$(cd -P "$(dirname "$_ss")" && pwd)"; _ss="$(readlink "$_ss")"; case "$_ss" in /*) ;; *) _ss="$_sd/$_ss" ;; esac; done
REPO_ROOT="$(cd -P "$(dirname "$_ss")/.." && pwd)"; unset _ss _sd
ANCHORS="${ANCHORS_OVERRIDE:-$REPO_ROOT/scripts/apply-anchors.sh}"
ANCHOR_AUDIT="${ANCHOR_AUDIT_OVERRIDE:-$REPO_ROOT/scripts/audit-anchoring.sh}"
PACK_SCAN="${PACK_SCAN_OVERRIDE:-$REPO_ROOT/scripts/pack-coverage-scan.sh}"
QUIET=0
for a in "$@"; do [ "$a" = "--quiet" ] && QUIET=1; done
say() { [ $QUIET -eq 1 ] || printf '%s\n' "$*"; }

pass=0; fail=0
ok()  { pass=$((pass+1)); say "  ok   $1"; }
bad() { fail=$((fail+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '       %s\n' "$2"; }

[ -f "$ANCHORS" ] || { echo "ERR: $ANCHORS not found" >&2; exit 1; }

TD=$(mktemp -d "${TMPDIR:-/tmp}/test-anchor-citations.XXXXXX")
trap 'rm -rf "$TD"' EXIT

# ---- helpers ---------------------------------------------------------------------------
# Write the two Phase-0/Phase-2 inputs apply-anchors.sh requires. $2.. = the § 2 dir list.
seed_setup() {
  local root="$1"; shift
  mkdir -p "$root/.claude/commands"
  {
    printf '# Codebase scan\n\n## 1. Size\n\n## 2. Top-level directories (depth 2)\n\n```\n'
    printf '%s\n' "$@"
    printf '```\n\n## 3. Manifests + framework markers\n\n```\npackage.json  package.json\n```\n'
  } > "$root/.claude/_codebase-scan.md"
  cat > "$root/.claude/codebase-profile.md" <<'PROF'
# Codebase profile

## Architecture
Feature-module architecture.

## Naming
PascalCase components.

## Testing
Vitest.

## Data access
One shared client.

## Error handling
Interceptor maps 401.
PROF
}

seed_artifact() {  # $1=root $2=name  (a bare pack-shaped command, no anchor yet)
  cat > "$1/.claude/commands/$2.md" <<ART
---
name: $2
description: Fixture artifact.
---

# $2

Do the thing.
ART
}

cite_of() {  # $1=file → the value after `top-level:`, minus the trailing period
  local v
  v=$(grep -m1 -E '^>[[:space:]]*Cite-able sources:' "$1" 2>/dev/null || true)
  v="${v#*top-level:}"
  printf '%s' "${v%.}" | sed 's/^[[:space:]]*//'
}

# ── § 1  SPA layout: tooling dot-dirs sort first, the source tree sorts last ──────────────
say "§ 1  single-root SPA — the picker must not cite tooling directories"
P1="$TD/spa"
mkdir -p "$P1"/{.husky/_,.playwright-mcp,new-architecture-standalone} \
         "$P1"/src/{assets,components,composables,views}
printf '#!/bin/sh\n' > "$P1/.husky/pre-commit"
printf 'x\n'         > "$P1/.husky/_/husky.sh"
printf '{}\n'        > "$P1/.playwright-mcp/trace.json"
printf 'readme\n'    > "$P1/new-architecture-standalone/README.md"
printf 'svg\n'       > "$P1/src/assets/logo.svg"
for i in 1 2 3 4 5 6 7 8 9 10; do printf 'export const x%s = %s\n' "$i" "$i" > "$P1/src/components/C$i.ts"; done
for i in 1 2 3; do printf '<template><div/></template>\n' > "$P1/src/views/V$i.vue"; done
printf 'export const useX = () => {}\n' > "$P1/src/composables/useX.ts"
printf '{"name":"spa"}\n' > "$P1/package.json"
seed_setup "$P1" .claude .claude/commands .husky .husky/_ .playwright-mcp \
                 new-architecture-standalone src src/assets src/components src/composables src/views
seed_artifact "$P1" add-page
bash "$ANCHORS" "$P1" --apply >/dev/null 2>&1
C1=$(cite_of "$P1/.claude/commands/add-page.md")
if [ -z "$C1" ]; then
  bad "§1 a citation line was written" "no Cite-able-sources line in the artifact"
else
  ok "§1 a citation line was written"
fi
# The defect, stated as an assertion: no directory that holds zero source files may be cited.
for junk in '.husky' '.playwright-mcp' 'new-architecture-standalone'; do
  case "$C1" in
    *"\`$junk/\`"*) bad "§1 does not cite $junk/" "citation is: $C1" ;;
    *)              ok  "§1 does not cite $junk/" ;;
  esac
done
case "$C1" in
  *'`src/'*) ok  "§1 cites the source tree" ;;
  *)         bad "§1 cites the source tree" "citation is: $C1" ;;
esac

# ── § 2  the older space-separated citation must not read as stale ───────────────────────
say "§ 2  a resolvable space-separated citation is NOT stale"
P2="$TD/spa-legacy"
mkdir -p "$P2"/src/{assets,components,composables} "$P2/.husky"
printf '#!/bin/sh\n' > "$P2/.husky/pre-commit"
printf 'svg\n' > "$P2/src/assets/logo.svg"
for i in 1 2 3; do printf 'export const y%s = %s\n' "$i" "$i" > "$P2/src/components/D$i.ts"; done
printf 'export const useY = () => {}\n' > "$P2/src/composables/useY.ts"
printf '{"name":"legacy"}\n' > "$P2/package.json"
seed_setup "$P2" .claude .claude/commands .husky src src/assets src/components src/composables
cat > "$P2/.claude/commands/add-page.md" <<'ART'
---
name: add-page
description: Fixture artifact.
---

# add-page

<!-- project-specific:start -->
> Cite-able sources: `package.json`, top-level: src/assets src/components src/composables.
<!-- project-specific:end -->

Do the thing.
ART
BEFORE2=$(cite_of "$P2/.claude/commands/add-page.md")
out2=$(bash "$ANCHORS" "$P2" --apply 2>&1)
AFTER2=$(cite_of "$P2/.claude/commands/add-page.md")
if [ "$BEFORE2" = "$AFTER2" ]; then
  ok "§2 the existing citation survived untouched"
else
  bad "§2 the existing citation survived untouched" "was [$BEFORE2] now [$AFTER2]"
fi
rep2=$(printf '%s' "$out2" | sed -n 's/^Stale citations repaired:[[:space:]]*//p')
if [ "${rep2:-0}" = "0" ]; then
  ok "§2 the run reported 0 repairs"
else
  bad "§2 the run reported 0 repairs" "reported $rep2"
fi

# ── § 3  monorepo layout — the shape that already worked must keep working ───────────────
say "§ 3  monorepo — no regression on the layout that was already correct"
# Shaped like the real monorepo this was measured on: TWO source roots plus a third small one,
# and enough qualifying candidates (6) that the 4-slot cap actually bites. With depth-first
# spending, `apps/`, `apps/tenant/`, `apps/master/` and `chrome-extension/` take every slot and
# `libs/` — where half the code lives — is cut.
P3="$TD/mono"
mkdir -p "$P3"/apps/{master,tenant}/src "$P3"/libs/database/src "$P3/chrome-extension" "$P3/caddy"
for i in 1 2 3 4 5; do printf 'export class M%s {}\n' "$i" > "$P3/apps/master/src/m$i.ts"; done
for i in 1 2 3 4 5 6 7 8; do printf 'export class T%s {}\n' "$i" > "$P3/apps/tenant/src/t$i.ts"; done
for i in 1 2 3; do printf 'export class L%s {}\n' "$i" > "$P3/libs/database/src/l$i.ts"; done
for i in 1 2 3 4; do printf 'console.log(%s)\n' "$i" > "$P3/chrome-extension/bg$i.js"; done
printf 'reverse proxy\n' > "$P3/caddy/Caddyfile"
printf '{"name":"mono"}\n' > "$P3/package.json"
seed_setup "$P3" .claude .claude/commands apps apps/master apps/tenant caddy chrome-extension libs libs/database
seed_artifact "$P3" add-endpoint
bash "$ANCHORS" "$P3" --apply >/dev/null 2>&1
C3=$(cite_of "$P3/.claude/commands/add-endpoint.md")
case "$C3" in
  *'`apps/`'*) ok  "§3 cites apps/" ;;
  *)           bad "§3 cites apps/" "citation is: $C3" ;;
esac
case "$C3" in
  *'`caddy/`'*) bad "§3 does not cite caddy/ (config, no source)" "citation is: $C3" ;;
  *)            ok  "§3 does not cite caddy/ (config, no source)" ;;
esac
# BREADTH BEFORE DEPTH. The cap is 4 and the candidate list contains nested dirs, so the
# ranking used to spend three slots inside ONE tree (`apps/`, `apps/tenant/`, `apps/master/`)
# and cut `libs/` — the shared-library root half the codebase lives in, and the one the anchor
# block cites `DataAccess<…> at libs/database/src/…` from three lines above. Every path it did
# print resolved, so no gate saw it. Each distinct top-level root gets a slot first.
case "$C3" in
  *'`libs/`'*|*'`libs/database/`'*) ok  "§3 cites the second source root (libs/) — breadth before depth" ;;
  *)                                bad "§3 cites the second source root (libs/)" "citation is: $C3 — one tree ate the cap" ;;
esac

# ── § 4  a citation that really is dead must still be repaired ───────────────────────────
say "§ 4  a citation naming a directory that does not exist IS repaired"
P4="$TD/stale"
mkdir -p "$P4/src/components"
for i in 1 2 3; do printf 'export const z%s = %s\n' "$i" "$i" > "$P4/src/components/E$i.ts"; done
printf '{"name":"stale"}\n' > "$P4/package.json"
seed_setup "$P4" .claude .claude/commands src src/components
cat > "$P4/.claude/commands/add-page.md" <<'ART'
---
name: add-page
description: Fixture artifact.
---

# add-page

<!-- project-specific:start -->
> Cite-able sources: `package.json`, top-level: `lib/`, `pkg/`.
<!-- project-specific:end -->

Do the thing.
ART
bash "$ANCHORS" "$P4" --apply >/dev/null 2>&1
C4=$(cite_of "$P4/.claude/commands/add-page.md")
case "$C4" in
  *'`lib/`'*|*'`pkg/`'*) bad "§4 the dead citation was replaced" "citation is still: $C4" ;;
  *'`src/'*)             ok  "§4 the dead citation was replaced" ;;
  *)                     bad "§4 the dead citation was replaced" "citation is: $C4" ;;
esac

# ── § 10  a relevance line whose EVIDENCE FILE is gone must be recomputed ────────────────
# The gap this pins: `anchor_toplevel_is_stale` reads only the `top-level:` DIRECTORIES. A
# "Where this applies here" line cites a FILE, and nothing validated it — so an anchor written
# when `tailwind.config.ts` existed kept citing it after a Tailwind 3→4 migration deleted it,
# every re-run printed "already anchored", and audit-anchoring.sh reported a cross-project leak
# that no tool could close. MEASURED on a real monorepo: 10 artifacts, permanently.
say "§ 10  a relevance line citing a deleted file is recomputed, not skipped"
P10="$TD/dead-evidence"
mkdir -p "$P10/src/components" "$P10/.claude/agents"
for i in 1 2 3; do printf 'export const components%s = %s\n' "$i" "$i" > "$P10/src/components/C$i.ts"; done
printf '{"name":"dead-evidence"}\n' > "$P10/package.json"
seed_setup "$P10" src src/components
mkdir -p "$P10/.claude/agents"
cat > "$P10/.claude/agents/ui-reviewer.md" <<'ART'
---
name: ui-reviewer
description: Reviews components.
---

# ui-reviewer

<!-- project-specific:start -->
> - **Where this applies here** (`components`): `tailwind.config.ts:8`, 12 file(s) in src
> Cite-able sources: `package.json`, top-level: `src/`.
<!-- project-specific:end -->

Do the thing.
ART
bash "$ANCHORS" "$P10" --apply >/dev/null 2>&1
R10=$(grep -m1 'Where this applies here' "$P10/.claude/agents/ui-reviewer.md" 2>/dev/null || true)
case "$R10" in
  *'tailwind.config.ts'*) bad "§10 the dead evidence file was replaced" "line still cites it: $R10" ;;
  *'src/components/'*)    ok  "§10 the dead evidence file was replaced" ;;
  *)                      bad "§10 the dead evidence file was replaced" "line is: $R10" ;;
esac

# ── § 11  build OUTPUT is never offered as evidence ──────────────────────────────────────
# Surfaced BY the § 8 fix on a real turbo monorepo: repairing a dead citation re-resolved
# `components` to `apps/web/.turbo/turbo-test.log:39` — a build-cache log presented as the
# canonical example of where components live. Worse than useless twice: it teaches nothing, and
# it dies again when the cache is cleared, so the repair path churns on its own output.
say "§ 11  a cache directory is never cited as evidence"
P11="$TD/build-output"
# The real shape: the cache lives INSIDE a searched workspace member, not beside it. `grep -r`
# walks `apps/web/.turbo` before `apps/web/src` because a dot-name sorts first, so the cache log
# is the FIRST hit for the term and `-m1 | head -1` takes it. A fixture with `.turbo` as a
# sibling search dir never reproduces this — the source dir gets walked first and the bug hides.
mkdir -p "$P11/apps/web/.turbo" "$P11/apps/web/coverage" "$P11/apps/web/src/components" "$P11/.claude/agents"
printf 'components ran ok\n'  > "$P11/apps/web/.turbo/turbo-test.log"
printf 'components covered\n' > "$P11/apps/web/coverage/lcov.info"
for i in 1 2 3; do printf 'export const components%s = %s\n' "$i" "$i" > "$P11/apps/web/src/components/C$i.ts"; done
printf '{"name":"build-output"}\n' > "$P11/package.json"
seed_setup "$P11" apps apps/web
mkdir -p "$P11/.claude/agents"
cat > "$P11/.claude/agents/ui-reviewer.md" <<'ART'
---
name: ui-reviewer
description: Reviews components.
---

# ui-reviewer

<!-- project-specific:start -->
> Cite-able sources: `package.json`, top-level: `src/`.
<!-- project-specific:end -->

Do the thing.
ART
bash "$ANCHORS" "$P11" --apply >/dev/null 2>&1
R11=$(grep -m1 'Where this applies here' "$P11/.claude/agents/ui-reviewer.md" 2>/dev/null || true)
case "$R11" in
  *'.turbo/'*|*'coverage/'*) bad "§11 build output is not cited" "cited anyway: $R11" ;;
  *'src/components/'*)       ok  "§11 build output is not cited" ;;
  *)                                   bad "§11 build output is not cited" "line is: $R11" ;;
esac

# ── § 6  an anchor with NO citation line at all must gain one ────────────────────────────
say "§ 6  an anchored artifact carrying no Cite-able line is repaired, not skipped"
P6="$TD/no-cite"
mkdir -p "$P6/src/components"
for i in 1 2 3; do printf 'export const w%s = %s\n' "$i" "$i" > "$P6/src/components/F$i.ts"; done
printf '{"name":"nocite"}\n' > "$P6/package.json"
seed_setup "$P6" .claude .claude/commands src src/components
cat > "$P6/.claude/commands/add-page.md" <<'ART'
---
name: add-page
description: Fixture artifact.
---

# add-page

<!-- project-specific:start -->
> Architecture: feature modules.
<!-- project-specific:end -->

Do the thing.
ART
bash "$ANCHORS" "$P6" --apply >/dev/null 2>&1
C6=$(cite_of "$P6/.claude/commands/add-page.md")
if [ -n "$C6" ]; then
  ok "§6 the missing citation line was written ($C6)"
else
  bad "§6 the missing citation line was written" "still no Cite-able-sources line — an anchored file with no citation is a permanent skip"
fi
# and the pre-existing anchor body must survive
if grep -q 'Architecture: feature modules' "$P6/.claude/commands/add-page.md"; then
  ok "§6 the existing anchor body survived"
else
  bad "§6 the existing anchor body survived" "the repair overwrote anchor content"
fi

# ── § 7  THE AUDITOR must read the same citation the WRITER just approved ────────────────
# The writer half of the space-separated-citation bug was fixed (§ 2). The auditor half was
# not, and nothing here exercised it: audit-anchoring.sh split the `top-level:` tail on commas
# alone, so `src/assets src/components src/composables` became ONE 43-character token that
# resolves as nothing. MEASURED on the sibling repo: 94 "cross-project leaks", every one that same
# string, all three directories present on disk — and audit-setup.sh C2d promotes each to ERR,
# so a correctly-anchored run could not pass its own audit and the remedy it printed (re-run
# apply-anchors.sh) provably could not help, because apply-anchors.sh agrees the citation is
# fine. Writer and auditor must split on the SAME separator set or they disagree about what
# the same line says.
say "§ 7  the auditor reads the space-separated citation the writer approves"
P7="$TD/audit-legacy"
mkdir -p "$P7"/src/{assets,components,composables} "$P7/.claude/commands"
printf 'svg\n' > "$P7/src/assets/logo.svg"
for i in 1 2 3; do printf 'export const q%s = %s\n' "$i" "$i" > "$P7/src/components/G$i.ts"; done
printf 'export const useQ = () => {}\n' > "$P7/src/composables/useQ.ts"
printf '{"name":"audit-legacy"}\n' > "$P7/package.json"
seed_setup "$P7" .claude .claude/commands src src/assets src/components src/composables
cat > "$P7/.claude/commands/add-page.md" <<'ART'
---
name: add-page
description: Fixture artifact.
---

# add-page

<!-- project-specific:start -->
## Project-specific (auto-generated)

> - **Architecture** (`.claude/codebase-profile.md:3`): feature modules.
> Cite-able sources: `package.json`, top-level: src/assets src/components src/composables.

<!-- project-specific:end -->

Do the thing.
ART
A7=$(bash "$ANCHOR_AUDIT" "$P7" --quiet --stdout 2>/dev/null || true)
leaks7=$(printf '%s\n' "$A7" | sed -n 's/^Cross-project leaks:[[:space:]]*//p' | head -1)
if [ "${leaks7:-x}" = "0" ]; then
  ok "§7 the auditor reports 0 leaks for a citation whose parts all resolve"
else
  bad "§7 the auditor reports 0 leaks for a citation whose parts all resolve" \
      "reported ${leaks7:-<no summary>} leak(s): $(printf '%s\n' "$A7" | grep -m2 'add-page' | tr '\n' ' ')"
fi
# and the mirror: a citation naming a directory that does NOT exist must STILL be a leak,
# so the fix cannot buy silence by turning the extractor off.
P7B="$TD/audit-dead"
mkdir -p "$P7B/src/components" "$P7B/.claude/commands"
for i in 1 2 3; do printf 'export const r%s = %s\n' "$i" "$i" > "$P7B/src/components/H$i.ts"; done
printf '{"name":"audit-dead"}\n' > "$P7B/package.json"
seed_setup "$P7B" .claude .claude/commands src src/components
sed 's|top-level: src/assets src/components src/composables\.|top-level: nope-one nope-two.|' \
  "$P7/.claude/commands/add-page.md" > "$P7B/.claude/commands/add-page.md"
A7B=$(bash "$ANCHOR_AUDIT" "$P7B" --quiet --stdout 2>/dev/null || true)
leaks7b=$(printf '%s\n' "$A7B" | sed -n 's/^Cross-project leaks:[[:space:]]*//p' | head -1)
if [ "${leaks7b:-0}" -ge 2 ] 2>/dev/null; then
  ok "§7 a space-separated citation naming absent directories IS still reported ($leaks7b leak(s))"
else
  bad "§7 a space-separated citation naming absent directories IS still reported" \
      "reported ${leaks7b:-<no summary>} — the extractor went blind instead of getting smarter"
fi

# ── § 8  an anchored artifact must strip back to its pack source EXACTLY ─────────────────
# THE METRIC-KILLER. Every consumer that asks "is this artifact current?" strips the anchor and
# compares what is left with the pack source — study-existing.sh stripped_target(),
# merge-decide.py split_anchors(). Both drop the blank line that FOLLOWS the `:end -->` marker.
# inject_block() used to write that blank BEFORE the `:start -->` marker and none after, so the
# strip left one extra blank line in EVERY anchored artifact and no deployed file could ever
# compare equal to its source. MEASURED across two live repos: byte-for-byte pack currency
# 0 → 0 over 207 pack commands+agents, after 154 of them had been rewritten from current pack
# source. `.claude/agents/websocket-engineer.md` stripped was 190 lines against a 189-line pack
# and the complete unified diff was `@@ -9,0 +10 @@` / `+`. The work landed; the ruler could
# not see it, and the owner read "nothing arrived".
#
# Runs against REAL pack sources — the round trip is only meaningful over the file shapes the
# packs actually ship (frontmatter or not, H2 or not, long or short).
say "§ 8  strip(anchor(pack)) == the pack source, byte for byte"
P8="$TD/roundtrip"
mkdir -p "$P8/.claude/commands" "$P8/.claude/agents" "$P8/src/components"
for i in 1 2 3; do printf 'export const v%s = %s\n' "$i" "$i" > "$P8/src/components/K$i.ts"; done
printf '{"name":"roundtrip"}\n' > "$P8/package.json"
seed_setup "$P8" .claude .claude/commands .claude/agents src src/components
mkdir -p "$P8/orig"
n8=0
while IFS= read -r src; do
  [ -f "$src" ] || continue
  kind="$(basename "$(dirname "$src")")"
  case "$kind" in commands|agents) ;; *) continue ;; esac
  bn="$(basename "$src")"
  [ -f "$P8/.claude/$kind/$bn" ] && continue
  cp "$src" "$P8/.claude/$kind/$bn"
  cp "$src" "$P8/orig/$kind-$bn"
  n8=$((n8+1))
  [ "$n8" -ge 6 ] && break
done < <(find -L "$REPO_ROOT/templates/packs" -maxdepth 3 \( -path '*/commands/*.md' -o -path '*/agents/*.md' \) -type f 2>/dev/null | sort)
if [ "$n8" -eq 0 ]; then
  bad "§8 pack sources were found to test against" "no templates/packs/*/{commands,agents}/*.md"
else
  bash "$ANCHORS" "$P8" --apply >/dev/null 2>&1
  strip8() {  # the exact strip study-existing.sh stripped_target() / merge-decide split_anchors() do
    awk '
      /^<!-- project-specific:start -->[[:space:]]*$/ { skip=1; next }
      skip { if (/^<!-- project-specific:end -->[[:space:]]*$/) { skip=0; drop_blank=1 } next }
      drop_blank && /^[[:space:]]*$/ { drop_blank=0; next }
      { drop_blank=0; print }
    ' "$1"
  }
  rt_ok=0; rt_bad=0; rt_first=""
  for o in "$P8"/orig/*; do
    [ -f "$o" ] || continue
    ob="$(basename "$o")"; kind="${ob%%-*}"; bn="${ob#*-}"
    live="$P8/.claude/$kind/$bn"
    [ -f "$live" ] || continue
    grep -q '^<!-- project-specific:start -->' "$live" || continue   # not pack-derived here
    strip8 "$live" > "$P8/stripped.tmp"
    if cmp -s "$o" "$P8/stripped.tmp"; then rt_ok=$((rt_ok+1)); else
      rt_bad=$((rt_bad+1))
      [ -z "$rt_first" ] && rt_first="$bn: $(diff "$o" "$P8/stripped.tmp" | head -3 | tr '\n' ' ')"
    fi
  done
  if [ "$rt_ok" -eq 0 ] && [ "$rt_bad" -eq 0 ]; then
    bad "§8 at least one artifact was anchored" "apply-anchors.sh anchored none of the $n8 pack file(s) copied in"
  elif [ "$rt_bad" -eq 0 ]; then
    ok "§8 all $rt_ok anchored artifact(s) strip back to their pack source byte-for-byte"
  else
    bad "§8 all anchored artifacts strip back to their pack source byte-for-byte" \
        "$rt_bad of $((rt_ok+rt_bad)) differ — $rt_first"
  fi

  # THE CONSUMER, end to end. The round trip above is only interesting because a currency
  # metric depends on it. pack-coverage-scan.sh reports CURRENT/STALE from exactly that
  # comparison, and the number a reader acts on is this one — so assert on the number.
  if [ -f "$PACK_SCAN" ]; then
    cur8=$(bash "$PACK_SCAN" "$P8" --stdout 2>&1 >/dev/null | sed -n 's/^Pack currency: \([0-9][0-9]*\) current.*/\1/p' | head -1)
    if [ "${cur8:-0}" -ge 1 ] 2>/dev/null; then
      ok "§8 pack-coverage-scan.sh reports $cur8 CURRENT artifact(s) — the metric can move off zero"
    else
      bad "§8 pack-coverage-scan.sh reports a non-zero CURRENT count" \
          "reported '${cur8:-<none>}' — a fully current install still measures as zero current"
    fi
  fi
fi

# ── § 9  a legacy anchor gains the per-artifact line that makes it artifact-specific ─────
# ANCHORING COVERAGE READ 100% AND MEANT ALMOST NOTHING. Measured: the reference monorepo 195 anchored
# artifacts / 20 distinct anchor bodies / largest identical group 110 (56%); the sibling repo
# 88 / 11 / 57 (65%). The target's own report said so — "a global constant wearing a citation
# costume" — while audit-setup.sh C2d printed "ok anchoring coverage 100%" in the same run.
# The cause was a MISSING MIGRATION: artifact_relevance_line already makes each INJECTED block
# specific, but a file anchored by an earlier release is "already anchored" and was skipped
# forever, keeping the old identical body. Same shape as the src/. citation defect, same fix.
say "§ 9  a legacy anchor with no per-artifact line is upgraded in place"
P9="$TD/legacy-anchor"
mkdir -p "$P9/.claude/agents" "$P9/src/components"
for i in 1 2 3; do printf 'export class Widget%s {}\n' "$i" > "$P9/src/components/W$i.ts"; done
printf '{"name":"legacy-anchor"}\n' > "$P9/package.json"
seed_setup "$P9" .claude .claude/agents src src/components
n9=0
while IFS= read -r src; do
  [ -f "$src" ] || continue
  bn="$(basename "$src")"
  [ -f "$P9/.claude/agents/$bn" ] && continue
  python3 - "$src" "$P9/.claude/agents/$bn" <<'PY9'
import sys
src, dst = sys.argv[1], sys.argv[2]
t = open(src, encoding="utf-8").read().split("\n")
blk = ["<!-- project-specific:start -->",
       "## Project-specific (auto-generated)",
       "",
       "> - **Architecture** (`.claude/codebase-profile.md:3`): Feature-module architecture.",
       "> Hand-written: keep widgets free of fetch calls.",
       "> Cite-able sources: `package.json`, top-level: `src/`, `src/components/`.",
       "",
       "<!-- project-specific:end -->",
       ""]
# an anchor written by an EARLIER release: no per-artifact line anywhere in it
at = 0
for i, l in enumerate(t):
    if l.startswith("## "):
        at = i
        break
open(dst, "w", encoding="utf-8").write("\n".join(t[:at] + blk + t[at:]))
PY9
  n9=$((n9+1)); [ "$n9" -ge 3 ] && break
done < <(find -L "$REPO_ROOT/templates/packs" -maxdepth 3 -path '*/agents/*.md' -type f 2>/dev/null | sort)
before9=$(for f in "$P9"/.claude/agents/*.md; do awk '/project-specific:start/,/project-specific:end/' "$f" | shasum | cut -c1-12; done | sort -u | grep -c .)
out9=$(bash "$ANCHORS" "$P9" --apply 2>&1)
after9=$(for f in "$P9"/.claude/agents/*.md; do awk '/project-specific:start/,/project-specific:end/' "$f" | shasum | cut -c1-12; done | sort -u | grep -c .)
if [ "$n9" -lt 2 ]; then
  bad "§9 enough pack agents to test with" "found $n9"
elif [ "$after9" -gt "$before9" ]; then
  ok "§9 identical legacy anchors became distinct ($before9 → $after9 distinct bodies over $n9 artifacts)"
else
  bad "§9 identical legacy anchors became distinct" "still $after9 distinct body/bodies over $n9 artifacts"
fi
if printf '%s' "$out9" | grep -qE '^Relevance lines retro-fitted:[[:space:]]*[1-9]'; then
  ok "§9 the run reports the retro-fit rather than counting them as 'already anchored'"
else
  bad "§9 the run reports the retro-fit" "$(printf '%s' "$out9" | grep -E 'Relevance|Already' | tr '\n' ' ')"
fi
# the pre-existing anchor content must survive untouched
# The facet line agrees with the profile (§ 12 covers one that does not), so neither it nor the
# hand-written line may change.
if grep -q 'Architecture.*Feature-module architecture' "$P9"/.claude/agents/*.md && grep -q '^> Hand-written: keep widgets' "$P9"/.claude/agents/*.md; then
  ok "§9 the existing anchor body survived the upgrade"
else
  bad "§9 the existing anchor body survived the upgrade" "the retro-fit rewrote the block"
fi
# and it must be idempotent — a second run adds nothing
out9b=$(bash "$ANCHORS" "$P9" --apply 2>&1)
dup9=$(grep -c 'Relevance UNCONFIRMED\|Where this applies here' "$P9"/.claude/agents/*.md | awk -F: '{s+=$2} END{print s+0}')
if printf '%s' "$out9b" | grep -qE '^Relevance lines retro-fitted:[[:space:]]*0' && [ "$dup9" -eq "$n9" ]; then
  ok "§9 re-running adds nothing (one relevance line per artifact)"
else
  bad "§9 re-running adds nothing" "$dup9 relevance line(s) across $n9 artifact(s)"
fi

# ── § 12  the profile changes: every anchor's facet line is re-derived, nothing else moves ──
# MEASURED on a real NestJS monorepo: the profile and the lockfile said Postgres and UUIDv7 while
# 177 installed anchors still said "MikroORM (MySQL)" and "ULID PKs", citing the corrected profile
# line. "Already anchored" meant "never looked at again" (learning KN-13 / KN-14).
say "§ 12  a profile correction re-anchors the facet lines; hand-written lines and a 2nd run stay"
P12="$TD/reanchor"
mkdir -p "$P12/src/app"; printf 'x\n' > "$P12/src/app/a.ts"; printf '{"name":"re"}\n' > "$P12/package.json"
seed_setup "$P12" .claude .claude/commands src src/app
seed_artifact "$P12" add-page
bash "$ANCHORS" "$P12" --apply >/dev/null 2>&1
# hand-written depth a human added inside the block
awk '/^<!-- project-specific:end -->/ { print "> Hand-written: orders never import billing internals." } { print }' \
  "$P12/.claude/commands/add-page.md" > "$TD/p12.tmp" && mv "$TD/p12.tmp" "$P12/.claude/commands/add-page.md"
# the profile is corrected: one facet changes
sed 's/^One shared client\.$/MikroORM on Postgres 16, UUIDv7 keys./' "$P12/.claude/codebase-profile.md" > "$TD/p12p" && mv "$TD/p12p" "$P12/.claude/codebase-profile.md"
out12=$(bash "$ANCHORS" "$P12" --apply 2>&1)
if grep -q '^> - \*\*Data access\*\* (`.claude/codebase-profile.md:[0-9]*`): MikroORM on Postgres 16, UUIDv7 keys\.$' "$P12/.claude/commands/add-page.md"; then
  ok "§12 the Data access facet now says what the profile says"
else
  bad "§12 the Data access facet now says what the profile says" "$(grep 'Data access' "$P12/.claude/commands/add-page.md")"
fi
if printf '%s' "$out12" | grep -qE '^Profile facets re-anchored:[[:space:]]*1$' && printf '%s' "$out12" | grep -q 'REANCHOR'; then
  ok "§12 the run reports the re-anchor"
else
  bad "§12 the run reports the re-anchor" "$(printf '%s' "$out12" | grep -E 'REANCHOR|re-anchored' | tr '\n' ' ')"
fi
if grep -q '^> Hand-written: orders never import billing internals\.$' "$P12/.claude/commands/add-page.md" && \
   grep -q '^> - \*\*Architecture\*\* (`.claude/codebase-profile.md:3`): Feature-module architecture\.$' "$P12/.claude/commands/add-page.md"; then
  ok "§12 the hand-written line and the unchanged facets survived"
else
  bad "§12 the hand-written line and the unchanged facets survived"
fi
h12a=$(shasum < "$P12/.claude/commands/add-page.md")
out12b=$(bash "$ANCHORS" "$P12" --apply 2>&1)
h12b=$(shasum < "$P12/.claude/commands/add-page.md")
if [ "$h12a" = "$h12b" ] && printf '%s' "$out12b" | grep -qE '^Profile facets re-anchored:[[:space:]]*0$'; then
  ok "§12 a second run changes no byte (regenerate twice)"
else
  bad "§12 a second run changes no byte" "$(printf '%s' "$out12b" | grep -E 're-anchored' | tr '\n' ' ')"
fi
# an unresolved facet never overwrites a line that says something
printf '# Codebase profile\n\n## Architecture\nFeature-module architecture.\n' > "$P12/.claude/codebase-profile.md"
bash "$ANCHORS" "$P12" --apply >/dev/null 2>&1
if grep -q 'Data access.*MikroORM on Postgres 16' "$P12/.claude/commands/add-page.md"; then
  ok "§12 a facet the profile no longer declares is left alone"
else
  bad "§12 a facet the profile no longer declares is left alone" "$(grep 'Data access' "$P12/.claude/commands/add-page.md")"
fi

# ── § 13  the header names no framework path; a legacy header is rewritten in place ──────────
# The legacy header told every installed agent to read `scripts/apply-anchors.sh` and
# `.claude/_codebase-scan.md`, two paths an install does not have (learning KN-05: 341 anchor
# headers on a real monorepo).
say "§ 13  no framework path in the anchor header; a legacy header is migrated"
if grep -q 'scripts/apply-anchors\.sh\|_codebase-scan\.md' "$P1/.claude/commands/add-page.md"; then
  bad "§13 a fresh anchor names no framework path" "$(grep -m1 'Auto-populated' "$P1/.claude/commands/add-page.md")"
else
  ok "§13 a fresh anchor names no framework path"
fi
P13="$TD/legacy-header"
mkdir -p "$P13/src/app"; printf 'x\n' > "$P13/src/app/a.ts"; printf '{"name":"lh"}\n' > "$P13/package.json"
seed_setup "$P13" .claude .claude/commands src src/app
seed_artifact "$P13" add-page
bash "$ANCHORS" "$P13" --apply >/dev/null 2>&1
sed 's|^> Auto-populated by .*$|> Auto-populated by `scripts/apply-anchors.sh` from `.claude/codebase-profile.md` + `.claude/_codebase-scan.md`. Round-one floor.|' \
  "$P13/.claude/commands/add-page.md" > "$TD/p13" && mv "$TD/p13" "$P13/.claude/commands/add-page.md"
out13=$(bash "$ANCHORS" "$P13" --apply 2>&1)
if ! grep -q 'scripts/apply-anchors\.sh' "$P13/.claude/commands/add-page.md" && printf '%s' "$out13" | grep -qE '^Legacy headers rewritten:[[:space:]]*1$'; then
  ok "§13 the legacy header was rewritten and reported"
else
  bad "§13 the legacy header was rewritten and reported" "$(grep -m1 'Auto-populated' "$P13/.claude/commands/add-page.md")"
fi
# a header shown inside a fenced example is documentation, never rewritten
printf '\n```markdown\n> Auto-populated by `scripts/apply-anchors.sh` from x.\n```\n' >> "$P13/.claude/commands/add-page.md"
bash "$ANCHORS" "$P13" --apply >/dev/null 2>&1
if grep -q '^> Auto-populated by `scripts/apply-anchors.sh` from x\.$' "$P13/.claude/commands/add-page.md"; then
  ok "§13 a fenced example header is left alone"
else
  bad "§13 a fenced example header is left alone"
fi

# ── § 14  a corrupt marker set is reported and never written to ──────────────────────────────
# Measured: six live blocks in one skill and a nested start in one agent, both "already
# anchored" and never repaired (learning KN-15). An inject or a repair would edit whichever
# block awk met first.
say "§ 14  nested, duplicate or unpaired markers: MARKER-CORRUPT, byte-identical file"
P14="$TD/corrupt"
mkdir -p "$P14/src/app"; printf 'x\n' > "$P14/src/app/a.ts"; printf '{"name":"mc"}\n' > "$P14/package.json"
seed_setup "$P14" .claude .claude/commands src src/app
for n in add-page review-changes fix-bug; do seed_artifact "$P14" "$n"; done
printf '\n<!-- project-specific:start -->\nA\n<!-- project-specific:start -->\nB\n<!-- project-specific:end -->\n' >> "$P14/.claude/commands/add-page.md"
printf '\n<!-- project-specific:start -->\nonly a start\n' >> "$P14/.claude/commands/review-changes.md"
printf '\n<!-- project-specific:end -->\n' >> "$P14/.claude/commands/fix-bug.md"
h14a=$(cat "$P14"/.claude/commands/*.md | shasum)
out14=$(bash "$ANCHORS" "$P14" --apply 2>&1)
h14b=$(cat "$P14"/.claude/commands/*.md | shasum)
n14=$(printf '%s\n' "$out14" | grep -c 'MARKER-CORRUPT')
if [ "$n14" -eq 3 ] && [ "$h14a" = "$h14b" ]; then
  ok "§14 three corrupt files reported, none written ($n14 MARKER-CORRUPT)"
else
  bad "§14 three corrupt files reported, none written" "$n14 reported; bytes $([ "$h14a" = "$h14b" ] && echo unchanged || echo CHANGED)"
fi
if printf '%s' "$out14" | grep -qE '^Marker-corrupt \(left alone\):[[:space:]]*3$'; then
  ok "§14 the summary counts them"
else
  bad "§14 the summary counts them" "$(printf '%s' "$out14" | grep -i 'corrupt' | tail -1)"
fi

# ── § 15  evidence is a SOURCE file: never a log, a doc, a mock, a test or a fixture ──────────
# MEASURED on a real monorepo: the "Where this applies here" line cited a test log, a mock and an
# audit note for one word of the artifact's name. None says where the thing lives.
say "§ 15  a log, a doc, a mock or a test is never cited as evidence"
P15="$TD/noise"
mkdir -p "$P15/src/accounting/__mocks__" "$P15/src/accounting/screens" "$P15/src/docs" "$P15/src/real" "$P15/.claude/agents"
printf 'ledger ran\n'                      > "$P15/src/accounting/screens/full-suite.log"
printf 'export const ledger = 1\n'         > "$P15/src/accounting/__mocks__/ledger.ts"
printf 'export const ledger = 2\n'         > "$P15/src/accounting/accounting.mock.ts"
printf 'it("ledger", () => {})\n'          > "$P15/src/accounting/ledger.spec.ts"
printf '# ledger audit\n'                  > "$P15/src/docs/ledger-audit.md"
printf 'export class Ledger { ledger = 3 }\n' > "$P15/src/real/ledger.service.ts"
printf '{"name":"noise"}\n' > "$P15/package.json"
seed_setup "$P15" src
cat > "$P15/.claude/agents/ui-reviewer.md" <<'ART'
---
name: ledger
description: Fixture.
---

# ledger

Do the thing.
ART
bash "$ANCHORS" "$P15" --apply >/dev/null 2>&1
R15=$(grep -m1 'Where this applies here' "$P15/.claude/agents/ui-reviewer.md" 2>/dev/null || true)
case "$R15" in
  *'src/real/ledger.service.ts'*', 1 file(s)'*) ok "§15 only the source file is evidence, and only it is counted" ;;
  *) bad "§15 only the source file is evidence, and only it is counted" "line is: $R15" ;;
esac

# ── § 16  --check: writes nothing, needs no scan, exits 1 on a stale facet, 0 when current ──
say "§ 16  --check reports stale anchors without writing, and passes when they are current"
P16="$TD/check"
mkdir -p "$P16/src/app"; printf 'export const a = 1\n' > "$P16/src/app/a.ts"; printf '{"name":"ck"}\n' > "$P16/package.json"
seed_setup "$P16" src src/app
seed_artifact "$P16" add-page; seed_artifact "$P16" review-changes
bash "$ANCHORS" "$P16" --apply >/dev/null 2>&1
rm -f "$P16/.claude/_codebase-scan.md"
out16=$(bash "$ANCHORS" "$P16" --check 2>&1); rc16=$?
if [ "$rc16" -eq 0 ] && printf '%s' "$out16" | grep -q '^anchors: current'; then
  ok "§16 a current project passes --check, with no Phase-0 scan on disk"
else
  bad "§16 a current project passes --check" "rc $rc16: $(printf '%s' "$out16" | tail -3 | tr '\n' ' ')"
fi
sed -i.bak 's/^Vitest\.$/Jest with ts-jest./' "$P16/.claude/codebase-profile.md"; rm -f "$P16/.claude/codebase-profile.md.bak"
h16a=$(cat "$P16"/.claude/commands/*.md | shasum)
out16=$(bash "$ANCHORS" "$P16" --check 2>&1); rc16=$?
h16b=$(cat "$P16"/.claude/commands/*.md | shasum)
n16=$(printf '%s\n' "$out16" | grep -c '^  STALE ')
if [ "$rc16" -eq 1 ] && [ "$n16" -eq 2 ] && [ "$h16a" = "$h16b" ]; then
  ok "§16 a profile correction makes --check exit 1 naming both artifacts, and no byte is written"
else
  bad "§16 a profile correction makes --check exit 1" "rc $rc16, $n16 STALE, bytes $([ "$h16a" = "$h16b" ] && echo unchanged || echo CHANGED)"
fi

# ── § 17  --only limits the run to the kinds named ───────────────────────────────────────────
say "§ 17  --only <kind> touches that kind alone"
P17="$TD/only"
mkdir -p "$P17/src/app" "$P17/.claude/agents"; printf 'export const a = 1\n' > "$P17/src/app/a.ts"; printf '{"name":"on"}\n' > "$P17/package.json"
seed_setup "$P17" src src/app
seed_artifact "$P17" add-page
first_agent=$(find -L "$REPO_ROOT/templates/packs" -maxdepth 3 -path '*/agents/*.md' -type f ! -name '_*' 2>/dev/null | sort | head -1)
cp "$first_agent" "$P17/.claude/agents/"
bash "$ANCHORS" "$P17" --apply --only agents >/dev/null 2>&1
if grep -q '^<!-- project-specific:start -->' "$P17/.claude/agents/$(basename "$first_agent")" \
   && ! grep -q '^<!-- project-specific:start -->' "$P17/.claude/commands/add-page.md"; then
  ok "§17 --only agents anchored the agent and left the command alone"
else
  bad "§17 --only agents anchored the agent and left the command alone"
fi
if bash "$ANCHORS" "$P17" --only widgets >/dev/null 2>&1; then
  bad "§17 an unknown kind is refused"
else
  ok "§17 an unknown kind is refused"
fi

# ── § 18  idioms: a declaration with its path, never a heading; no extract file cited ────────
say "§ 18  the idioms line names declarations with their paths; no extract file is cited"
P18="$TD/idioms"
mkdir -p "$P18/src/db" "$P18/src/app"
printf 'export abstract class BaseRepository<T> {}\n' > "$P18/src/db/base.repository.ts"
printf 'export const a = 1\n' > "$P18/src/app/a.ts"; printf '{"name":"id"}\n' > "$P18/package.json"
seed_setup "$P18" src src/db src/app
cat > "$P18/.claude/_extracted-idioms.md" <<'IDI'
# Extracted idioms — demo (apps/api)

## Base classes
- BaseRepository (src/db/base.repository.ts) — data access — 12 dependents
- GhostBase (src/nowhere/ghost.ts) — gone — 0 dependents

# BaseRepository<T> Pattern
# NotAClass Pattern
IDI
seed_artifact "$P18" add-page
bash "$ANCHORS" "$P18" --apply >/dev/null 2>&1
L18=$(grep -m1 'Detected load-bearing idioms' "$P18/.claude/commands/add-page.md" 2>/dev/null || true)
case "$L18" in
  *'Extracted idioms'*|*'NotAClass'*|*'GhostBase'*) bad "§18 only real declarations are named" "line is: $L18" ;;
  *'`BaseRepository` (`src/db/base.repository.ts`)'*) ok "§18 only real declarations are named, each with its path" ;;
  *) bad "§18 only real declarations are named" "line is: $L18" ;;
esac
if grep -q '_extracted-' "$P18/.claude/commands/add-page.md"; then
  bad "§18 a fresh block cites no extract file" "$(grep -m1 '_extracted-' "$P18/.claude/commands/add-page.md")"
else
  ok "§18 a fresh block cites no extract file"
fi
# a block written by the older generator cites the extract; the project no longer keeps it
P18b="$TD/idioms-legacy"
mkdir -p "$P18b/src/app"; printf 'export const a = 1\n' > "$P18b/src/app/a.ts"; printf '{"name":"il"}\n' > "$P18b/package.json"
seed_setup "$P18b" src src/app
cat > "$P18b/.claude/commands/add-page.md" <<'ART'
---
name: add-page
description: Fixture artifact.
---

# add-page

<!-- project-specific:start -->
> Auto-populated by Refract's anchor generator (`/setup-project`) from `.claude/codebase-profile.md` + `.claude/_extracted-idioms.md`. Round-one floor.
>
> - **Architecture** (`.claude/codebase-profile.md:3`): Feature-module architecture.
> - **Detected load-bearing idioms** (`_extracted-idioms.md`): `BaseRepository`
> - **Stack placeholders pending**: 2 `<TBD:...>` token(s) in this file — Phase 4.6-DEEP / REFINE substitutes from `_extracted-codebase.md` / `_extracted-idioms.md`.
> - **Relevance UNCONFIRMED**: none.
> Cite-able sources: `package.json`, top-level: `src/`.
<!-- project-specific:end -->

Do the thing.
ART
if bash "$ANCHORS" "$P18b" --check >/dev/null 2>&1; then
  bad "§18 --check flags a block citing an extract the project does not keep"
else
  ok "§18 --check flags a block citing an extract the project does not keep"
fi
bash "$ANCHORS" "$P18b" --apply >/dev/null 2>&1
if grep -q '_extracted-' "$P18b/.claude/commands/add-page.md"; then
  bad "§18 --apply drops the extract citations" "$(grep '_extracted-' "$P18b/.claude/commands/add-page.md" | head -2 | tr '\n' ' ')"
elif grep -q '^> - \*\*Detected load-bearing idioms\*\*: `BaseRepository`$' "$P18b/.claude/commands/add-page.md"; then
  ok "§18 --apply drops the extract citations and keeps the names"
else
  bad "§18 --apply drops the extract citations and keeps the names" "$(grep -m1 'Detected' "$P18b/.claude/commands/add-page.md")"
fi
if bash "$ANCHORS" "$P18b" --check >/dev/null 2>&1; then
  ok "§18 after --apply, --check passes"
else
  bad "§18 after --apply, --check passes"
fi


# ── § 19  a facet line a person wrote is never overwritten; one the generator wrote is ────────
# MEASURED on a real refresh: the re-anchor replaced the Testing and Error-handling facet of 209
# blocks each with the profile's stale text — the project had corrected those lines by hand and
# not the profile. A facet is the generator's only when its text is one the generator wrote: the
# value recorded in `.claude/_anchor-manifest.tsv`, or a value some version of the profile gave
# (git history — the other machine, with no manifest).
say "§ 19  hand-written facets are kept and listed; generator-written ones are re-derived"
P19="$TD/handfacet"
mkdir -p "$P19/src/app"; printf 'x\n' > "$P19/src/app/a.ts"; printf '{"name":"hf"}\n' > "$P19/package.json"
seed_setup "$P19" .claude .claude/commands src src/app
seed_artifact "$P19" add-page
( cd "$P19" && git init -q && git add -A && git -c user.email=t@t -c user.name=t commit -qm v1 )
bash "$ANCHORS" "$P19" --apply >/dev/null 2>&1
A19="$P19/.claude/commands/add-page.md"
# a person corrects the Testing facet by hand; the profile is not corrected
perl -pi -e 's{^(> - \*\*Testing\*\* \(`\.claude/codebase-profile\.md:[0-9]+`\): ).*$}{${1}Vitest units, and the e2e lane runs on the local database through bin/e2e-local.}' "$A19"
# the profile changes two facets: Testing (hand-edited above) and Data access (generator-written)
sed -e 's/^Vitest\.$/Vitest + Playwright./' -e 's/^One shared client\.$/MikroORM on Postgres 16./' \
  "$P19/.claude/codebase-profile.md" > "$TD/p19p" && mv "$TD/p19p" "$P19/.claude/codebase-profile.md"
out19=$(bash "$ANCHORS" "$P19" --apply 2>&1)
grep -qF 'Vitest units, and the e2e lane runs on the local database through bin/e2e-local.' "$A19" \
  && ok "§19 the hand-written Testing facet survived the re-anchor" \
  || bad "§19 hand-written facet overwritten" "$(grep 'Testing' "$A19")"
grep -q 'Data access.*MikroORM on Postgres 16\.' "$A19" \
  && ok "§19 the generator-written Data access facet was re-derived" \
  || bad "§19 generator facet not re-derived" "$(grep 'Data access' "$A19")"
printf '%s' "$out19" | grep -q 'HAND-KEPT .claude/commands/add-page.md .*Testing' \
  && ok "§19 the run lists the kept facet" || bad "§19 HAND-KEPT not reported" "$(printf '%s' "$out19" | grep -i hand)"
bash "$ANCHORS" "$P19" --check >/dev/null 2>&1 \
  && ok "§19 --check is current: a hand-written facet is not stale" \
  || bad "§19 --check reports the hand facet as stale" "$(bash "$ANCHORS" "$P19" --check 2>&1 | grep -E 'STALE|HAND')"
# another machine: no manifest. A facet whose text an older profile gave is still the generator's.
( cd "$P19" && git add -A && git -c user.email=t@t -c user.name=t commit -qm v2 )
mv "$P19/.claude/_anchor-manifest.tsv" "$TD/p19-manifest.bak"
sed 's/^MikroORM on Postgres 16\.$/MikroORM on Postgres 17./' "$P19/.claude/codebase-profile.md" > "$TD/p19p" \
  && mv "$TD/p19p" "$P19/.claude/codebase-profile.md"
bash "$ANCHORS" "$P19" --apply >/dev/null 2>&1
grep -q 'Data access.*MikroORM on Postgres 17\.' "$A19" && grep -qF 'bin/e2e-local.' "$A19" \
  && ok "§19 without a manifest, profile history tells the generator's line from the person's" \
  || bad "§19 history fallback" "$(grep -E 'Data access|Testing' "$A19")"

# ── § 5  every cited directory must resolve on disk, in every fixture above ──────────────
say "§ 5  every emitted citation resolves on disk"
_a5_fail_before=$fail
for pair in "$P1" "$P2" "$P3" "$P4" "$P6"; do
  for f in "$pair"/.claude/commands/*.md; do
    [ -f "$f" ] || continue
    v=$(cite_of "$f")
    case "$v" in *'<'*) continue ;; esac
    printf '%s' "$v" | tr ',[:space:]' '\n\n' | tr -d '`' | grep -v '^$' | while IFS= read -r d; do
      [ -d "$pair/${d%/}" ] || { printf '  FAIL §5 %s cites %s which does not exist\n' "${f#$TD/}" "$d"; exit 1; }
    done || bad "§5 $(basename "$pair") citations resolve"
  done
done
# Was unconditional, directly after a loop whose body calls `bad`. It bumped `pass` even when
# the citations had just been reported unresolvable, so the suite showed the failure and the
# success for the same assertion.
if [ "$fail" -eq "$_a5_fail_before" ]; then
  ok "§5 all citations resolve on disk"
fi

# ── § 20  one walk of the tree, each token decided once, the same verdicts ───────────────
# audit-anchoring.sh ran `find "$TARGET" -name <basename>` and a `grep -r` for every citation of
# every artifact. 📏 On an installed NestJS monorepo that was 8,812 calls for 312 distinct tokens;
# `-not -path` does not prune, so each find crossed node_modules and every worktree, and C2d of
# audit-setup.sh never finished. The verdicts below are what the per-call version gave on the same
# tree (a basename found only under node_modules stays a leak); the shim counts the walks.
say "§ 20  the leak scan walks the tree once and keeps the per-call verdicts"
P20="$TD/audit-cache"
mkdir -p "$P20/src/components" "$P20/node_modules/lib" "$P20/.claude/commands" "$TD/shim20"
printf 'export const order = 1\n' > "$P20/src/components/Order.ts"
printf 'export const v = 1\n' > "$P20/node_modules/lib/Vendor.ts"
printf '{"name":"audit-cache"}\n' > "$P20/package.json"
seed_setup "$P20" .claude .claude/commands src src/components
for c in add-page add-component add-endpoint add-test add-migration; do
  cat > "$P20/.claude/commands/$c.md" <<ART
---
name: $c
description: Fixture artifact.
---

# $c

<!-- project-specific:start -->
## Project-specific (auto-generated)

> - **Where** (\`src/components/Order.ts:1\`): the order module, also \`lib/Order.ts\`.
> - **Also** \`pkg/Vendor.ts\`, \`shared/Missing.ts\` and \`orders/unknownThing\`.
> Cite-able sources: \`package.json\`, top-level: src/components.

<!-- project-specific:end -->

Do the thing.
ART
done
printf '#!/bin/sh\nprintf "%%s\\n" "$1" >> "%s/finds"\nexec /usr/bin/find "$@"\n' "$TD/shim20" > "$TD/shim20/find"; chmod +x "$TD/shim20/find"
A20=$(PATH="$TD/shim20:$PATH" bash "$ANCHOR_AUDIT" "$P20" --quiet --stdout 2>/dev/null || true)
leaks20=$(printf '%s\n' "$A20" | sed -n 's/^Cross-project leaks:[[:space:]]*//p' | head -1)
kinds20=$(printf '%s\n' "$A20" | sed -n 's/^- commands\/[a-z-]*\.md → `\(.*\)`$/\1/p' | sort | uniq -c | awk '{print $2 "×" $1}' | tr '\n' ' ')
finds20=$(grep -cxF "$P20" "$TD/shim20/finds" 2>/dev/null || true)   # walks of the target; pack listings are not counted
if [ "${leaks20:-x}" = "15" ] && [ "$kinds20" = "orders/unknownThing×5 pkg/Vendor.ts×5 shared/Missing.ts×5 " ]; then
  ok "§20 the same 15 leaks as the per-call scan (a node_modules-only basename stays a leak)"
else
  bad "§20 the leak verdicts changed" "leaks=${leaks20:-none} kinds=[$kinds20]"
fi
if [ "$finds20" -eq 1 ]; then
  ok "§20 one find walks the tree for 10 basename citations across 5 artifacts"
else
  bad "§20 the tree is walked once per citation, not once per run" "find walked the target ${finds20:-0} time(s)"
fi

# § 20b — the grep keeps directories named `worktrees` (real source has them); only the walk prunes
# the exact `.claude/worktrees` path, and a file found ONLY there is now a leak — the one deliberate
# difference from the per-call scan, which walked into every git worktree under .claude/.
P20B="$TD/audit-worktrees"
mkdir -p "$P20B/src/worktrees" "$P20B/.claude/commands" "$P20B/.claude/worktrees/wt1/src"
printf 'export class WorktreeManager {} // mgr/WorktreeManager\n' > "$P20B/src/worktrees/manager.ts"
printf 'export const onlyInACopy = 1\n' > "$P20B/.claude/worktrees/wt1/src/OnlyInCopy.ts"
printf '{"name":"audit-worktrees"}\n' > "$P20B/package.json"
seed_setup "$P20B" .claude .claude/commands src src/worktrees
cat > "$P20B/.claude/commands/add-page.md" <<'ART'
---
name: add-page
description: Fixture artifact.
---

# add-page

<!-- project-specific:start -->
## Project-specific (auto-generated)

> - **Where** (`src/worktrees/manager.ts:1`): the manager, cited as `mgr/WorktreeManager`, beside `lib/OnlyInCopy.ts`.
> Cite-able sources: `package.json`, top-level: src.

<!-- project-specific:end -->

Do the thing.
ART
A20B=$(bash "$ANCHOR_AUDIT" "$P20B" --quiet --stdout 2>/dev/null || true)
l20b=$(printf '%s\n' "$A20B" | sed -n 's/^- commands\/add-page\.md → `\(.*\)`$/\1/p' | tr '\n' ' ')
if [ "$l20b" = "lib/OnlyInCopy.ts " ]; then
  ok "§20b an identifier in src/worktrees/ resolves; a file only under .claude/worktrees is the one new leak"
else
  bad "§20b src/worktrees/ and .claude/worktrees" "leaks: [$l20b]"
fi

say ""
say "anchor-citation fixtures: $pass passed, $fail failed"
[ "$fail" -eq 0 ] || exit 1
exit 0
