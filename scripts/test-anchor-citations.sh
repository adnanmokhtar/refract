#!/usr/bin/env bash
# test-anchor-citations.sh — fixture suite for the anchor block apply-anchors.sh writes into every
# artifact it touches: where the artifact's subject lives, in which source dirs that was looked for,
# and which section of the profile to read.
#
# WHY THIS SUITE EXISTS. The source dirs decide what an artifact is told about this project, and
# they were once written unconditionally over whatever was there before. On a live Vue 3 SPA the picker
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
#        space-separated form read as one unresolvable token. Both forms are now recognised as the
#        generator's and retired by the short form.
#   § 3  the monorepo layout that looked fine must STILL look fine (no-regression).
#   § 4  a source list naming a directory that is gone leaves the block with it.
#   § 12 a long block is shortened; a hand-written line, and a fact the profile no longer holds, stay;
#        a 2nd run is a no-op.
#   § 13 the generator's header goes, in every wording it had; a fenced example of it stays.
#   § 14 a corrupt marker set (nested, duplicate, unpaired) is reported and never written to.
#   § 15 a log, a doc, a mock or a test is never cited as evidence; only source files count.
#   § 16 --check writes nothing, needs no Phase-0 scan, exits 1 on a long or stale block, 0 when current.
#   § 17 --only <kind> limits the run; an unknown kind is refused.
#   § 18 the generator's idioms line goes; one a person rewrote stays.
#   § 19 a facet line a person wrote is kept and listed, until the profile holds it.
#   § 21 the block is short, points each kind of artifact at its own sections, and says so when the
#        profile holds none (exit 3).
#   § 20 the leak scan walks the tree once and decides each token once, with the same verdicts;
#        § 20b a `worktrees` directory in the source is searched, only `.claude/worktrees` is pruned.
#
# Everything runs under mktemp -d. Nothing is written outside it.
#
# Usage: test-anchor-citations.sh [--quiet]
# Exit:  0 all fixtures pass / 1 a fixture failed
set -uo pipefail
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ${OSTYPE:-} != msys ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
command -v shasum >/dev/null 2>&1 || shasum() { sha1sum; }  # Git Bash may have no shasum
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

cite_of() {  # $1=file → the source dirs the per-artifact line was searched in, one comma list
  sed -n 's/^> - \*\*Where this applies here\*\* .* file(s) in //p' "$1" 2>/dev/null | head -1
}

block_of() { sed -n '/^<!-- project-specific:start -->/,/^<!-- project-specific:end -->/p' "$1"; }

# The block an earlier release wrote, facets as the seeded profile gives them. $1=root $2=name;
# stdin = extra lines a person added, placed under the facets.
seed_long_artifact() {
  { printf -- '---\nname: %s\ndescription: Fixture artifact.\n---\n\n# %s\n\n' "$2" "$2"
    cat <<'LONG'
<!-- project-specific:start -->
## Project-specific (auto-generated, regenerate with `/setup-project --refine`)

> Auto-populated by Refract's anchor generator (`/setup-project`) from `.claude/codebase-profile.md`. Round-one floor — `/setup-project --refine` deepens shallow blocks based on `compute-anchor-density` scoring.
>
> - **Architecture** (`.claude/codebase-profile.md:3`): Feature-module architecture.
> - **Naming** (`.claude/codebase-profile.md:6`): PascalCase components.
> - **Testing** (`.claude/codebase-profile.md:9`): Vitest.
> - **Data access** (`.claude/codebase-profile.md:12`): One shared client.
> - **Error handling** (`.claude/codebase-profile.md:15`): Interceptor maps 401.
LONG
    cat
    printf '%s\n' '' '> - **Relevance UNCONFIRMED**: none of `x` occurs in this codebase.' \
      '> Cite-able sources: `package.json`, `tsconfig.json`, top-level: `src/`, `src/app/`.' '' \
      '<!-- project-specific:end -->' '' 'Do the thing.'
  } > "$1/.claude/commands/$2.md"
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
for i in 1 2 3 4 5 6 7 8 9 10; do printf 'export const x%s = %s\n' "$i" "$i" > "$P1/src/components/PageC$i.ts"; done
for i in 1 2 3; do printf '<template><div/></template>\n' > "$P1/src/views/V$i.vue"; done
printf 'export const useX = () => {}\n' > "$P1/src/composables/useX.ts"
printf '{"name":"spa"}\n' > "$P1/package.json"
seed_setup "$P1" .claude .claude/commands .husky .husky/_ .playwright-mcp \
                 new-architecture-standalone src src/assets src/components src/composables src/views
seed_artifact "$P1" add-page
bash "$ANCHORS" "$P1" --apply >/dev/null 2>&1
C1=$(cite_of "$P1/.claude/commands/add-page.md")
if [ -z "$C1" ]; then
  bad "§1 a citation line was written" "no per-artifact line naming source dirs"
else
  ok "§1 a citation line was written"
fi
# The defect, stated as an assertion: no directory that holds zero source files may be cited.
for junk in '.husky' '.playwright-mcp' 'new-architecture-standalone'; do
  case ",$C1," in
    *",$junk,"*|*",$junk/"*) bad "§1 does not cite $junk/" "citation is: $C1" ;;
    *)              ok  "§1 does not cite $junk/" ;;
  esac
done
case ",$C1," in
  *',src,'*) ok  "§1 cites the source tree" ;;
  *)         bad "§1 cites the source tree" "citation is: $C1" ;;
esac

# ── § 2  both spellings of the old source list are the generator's ───────────────────────
say "§ 2  an old source list, comma- or space-separated, is retired; a hand-extended one stays"
P2="$TD/spa-legacy"
mkdir -p "$P2"/src/{assets,components,composables}
for i in 1 2 3; do printf 'export const y%s = %s\n' "$i" "$i" > "$P2/src/components/PageD$i.ts"; done
printf '{"name":"legacy"}\n' > "$P2/package.json"
seed_setup "$P2" .claude .claude/commands src src/assets src/components src/composables
seed_cite() {  # $1=name $2=the line
  printf -- '---\nname: %s\ndescription: Fixture artifact.\n---\n\n# %s\n\n<!-- project-specific:start -->\n%s\n<!-- project-specific:end -->\n\nDo the thing.\n' \
    "$1" "$1" "$2" > "$P2/.claude/commands/$1.md"
}
seed_cite add-page 'x'; seed_cite fix-bug 'x'; seed_cite add-test 'x'
seed_cite add-page '> Cite-able sources: `package.json`, top-level: src/assets src/components src/composables.'
seed_cite fix-bug  '> Cite-able sources: `package.json`, top-level: `src/`, `src/components/`.'
seed_cite add-test '> Cite-able sources: `package.json`, `docs/money.md`, top-level: `src/`; read the money file first.'
bash "$ANCHORS" "$P2" --apply >/dev/null 2>&1
if ! grep -q 'Cite-able' "$P2/.claude/commands/add-page.md" "$P2/.claude/commands/fix-bug.md"; then
  ok "§2 both generated spellings left the block"
else
  bad "§2 both generated spellings left the block" "$(grep -h 'Cite-able' "$P2"/.claude/commands/{add-page,fix-bug}.md | tr '\n' ' ')"
fi
if grep -qF '`docs/money.md`, top-level: `src/`; read the money file first.' "$P2/.claude/commands/add-test.md"; then
  ok "§2 a source list a person extended stayed, word for word"
else
  bad "§2 a source list a person extended stayed" "$(block_of "$P2/.claude/commands/add-test.md")"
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
for i in 1 2 3 4 5 6 7 8; do printf 'export class T%s {}\n' "$i" > "$P3/apps/tenant/src/endpoint-t$i.ts"; done
for i in 1 2 3; do printf 'export class L%s {}\n' "$i" > "$P3/libs/database/src/l$i.ts"; done
for i in 1 2 3 4; do printf 'console.log(%s)\n' "$i" > "$P3/chrome-extension/bg$i.js"; done
printf 'reverse proxy\n' > "$P3/caddy/Caddyfile"
printf '{"name":"mono"}\n' > "$P3/package.json"
seed_setup "$P3" .claude .claude/commands apps apps/master apps/tenant caddy chrome-extension libs libs/database
seed_artifact "$P3" add-endpoint
bash "$ANCHORS" "$P3" --apply >/dev/null 2>&1
C3=$(cite_of "$P3/.claude/commands/add-endpoint.md")
case ",$C3," in
  *',apps,'*) ok  "§3 cites apps/" ;;
  *)           bad "§3 cites apps/" "citation is: $C3" ;;
esac
case ",$C3," in
  *',caddy,'*) bad "§3 does not cite caddy/ (config, no source)" "citation is: $C3" ;;
  *)            ok  "§3 does not cite caddy/ (config, no source)" ;;
esac
# BREADTH BEFORE DEPTH. The cap is 4 and the candidate list contains nested dirs, so the
# ranking used to spend three slots inside ONE tree (`apps/`, `apps/tenant/`, `apps/master/`)
# and cut `libs/` — the shared-library root half the codebase lives in. Every path it did
# print resolved, so no gate saw it. Each distinct top-level root gets a slot first.
case ",$C3," in
  *',libs,'*|*',libs/database,'*) ok  "§3 cites the second source root (libs/) — breadth before depth" ;;
  *)                                bad "§3 cites the second source root (libs/)" "citation is: $C3 — one tree ate the cap" ;;
esac

# ── § 4  a dead source list leaves the block, and real dirs are searched ───────────────────────────
say "§ 4  a source list naming a directory that does not exist leaves the block"
P4="$TD/stale"
mkdir -p "$P4/src/components"
for i in 1 2 3; do printf 'export const z%s = %s\n' "$i" "$i" > "$P4/src/components/PageE$i.ts"; done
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
if grep -q 'lib/\|pkg/' "$P4/.claude/commands/add-page.md"; then
  bad "§4 the dead citation is gone" "$(block_of "$P4/.claude/commands/add-page.md")"
else
  case ",$C4," in
    *',src,'*) ok "§4 the dead citation is gone; the search ran in src" ;;
    *)         bad "§4 the search ran in src" "dirs: $C4" ;;
  esac
fi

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
name: components-reviewer
description: Fixture agent.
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
name: components-reviewer
description: Fixture agent.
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

# ── § 6  an anchor with no per-artifact line and no pointer must gain them ────────────────────────────
say "§ 6  an anchored artifact with neither generator line gains both, and keeps its own"
P6="$TD/no-cite"
mkdir -p "$P6/src/components"
for i in 1 2 3; do printf 'export const w%s = %s\n' "$i" "$i" > "$P6/src/components/PageF$i.ts"; done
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
if [ -n "$C6" ] && grep -q '^> - \*\*Project facts\*\*: read § ' "$P6/.claude/commands/add-page.md"; then
  ok "§6 the missing lines were written ($C6)"
else
  bad "§6 the missing lines were written" "an anchored file with neither is a permanent skip: $(block_of "$P6/.claude/commands/add-page.md")"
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
  printf 'export const s = 1\n' > "$P8/src/components/${bn%.md}.ts"   # its subject is in this code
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
for i in tenant auth cache; do printf 'export const %s = 1\n' "$i" > "$P9/src/components/$i.ts"; done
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
done < <(find -L "$REPO_ROOT/templates/packs" -maxdepth 3 \( -name tenant-isolation-reviewer.md -o -name auth-reviewer.md -o -name caching-architect.md \) -type f 2>/dev/null | sort)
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
if grep -qE '^Relevance lines retro-fitted:[[:space:]]*[1-9]' <<<"$out9"; then
  ok "§9 the run reports the retro-fit rather than counting them as 'already anchored'"
else
  bad "§9 the run reports the retro-fit" "$(printf '%s' "$out9" | grep -E 'Relevance|Already' | tr '\n' ' ')"
fi
# what a person wrote must survive
if [ "$(grep -l '^> Hand-written: keep widgets' "$P9"/.claude/agents/*.md | grep -c .)" -eq "$n9" ] \
   && ! grep -q '^> - \*\*Architecture\*\*' "$P9"/.claude/agents/*.md; then
  ok "§9 the hand-written line survived in all $n9; the profile's own fact did not stay copied"
else
  bad "§9 the hand-written line survived, the copied fact did not" "$(grep -h 'Hand-written\|Architecture' "$P9"/.claude/agents/*.md | head -4 | tr '\n' ' ')"
fi
# and it must be idempotent — a second run adds nothing
out9b=$(bash "$ANCHORS" "$P9" --apply 2>&1)
dup9=$(grep -c 'Relevance UNCONFIRMED\|Where this applies here' "$P9"/.claude/agents/*.md | awk -F: '{s+=$2} END{print s+0}')
if grep -qE '^Relevance lines retro-fitted:[[:space:]]*0' <<<"$out9b" && [ "$dup9" -eq "$n9" ]; then
  ok "§9 re-running adds nothing (one relevance line per artifact)"
else
  bad "§9 re-running adds nothing" "$dup9 relevance line(s) across $n9 artifact(s)"
fi

# ── § 12  a long block is shortened; what only it holds stays ────────────────────────────────
# MEASURED on a real monorepo: the long block put ~380 words, the same six paragraphs, in each of
# 346 installed files; when the profile was corrected, 177 of them went on naming the old database
# and key type (learning KN-13 / KN-14). A block that copies nothing cannot go stale that way.
say "§ 12  a long block becomes the short one; hand-written lines and a 2nd run stay"
P12="$TD/shorten"
mkdir -p "$P12/src/app"; printf 'x\n' > "$P12/src/app/a.ts"; printf '{"name":"re"}\n' > "$P12/package.json"
seed_setup "$P12" .claude .claude/commands src src/app
A12="$P12/.claude/commands/add-page.md"
printf '%s\n' '> - Our rule: orders never import billing internals.' '' '- **Naming**: a person wrote this one too.' \
  '' '```ts' '> - **Testing** (`.claude/codebase-profile.md:9`): Vitest.' '```' | seed_long_artifact "$P12" add-page
printf '\nBelow the block a person wrote this.\n' >> "$A12"
sed '/^<!-- project-specific:start -->/,/^<!-- project-specific:end -->/d' "$A12" > "$TD/p12-outside"
out12=$(bash "$ANCHORS" "$P12" --apply 2>&1)
cat > "$TD/p12-want" <<'WANT'
<!-- project-specific:start -->
## Project-specific (auto-generated)

> - **Project facts**: read § Architecture and § Naming in `.claude/codebase-profile.md` before you act; this block does not repeat them.
> - Our rule: orders never import billing internals.

- **Naming**: a person wrote this one too.

```ts
> - **Testing** (`.claude/codebase-profile.md:9`): Vitest.
```

<!-- project-specific:end -->
WANT
block_of "$A12" > "$TD/p12-got"
if cmp -s "$TD/p12-want" "$TD/p12-got"; then
  ok "§12 every generator line went, every other line stayed, in order"
else
  bad "§12 every generator line went, every other line stayed, in order" "$(diff "$TD/p12-want" "$TD/p12-got" | head -6 | tr '\n' ' ')"
fi
sed '/^<!-- project-specific:start -->/,/^<!-- project-specific:end -->/d' "$A12" | cmp -s - "$TD/p12-outside" \
  && ok "§12 no byte outside the markers moved" || bad "§12 no byte outside the markers moved"
grep -qE '^Long blocks shortened:[[:space:]]*1$' <<<"$out12" \
  && ok "§12 the run reports the rewrite" || bad "§12 the run reports the rewrite" "$(printf '%s' "$out12" | grep -i shorten | tr '\n' ' ')"
ls "$P12"/.claude/backups/anchors-*/.claude/commands/add-page.md >/dev/null 2>&1 \
  && ok "§12 the long block was backed up first" || bad "§12 the long block was backed up first"
h12a=$(shasum < "$A12"); bash "$ANCHORS" "$P12" --apply >/dev/null 2>&1; h12b=$(shasum < "$A12")
[ "$h12a" = "$h12b" ] && ok "§12 a second run changes no byte (regenerate twice)" || bad "§12 a second run changes no byte"
# a fact whose section the profile no longer declares has no other home: it stays, and is listed
printf '' | seed_long_artifact "$P12" fix-bug
printf '# Codebase profile\n\n## Architecture\nFeature-module architecture.\n' > "$P12/.claude/codebase-profile.md"
out12c=$(bash "$ANCHORS" "$P12" --apply 2>&1)
F12="$P12/.claude/commands/fix-bug.md"
if grep -q 'Data access.*One shared client' "$F12" && ! grep -q '^> - \*\*Architecture\*\*' "$F12" \
   && grep -q 'HAND-KEPT .*fix-bug.md .*Data access' <<<"$out12c"; then
  ok "§12 a facet the profile no longer declares stays and is listed; one it declares goes"
else
  bad "§12 a facet the profile no longer declares stays" "$(block_of "$F12")"
fi

# ── § 13  the generator's header goes, whatever release wrote it ─────────────────────────────
# The oldest header told every installed agent to read `scripts/apply-anchors.sh` and
# `.claude/_codebase-scan.md`, two paths an install does not have (learning KN-05: 341 anchor
# headers on a real monorepo).
say "§ 13  no generator header stays in a block"
P13="$TD/legacy-header"
mkdir -p "$P13/src/app"; printf 'x\n' > "$P13/src/app/page.ts"; printf '{"name":"lh"}\n' > "$P13/package.json"
seed_setup "$P13" .claude .claude/commands src src/app
printf '' | seed_long_artifact "$P13" add-page
A13="$P13/.claude/commands/add-page.md"
sed 's|^> Auto-populated by .*$|> Auto-populated by `scripts/apply-anchors.sh` from `.claude/codebase-profile.md` + `.claude/_codebase-scan.md`. Round-one floor.|' \
  "$A13" > "$TD/p13" && mv "$TD/p13" "$A13"
# a header shown inside a fenced example is documentation, never rewritten
printf '\n```markdown\n> Auto-populated by `scripts/apply-anchors.sh` from x.\n```\n' >> "$A13"
bash "$ANCHORS" "$P13" --apply >/dev/null 2>&1
if [ "$(grep -c 'Auto-populated' "$A13")" = 1 ] && grep -q '^> Auto-populated by `scripts/apply-anchors.sh` from x\.$' "$A13"; then
  ok "§13 the oldest header went; a fenced example of it stayed"
else
  bad "§13 the oldest header went; a fenced example of it stayed" "$(grep 'Auto-populated' "$A13" | tr '\n' ' ')"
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
if grep -qE '^Marker-corrupt \(left alone\):[[:space:]]*3$' <<<"$out14"; then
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
mkdir -p "$P16/src/app"; printf 'export const a = 1\n' | tee "$P16/src/app/page.ts" > "$P16/src/app/endpoint.ts"; printf '{"name":"ck"}\n' > "$P16/package.json"
seed_setup "$P16" src src/app
seed_artifact "$P16" add-page; seed_artifact "$P16" add-endpoint
bash "$ANCHORS" "$P16" --apply >/dev/null 2>&1
mv "$P16/.claude/_codebase-scan.md" "$TD/p16-scan"
out16=$(bash "$ANCHORS" "$P16" --check 2>&1); rc16=$?
if [ "$rc16" -eq 0 ] && grep -q '^anchors: current' <<<"$out16"; then
  ok "§16 a current project passes --check, with no Phase-0 scan on disk"
else
  bad "§16 a current project passes --check" "rc $rc16: $(printf '%s' "$out16" | tail -3 | tr '\n' ' ')"
fi
sed -i.bak 's/^Vitest\.$/Jest with ts-jest./' "$P16/.claude/codebase-profile.md"; rm -f "$P16/.claude/codebase-profile.md.bak"
bash "$ANCHORS" "$P16" --check >/dev/null 2>&1 \
  && ok "§16 a corrected fact makes no block stale: none copies it" || bad "§16 a corrected fact makes no block stale"
# an old long block IS stale; so is a pointer to a section that is gone
printf '' | seed_long_artifact "$P16" add-page
sed -i.bak '/^## Naming$/,/^$/d' "$P16/.claude/codebase-profile.md"; rm -f "$P16/.claude/codebase-profile.md.bak"
h16a=$(cat "$P16"/.claude/commands/*.md | shasum)
out16=$(bash "$ANCHORS" "$P16" --check 2>&1); rc16=$?
h16b=$(cat "$P16"/.claude/commands/*.md | shasum)
if [ "$rc16" -eq 1 ] && [ "$h16a" = "$h16b" ] \
   && grep -q '^  STALE .*add-page.md  (long form: ' <<<"$out16" \
   && grep -q '^  STALE .*add-endpoint.md  (the profile sections' <<<"$out16"; then
  ok "§16 a long block and a pointer to a missing section are both STALE, and no byte is written"
else
  bad "§16 a long block and a dead pointer are STALE" "rc $rc16, bytes $([ "$h16a" = "$h16b" ] && echo unchanged || echo CHANGED): $(printf '%s\n' "$out16" | grep STALE | tr '\n' ' ')"
fi
cp "$TD/p16-scan" "$P16/.claude/_codebase-scan.md"
bash "$ANCHORS" "$P16" --apply >/dev/null 2>&1; bash "$ANCHORS" "$P16" --check >/dev/null 2>&1 \
  && ok "§16 after --apply, --check passes" || bad "§16 after --apply, --check passes" "$(bash "$ANCHORS" "$P16" --check 2>&1 | grep STALE)"

# ── § 17  --only limits the run to the kinds named ───────────────────────────────────────────
say "§ 17  --only <kind> touches that kind alone"
P17="$TD/only"
mkdir -p "$P17/src/app" "$P17/.claude/agents"; printf 'export const a = 1\n' | tee "$P17/src/app/page.ts" > "$P17/src/app/tenant.ts"; printf '{"name":"on"}\n' > "$P17/package.json"
seed_setup "$P17" src src/app
seed_artifact "$P17" add-page
first_agent=$(find -L "$REPO_ROOT/templates/packs" -maxdepth 3 -path '*/agents/tenant-isolation-reviewer.md' -type f 2>/dev/null | sort | head -1)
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

# ── § 18  the idioms line ────────────────────────────────────────────────────────────────────
say "§ 18  the generator's idioms and placeholder lines go; one a person rewrote stays"
P18="$TD/idioms"
mkdir -p "$P18/src/app"; printf 'export const a = 1\n' > "$P18/src/app/page.ts"; printf '{"name":"id"}\n' > "$P18/package.json"
seed_setup "$P18" src src/app
TAGGED='> - **Detected load-bearing idioms** (`_extracted-idioms.md`): `BaseRepository`'
PLAIN='> - **Detected load-bearing idioms**: `BaseRepository` (`src/db/base.ts:3`), `Money` (`src/money.ts:1`)'
printf '%s\n' "$TAGGED" '>' '> - **Stack placeholders pending**: 2 `<TBD:...>` token(s) in this file — Phase 4.6-DEEP / REFINE substitutes from `_extracted-codebase.md` / `_extracted-idioms.md`.' \
  | seed_long_artifact "$P18" add-page
printf '%s\n' "$PLAIN" | seed_long_artifact "$P18" fix-bug
printf '%s\n' "$PLAIN" | seed_long_artifact "$P18" add-test
printf '%s\n' "$PLAIN — extend BaseRepository, never Money" | seed_long_artifact "$P18" add-endpoint
printf '%s\n' '> - **Detected load-bearing idioms**: `OnlyHere` (`src/only.ts:1`)' | seed_long_artifact "$P18" review-changes
bash "$ANCHORS" "$P18" --apply >/dev/null 2>&1
if ! grep -q 'Detected\|_extracted-\|Stack placeholders' "$P18"/.claude/commands/{add-page,fix-bug,add-test}.md; then
  ok "§18 the generated idioms and placeholder lines went"
else
  bad "§18 the generated idioms and placeholder lines went" "$(grep -h 'Detected\|_extracted-\|Stack' "$P18"/.claude/commands/{add-page,fix-bug,add-test}.md | head -3 | tr '\n' ' ')"
fi
if grep -q 'extend BaseRepository, never Money$' "$P18/.claude/commands/add-endpoint.md" && grep -q 'OnlyHere' "$P18/.claude/commands/review-changes.md"; then
  ok "§18 an idioms line with a person's words, or found in one artifact alone, stayed"
else
  bad "§18 an idioms line that is not the shared generated one stayed" "$(grep -h 'Detected' "$P18"/.claude/commands/{add-endpoint,review-changes}.md | tr '\n' ' ')"
fi
if bash "$ANCHORS" "$P18" --check >/dev/null 2>&1; then
  ok "§18 after --apply, --check passes"
else
  bad "§18 after --apply, --check passes"
fi

# ── § 19  a facet line a person wrote stays until the profile holds it ────────────────────────
# MEASURED on a real refresh: a project had corrected the Testing and Error-handling facet of 209
# blocks by hand and not its profile, and a re-anchor put the stale text back. A facet is the
# generator's only when the profile holds its text, some earlier version of the profile gave it (git
# history), or an earlier run recorded writing it (`.claude/_anchor-manifest.tsv`).
say "§ 19  hand-written facets are kept and listed; generator-written ones go"
P19="$TD/handfacet"
mkdir -p "$P19/src/app"; printf 'x\n' > "$P19/src/app/page.ts"; printf '{"name":"hf"}\n' > "$P19/package.json"
seed_setup "$P19" .claude .claude/commands src src/app
printf '' | seed_long_artifact "$P19" add-page
( cd "$P19" && git init -q && git add -A && git -c user.email=t@t -c user.name=t commit -qm v1 )
A19="$P19/.claude/commands/add-page.md"
HAND19='Vitest units, and the e2e lane runs on the local database through bin/e2e-local.'
perl -pi -e 's{^(> - \*\*Testing\*\* \(`\.claude/codebase-profile\.md:[0-9]+`\): ).*$}{${1}'"$HAND19"'}' "$A19"
# recorded by an earlier run, and in no version of the profile
perl -pi -e 's{^(> - \*\*Error handling\*\* \(`\.claude/codebase-profile\.md:[0-9]+`\): ).*$}{${1}Recorded text.}' "$A19"
printf '.claude/commands/add-page.md\tError handling\t%s\n' "$(printf 'Recorded text.' | shasum | cut -c1-12)" > "$P19/.claude/_anchor-manifest.tsv"
# the profile moved on: the block's Data access text is only in its history
sed -e 's/^Vitest\.$/Vitest + Playwright./' -e 's/^One shared client\.$/MikroORM on Postgres 16./' \
  "$P19/.claude/codebase-profile.md" > "$TD/p19p" && mv "$TD/p19p" "$P19/.claude/codebase-profile.md"
out19=$(bash "$ANCHORS" "$P19" --apply 2>&1)
grep -qF "$HAND19" "$A19" && ok "§19 the hand-written Testing facet survived" \
  || bad "§19 hand-written facet lost" "$(block_of "$A19")"
grep -q '^> - \*\*Data access\*\*' "$A19" && bad "§19 a facet from the profile's history went" "$(grep 'Data access' "$A19")" \
  || ok "§19 a facet from the profile's history went"
grep -q 'Recorded text' "$A19" && bad "§19 a facet the manifest records went" || ok "§19 a facet the manifest records went"
grep -q 'HAND-KEPT .claude/commands/add-page.md .*Testing' <<<"$out19" \
  && ok "§19 the run lists the kept facet" || bad "§19 HAND-KEPT not reported" "$(printf '%s' "$out19" | grep -i hand)"
bash "$ANCHORS" "$P19" --check >/dev/null 2>&1 \
  && ok "§19 --check is current: a hand-written facet is not stale" \
  || bad "§19 --check reports the hand facet as stale" "$(bash "$ANCHORS" "$P19" --check 2>&1 | grep -E 'STALE|HAND')"
# the profile takes the person's text: the copy goes, and the record nobody needs is put away
sed "s|^Vitest + Playwright\.\$|$HAND19|" "$P19/.claude/codebase-profile.md" > "$TD/p19p" && mv "$TD/p19p" "$P19/.claude/codebase-profile.md"
bash "$ANCHORS" "$P19" --apply >/dev/null 2>&1
if ! grep -q '^> - \*\*Testing\*\*' "$A19" && [ ! -f "$P19/.claude/_anchor-manifest.tsv" ]; then
  ok "§19 once the profile holds the text, the copy and the old record go"
else
  bad "§19 once the profile holds the text, the copy goes" "$(block_of "$A19"; ls "$P19/.claude")"
fi

# ── § 22  a subject that is not here gets no block ─────────────────────────────────────────────
# MEASURED on a 13-file API: 245 files got a block, 213 of them saying only "UNCONFIRMED" or citing
# `first` and `start`, words of the description; and a block put before a `## ` inside a ``` fence
# was invisible to every reader, so each run added one more.
say "§ 22  no subject here, no block; an empty old block goes; a fenced heading is not a heading"
P22="$TD/no-subject"
mkdir -p "$P22/src/app"; printf 'export const first = 1; const start = 2\n' > "$P22/src/app/page.ts"; printf '{"name":"ns"}\n' > "$P22/package.json"
seed_setup "$P22" src src/app
seed_artifact "$P22" add-endpoint; seed_artifact "$P22" fix-bug
sed 's/^description: .*/description: Finds the first start of a page./' "$P22/.claude/commands/fix-bug.md" > "$TD/p22" && cp "$TD/p22" "$P22/.claude/commands/fix-bug.md"
cp "$P22/.claude/commands/add-endpoint.md" "$TD/p22-endpoint"
printf -- '---\nname: add-page\n---\n\n```markdown\n## An example\n```\n\nDo the thing.\n' > "$P22/.claude/commands/add-page.md"
printf '' | seed_long_artifact "$P22" add-module
m22=$(bash "$ANCHORS" "$P22/" --missing 2>&1)   # a trailing slash is the same repo
grep -q '^  MISSING commands/add-page' <<<"$m22" && grep -q '^missing: 1$' <<<"$m22" \
  && ok "§22 --missing lists the one file whose subject is here" || bad "§22 --missing lists the one file whose subject is here" "$(printf '%s' "$m22" | tail -4 | tr '\n' ' ')"
bash "$ANCHORS" "$P22" --apply >/dev/null 2>&1
cmp -s "$TD/p22-endpoint" "$P22/.claude/commands/add-endpoint.md" && cmp -s "$TD/p22" "$P22/.claude/commands/fix-bug.md" \
  && ok "§22 no subject here, or only words of the description: as shipped" || bad "§22 no subject here: as shipped"
! grep -q 'project-specific' "$P22/.claude/commands/add-module.md" && grep -rq 'add-module' "$P22"/.claude/backups/anchors-*/_removed-blocks.txt \
  && ok "§22 a block with nothing but generator lines went, and is recorded" || bad "§22 an empty old block went and is recorded" "$(block_of "$P22/.claude/commands/add-module.md")"
[ "$(sed -n '4p' "$P22/.claude/commands/add-page.md")" = '<!-- project-specific:start -->' ] \
  && ok "§22 the block stands above the fenced example, not in it" || bad "§22 the block stands above the fenced example" "$(head -12 "$P22/.claude/commands/add-page.md" | tr '\n' '|')"
h22=$(cat "$P22"/.claude/commands/*.md | shasum); bash "$ANCHORS" "$P22" --apply >/dev/null 2>&1
[ "$h22" = "$(cat "$P22"/.claude/commands/*.md | shasum)" ] && ok "§22 a second run changes no byte" || bad "§22 a second run changes no byte"

# ── § 5  every cited directory must resolve on disk, in every fixture above ──────────────
say "§ 5  every emitted citation resolves on disk"
_a5_fail_before=$fail
for pair in "$P1" "$P2" "$P3" "$P4" "$P6"; do
  for f in "$pair"/.claude/commands/*.md; do
    [ -f "$f" ] || continue
    v=$(cite_of "$f")
    [ -n "$v" ] || continue
    printf '%s\n' "$v" | tr ',' '\n' | while IFS= read -r d; do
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
if [ "$finds20" -le 2 ]; then   # the leak scan's own, and one of apply-anchors.sh --missing
  ok "§20 the tree is walked at most twice for 10 basename citations across 5 artifacts"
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

# ── § 21  short, specific to the kind, and honest when the profile is empty ───────────────────
say "§ 21  at most 60 words, the right profile sections per kind, exit 3 with none"
P21="$TD/short"
mkdir -p "$P21/src/app"; for i in page endpoint migration flaky error; do printf 'export const a = 1\n' > "$P21/src/app/$i.ts"; done; printf '{"name":"sh"}\n' > "$P21/package.json"
seed_setup "$P21" src src/app
for n in flaky-test-hunt add-migration add-page triage-errors add-endpoint; do seed_artifact "$P21" "$n"; done
bash "$ANCHORS" "$P21" --apply >/dev/null 2>&1
max21=0
for f in "$P21"/.claude/commands/*.md; do w=$(block_of "$f" | wc -w | tr -d ' '); [ "$w" -gt "$max21" ] && max21=$w; done
[ "$max21" -gt 0 ] && [ "$max21" -le 60 ] && ok "§21 the longest block is $max21 words" || bad "§21 the longest block is at most 60 words" "$max21"
for pair in 'flaky-test-hunt:Testing' 'add-migration:Data access' 'add-page:Architecture' 'triage-errors:Error handling' 'add-endpoint:Architecture'; do
  n="${pair%%:*}"; s="${pair#*:}"
  grep -qF "**Project facts**: read § $s" "$P21/.claude/commands/$n.md" && ok "§21 $n → § $s" \
    || bad "§21 $n → § $s" "$(grep 'Project facts' "$P21/.claude/commands/$n.md")"
done
A21=$(bash "$ANCHOR_AUDIT" "$P21" --strict --quiet --stdout 2>/dev/null) && ok "§21 the auditor passes the blocks the writer wrote" \
  || bad "§21 the auditor passes the blocks the writer wrote" "$(printf '%s\n' "$A21" | grep -E '\*\*anchor|→' | head -3 | tr '\n' ' ')"
# the profile gains a web part and a web section: a UI artifact is sent there
sed 's/^PascalCase components\.$/PascalCase components in the web app./' "$P21/.claude/codebase-profile.md" > "$TD/p21" && cp "$TD/p21" "$P21/.claude/codebase-profile.md"
bash "$ANCHORS" "$P21" --apply >/dev/null 2>&1
grep -qF 'read § Architecture and § Naming (the web part) in' "$P21/.claude/commands/add-page.md" \
  && ok "§21 a UI command is sent to the web part of the two sections" || bad "§21 the web part" "$(grep 'Project facts' "$P21/.claude/commands/add-page.md")"
printf '\n## 6. Frontend\nReact.\n' >> "$P21/.claude/codebase-profile.md"
bash "$ANCHORS" "$P21" --apply >/dev/null 2>&1
grep -qF 'read § Frontend and § Architecture in' "$P21/.claude/commands/add-page.md" \
  && ok "§21 a UI command is sent to the web section once there is one" || bad "§21 the web section" "$(grep 'Project facts' "$P21/.claude/commands/add-page.md")"
# a person's own pointer wording is theirs
sed 's/^> - \*\*Project facts\*\*.*/> - **Project facts**: the money rules are in `ai\/money.md`; the rest is in `.claude\/codebase-profile.md`./' \
  "$P21/.claude/commands/triage-errors.md" > "$TD/p21" && cp "$TD/p21" "$P21/.claude/commands/triage-errors.md"
bash "$ANCHORS" "$P21" --apply >/dev/null 2>&1; bash "$ANCHORS" "$P21" --check >/dev/null 2>&1; rc21=$?
[ "$rc21" -eq 0 ] && cmp -s "$TD/p21" "$P21/.claude/commands/triage-errors.md" \
  && ok "§21 a pointer a person reworded is kept and is not stale" || bad "§21 a pointer a person reworded is kept" "$(grep 'Project facts' "$P21/.claude/commands/triage-errors.md")"
# nothing in the profile: exit 3, its message, and an audit that refuses the empty block
P21Z="$TD/zero"
mkdir -p "$P21Z/src/app"; printf 'export const a = 1\n' > "$P21Z/src/app/page.ts"; printf '{"name":"z"}\n' > "$P21Z/package.json"
seed_setup "$P21Z" src src/app; seed_artifact "$P21Z" add-page
printf '# Codebase profile\n\n## Notes\nnothing yet\n' > "$P21Z/.claude/codebase-profile.md"
out21=$(bash "$ANCHORS" "$P21Z" --apply 2>&1); rc21=$?
if [ "$rc21" -eq 3 ] && grep -q '^ERR: anchor blocks were built from ZERO resolved profile facts' <<<"$out21" \
   && grep -q '5 of 5 anchor facts did not resolve' <<<"$out21"; then
  ok "§21 a profile with no fact: exit 3 and its message"
else
  bad "§21 a profile with no fact: exit 3 and its message" "rc $rc21: $(printf '%s' "$out21" | tail -4 | tr '\n' ' ')"
fi
bash "$ANCHOR_AUDIT" "$P21Z" --strict --quiet --stdout >/dev/null 2>&1 \
  && bad "§21 the auditor refuses the block that names no section" || ok "§21 the auditor refuses the block that names no section"
seed_setup "$P21Z" src src/app
bash "$ANCHORS" "$P21Z" --apply >/dev/null 2>&1
bash "$ANCHOR_AUDIT" "$P21Z" --strict --quiet --stdout >/dev/null 2>&1 \
  && ok "§21 once the profile is written, a re-run fills the pointer" || bad "§21 once the profile is written, a re-run fills the pointer" "$(block_of "$P21Z/.claude/commands/add-page.md")"

say ""
say "anchor-citation fixtures: $pass passed, $fail failed"
[ "$fail" -eq 0 ] || exit 1
exit 0
