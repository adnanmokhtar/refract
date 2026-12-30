#!/usr/bin/env bash
# apply-anchors.sh — deterministic Phase-4.6 round-one anchor injector.
#
# For each pack-derived artifact in <target>/.claude/{commands,agents,skills,rules}
# that lacks the canonical `<!-- project-specific:start --> ... :end -->` markers AND whose own
# subject exists in the project's source, inject a SHORT anchor block (at most ~60 words) of two lines:
#   - where that subject lives (`path:line`);
#   - which one or two sections of <target>/.claude/codebase-profile.md to read. The profile's
#     facts are never copied.
# A file whose subject is not found gets NO block: it stays as shipped, and a block an earlier
# release wrote there with nothing in it but generator lines is removed.
# A block an earlier release wrote in the long form (five facets, idioms, source list) is
# rewritten to the short one; every line a person or the REFINE step added stays.
# Inputs: .claude/codebase-profile.md (Phase 2) and .claude/_codebase-scan.md (Phase 0).
#
# This script is the deterministic equivalent of what the agent's Phase 4.6
# (`apply-pack-adaptation` skill) does for round-one. The agent has been
# routinely skipping that work; this closes the gap with a no-judgment script.
# REFINE (4.6-DEEP) still owns deepening shallow blocks — this only writes the
# round-one floor.
#
# Usage:
#   apply-anchors.sh <target-repo> [--apply | --check | --missing] [--only <kind>]...
#
#   --missing      write nothing; print one `MISSING <kind>/<file>` line per file whose subject exists
#                  here and that carries no block. audit-anchoring.sh reads it. Exit 0.
#   --check        write nothing; list every anchored artifact whose generator-owned lines are not what
#                  this run would write — a block still in the long form, a pointer naming other
#                  profile sections, no per-artifact line, a relevance line citing a file that is
#                  gone — and exit 1 when any does. Needs only codebase-profile.md: the Phase-0
#                  scan is not read, and the source tree is not searched, so it is cheap enough for
#                  /check-health and setup-project-health to run on every call.
#   --only <kind>  limit the run to one artifact kind: commands | agents | skills | rules | ai-patterns.
#                  Repeatable. Without it every kind is processed.
#
# Exit codes:
#   0 — clean (dry-run by default, or --apply succeeded)
#   1 — target missing OR required extracts missing
#   2 — usage error
#   1 — (--check) at least one anchored artifact is stale; the list is printed
#   3 — blocks were injected but ZERO of the five profile facts resolved (the anchor is
#       structurally present and semantically empty). Reported, not fatal: the files are
#       written and the run continues; Phase 5 surfaces it. See the summary block.

set -euo pipefail
command -v shasum >/dev/null 2>&1 || shasum() { sha1sum; }  # Git Bash may have no shasum
export LC_ALL=C

# Resolve through the global-install symlink so REPO_ROOT is the CHECKOUT, never ~/.claude.
# ~/.claude/scripts/<name> is a symlink INTO this repo, so an unresolved BASH_SOURCE makes
# dirname() report ~/.claude/scripts and every sibling asset reached for below resolves only
# if it, too, happens to have been linked. That is exactly how the merge engine went missing:
# scripts/merge-decide.py existed at HEAD, sync-to-global.sh had not been re-run since it
# landed, and $REPO_ROOT/scripts/merge-decide.py pointed at a link that was never created — so
# 238 MERGE rows across two live repos degraded to "listed, not decided" and the run still
# exited 0. See CONTRIBUTING § "Scripts run from two places". Gate: lint-setup-contracts.sh Rule 10.
_ss="${BASH_SOURCE[0]}"
while [ -L "$_ss" ]; do _sd="$(cd -P "$(dirname "$_ss")" && pwd)"; _ss="$(readlink "$_ss")"; case "$_ss" in /*) ;; *) _ss="$_sd/$_ss" ;; esac; done
REPO_ROOT="$(cd -P "$(dirname "$_ss")/.." && pwd)"; unset _ss _sd
PACKS_ROOT="$REPO_ROOT/templates/packs"

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <target-repo> [--apply | --check | --missing] [--only <kind>]..." >&2
  exit 2
fi

TARGET="$1"; shift
[[ "$TARGET" == / ]] || TARGET="${TARGET%/}"   # `repo/` lists its files as `repo//src/…`, and no path would match
APPLY=0
CHECK=0
MISSING=0
ONLY=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --apply) APPLY=1; shift ;;
    --check) CHECK=1; shift ;;
    --missing) MISSING=1; shift ;;
    --only)
      [[ $# -ge 2 ]] || { echo "--only needs a kind" >&2; exit 2; }
      case "$2" in
        commands|agents|skills|rules|ai-patterns) ONLY="$ONLY $2" ;;
        *) echo "--only: unknown kind '$2' (commands|agents|skills|rules|ai-patterns)" >&2; exit 2 ;;
      esac
      shift 2 ;;
    *)       echo "unknown arg: $1" >&2; exit 2 ;;
  esac
done
[[ $((APPLY + CHECK + MISSING)) -gt 1 ]] && { echo "--apply, --check and --missing are exclusive" >&2; exit 2; }

[[ -d "$TARGET" ]] || { echo "ERR: target not found: $TARGET" >&2; exit 1; }

PROFILE="$TARGET/.claude/codebase-profile.md"
SCAN="$TARGET/.claude/_codebase-scan.md"

if [[ ! -f "$PROFILE" && $MISSING -eq 0 ]]; then
  echo "ERR: $PROFILE not found — Phase 2 has not run" >&2
  exit 1
fi
if [[ ! -f "$SCAN" && $CHECK -eq 0 && $MISSING -eq 0 ]]; then
  echo "ERR: $SCAN not found — Phase 0 has not run" >&2
  exit 1
fi

# Path resolution per kind — same convention as study-existing.sh
target_dir_for_kind() {
  case "$1" in
    commands)    echo "$TARGET/.claude/commands" ;;
    agents)      echo "$TARGET/.claude/agents" ;;
    skills)      echo "$TARGET/.claude/skills" ;;
    rules)       echo "$TARGET/.claude/rules" ;;
    ai-patterns) echo "$TARGET/ai/patterns" ;;
    *)           echo "$TARGET/.claude/$1" ;;
  esac
}

# Pack-derived basenames per kind
# Dual-form: flat `<kind>/<name>.md` (depth 3) AND Agent Skills dir-form
# `<kind>/<name>/SKILL.md` (depth 4). Both are reduced to the SAME identity — the
# artifact name plus `.md` — so membership below is form-independent: a target still on
# flat form still matches a pack that has moved to dir-form, and vice versa. Without the
# depth-4 branch every pack skill silently drops out of this set and anchoring skips it.
pack_basenames_for_kind() {
  local kind="$1"
  { find -L "$PACKS_ROOT" -mindepth 3 -maxdepth 3 -path "*/$kind/*.md" -not -name '_*' \
         -exec basename {} \; 2>/dev/null
    find -L "$PACKS_ROOT" -mindepth 4 -maxdepth 4 -path "*/$kind/*/SKILL.md" \
         -exec sh -c 'for p; do n=$(basename "$(dirname "$p")"); case $n in _*) ;; *) echo "$n.md" ;; esac; done' _ {} + 2>/dev/null
  } | sort -u | tr '\n' ' '
}

# Enumerate one artifact-kind dir, one line per artifact, in BOTH on-disk forms:
#   flat      <dir>/<name>.md
#   dir-form  <dir>/<name>/SKILL.md
# Emits FULL paths; callers derive the dir-relative suffix, which is the real path to the
# artifact. `_*` artifacts are dropped by the caller's existing prefix guard.
enumerate_kind_dir() {
  local dir="$1"
  [[ -d "$dir" ]] || return 0
  { find "$dir" -maxdepth 1 -name '*.md' -not -name '_*' 2>/dev/null
    find "$dir" -mindepth 2 -maxdepth 2 -name 'SKILL.md' -not -path "$dir/_*" 2>/dev/null
  } | sort
}

# Canonical, form-independent artifact identity: `foo.md` and `foo/SKILL.md` both -> `foo.md`.
artifact_identity() {
  case "$1" in
    */SKILL.md) local d="${1%/SKILL.md}"; echo "${d##*/}.md" ;;
    *)          echo "${1##*/}" ;;
  esac
}

# A LIVE anchor is a `<!-- project-specific:start -->` line at column 0 that is NOT
# inside a ``` fenced code block. A marker inside a fence is DOCUMENTATION of the
# convention (a skill showing the reader what an anchor block looks like), not an
# anchor this project actually carries.
#
# This MUST agree byte-for-byte in meaning with audit-anchoring.sh's
# extract_anchor_block(), which has always skipped fenced regions. While this script
# tested only `grep -qE '^<!-- project-specific:start -->$'`, the two disagreed, and the
# disagreement was an unresolvable deadlock: a file whose ONLY marker is a fenced example
# read as "already anchored → skip" here and as an empty block ("anchor-too-thin(0-lines)")
# there — and the audit's printed remediation, "re-run apply-anchors.sh --apply", was a
# guaranteed no-op precisely because THIS branch is what skipped the file.
#
# Measured against the real 8,151-file target repo, the two files that DOCUMENT the marker
# convention deadlocked exactly this way:
#   .claude/skills/compute-anchor-density.md  (fenced example marker at SKILL.md:48)
#   .claude/skills/apply-pack-adaptation.md   (fenced example markers at SKILL.md:195,233)
# apply-anchors: "Injected 0 / Already anchored 234"; audit --strict: "2 unanchored
# (anchor-too-thin(0-lines))", REFUSED, forever.
has_live_anchor() {
  awk '
    /^[[:space:]]*```/ { fence = !fence; next }
    fence { next }
    /^<!-- project-specific:start -->[[:space:]]*$/ { found = 1; exit }
    END { exit(found ? 0 : 1) }
  ' "$1" 2>/dev/null
}

# ---------- Extract facts from profile/scan into one shared anchor block ----------

# Pull first non-empty content line under a "## <Heading>" section in
# codebase-profile.md, normalize to a single line. Best-effort; tolerates missing
# sections by emitting "<not declared>".
#
# BOTH heading forms are accepted — `## Architecture` AND `## 1. Architecture`.
# This used to require the numeric prefix (`/^## [0-9]+\. /`), which is NOT the form
# Phase 2 is told to write: the canonical profile shape (`templates/appendices.md`
# § Appendix D) is UNNUMBERED, and `phase-2-profile.md § Profile content` numbers the
# fields in prose only. Against a canonically-written profile the numbered-only parser
# returned nothing for all five facets, every anchor rendered five `<not declared…>` lines, and
# audit-anchoring.sh still passed it: the deterministic auditor certified an empty anchor as
# anchored. Matching on the heading TEXT with the numeric prefix optional is what makes the
# round-one floor rest on extracted facts.
profile_section_first_line() {
  local heading_pattern="$1"  # e.g. "Architecture", "Naming", "Testing"
  awk -v pat="$heading_pattern" '
    function stem(h,   s) {
      s = h
      sub(/^##[[:space:]]+/, "", s)
      sub(/^[0-9]+\.[[:space:]]*/, "", s)
      return tolower(s)
    }
    BEGIN { in_section = 0; want = tolower(pat) }
    /^## / {
      if (in_section) exit
      if (index(stem($0), want) == 1) in_section = 1
      next
    }
    in_section && NF {
      gsub(/^[[:space:]]*-[[:space:]]*\*\*[^*]+\*\*[[:space:]]*:[[:space:]]*/, "")
      gsub(/^[[:space:]]*-[[:space:]]*/, "")
      gsub(/^[[:space:]]+|[[:space:]]+$/, "")
      print
      exit
    }
  ' "$PROFILE" 2>/dev/null || true      # --missing runs without a profile
}

ARCH_LINE=$(profile_section_first_line "Architecture")
NAMING_LINE=$(profile_section_first_line "Naming")
TESTING_LINE=$(profile_section_first_line "Testing")
DATA_LINE=$(profile_section_first_line "Data access")
ERR_LINE=$(profile_section_first_line "Error handling")

# Top-level source dirs (where evidence is searched) from _codebase-scan.md § "Top-level directories".
#
# HISTORY 1 — why this is not `/^src\//`. This awk filtered the scan's top-level list down to
# lines starting with `src/`, so ANY repo that does not root its code at `src/` got the
# `<none …>` placeholder shipped into every anchor it injected — even though the very file
# being read listed the real roots. Measured on a live NestJS monorepo: § 2 held `apps`,
# `apps/tenant`, `libs`, and the generator still emitted `<none>` into 27 artifacts while
# 225 older ones carried a fabricated `src/.` that does not exist in that repo. Take EVERY
# top-level entry the scan lists, then keep only the ones that resolve on disk — a citation
# the reader cannot open is worse than no citation.
#
# HISTORY 2 — why the four we keep are RANKED, not the first four alphabetically. Resolving
# on disk is necessary and nowhere near sufficient. `.husky/` resolves. `.playwright-mcp/`
# resolves. Both sort before `src/`, so on a live Vue 3 SPA whose 587 source files all live
# under `src/`, this loop took `.husky/`, `.husky/_/`, `.playwright-mcp/` and
# `new-architecture-standalone/` — 1 git-tracked file and 0 source files between them — hit
# the cap of 4, and broke out before it ever reached `src`. It then overwrote the citation
# line of 118 of 118 artifacts with that list and the run logged it as "Stale citations
# repaired: 94". The same code path on the NestJS monorepo picked `apps/`, `apps/master/`,
# `apps/tenant/` and produced a GOOD answer, which is exactly why the bug survived: it is
# layout-dependent, and alphabetical order happened to agree with source density there.
# So: collect every survivor (no early break), count the source files each one actually
# contains, and cite the four densest. A directory holding no source is not a source dir,
# whatever its name sorts as. Fixture: scripts/test-anchor-citations.sh § 1.
# --check reads none of this: it compares generator-owned lines with the profile, and the tree walk
# below is the expensive half of a run.
SRC_DIRS=""
if [[ $CHECK -eq 0 ]]; then
_CAND_FILE=$(mktemp "${TMPDIR:-/tmp}/anchor-cand.XXXXXX")
_RANK_FILE=$(mktemp "${TMPDIR:-/tmp}/anchor-rank.XXXXXX")
_GIT_TARGET=0
git -C "$TARGET" rev-parse --git-dir >/dev/null 2>&1 && _GIT_TARGET=1
while IFS= read -r _d; do
  _d="${_d%/}"
  [[ -z "$_d" ]] && continue
  case "$_d" in \#*|\>*|\|*|-*|\**) continue ;; esac
  # Setup-internal and build dirs are NOT project source. Citing `.claude/` as a "cite-able
  # source" points the reader at our own writing and makes every artifact look project-anchored
  # while naming nothing from the codebase — the smoke test that added this line watched
  # `.claude/`, `.claude/agents/` and `.claude/commands/` become the entire citation list.
  case "$_d" in
    .claude|.claude/*|ai|ai/*|.cursor|.cursor/*|.opencode|.opencode/*|.aider*|.git|.github|.vscode|.idea) continue ;;
    node_modules|dist|build|out|coverage|.next|.nuxt|.output|.svelte-kit|.turbo|vendor|tmp|logs) continue ;;
  esac
  # A TOP-LEVEL dot-directory is tooling, not source: `.husky/`, `.playwright-mcp/`,
  # `.storybook/`, `.circleci/`. Nested dot-dirs are already pruned above. This is belt to
  # the ranking's braces — the ranking alone would demote them, and this drops them outright
  # so a repo with no recognised source extension can never fall back onto one.
  case "$_d" in .*) continue ;; esac
  # A git-ignored directory is build output or local scratch by the project's OWN declaration.
  # (`.playwright-mcp/` is gitignored in the repo this rule was measured on.)
  if [[ $_GIT_TARGET -eq 1 ]] && git -C "$TARGET" check-ignore -q -- "$_d" 2>/dev/null; then continue; fi
  # Only a real directory in THIS target may be cited. This is the on-disk resolvability
  # test the leak gate could not perform, applied at the point of emission.
  [[ -d "$TARGET/$_d" ]] || continue
  printf '%s\n' "$_d" >> "$_CAND_FILE"
done < <(awk '/^## 2\.[[:space:]]*Top-level/{flag=1; next} /^## [0-9]+\./{flag=0} flag && NF && !/^#/ && !/^\x60\x60\x60/' "$SCAN" 2>/dev/null \
         | sed 's/^[[:space:]]*//; s/[[:space:]].*$//' | sort -u)
# NB: NO `head` on that stream, and no `break` in that loop. The truncation must happen AFTER
# the exclusions AND after the ranking, never before. The scan lists dirs alphabetically, so
# `.claude`, `.claude/agents`, `.claude/commands`, `.claude/hooks`, `.claude/rules`,
# `.claude/skills` occupy the first SIX rows of a typical target — a pre-filter `head -6`
# handed this loop nothing but setup-internal dirs, every one of which the exclusion then
# dropped, leaving the `<none>` placeholder on a repo whose real roots (`apps/`, `libs/`) were
# three lines further down. Caught by an end-to-end smoke test, not by reading the diff.

# ONE walk of the tree, then attribute every file to each candidate that prefixes it. Two
# tallies per candidate: files carrying a source extension, and files of any kind. Source
# density decides; total files is the tiebreak and the fallback for a stack whose extensions
# this list does not know (better a real directory than the `<none>` placeholder).
if [[ -s "$_CAND_FILE" ]]; then
  find "$TARGET" \
       -type d \( -name node_modules -o -name .git -o -name dist -o -name build \
                  -o -name .next -o -name .nuxt -o -name .output -o -name .svelte-kit \
                  -o -name .turbo -o -name vendor -o -name __pycache__ -o -name .venv \
                  -o -name coverage \) -prune -o -type f -print 2>/dev/null \
  | awk -v tgt="$TARGET/" -v candfile="$_CAND_FILE" '
      BEGIN {
        split("ts tsx js jsx mjs cjs vue svelte py rb go rs java kt kts scala clj ex exs \
               php cs swift m mm c cc cpp h hpp hxx sql prisma graphql gql proto \
               css scss sass less styl html htm erb haml blade twig tpl sh bash zsh", _e, /[ \t\n]+/)
        for (i in _e) if (_e[i] != "") SRC[_e[i]] = 1
        n = 0
        while ((getline c < candfile) > 0) if (c != "") { cand[++n] = c; src[c] = 0; tot[c] = 0 }
      }
      {
        p = $0
        if (index(p, tgt) != 1) next
        p = substr(p, length(tgt) + 1)
        ext = ""
        if (match(p, /\.[A-Za-z0-9]+$/)) ext = tolower(substr(p, RSTART + 1))
        for (i = 1; i <= n; i++) {
          c = cand[i]
          if (index(p, c "/") == 1) { tot[c]++; if (ext in SRC) src[c]++ }
        }
      }
      END { for (i = 1; i <= n; i++) { c = cand[i]; printf "%d\t%d\t%s\n", src[c], tot[c], c } }
    ' > "$_RANK_FILE" 2>/dev/null || true
fi
SRC_DIRS=""
_srcn=0
# BREADTH BEFORE DEPTH — one slot per distinct top-level ROOT first, then fill.
#
# The cap is 4 and the candidate list contains nested dirs, so on the reference monorepo the ranking
# spent three of the four slots inside ONE tree (`apps/`, `apps/tenant/`, `apps/master/`) plus
# `chrome-extension/`, and `libs/` — the shared-library root that half that codebase lives in —
# was cut, so no artifact's subject was ever looked for there.
# Pass 1 takes the best candidate from each distinct first segment; pass 2 spends whatever is
# left on the next-best candidates of any depth. Ranking is unchanged; only the ORDER of
# spending is.
_seen_roots=""
for _pass in 1 2; do
  while IFS=$'\t' read -r _sc _tc _d; do
    [[ -z "${_d:-}" ]] && continue
    # A candidate with nothing in it at all is never cited. A candidate with files but no
    # recognised source extension is cited only in the fallback pass below.
    [[ "${_sc:-0}" -gt 0 ]] || continue
    _root="${_d%%/*}"
    if [[ "$_pass" -eq 1 ]]; then
      case " $_seen_roots " in *" $_root "*) continue ;; esac
    else
      case ", $SRC_DIRS," in *"\`$_d/\`,"*) continue ;; esac
      [[ "$SRC_DIRS" == "\`$_d/\`"* ]] && continue
    fi
    [[ -n "$SRC_DIRS" ]] && SRC_DIRS="$SRC_DIRS, "
    SRC_DIRS="$SRC_DIRS\`$_d/\`"
    _seen_roots="$_seen_roots $_root"
    _srcn=$(( _srcn + 1 ))
    [[ "$_srcn" -ge 4 ]] && break
  done < <(sort -t$'\t' -k1,1nr -k2,2nr -k3,3 "$_RANK_FILE" 2>/dev/null || true)
  [[ "$_srcn" -ge 4 ]] && break
done
if [[ -z "$SRC_DIRS" ]]; then
  while IFS=$'\t' read -r _sc _tc _d; do
    [[ -z "${_d:-}" ]] && continue
    [[ "${_tc:-0}" -gt 0 ]] || continue
    [[ -n "$SRC_DIRS" ]] && SRC_DIRS="$SRC_DIRS, "
    SRC_DIRS="$SRC_DIRS\`$_d/\`"
    _srcn=$(( _srcn + 1 ))
    [[ "$_srcn" -ge 4 ]] && break
  done < <(sort -t$'\t' -k2,2nr -k3,3 "$_RANK_FILE" 2>/dev/null || true)
fi
rm -f "$_CAND_FILE" "$_RANK_FILE"
# Nothing resolved: the evidence search below falls back to the whole target.
[[ -z "$SRC_DIRS" ]] && SRC_DIRS="<none — no top-level source dir resolved on disk>"
fi

# How many of the five facets actually resolved. With none, the pointer has no section to name and
# the block tells the reader nothing about this project. Counted here so the shortfall is REPORTED
# (see the summary block and exit code 3 below) rather than silently shipped.
facts_resolved=0
facts_missing=""
for pair in "Architecture:$ARCH_LINE" "Naming:$NAMING_LINE" "Testing:$TESTING_LINE" \
            "Data access:$DATA_LINE" "Error handling:$ERR_LINE"; do
  if [[ -n "${pair#*:}" ]]; then
    facts_resolved=$((facts_resolved + 1))
  else
    facts_missing+="${facts_missing:+, }${pair%%:*}"
  fi
done

# --- PER-ARTIFACT relevance (the half of an anchor that is not a global constant) ----------
#
# HISTORY — every anchor this script wrote was the SAME five profile facts, so "project-aware"
# meant "carries a copy of one global block". Measured on a live repo: 255 anchored artifacts
# shared just SIX distinct anchor bodies — 137 byte-identical, 88 byte-identical, 27
# byte-identical — and a caching-architect agent, a saga command, a DLQ-replay skill and a
# backpressure pattern all carried identical text. Resolving every path token in five newly
# installed artifacts found exactly ONE project source file referenced by any of them, and it
# came from the shared block. The audit reported "Coverage: 100% — All pack-derived artifacts
# are anchored with real project facts": the facts were real, they just were not ABOUT the
# artifact.
#
# This adds one line that can only be computed per artifact: where this artifact's own subject
# lives in this codebase. When it does not live here there is nothing to say, and nothing is written.

# Subject words of an artifact: the words of its NAME, minus the ones that name a role, an act or
# any project ("reviewer", "audit", "code"). HISTORY: the description was read too, and an agent's
# "subject" came out as `already` or `against`; a small API got 156 blocks citing `first` and `start`.
GENERIC_WORDS=" acceptance access adaptation add admission adoption adr adrs agent algorithm align allocation analyst analyze anchor and anomaly api app apply arbiter architect architectural architecture art assertion assisted assumption async attribution audit auditor availability axis backend backfill base boundaries boundary brief bug bugs build business capacity change changelog changes chaos characterize check class client clone code codebase commit commitment common compare completeness complexity compliance compute conditional config configuration consistency context contract convention conventions copy core correctness cost counterparts coverage crawl creative criteria critic critical cross crud curator dark data dead deep deeply define delivery density dependency derivation derived design designer detect detection detective detector dev diagnosis diff dimensional direct direction director discipline doc docs double doubles draft drift dual economics edge effect emergence emerging engineer engineering enhance env evidence execution expand extract fact fast feature features field file final find finder fine first fix flow flows for format frame framework framing from frontend full gap gate generate grab grain growth guardian guardrail guardrails handler handling harness health helper history hunt hygiene idiom idioms implementer incremental independent index indexing integrity inventory investigate investigator iterate knowledge lane launch layer layers layout lazy learn legacy lifecycle list live loop main management matrix method methods missing mode model modeler models modernizer multi new next one operability opportunity ops optimization optimize optimizer oracle orchestrate orchestration orchestrator overview pack paired parallel path pattern patterns perf performance phase plan planner platform port pre principles probe problem product profile profiling progressive project promote proof property quality quick quickstart ratchet read readiness recheck record ref refactor refactorer refactoring refresh release reliability replan repo report request requests requirements research resilience responder response review reviewer rule rules run safety sample scaffold scan scenarios scope score scoring server service set setup shape shared shield side signal simplify site size sizing smell smoke source sourcing specialist speed stability stage start state status strategist strategy strength structure structured structures sublinear success suggest suite support suppression surface surfaces survey sweep sync synthesis synthesize synthesizer synthetic system systems tail task technical template test tester testing tests text tier track transformation transition triage trust tuning type types unit update updates uplift user utils value variant verifier verify version versioning visual walk watcher web wire wiring with workflow workflows wrapper write writer zero "
artifact_terms() {
  local f="$1" n w
  n=$(awk 'NR==1 && $0!="---"{exit} NR>1 && $0=="---"{exit} /^name:/{sub(/^name:[[:space:]]*/, ""); print; exit}' "$f" 2>/dev/null)
  if [[ -z "$n" ]]; then n=$(artifact_identity "$f"); n="${n%.md}"; fi
  for w in $(printf '%s' "$n" | tr 'A-Z' 'a-z' | tr -cs 'a-z0-9' ' '); do
    [[ ${#w} -ge 3 ]] || continue
    case "$GENERIC_WORDS" in *" $w "*) continue ;; esac
    printf '%s\n' "$w"
  done
}

# Search the target's SOURCE (not .claude/, not ai/ — those are our own writing) for a term.
# Sets TERM_EVIDENCE ("path:line" or "") and TERM_HITS (file count).
#
# NB: globals, not an echoed value. A `$( )` call runs in a subshell, so a TERM_HITS assigned
# inside one is discarded the moment it returns — the caller then compares 0 > 0 forever and
# EVERY artifact reports "Relevance UNCONFIRMED" even when its subject is right there in the
# codebase. That is exactly what the first draft of this function did.
TERM_HITS=0
TERM_EVIDENCE=""
# Build OUTPUT is not evidence. HISTORY: an exclusion list that started as node_modules/.git/
# vendor/dist/build re-resolved `components` to `apps/web/.turbo/turbo-test.log:39` on a real turbo
# monorepo — a build-cache log offered as where components live. The source list below now drops
# every dot-directory and every build, cache, test, mock and fixture path at any depth, and takes
# only files with a source extension. Fixture: scripts/test-anchor-citations.sh § 11, § 15.

# Evidence comes from SOURCE files only, listed ONCE per run (_SRC_LIST below), and each term is
# searched ONCE per run (_TERM_CACHE). HISTORY: this used to `grep -r` the whole tree twice per term,
# up to twelve terms per artifact, so a 366-artifact refresh ran thousands of full-tree greps and
# was stopped after ten minutes with 40 files written. The same tree-wide grep was also the
# noise: on a real monorepo the "evidence" for an agent was a test log
# (`.screens/full-suite.log:190`), a mock (`accounting.mock.ts`) or an audit note in `docs/` — a
# word of the artifact's name, found in a file that says nothing about where the thing lives.
# A source file is one with a source extension (the ranking list above), outside test, mock,
# fixture, story and generated paths; Markdown, logs and JSON never qualify.
#
# Two kinds of evidence, strongest first. PATH: a word of a source file's path is the term (singular,
# plural and -ing count as one: `caching` finds `src/cache/`). NAME: a word of an identifier in the
# code is the term (`tenant` finds `tenantId`), for terms of five letters or more; the bare word in a
# comment or a string is not evidence.
_stem() {
  printf '%s' "$1" | awk '{ w = tolower($0); sub(/ies$/, "y", w); if (w !~ /ss$/) sub(/s$/, "", w); if (length(w) > 5) sub(/ing$/, "", w); sub(/e$/, "", w); print w }'
}
term_evidence() {  # $1 = term, $2 = path | name
  local term="$1" how="$2" key stem cap files first ln
  TERM_HITS=0
  TERM_EVIDENCE=""
  [[ -s "$_SRC_LIST" ]] || return 0
  key="$_TERM_CACHE/$how-$term"
  if [[ ! -f "$key" ]]; then
    stem=$(_stem "$term"); files=""
    if [[ "$how" == path ]]; then
      files=$(awk -F'\t' -v s="$stem" '$1 == s { print $2 "\t" $3 }' "$_PATH_WORDS" | sort -u | awk -F'\t' '!seen[$2]++ { print $2 }')
    elif [[ ${#term} -ge 5 ]]; then
      cap="$(printf '%s' "${stem:0:1}" | tr 'a-z' 'A-Z')${stem:1}"
      files=$(tr '\n' '\0' < "$_SRC_LIST" | xargs -0 grep -lIE -- "(^|[^A-Za-z])(${stem}(e|s|es|ing)?[A-Z_]|${cap}(e|s|es|ing)?[A-Z])|[a-z0-9]${cap}(e|s|es|ing)?([^a-z]|\$)|_${stem}(e|s|es|ing)?([^a-z]|\$)" 2>/dev/null || true)
    fi
    if [[ -z "$files" ]]; then
      printf '0\t\n' > "$key"
    else
      first="${files%%$'\n'*}"
      ln=$({ grep -niI -m1 -- "$stem" "$first" 2>/dev/null || true; } | head -1 | cut -d: -f1)
      printf '%s\t%s\n' "$(printf '%s\n' "$files" | grep -c .)" "${first#$TARGET/}:${ln:-1}" > "$key"
    fi
  fi
  IFS=$'\t' read -r TERM_HITS TERM_EVIDENCE < "$key" || true
  TERM_HITS="${TERM_HITS:-0}"
  [[ "$TERM_HITS" -gt 0 ]] || TERM_EVIDENCE=""
  return 0
}

# Where to look for artifact subject matter: the real top-level source dirs this run resolved.
SEARCH_DIRS=()
while IFS= read -r d; do
  d="$(printf '%s' "$d" | tr -d '`' | sed 's|/*$||')"
  [[ -n "$d" && -d "$TARGET/$d" ]] && SEARCH_DIRS+=("$TARGET/$d")
done < <(printf '%s\n' "$SRC_DIRS" | tr ',' '\n' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//' | grep -v '^<')
[[ ${#SEARCH_DIRS[@]} -eq 0 ]] && SEARCH_DIRS=("$TARGET")

_SRC_LIST=$(mktemp "${TMPDIR:-/tmp}/anchor-src.XXXXXX")
_TERM_CACHE=$(mktemp -d "${TMPDIR:-/tmp}/anchor-terms.XXXXXX")
_PATH_WORDS="$_TERM_CACHE/_path-words"
trap 'rm -rf "$_SRC_LIST" "$_TERM_CACHE" ${KNOWN_FACETS:+"$KNOWN_FACETS"} ${SHARED_IDIOMS:+"$SHARED_IDIOMS"} ${_SEEN_FILES:+"$_SEEN_FILES"}' EXIT
if [[ $CHECK -eq 0 ]]; then
  for _sd in "${SEARCH_DIRS[@]}"; do
    find "$_sd" -type d \( -name node_modules -o -name .git -o -name vendor -o -name Pods \) -prune \
         -o -type f -print 2>/dev/null
  done | awk -v tgt="$TARGET/" '
    BEGIN {
      split("ts tsx js jsx mjs cjs vue svelte py rb go rs java kt kts scala clj ex exs \
             php cs swift m mm c cc cpp h hpp hxx sql prisma graphql gql proto \
             css scss sass less styl html htm erb haml blade twig tpl sh bash zsh dart", _e, /[ \t\n]+/)
      for (i in _e) if (_e[i] != "") SRC[_e[i]] = 1
    }
    {
      rel = $0; if (index(rel, tgt) == 1) rel = substr(rel, length(tgt) + 1)
      if (rel ~ /(^|\/)\./) next
      if (rel ~ /(^|\/)(node_modules|dist|build|out|coverage|vendor|target|ai|storybook-static|__pycache__|test|tests|__tests__|spec|specs|__mocks__|mocks|mock|fixtures|__fixtures__|e2e|generated|__generated__)(\/|$)/) next
      n = split(rel, parts, "/"); base = parts[n]
      if (base ~ /\.(spec|test|mock|mocks|stories|story|fixture|fixtures|generated|gen|min)\.[A-Za-z0-9]+$/) next
      if (base ~ /\.d\.ts$/) next
      if (!match(base, /\.[A-Za-z0-9]+$/)) next
      if (!(tolower(substr(base, RSTART + 1)) in SRC)) next
      print $0
    }' | sort -u > "$_SRC_LIST"
  # One row per word of a source path: stem, 0 = in the file's name / 1 = in a folder's, the file.
  awk -v tgt="$TARGET/" '
    function stem(w) { w = tolower(w); sub(/ies$/, "y", w); if (w !~ /ss$/) sub(/s$/, "", w); if (length(w) > 5) sub(/ing$/, "", w); sub(/e$/, "", w); return w }
    function words(s, rank,   c, i, w, prev) {
      w = ""; prev = ""
      for (i = 1; i <= length(s) + 1; i++) {
        c = substr(s, i, 1)
        if (c !~ /[A-Za-z0-9]/ || (c ~ /[A-Z]/ && prev ~ /[a-z0-9]/)) { if (w != "") print stem(w) "\t" rank "\t" $0; w = "" }
        if (c ~ /[A-Za-z0-9]/) w = w c
        prev = c
      }
    }
    { rel = $0; if (index(rel, tgt) == 1) rel = substr(rel, length(tgt) + 1)
      n = split(rel, p, "/"); base = p[n]; sub(/\.[A-Za-z0-9]+$/, "", base)
      words(base, 0); for (i = 1; i < n; i++) words(p[i], 1) }' "$_SRC_LIST" > "$_PATH_WORDS"
fi

# The per-artifact line, or nothing when no subject word of the artifact is found here.
artifact_relevance_line() {
  local f="$1" term how dirs
  for how in path name; do
    while IFS= read -r term; do
      [[ -z "$term" ]] && continue
      term_evidence "$term" "$how"
      [[ -n "$TERM_EVIDENCE" ]] || continue
      dirs="${SEARCH_DIRS[*]#$TARGET/}"; [[ "$dirs" == "$TARGET" ]] && dirs="."
      printf '> - **Where this applies here** (`%s`): `%s`, %d file(s) in %s' \
        "$term" "$TERM_EVIDENCE" "$TERM_HITS" "$(printf '%s' "$dirs" | tr ' ' ',')"
      return 0
    done < <(artifact_terms "$f")
  done
  return 0
}

# --- The block ------------------------------------------------------------------------------
#
# TWO LINES, AND NO COPY OF THE PROFILE. The block used to repeat the profile's five facets, the
# idioms and the source list in every artifact. MEASURED on a real monorepo: ~380 words in each of
# 346 installed files, 131,000 words, the same six paragraphs in nearly every one, read again with
# every file a model opened, and stale in all of them the day the profile was corrected. The profile
# holds those facts once; the block says where THIS artifact applies and which one or two profile
# sections to read.
BLOCK_HEADING='## Project-specific (auto-generated)'
POINTER_PREFIX='> - **Project facts**: '

# The five facets' section names are the heading contract of phase-2-profile.md. The other three are
# canonical optional sections (templates/appendices.md § Appendix D); a web section is whatever the
# profile calls it. A section counts only when it has content.
SEC_ARCH=${ARCH_LINE:+Architecture}; SEC_NAMING=${NAMING_LINE:+Naming}; SEC_TESTING=${TESTING_LINE:+Testing}
SEC_DATA=${DATA_LINE:+Data access}; SEC_ERR=${ERR_LINE:+Error handling}
_l=$(profile_section_first_line "Observability"); SEC_OBS=${_l:+Observability}
_l=$(profile_section_first_line "Auth"); SEC_AUTH=${_l:+Auth}
_l=$(profile_section_first_line "i18n"); SEC_I18N=${_l:+i18n}
SEC_WEB=""
for _w in Web Frontend Front-end UI Components Screens; do
  _l=$(profile_section_first_line "$_w")
  [[ -n "$_l" ]] && { SEC_WEB="$_w"; break; }
done
# No web section of its own: the web facts sit inside Architecture and Naming, when it has any.
WEB_PART=""
if [[ -z "$SEC_WEB" ]] && printf '%s %s' "$ARCH_LINE" "$NAMING_LINE" | grep -qiE 'front-?end|(^|[^a-z])web([^a-z]|$)'; then
  WEB_PART=" (the web part)"
fi

# Sets POINTER for one artifact identity (`<name>.md`), from the words of its name.
POINTER=""
artifact_pointer() {
  local n="-${1%.md}-" a="" b="" part=""
  case "$n" in
    *-test-*|*-tests-*|*-testing-*|*-tester-*|*-tdd-*|*-coverage-*|*-mutation-*|*-flaky-*|*-flake-*|*-e2e-*|*-assertion-*|*-suite-*|*-smoke-*|*-playwright-*|*-verifier-*)
      a="$SEC_TESTING"; b="$SEC_NAMING" ;;
    *-migration-*|*-migrations-*|*-schema-*|*-database-*|*-db-*|*-query-*|*-index-*|*-transaction-*|*-sql-*|*-n-plus-one-*|*-tenant-*|*-ledger-*|*-entity-*|*-entities-*|*-connection-*)
      a="$SEC_DATA"; b="$SEC_ARCH" ;;
    *-i18n-*|*-locale-*)
      a="$SEC_I18N"; b="${SEC_WEB:-$SEC_ARCH}" ;;
    *-ui-*|*-ux-*|*-page-*|*-component-*|*-components-*|*-frontend-*|*-design-*|*-designer-*|*-theme-*|*-a11y-*|*-accessibility-*|*-css-*|*-motion-*|*-seo-*|*-storybook-*|*-visual-*|*-render-*|*-image-*|*-font-*|*-lcp-*|*-lighthouse-*|*-vitals-*|*-polish-*|*-redesign-*|*-creative-*|*-bundle-*|*-navigation-*|*-ssr-*|*-surfaces-*|*-chart-*)
      if [[ -n "$SEC_WEB" ]]; then a="$SEC_WEB"; b="$SEC_ARCH"
      else a="$SEC_ARCH"; b="$SEC_NAMING"; part="$WEB_PART"; fi ;;
    *-auth-*|*-security-*|*-secret-*|*-permission-*|*-owasp-*|*-xss-*|*-injection-*|*-ssrf-*|*-threat-*)
      a="$SEC_AUTH"; b="$SEC_DATA" ;;
    *-log-*|*-logs-*|*-trace-*|*-tracing-*|*-metric-*|*-metrics-*|*-alert-*|*-slo-*|*-telemetry-*|*-observability-*|*-incident-*|*-monitoring-*|*-sre-*)
      a="$SEC_OBS"; b="$SEC_ERR" ;;
    *-error-*|*-errors-*|*-bug-*|*-debug-*|*-exception-*|*-retry-*|*-resilience-*)
      a="$SEC_ERR"; b="$SEC_TESTING" ;;
    *) a="$SEC_ARCH"; b="$SEC_NAMING" ;;
  esac
  if [[ -z "$a" ]]; then a="$b"; b=""; fi
  if [[ -z "$a" ]]; then a="${SEC_ARCH:-${SEC_NAMING:-${SEC_TESTING:-${SEC_DATA:-$SEC_ERR}}}}"; part=""; fi
  # Zero facets: the honest no-citation form. audit-anchoring.sh fails a block that carries it.
  if [[ "$facts_resolved" -eq 0 || -z "$a" ]]; then
    POINTER="${POINTER_PREFIX}<none — codebase-profile.md declares no section to read>"
    return 0
  fi
  POINTER="${POINTER_PREFIX}read § ${a}${b:+ and § $b}${part} in \`.claude/codebase-profile.md\` before you act; this block does not repeat them."
}

build_block() {  # $1 = relevance line, $2 = pointer line
  printf '%s\n' '<!-- project-specific:start -->' "$BLOCK_HEADING" '' "$1" "$2" '' '<!-- project-specific:end -->' ''
}

# --- A facet line the generator did not write is the project's: never dropped -----------------
#
# Blocks written before the short form carry facet lines. MEASURED on a real refresh: a project had
# corrected the Testing and Error-handling facet of 209 blocks by hand, and not its profile. So a
# facet line is the generator's only when the profile holds its text now, when some earlier version
# of the profile gave it (the target's git history), or when an earlier run of this script recorded
# writing it (`.claude/_anchor-manifest.tsv`; nothing writes that file any more). Anything else was
# written by a person: it is kept and listed. So is one whose section the profile no longer declares,
# because the pointer has nothing to send the reader to.
KNOWN_FACETS=$(mktemp "${TMPDIR:-/tmp}/anchor-known.XXXXXX")
MANIFEST="$TARGET/.claude/_anchor-manifest.tsv"
_facet_values_of() {   # <profile file> → "Facet<TAB>value" per resolved facet
  local _saved="$PROFILE" k v
  PROFILE="$1"
  for k in "Architecture" "Naming" "Testing" "Data access" "Error handling"; do
    v=$(profile_section_first_line "$k")
    [[ -n "$v" ]] && printf '%s\t%s\n' "$k" "$v"
  done
  PROFILE="$_saved"
  return 0
}
# Read once, and only when some block still has a facet line: the history walk is not free.
load_known_facets() {
  local _hist_prof _c
  [[ -s "$KNOWN_FACETS" ]] && return 0
  printf '#loaded\n' > "$KNOWN_FACETS"
  git -C "$TARGET" rev-parse --git-dir >/dev/null 2>&1 || return 0
  _hist_prof=$(mktemp "${TMPDIR:-/tmp}/anchor-prof.XXXXXX")
  while IFS= read -r _c; do
    [[ -n "$_c" ]] || continue
    git -C "$TARGET" show "$_c:.claude/codebase-profile.md" > "$_hist_prof" 2>/dev/null || continue
    _facet_values_of "$_hist_prof" >> "$KNOWN_FACETS"
  done < <(git -C "$TARGET" log --format=%H -- .claude/codebase-profile.md 2>/dev/null || true)
  rm -f "$_hist_prof"
}
_line_hash() { printf '%s' "$1" | shasum 2>/dev/null | cut -c1-12; }
# The facet lines of a file's live block: "Facet<TAB>value".
_block_facets() {
  awk '
    /^[[:space:]]*```/ { fence = !fence; next }
    fence { next }
    /^<!-- project-specific:start -->[[:space:]]*$/ { inb = 1; next }
    /^<!-- project-specific:end -->[[:space:]]*$/ { inb = 0; next }
    inb && /^> - \*\*(Architecture|Naming|Testing|Data access|Error handling)\*\* \(`\.claude\/codebase-profile\.md:[0-9]+`\): / {
      k = $0; sub(/^> - \*\*/, "", k); sub(/\*\*.*$/, "", k)
      v = $0; sub(/^[^)]*\): /, "", v)
      printf "%s\t%s\n", k, v
    }' "$1" 2>/dev/null
}
# Comma list of the facets in <file>'s block that must stay.
kept_facets() {
  local f="$1" rel="${1#"$TARGET"/}" k v out="" declared
  while IFS=$'\t' read -r k v; do
    [[ -n "$k" ]] || continue
    [[ "$v" == "<not declared in codebase-profile.md>" ]] && continue
    case "$k" in
      Architecture) declared="$ARCH_LINE" ;; Naming) declared="$NAMING_LINE" ;; Testing) declared="$TESTING_LINE" ;;
      "Data access") declared="$DATA_LINE" ;; *) declared="$ERR_LINE" ;;
    esac
    if [[ -n "$declared" ]]; then
      grep -qF -- "$v" "$PROFILE" 2>/dev/null && continue
      load_known_facets
      grep -qxF -- "$k	$v" "$KNOWN_FACETS" 2>/dev/null && continue
      [[ -f "$MANIFEST" ]] && grep -qxF -- "$rel	$k	$(_line_hash "$v")" "$MANIFEST" 2>/dev/null && continue
    fi
    out="$out$k,"
  done < <(_block_facets "$f")
  printf '%s' "$out"
}
CUR_KEEP=""
hand_kept=0

# The idioms line names project-wide declarations. A copy is the generator's when it still has the
# generator's bare list form AND either cites the extract file or stands word for word in a second
# artifact; one that says anything else is a person's and stays.
SHARED_IDIOMS=$(mktemp "${TMPDIR:-/tmp}/anchor-idioms.XXXXXX")
{ grep -rhE --include='*.md' '^> - \*\*Detected (load-bearing idioms|base classes)\*\*: ' \
    "$TARGET/.claude/commands" "$TARGET/.claude/agents" "$TARGET/.claude/skills" "$TARGET/.claude/rules" \
    "$TARGET/ai/patterns" 2>/dev/null || true; } | sort | uniq -d > "$SHARED_IDIOMS"

# --- Marker corruption: never write into a file whose marker set is not one clean pair ------
#
# Counted at column 0 OUTSIDE fences, the same reading has_live_anchor() uses. A second live
# start (nested or sequential), a start with no end, or an end with no start means the next
# rewrite cannot know which block is the generator's: an inject would add a second pair, and a
# rewrite would edit whichever block awk met first. MEASURED on a real monorepo: one skill with
# six live blocks (five holding a literal `...content...`) and one agent with a nested start;
# both were "already anchored" here, so every run left them as they were and the knowledge
# audit (KN-15) flagged them forever. Report and skip; a human decides which block is real.
# Prints a reason (corrupt) or nothing (one clean pair, or no live marker at all).
# Fixture: scripts/test-anchor-citations.sh § 14.
marker_corruption() {
  awk '
    /^[[:space:]]*```/ { fence = !fence; next }
    fence { next }
    /^<!-- project-specific:start -->[[:space:]]*$/ { s++; if (open) nested = 1; open = 1; next }
    /^<!-- project-specific:end -->[[:space:]]*$/ { e++; if (!open) orphan = 1; open = 0; next }
    END {
      if (s == 0 && e == 0) exit
      if (s > 1 || e > 1 || nested || orphan || open)
        printf "%d live start, %d live end%s%s%s", s, e, nested ? ", nested start" : "", orphan ? ", end before start" : "", open ? ", start never closed" : ""
    }
  ' "$1" 2>/dev/null
}

# --- Which lines of an existing block are the generator's ---------------------------------
#
# long_line() is true for a line an EARLIER release wrote and the short form does not carry. Each
# shape is matched whole, never by a word in it, so a line a person or the REFINE step added, and a
# generated line a person extended, are not matched and stay. Shared by block_state (read) and
# shorten_block (write): one definition, or --check and --apply would disagree.
BLOCK_AWK='
  function cite_is_generated(l,   m, t, a, i, n) {
    if (l !~ /^>[[:space:]]*Cite-able sources: .*top-level:/) return 0
    m = l; sub(/^>[[:space:]]*Cite-able sources:[[:space:]]*/, "", m); sub(/,?[[:space:]]*top-level:.*$/, "", m); gsub(/`/, "", m)
    n = split(m, a, /,[[:space:]]*/)
    for (i = 1; i <= n; i++)
      if (a[i] !~ /^([A-Za-z0-9_.-]+\/)*(package\.json|tsconfig\.json|vite\.config\.ts|next\.config\.js|pyproject\.toml|pom\.xml|go\.mod|Gemfile|composer\.json|Cargo\.toml)$/ && a[i] != "(none detected)") return 0
    t = l; sub(/^.*top-level:[[:space:]]*/, "", t); sub(/\.[[:space:]]*$/, "", t)
    if (t ~ /^<[^>]*>$/) return 1
    gsub(/`/, "", t)
    n = split(t, a, /,[[:space:]]*/)
    for (i = 1; i <= n; i++) {
      if (a[i] ~ /^[A-Za-z0-9_.\/-]*$/) continue
      if (a[i] ~ /^[A-Za-z0-9_.\/-]+( [A-Za-z0-9_.-]+\/[A-Za-z0-9_.\/-]*)+$/) continue
      return 0
    }
    return 1
  }
  function long_line(l,   k, v) {
    if (l ~ /^## Project-specific \(auto-generated, regenerate with `\/setup-project --refine`\)[[:space:]]*$/) return 1
    if (l ~ /^>[[:space:]]*Auto-populated by (`scripts\/apply-anchors\.sh`|Refract.s anchor generator) /) return 1
    if (l ~ /^> - \*\*(Architecture|Naming|Testing|Data access|Error handling)\*\* \(`\.claude\/codebase-profile\.md:[0-9]+`\): /) {
      k = l; sub(/^> - \*\*/, "", k); sub(/\*\*.*$/, "", k)
      return index("," ENVIRON["KEEP"], "," k ",") ? 0 : 1
    }
    if (l ~ /^> - \*\*Detected (load-bearing idioms|base classes)\*\*( \(`_extracted-idioms\.md`\))?: /) {
      v = l; sub(/^[^:]*: /, "", v)
      if (v !~ /^`[^`]+`( \(`[^`]+`\))?(, `[^`]+`( \(`[^`]+`\))?)*[[:space:]]*$/) return 0
      return (l ~ /\(`_extracted-idioms\.md`\): / || (l in shared)) ? 1 : 0
    }
    if (l ~ /^> - \*\*Stack placeholders pending\*\*: [0-9]+ `<TBD:\.\.\.>` token\(s\) in this file( — (`\/setup-project --refine` substitutes them from the project.s code|Phase 4\.6-DEEP \/ REFINE substitutes from `_extracted-codebase\.md` \/ `_extracted-idioms\.md`))?\.[[:space:]]*$/) return 1
    return cite_is_generated(l)
  }
  function relevance(l) { return l ~ /^>[[:space:]]*-[[:space:]]*\*\*(Where this applies here|Relevance UNCONFIRMED)\*\*/ }
  function pointer(l) { return l ~ /^> - \*\*Project facts\*\*/ }
  # The generator writes exactly two pointer forms; any other wording is a person saying it better.
  function pointer_is_generated(l) {
    return l ~ /^> - \*\*Project facts\*\*: read § .+ in `\.claude\/codebase-profile\.md` before you act; this block does not repeat them\.$/ ||
           l ~ /^> - \*\*Project facts\*\*: <none — [^>]*>$/
  }
  BEGIN { while ((getline _s < ENVIRON["SHARED"]) > 0) shared[_s] = 1 }
'

# "<n generator lines of the long form> <relevance: 0 none | 1 cites a place | 2 says UNCONFIRMED>
#  <pointer: ok|stale|missing> <n lines that are not the generator's>"
block_state() {
  KEEP="$CUR_KEEP" SHARED="$SHARED_IDIOMS" PTR="$POINTER" awk "$BLOCK_AWK"'
    /^[[:space:]]*```/ { fence = !fence; next }
    fence { next }
    /^<!-- project-specific:start -->[[:space:]]*$/ { inb = 1; next }
    /^<!-- project-specific:end -->[[:space:]]*$/ { inb = 0; next }
    !inb { next }
    long_line($0) { n++; next }
    relevance($0) { if (rel != 1) rel = ($0 ~ /Relevance UNCONFIRMED/) ? 2 : 1; next }
    pointer($0) { if (!pointer_is_generated($0)) own++; if (ptr != "ok") ptr = (pointer_is_generated($0) && $0 != ENVIRON["PTR"]) ? "stale" : "ok"; next }
    !/^## Project-specific \(auto-generated/ && !/^>?[[:space:]]*$/ { own++ }
    END { print n + 0, rel + 0, (ptr == "" ? "missing" : ptr), own + 0 }
  ' "$1"
}

# Move a rewritten copy over its artifact. The temp file stands beside the target, so `mv` is a
# rename: a killed run leaves the old file or the new one, never a prefix. MEASURED: an in-place
# `cat` was interrupted and left a 206-line agent holding its first 17 lines.
commit_rewrite() {
  local tmp="$1" f="$2" m
  m=$(stat -c '%a' "$f" 2>/dev/null || stat -f '%Lp' "$f" 2>/dev/null || echo 644)
  chmod "$m" "$tmp"; mv "$tmp" "$f"
}

# Rewrite the one live block in the short form: heading, relevance line, pointer, then every line
# that is not the generator's, in its own order. $2 = a new relevance line, empty to keep the
# block's own, or `-` to drop it. Bytes outside the markers do not move.
shorten_block() {
  local f="$1" tmp
  tmp=$(mktemp "${f}.anchor-short.XXXXXX")
  KEEP="$CUR_KEEP" SHARED="$SHARED_IDIOMS" PTR="$POINTER" REL="$2" HEAD="$BLOCK_HEADING" awk "$BLOCK_AWK"'
    function flush_block(   i, first, own) {
      while (nk > 0 && kept[nk] ~ /^[[:space:]]*$/) nk--
      first = 1
      for (i = 1; i <= nk; i++) if (kept[i] ~ /^## /) own = 1
      if (own && !gen && kept[1] ~ /^## /) { print kept[1]; print ""; first = 2 }
      else if (gen || !own) { print ENVIRON["HEAD"]; print "" }
      while (first <= nk && kept[first] ~ /^[[:space:]]*$/) first++
      if (ENVIRON["REL"] == "-") rel = ""; else if (ENVIRON["REL"] != "") rel = ENVIRON["REL"]
      if (rel != "") print rel
      print (ptr != "" ? ptr : ENVIRON["PTR"])
      if (first <= nk && kept[first] !~ /^>/) print ""
      for (i = first; i <= nk; i++) print kept[i]
      print ""
    }
    !inb {
      print
      if ($0 ~ /^[[:space:]]*```/) fence = !fence
      else if (!fence && /^<!-- project-specific:start -->[[:space:]]*$/) inb = 1
      next
    }
    /^[[:space:]]*```/ { bfence = !bfence; kept[++nk] = $0; after = 0; next }
    bfence { kept[++nk] = $0; next }
    /^<!-- project-specific:end -->[[:space:]]*$/ { flush_block(); inb = 0; print; next }
    long_line($0) { if (/^## /) gen = 1; after = 1; next }
    $0 == ENVIRON["HEAD"] { gen = 1; after = 1; next }
    relevance($0) && rel == "" { rel = $0; after = 1; next }
    pointer($0) { if (!pointer_is_generated($0)) ptr = $0; after = 1; next }
    after && /^>[[:space:]]*$/ { next }
    /^[[:space:]]*$/ { if (nk == 0 || (after && kept[nk] ~ /^[[:space:]]*$/)) next; kept[++nk] = $0; next }
    { kept[++nk] = $0; after = 0 }
  ' "$f" > "$tmp" && commit_rewrite "$tmp" "$f"
  rm -f "$tmp"
}

# A block already in the short form keeps every line where it stands; only the line that went
# stale is replaced. $2 = relevance | pointer, $3 = the new line.
replace_block_line() {
  local f="$1" tmp
  tmp=$(mktemp "${f}.anchor-line.XXXXXX")
  WHICH="$2" LINE="$3" SHARED="$SHARED_IDIOMS" awk "$BLOCK_AWK"'
    /^[[:space:]]*```/ { fence = !fence; print; next }
    !fence && /^<!-- project-specific:start -->[[:space:]]*$/ { inb = 1 }
    !fence && /^<!-- project-specific:end -->[[:space:]]*$/ { inb = 0 }
    inb && !fence && !done && ((ENVIRON["WHICH"] == "relevance" && relevance($0)) ||
                               (ENVIRON["WHICH"] == "pointer" && pointer($0) && pointer_is_generated($0))) {
      print ENVIRON["LINE"]; done = 1; next
    }
    { print }
  ' "$f" > "$tmp" && commit_rewrite "$tmp" "$f"
  rm -f "$tmp"
}

# 1 only for a hand-written block: its own `## ` heading and no generator line. Nothing is added to
# it. MEASURED: an always-loaded rule's hand-written block got "Where this applies here …
# responsive.mjs:7" and a citation line above the project's own heading.
block_is_generated() {
  awk '
    /^[[:space:]]*```/ { fence = !fence; next }
    fence { next }
    /^<!-- project-specific:start -->[[:space:]]*$/ { inb = 1; next }
    /^<!-- project-specific:end -->[[:space:]]*$/ { inb = 0; next }
    inb && (/^## Project-specific \(auto-generated/ || /^>[[:space:]]*(Auto-populated by|Generated from|Cite-able sources:)/ ||
            /^> - \*\*(Architecture|Naming|Testing|Data access|Error handling|Project facts|Where this applies here|Relevance UNCONFIRMED)\*\*/) { gen = 1 }
    inb && /^## / && !/^## Project-specific \(auto-generated/ { own = 1 }
    END { exit (own && !gen) ? 1 : 0 }
  ' "$1" 2>/dev/null
}

# A relevance line whose EVIDENCE FILE no longer exists.
#
# MEASURED on a real monorepo: 10 artifacts cited `apps/web/tailwind.config.ts:8` in their
# "Where this applies here" line. The project had migrated Tailwind 3 → 4, which is CSS-first and
# ships no config file, so that path had not existed for weeks. `audit-anchoring.sh` reported all
# ten as cross-project leaks — correctly — and every re-run of THIS script skipped them as
# `already anchored`: nothing that could fix the citation ever looked at it.
#
# That is the worst shape a check can have: an audit that flags a defect forever and a repairer
# that cannot see it. A citation is a claim about the codebase NOW, so it is re-verified on every
# run, not frozen at the moment it was first written.
#
# A line citing a word that is not one of the artifact's subject words is stale too: an earlier
# release cited description prose (`first`, `start`).
anchor_relevance_is_stale() {
  local f="$1" line ev path term
  line=$(grep -m1 -E '^>[[:space:]]*-[[:space:]]*\*\*Where this applies here\*\*' "$f" 2>/dev/null || true)
  [[ -z "$line" ]] && return 1          # absent, or UNCONFIRMED — not this function's business
  # `> - **Where this applies here** (`term`): `path/to/file.ts:12`, N file(s) in a,b`
  ev="${line#*\): \`}"
  [[ "$ev" == "$line" ]] && return 1    # shape this function does not recognise — leave it alone
  ev="${ev%%\`*}"
  path="${ev%%:*}"                      # drop the :LINE suffix; the line number is not verified
  [[ -z "$path" ]] && return 1
  [[ -e "$TARGET/$path" ]] || return 0
  term="${line#*(\`}"; term="${term%%\`*}"
  [[ $'\n'"$(artifact_terms "$f")"$'\n' == *$'\n'"$term"$'\n'* ]] && return 1
  return 0
}

# Take a block that holds nothing but generator lines out of the file, with the one blank line that
# follows it: what is left is the file as the pack ships it.
remove_block() {
  local f="$1" tmp
  tmp=$(mktemp "${f}.anchor-rm.XXXXXX")
  awk '
    /^[[:space:]]*```/ && !skip { fence = !fence }
    !fence && /^<!-- project-specific:start -->[[:space:]]*$/ { skip = 1; next }
    skip { if (/^<!-- project-specific:end -->[[:space:]]*$/) { skip = 0; drop = 1 } next }
    drop && /^[[:space:]]*$/ { drop = 0; next }
    { drop = 0; print }
  ' "$f" > "$tmp" && commit_rewrite "$tmp" "$f"
}

# ---------- Inject into eligible artifacts ----------

# Find insertion point in a file: after frontmatter (if any), after the first H1
# (if any), before the first H2 (if any). If none of those exist, prepend. A heading inside a ```
# fence is an example, not a heading: a block put there is invisible to every reader, and the next
# run would inject a second one.
# Returns the line number AFTER which to insert (1-based; 0 = prepend).
find_insertion_line() {
  local f="$1"
  awk '
    BEGIN { state="start"; fm_end=0; h1=0; h2=0 }
    NR == h1 + 1 && h1 && /^[[:space:]]*$/ { h1b = 1 }
    state != "fm" && /^[[:space:]]*```/ { fence = !fence; if (state == "start") state = "body"; next }
    fence { next }
    NR == 1 && /^---[[:space:]]*$/ { state="fm"; next }
    state == "fm" && /^---[[:space:]]*$/ { fm_end=NR; state="body"; next }
    state == "body" && /^# / && !h1 { h1=NR; next }
    state == "body" && /^## / && !h2 { h2=NR; exit }
    state == "start" && /^# / && !h1 { h1=NR; state="body"; next }
    state == "start" && /^## / && !h2 { h2=NR; exit }
    END {
      if (h2 > 0) print h2 - 1
      else if (h1 > 0) print h1 + h1b
      else if (fm_end > 0) print fm_end
      else print 0
    }
  ' "$f"
}

inject_block() {
  local f="$1"
  local insert_after="$2"
  local block="$3"
  local tmp
  tmp=$(mktemp "${TMPDIR:-/tmp}/anchor-inject.XXXXXX")
  # THE BLANK LINE GOES AFTER THE BLOCK, NOT BEFORE IT — and this one line is why the whole
  # programme's headline metric could not move off zero.
  #
  # Every reader of a deployed artifact strips the anchor to recover "the pack-derived
  # content": study-existing.sh stripped_target(), merge-decide.py split_anchors(). Both drop
  # the single blank line that FOLLOWS the `:end -->` marker, because that is the shape
  # compose_override() writes. This function wrote the blank BEFORE the `:start -->` marker
  # and none after, so the strip left one extra blank line in every single artifact and NO
  # anchored file could ever compare equal to its pack source. MEASURED across two live repos:
  # byte-for-byte currency 0 → 0 over 207 pack commands+agents after 154 files were rewritten
  # from current pack source — `.claude/agents/websocket-engineer.md` stripped was 190 lines
  # against a 189-line pack and the complete unified diff was `@@ -9,0 +10 @@` / `+`. A fully
  # successful run reported as total failure.
  #
  # No blank is ever added before the block, for the same reason. Fixture: scripts/test-anchor-citations.sh § 8.
  if [[ "$insert_after" -eq 0 ]]; then
    {
      printf '%s\n\n' "$block"
      cat "$f"
    } > "$tmp"
  else
    {
      head -n "$insert_after" "$f"
      printf '%s\n\n' "$block"
      tail -n +$((insert_after + 1)) "$f"
    } > "$tmp"
  fi
  mv "$tmp" "$f"
}

# Safety-net: scrub leftover upstream "Project-specific block" instructional
# blockquotes that contain `<extracted-from-codebase>` placeholders. These
# blockquotes are obsolete (replaced by the canonical marker block this script
# injects); some pack source files still ship them and they survive into the
# downstream project as confusing stale prose. We only scrub blockquotes that
# both reference Phase 4.6 AND contain a placeholder line — never user content.
scrub_upstream_placeholder_blockquote() {
  local f="$1"
  grep -qF '<extracted-from-codebase>' "$f" 2>/dev/null || return 0
  grep -qE '^>[[:space:]]*\*\*Project-specific block\*\*' "$f" 2>/dev/null || return 0

  local tmp
  tmp=$(mktemp "${TMPDIR:-/tmp}/anchor-scrub.XXXXXX")
  awk '
    BEGIN { in_blockquote=0; saw_marker=0 }
    /^>[[:space:]]*\*\*Project-specific block\*\*.*Phase 4\.6/ {
      in_blockquote=1; saw_marker=1; next
    }
    in_blockquote && /^>/ { next }
    in_blockquote && !/^>/ { in_blockquote=0 }
    { print }
    END { exit (saw_marker ? 0 : 0) }
  ' "$f" > "$tmp"
  mv "$tmp" "$f"
}

ts=$(date +%Y%m%d-%H%M%S)
backup_dir="$TARGET/.claude/backups/anchors-$ts"

injected=0
already=0
shortened=0
repointed=0
relev=0
corrupted=0
orphans=0
processed=0
stale=0
unanchored=0
as_shipped=0
removed=0
missing=0

_SEEN_FILES=$(mktemp "${TMPDIR:-/tmp}/anchor-seen.XXXXXX")

# A line that is not the generator's stays, wherever it is. The same line in ten or more blocks is a
# project fact standing in the wrong file: name it, so a person can move it to the profile once.
report_repeated_lines() {
  local rows
  rows=$(tr '\n' '\0' < "$_SEEN_FILES" | xargs -0 awk '
    FNR == 1 { fence = 0; inb = 0 }
    /^[[:space:]]*```/ { fence = !fence; next }
    fence { next }
    /^<!-- project-specific:start -->[[:space:]]*$/ { inb = 1; next }
    /^<!-- project-specific:end -->[[:space:]]*$/ { inb = 0; next }
    !inb || !/[A-Za-z0-9]/ || /^## Project-specific/ { next }
    /^> - \*\*(Where this applies here|Relevance UNCONFIRMED|Project facts)\*\*/ { next }
    { print }' 2>/dev/null | sort | uniq -c | sort -rn | awk '$1 >= 10 { n = $1; sub(/^ *[0-9]+ /, ""); printf "  %d blocks: %s\n", n, substr($0, 1, 110) }' || true)
  [[ -n "$rows" ]] || return 0
  echo "Hand-written lines repeated in 10 or more blocks (kept; one copy belongs in codebase-profile.md):"
  printf '%s\n' "$rows"
}

backup_once() {  # one backup per artifact per run, taken before its first write
  local bak="$backup_dir/${1#$TARGET/}"
  [[ -f "$bak" ]] && return 0
  mkdir -p "$(dirname "$bak")"
  cp "$1" "$bak"
}

echo "=== apply-anchors ==="
echo "Target:  $TARGET"
echo "Mode:    $([[ $APPLY -eq 1 ]] && echo APPLY || { [[ $CHECK -eq 1 ]] && echo check; } || { [[ $MISSING -eq 1 ]] && echo missing; } || echo dry-run)"
[[ -n "$ONLY" ]] && echo "Only:   $ONLY"
echo "Profile: $PROFILE"
[[ $CHECK -eq 0 ]] && echo "Scan:    $SCAN"
echo ""

for kind in commands agents skills rules ai-patterns; do
  [[ -n "$ONLY" && " $ONLY " != *" $kind "* ]] && continue
  tgt_dir=$(target_dir_for_kind "$kind")
  [[ -d "$tgt_dir" ]] || continue
  pack_bases=$(pack_basenames_for_kind "$kind")

  while IFS= read -r f; do
    base="${f#"$tgt_dir"/}"
    [[ "$base" == _* ]] && continue
    processed=$((processed + 1))
    printf '%s\n' "$f" >> "$_SEEN_FILES"

    # Pack-derived? (compared on the form-independent identity, so a dir-form
    # `<name>/SKILL.md` target matches the pack's `<name>.md` identity key)
    if [[ " $pack_bases " != *" $(artifact_identity "$base") "* ]]; then
      orphans=$((orphans + 1))
      continue
    fi

    # A marker set that is not one clean pair is never written to (marker_corruption above).
    corrupt=$(marker_corruption "$f")
    if [[ -n "$corrupt" ]]; then
      echo "  MARKER-CORRUPT $kind/$base  ($corrupt; left for a human, no write)"
      corrupted=$((corrupted + 1))
      [[ $CHECK -eq 1 ]] && stale=$((stale + 1))
      continue
    fi

    # Only the generator's own lines can be stale: a hand-written block, and a person's line inside a
    # generated one, are never compared and never dropped.
    if has_live_anchor "$f"; then
      [[ $MISSING -eq 1 ]] && continue
      if ! block_is_generated "$f"; then already=$((already + 1)); continue; fi

      CUR_KEEP=$(kept_facets "$f")
      if [[ -n "$CUR_KEEP" ]]; then
        echo "  HAND-KEPT ${f#$TARGET/}  (facet line(s) codebase-profile.md does not hold: ${CUR_KEEP%,} — kept; put them in the profile and the next run drops them here)"
        hand_kept=$((hand_kept + 1))
      fi
      artifact_pointer "$(artifact_identity "$base")"
      read -r n_long has_rel ptr_state n_own < <(block_state "$f")
      rel_dead=0; [[ "$has_rel" -eq 1 ]] && anchor_relevance_is_stale "$f" && rel_dead=1
      # What the relevance line should be now, looked up only when the one there says nothing true.
      rel_new=""; rel_why=""
      [[ "$rel_dead" -eq 1 ]] && rel_why="relevance line cites a file that is gone or a word that is not its subject"
      [[ "$has_rel" -eq 2 ]] && rel_why="relevance line says nothing about this project"
      if [[ "$CHECK" -eq 0 && ( "$has_rel" -ne 1 || "$rel_dead" -eq 1 ) ]]; then
        rel_new=$(artifact_relevance_line "$f")
        [[ "$has_rel" -eq 0 && -n "$rel_new" ]] && rel_why="no per-artifact line"
        if [[ -z "$rel_new" && "$n_own" -eq 0 ]]; then
          if [[ "$APPLY" -eq 1 ]]; then
            backup_once "$f"; remove_block "$f"
            printf '%s\n' "${f#$TARGET/}" >> "$backup_dir/_removed-blocks.txt"
            echo "  REMOVE  ${f#$TARGET/}  (its block said nothing about this project)"
          else
            echo "  would-REMOVE $kind/$base  (its block said nothing about this project)"
          fi
          removed=$((removed + 1))
          continue
        fi
      fi
      # Zero facets: there is no section to send a reader to, so what the block says stays.
      if [[ "$facts_resolved" -eq 0 ]]; then n_long=0; ptr_state=ok; fi

      why=""
      if [[ "$n_long" -gt 0 || "$ptr_state" == missing ]]; then
        action=SHORTEN; why="long form: $n_long line(s) that codebase-profile.md already holds"
        [[ "$n_long" -eq 0 ]] && why="no line says which profile section to read"
        [[ -n "$rel_why" ]] && why="$why; $rel_why"
      elif [[ "$ptr_state" == stale ]]; then
        action=POINTER; why="the profile sections it names are not the ones to read now"
        [[ -n "$rel_why" ]] && { action=SHORTEN; why="$why; $rel_why"; }
      elif [[ -n "$rel_why" ]]; then
        action=RELEV; why="$rel_why"
      fi

      if [[ -z "$why" ]]; then already=$((already + 1)); continue; fi
      if [[ $CHECK -eq 1 ]]; then
        echo "  STALE   $kind/$base  ($why)"
        stale=$((stale + 1))
        continue
      fi
      if [[ "$APPLY" -eq 1 ]]; then
        backup_once "$f"
        [[ -n "$rel_why" && -z "$rel_new" ]] && rel_new="-"
        if [[ "$action" == RELEV && "$rel_new" != "-" && "$has_rel" -ne 0 ]]; then
          replace_block_line "$f" relevance "$rel_new"
        elif [[ "$action" == POINTER ]]; then
          replace_block_line "$f" pointer "$POINTER"
        else
          shorten_block "$f" "$rel_new"
        fi
        echo "  $action  ${f#$TARGET/}  ($why)"
      else
        echo "  would-$action $kind/$base  ($why)"
      fi
      case "$action" in SHORTEN) shortened=$((shortened + 1)) ;; POINTER) repointed=$((repointed + 1)) ;; esac
      [[ -n "$rel_why" ]] && relev=$((relev + 1))
      continue
    fi

    if [[ $CHECK -eq 1 ]]; then unanchored=$((unanchored + 1)); continue; fi

    # The subject of this file is not in this codebase: nothing to say, so nothing is written.
    rel_new=$(artifact_relevance_line "$f")
    if [[ -z "$rel_new" ]]; then
      as_shipped=$((as_shipped + 1))
      if [[ "$APPLY" -eq 1 ]] && grep -qF '<extracted-from-codebase>' "$f" 2>/dev/null; then
        backup_once "$f"; scrub_upstream_placeholder_blockquote "$f"
      fi
      continue
    fi
    if [[ $MISSING -eq 1 ]]; then
      echo "  MISSING $kind/$base  (${rel_new#> - \*\*Where this applies here\*\* })"
      missing=$((missing + 1))
      continue
    fi

    insert_line=$(find_insertion_line "$f")

    if [[ "$APPLY" -eq 1 ]]; then
      backup_once "$f"
      artifact_pointer "$(artifact_identity "$base")"
      ANCHOR_BLOCK=$(build_block "$rel_new" "$POINTER")
      inject_block "$f" "$insert_line" "$ANCHOR_BLOCK"
      scrub_upstream_placeholder_blockquote "$f"
      echo "  INJECT  ${f#$TARGET/}  (after line $insert_line)"
    else
      echo "  would-INJECT $kind/$base  (after line $insert_line)"
    fi
    injected=$((injected + 1))
  done < <(enumerate_kind_dir "$tgt_dir")
done

if [[ $CHECK -eq 1 ]]; then
  echo ""
  echo "=== check ==="
  echo "Processed:                     $processed"
  echo "Current:                       $already"
  echo "Stale (would be rewritten):    $stale"
  echo "No block (as shipped, or new):  $unanchored"
  echo "Orphans (project-only):        $orphans"
  echo "Hand-written facets kept:      $hand_kept  (listed above; not stale)"
  if [[ "$stale" -gt 0 ]]; then
    echo "anchors: STALE — $stale artifact(s) no longer match the project; run: apply-anchors.sh $TARGET --apply"
    exit 1
  fi
  echo "anchors: current"
  exit 0
fi

if [[ $MISSING -eq 1 ]]; then
  echo "missing: $missing"
  exit 0
fi

echo ""
echo "=== summary ==="
echo "Processed:                     $processed"
echo "Injected (or would-inject):    $injected"
echo "As shipped (subject not here): $as_shipped"
echo "Empty blocks removed:          $removed"
echo "Already anchored (skipped):    $already"
echo "Long blocks shortened:         $shortened"
echo "Profile pointers refreshed:    $repointed"
echo "Relevance lines retro-fitted:  $relev"
echo "Hand-written facets kept:      $hand_kept"
echo "Marker-corrupt (left alone):   $corrupted"
echo "Orphans (project-only):        $orphans"
echo "Profile facts resolved:        $facts_resolved/5"
if [[ -n "$facts_missing" ]]; then
  echo ""
  echo "WARN: $((5 - facts_resolved)) of 5 anchor facts did not resolve: $facts_missing"
  echo "      No block can send its reader to those sections."
  echo "      Expected headings in $PROFILE (either \`## Naming\` or \`## 3. Naming\` form):"
  echo "        ## Architecture / ## Naming / ## Testing / ## Data access / ## Error handling"
  echo "      Shape reference: templates/appendices.md § Appendix D."
fi
[[ "$APPLY" -eq 1 && "$processed" -gt 0 ]] && report_repeated_lines
# Gated on `injected` alone, a SHORTEN/RELEV-only run took backups and never said where — the
# mirror of the bug above: there, a path was announced that did not exist; here, one exists and is
# never announced. Both leave a user unable to roll back. Announce whenever the directory is real.
if [[ "$APPLY" -eq 1 && -d "$backup_dir" ]]; then
  echo "Backups:                       $backup_dir/"
fi
# Only a long block needs the record of what an earlier release wrote. None is left: put it away.
if [[ "$APPLY" -eq 1 && -z "$ONLY" && -f "$MANIFEST" && "$hand_kept" -eq 0 && "$corrupted" -eq 0 && "$facts_resolved" -gt 0 ]]; then
  mkdir -p "$backup_dir/.claude"
  mv "$MANIFEST" "$backup_dir/.claude/"
fi
[[ "$APPLY" -eq 0 ]] && echo "Dry run — pass --apply to execute."

# Exit 3 — the anchor was written, and it is empty. NOT exit 1: the injection itself
# succeeded and the run should continue; this is a REPORTED shortfall, which is the whole
# difference between "anchored" meaning something and meaning nothing. Reserved for the
# unambiguous case — ZERO of five facets resolved, i.e. a block whose pointer names no section.
# A partial shortfall (1-4 resolved) warns above and still exits 0.
if [[ "$facts_resolved" -eq 0 && "$injected" -gt 0 ]]; then
  echo ""
  echo "ERR: anchor blocks were built from ZERO resolved profile facts — the round-one floor"
  echo "     names no profile section to read. Fix $PROFILE (Phase 2) and re-run."
  exit 3
fi
exit 0
