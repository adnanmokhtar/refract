#!/usr/bin/env bash
# deep-codebase-scan.sh — full codebase inventory + semantic-questions checklist.
#
# M15 covered the .claude/ + ai/ artifact layer. M16 covers the actual codebase
# (src/, app/, lib/, etc.) so /setup-project --refresh / --refine / --enhance can't
# declare success after only touching surface-level setup files.
#
# Two outputs:
#   1. Mechanical inventory written to .claude/_codebase-scan.md — file counts,
#      directory tree, suffix patterns, manifest detection, framework markers.
#   2. Semantic-questions checklist appended — questions the LLM MUST answer
#      (base classes by extender count, drift between rules and code, modules
#      visible in code but missing from ai/modules.md, etc.). Empty answers
#      fail Phase 5 audit.
#
# Usage:
#   deep-codebase-scan.sh <target-repo> [--force] [--stdout | --report=<path>]
#
# Output: <target>/.claude/_codebase-scan.md
#   --stdout        READ-ONLY mode (alias: --no-write). Report goes to stdout and NOTHING
#                   is created OR modified under <target-repo> — not the report, not
#                   `.claude/`, and not the header re-stamp on the preserve path.
#   --report=<path> Write the report to <path> instead. Must use `=`.

set -euo pipefail
command -v shasum >/dev/null 2>&1 || shasum() { if [ "${1:-}" = -a ]; then shift 2; sha256sum "$@"; else sha1sum "$@"; fi; }  # Git Bash may have no shasum
export LC_ALL=C

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <target-repo> [--force] [--stdout|--report=<path>]" >&2
  echo "       --stdout = read-only: report on stdout, nothing written under <target-repo>." >&2
  exit 2
fi

TARGET="$1"; shift || true
FORCE=0
REFRESH_MECHANICAL=0
SINK_STDOUT=0
REPORT_OVERRIDE=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --force) FORCE=1; shift ;;
    --refresh-mechanical) REFRESH_MECHANICAL=1; shift ;;
    --stdout|--no-write) SINK_STDOUT=1; shift ;;
    --report=*) REPORT_OVERRIDE="${1#*=}"; shift ;;
    --report) echo "ERR: use --report=<path> (with '='), not --report <path>" >&2; exit 2 ;;
    *) echo "unknown arg: $1" >&2; exit 2 ;;
  esac
done

[[ -d "$TARGET" ]] || { echo "ERR: target not found: $TARGET" >&2; exit 1; }

REPORT_PATH="$TARGET/.claude/_codebase-scan.md"

# ---------- Machine-independent header ----------
# The `Target:` line used to carry the absolute path of whoever generated the
# report. This file is PRESERVED across runs (see the idempotency guard below),
# and the preserve path never rewrote the header — so a real project shipped
# `Target: /Users/mac/Workspace/…` through six sessions on a machine where
# `/Users/mac` does not exist, and the agent reading it had no way to tell the
# report apart from one describing a different checkout.
#
# Fix, both halves:
#   1. the emitted header is repo-RELATIVE — it names the repo directory and
#      says how to resolve it, so it cannot go stale when the repo moves host,
#      user or clone path;
#   2. `restamp_header` rewrites that line on the PRESERVED path too, so an
#      existing report carrying an absolute path is corrected on the next run
#      without touching the LLM-filled body.
REPO_NAME="$(basename "$(cd "$TARGET" && pwd -P)")"
TARGET_LINE="Target: \`${REPO_NAME}/\` — repo root, i.e. the directory containing the \`.claude/\` that holds this file. Deliberately relative: this report is preserved across runs and machines."

restamp_header() {
  local file="$1" stamp tmp
  [[ -f "$file" ]] || return 0
  grep -q '^Target: ' "$file" 2>/dev/null || return 0
  # Already canonical -> no write at all, so a preserved report stays byte-stable
  # run to run. The stamp below records when the header was CORRECTED, not when
  # it was last read.
  grep -qxF "$TARGET_LINE" "$file" 2>/dev/null && return 0
  # Read-only mode: this is the script's SECOND write path into the target (it edits an
  # already-preserved report in place). Report what it would do; change nothing.
  if [[ ${SINK_STDOUT:-0} -eq 1 || -n "${REPORT_OVERRIDE:-}" ]]; then
    printf ' | header WOULD be re-stamped (read-only: not written)'
    return 0
  fi
  stamp="Header re-stamped: $(date -u +%Y-%m-%dT%H:%M:%SZ) by \`scripts/deep-codebase-scan.sh\` — body below is preserved verbatim."
  tmp="$(mktemp)" || return 0
  awk -v tgt="$TARGET_LINE" -v stamp="$stamp" '
    seen == 0 && /^Target: / { print tgt; print stamp; seen = 1; next }
    seen == 1 { if ($0 ~ /^(Header re-stamped|Last verified): /) { seen = 2; next } seen = 2 }
    { print }
  ' "$file" > "$tmp" 2>/dev/null || { rm -f "$tmp"; return 0; }
  # Never replace a good file with an empty one if awk was interrupted.
  if [[ -s "$tmp" ]] && ! cmp -s "$tmp" "$file"; then
    cat "$tmp" > "$file"
    # Emitted as a SUFFIX, not a new line: run-preflight.sh pipes this script
    # through `tail -2`, so a third line would push the "preserved" line off the
    # agent's only view of what happened.
    printf ' | header re-stamped: Target line is now repo-relative'
  fi
  rm -f "$tmp"
  return 0
}

# The header is ours to rewrite; the BODY is the agent's knowledge and is never
# touched. But a preserved body can cite an absolute home directory that no
# longer exists either (observed: `_refresh-extract.md` § 9 citing
# `/Users/mac/Workspace/...` for its V1 and V2 roots). Report it so the staleness
# is visible instead of silently authoritative — detect only, never rewrite.
warn_stale_abs_paths() {
  local file="$1" root missing=""
  [[ -f "$file" ]] || return 0
  while IFS= read -r root; do
    [[ -z "$root" ]] && continue
    [[ -d "$root" ]] && continue
    missing="$missing $root"
  done < <( { grep -oE '/(Users|home)/[A-Za-z0-9._-]+' "$file" 2>/dev/null || true; } | sort -u )
  # NAME THE LINES, NOT JUST THE PREFIX. This warning fired on every run of a live repo
  # ("cites home dir(s) absent on this machine: /Users/mac") and no step in any phase resolved
  # it, because the reader was told a directory name and left to find the citations themselves
  # in a several-hundred-line file. A warning that repeats forever and cannot be acted on
  # trains the reader to skip it. Print the file:line of each offending citation (capped), so
  # the fix is a finite edit rather than a search.
  if [[ -n "$missing" ]]; then
    printf ' | WARN preserved body cites home dir(s) absent on this machine:%s — re-verify the sections quoting them' "$missing"
    local root2 hits
    for root2 in $missing; do
      hits=$({ grep -nF "$root2" "$file" 2>/dev/null || true; } | head -4 \
             | sed 's/^\([0-9]*\):.*/:\1/' | tr -d '\n')
      [[ -n "$hits" ]] && printf ' [%s at %s%s]' "$root2" "${file##*/}" "$hits"
    done
  fi
  return 0
}

# Idempotency: if report exists with any LLM-filled section, skip overwrite
# unless --force is passed. Sections 8-15 are LLM-fill; if <8 are still <TBD>,
# preserve the existing file. (Same fix as refresh-extract-checklist.sh — the
# bug was that re-running this on every preflight wiped LLM-filled sections.)
# THE SECTIONS THIS SCRIPT PROMISES, and the exact list audit-setup.sh C2c requires. The two
# MUST stay in step: this script is C2c's only producer, and when they disagreed the result was
# an unbreakable deadlock. Gate: lint-setup-contracts.sh Rule 12.
#
# MEASURED — the deadlock, on a live 1,261-file SPA. `<TBD>` counting alone decides "is this
# file filled?", so a file whose sections are ABSENT rather than unfilled has zero `<TBD>`
# markers and scores 100% filled. This script preserved a 2,043-byte, 89-line report holding
# only §§ 1-4 (the mechanical ones it writes itself) on every run since 2026-04. C2c
# independently checked for the HEADINGS, found eight missing, and failed the run nine times.
# Every run was refused; every run preserved the file that caused the refusal; the only exit
# was `--force`, which the audit's own remediation text never mentioned. Producer and auditor
# each behaved correctly and the pair could not converge.
#
# The fix is not to weaken either side. A file missing a section is REPAIRED — the sections it
# already has are preserved byte-for-byte, and only the missing ones are appended as fillable
# `<TBD>` templates. The failure then becomes "§ 12 is <TBD>", which an LLM can answer, instead
# of "§ 12 heading is ABSENT", which only --force could clear and which took the filled
# sections with it.
LLM_SECTIONS='8. Module map — what.s actually in the code
9. Architecture pattern detected
10. Conventions visible in code
11. Patterns repeated 3+ times
12. Decisions implicit in code
13. Drift between rules and code
14. Stale references in setup
15. Recommended structural improvements'

# Print the canonical body of one LLM-fill section, heading included, to stdout.
emit_llm_section() {
  case "$1" in
    8)  cat <<'S8'

## 8. Module map — what's actually in the code (LLM must fill)

> List top-level features / bounded contexts visible in the codebase. Cite directory paths. For each: 1-line responsibility. Cross-reference with `ai/modules.md` — flag anything in code but missing from the map (and vice versa).

<TBD>
S8
    ;;
    9)  cat <<'S9'

## 9. Architecture pattern detected (LLM must fill)

> What architectural style is the code actually following (clean / hexagonal / layered / MVC / mod-mono / event-driven)? Cite the directory boundaries that prove it (e.g., `core/` imports nothing from framework lib X). Compare to `ai/architecture.md` declaration — flag drift.

<TBD>
S9
    ;;
    10) cat <<'S10'

## 10. Conventions visible in code (LLM must fill)

> Top 10 conventions visible in the code (file naming, folder structure, import style, error handling, validation, testing, logging, etc.). Cite real file paths as evidence. Compare to `ai/conventions.md` — flag rules in convention file that the code does NOT follow, AND code patterns that aren't documented.

<TBD>
S10
    ;;
    11) cat <<'S11'

## 11. Patterns repeated 3+ times (LLM must fill)

> Patterns appearing 3+ times that should be in `ai/patterns/<name>.md` but aren't. Cite file paths.

<TBD>
S11
    ;;
    12) cat <<'S12'

## 12. Decisions implicit in code (LLM must fill)

> Architectural choices visible in the code but NOT documented as ADRs. Each: 1-2 line rationale + which file shows the decision.

<TBD>
S12
    ;;
    13) cat <<'S13'

## 13. Drift between rules and code (LLM must fill)

> For each rule in `.claude/rules/*.md`, sample-check against the code. Flag rules the code violates AND rules that are too vague to enforce.

<TBD>
S13
    ;;
    14) cat <<'S14'

## 14. Stale references in setup (LLM must fill)

> References to files / classes / paths in `ai/*` and `.claude/*.md` that no longer exist in the code.

<TBD>
S14
    ;;
    15) cat <<'S15'

## 15. Recommended structural improvements (LLM must fill)

> Concrete proposals at the system level — NOT minor isolated changes. Format per item:
>
> - **What**: <one-line description>
> - **Why**: <evidence from sections 8-14>
> - **Where**: <files / modules affected>
> - **Effort**: <small/medium/large>

<TBD>
S15
    ;;
  esac
}

# Which of §§ 8-15 have no heading in $1. Prints the numbers, space-separated.
missing_llm_sections() {
  local f="$1" n out=""
  for n in 8 9 10 11 12 13 14 15; do
    grep -qE "^## $n\." "$f" 2>/dev/null || out="$out $n"
  done
  printf '%s' "${out# }"
}

# ---- the INCOMPLETE banner ---------------------------------------------------------------
#
# THE DEFECT. the sibling repo shipped `.claude/_codebase-scan.md` with its entire semantic half
# unwritten — eight sections that were the literal string `<TBD>` — and the file reads as a
# finished report to anyone who does not run the Phase 5 audit. the reference monorepo's equivalent is 303
# lines of real project content (module map naming `apps/master/src/*` on port 4000, 486
# `*.service.ts`, a measured dashboard waterfall), so this is not a design limit; it is a
# per-run gap that the artifact itself did not disclose. The header's "Phase 5 audit FAILS the
# run if…" sentence is a statement about the PROCESS. This is a statement about THIS FILE.
#
# Managed block: rewritten from the live `<TBD>` count on every run, and REMOVED the moment the
# sections are filled. It is not a substitute for filling them — it is the artifact refusing to
# look complete while it is not.
BANNER_OPEN='<!-- deep-codebase-scan:incomplete start -->'
BANNER_CLOSE='<!-- deep-codebase-scan:incomplete end -->'
# A WRITE THAT CHANGES NOTHING STILL MOVES THE MTIME, AND THE MTIME IS LOAD-BEARING.
# This file is the extraction substrate `audit-setup.sh` C2f measures the six ai/ knowledge files
# against. The banner stamper rewrote it unconditionally on the PRESERVE path — the path whose own
# message says "preserved byte-for-byte" — so every `run-preflight.sh` advanced its mtime with
# identical bytes, and all six knowledge files then read STALE against an extraction that had not
# changed. The only way to clear that is to re-derive or `touch` them, which is exactly the habit
# C2f exists to forbid (and re-deriving walks into C2n charging every replaced line as
# KNOWLEDGE_LOSS). Measured on a real Nuxt repo: 6 spurious STALE_KNOWLEDGE errors, `git diff` on
# the substrate empty.
write_if_changed() {
  local src="$1" dst="$2"
  if [[ -f "$dst" ]] && cmp -s "$src" "$dst"; then
    return 0                       # identical — preserving means not touching it
  fi
  cat "$src" > "$dst"
}

stamp_incomplete_banner() {
  local f="$1" n unfilled="" tmp
  [[ -f "$f" ]] || return 0
  for n in 8 9 10 11 12 13 14 15; do
    # a section is unfilled when its heading is followed by a bare <TBD> before the next `## `
    awk -v want="^## $n\\." '
      $0 ~ want { inb=1; next }
      inb && /^## / { exit }
      inb && /^<TBD>$/ { found=1; exit }
      END { exit found ? 0 : 1 }
    ' "$f" 2>/dev/null && unfilled="$unfilled $n"
  done
  tmp=$(mktemp "${TMPDIR:-/tmp}/scan-banner.XXXXXX")
  # drop any previous banner first, so the block never accumulates
  awk -v o="$BANNER_OPEN" -v c="$BANNER_CLOSE" '
    index($0,o) { skip=1; next }
    skip { if (index($0,c)) { skip=0; getline; if ($0 != "") print } ; next }
    { print }
  ' "$f" > "$tmp" 2>/dev/null || { rm -f "$tmp"; return 0; }
  if [[ -n "$unfilled" ]]; then
    local nfill; nfill=$(printf '%s' "$unfilled" | wc -w | tr -d ' ')
    awk -v o="$BANNER_OPEN" -v c="$BANNER_CLOSE" -v secs="${unfilled# }" -v n="$nfill" '
      NR==1 { print; print ""
              print o
              print "> ⚠ **THIS REPORT IS INCOMPLETE.** " n " of the 8 LLM-fill sections (§§ " secs ") are still the literal placeholder `<TBD>`."
              print "> The mechanical sections below are real; the semantic half — module map, architecture, conventions,"
              print "> repeated patterns, implicit decisions, rule/code drift, stale references, structural recommendations —"
              print "> has not been written. **Do not read an unfilled section as \"nothing found\".** Phase 5 `audit-setup.sh`"
              print "> C2c refuses the run until they are filled; this banner disappears by itself when they are."
              print c
              next }
      { print }
    ' "$tmp" > "$tmp.2" 2>/dev/null && write_if_changed "$tmp.2" "$f"
    rm -f "$tmp.2"
  else
    write_if_changed "$tmp" "$f"
  fi
  rm -f "$tmp"
  printf '%s' "${unfilled# }"
}

# --refresh-mechanical: regenerate sections 1-7 and keep 8-15 verbatim.
#
# Why this mode exists. Sections 1-7 are cheap and deterministic; 8-15 are expensive
# model analysis. Coupling them means a BUGFIX TO THIS SCRIPT can never reach a repo
# that already ran setup: --force would regenerate the census but destroy the analysis,
# and the preserve path keeps a census produced by the broken version forever. That is
# not hypothetical — a real Flutter repo carried a census reading "js 3, py 1, swift 5,
# md 15" for a 436-file Dart app, beside a section 9 that correctly described its
# layering and cited the CI script enforcing it. Neither existing mode could fix the
# first without losing the second.
MECH_STASH=""
if [[ "$REFRESH_MECHANICAL" -eq 1 && -f "$REPORT_PATH" ]]; then
  if grep -q '^## 8\.' "$REPORT_PATH"; then
    MECH_STASH=$(mktemp "${TMPDIR:-/tmp}/scan-llm-half.XXXXXX")
    sed -n '/^## 8\./,$p' "$REPORT_PATH" > "$MECH_STASH"
    FORCE=1
  else
    echo "WARN --refresh-mechanical: no '## 8.' marker in $REPORT_PATH; nothing to preserve, falling back to the normal path" >&2
    REFRESH_MECHANICAL=0
  fi
fi

if [[ -f "$REPORT_PATH" && "$FORCE" -eq 0 ]]; then
  # grep -c exits 1 when 0 matches; capture cleanly (see refresh-extract-checklist.sh comment).
  tbd_count=$(grep -c '^<TBD>$' "$REPORT_PATH" 2>/dev/null) || tbd_count=0
  # STRUCTURAL REPAIR BEFORE THE FILL TEST. A missing section is not a filled one, and a
  # `<TBD>` count cannot see it — see the block comment above.
  repaired_note=""
  miss="$(missing_llm_sections "$REPORT_PATH")"
  if [[ -n "$miss" ]]; then
    for n in $miss; do emit_llm_section "$n" >> "$REPORT_PATH"; done
    tbd_count=$(grep -c '^<TBD>$' "$REPORT_PATH" 2>/dev/null) || tbd_count=0
    repaired_note=" | REPAIRED: §§ $(printf '%s' "$miss" | tr ' ' ',') were ABSENT (not unfilled) and have been appended as fillable <TBD> templates; the sections already present were preserved byte-for-byte"
  fi
  if [[ "$tbd_count" -lt 8 ]]; then
    # Preserve the BODY, never the machine-specific header — see restamp_header above.
    hdr_note="$(restamp_header "$REPORT_PATH")"
    banner_secs="$(stamp_incomplete_banner "$REPORT_PATH")"
    [[ -n "$banner_secs" ]] && hdr_note="$hdr_note | INCOMPLETE: §§ $(printf '%s' "$banner_secs" | tr ' ' ',') still <TBD> — banner stamped at the top of the file so it cannot read as finished"
    stale_note="$(warn_stale_abs_paths "$REPORT_PATH")"
    # Under --stdout the caller asked for the report ON stdout; on this branch the
    # report is the PRESERVED file, so emit that and keep the notes on stderr.
    if [[ $SINK_STDOUT -eq 1 ]]; then
      echo "Codebase scan preserved (already filled): $REPORT_PATH" >&2
      echo "  ($tbd_count of 8 LLM-fill sections still <TBD>; pass --force to regenerate fresh template)${hdr_note}${stale_note}${repaired_note}" >&2
      cat "$REPORT_PATH"
      exit 0
    fi
    echo "Codebase scan preserved (already filled): $REPORT_PATH"
    echo "  ($tbd_count of 8 LLM-fill sections still <TBD>; pass --force to regenerate fresh template)${hdr_note}${stale_note}${repaired_note}"
    exit 0
  fi
fi

# ── Report sink ────────────────────────────────────────────────────────────────
# The default sink is a file INSIDE the target, so merely SCANNING a repo wrote to it —
# and the mkdir created `.claude/` in a target that had none.
REPORT="$TARGET/.claude/_codebase-scan.md"
REPORT_TMP=""
if [[ $SINK_STDOUT -eq 1 ]]; then
  REPORT_TMP=$(mktemp "${TMPDIR:-/tmp}/codebase-scan.XXXXXX")
  trap '[ -n "${REPORT_TMP:-}" ] && rm -f "$REPORT_TMP"; :' EXIT
  REPORT="$REPORT_TMP"
  REPORT_LABEL="(stdout — nothing written under $TARGET)"
else
  [[ -n "$REPORT_OVERRIDE" ]] && REPORT="$REPORT_OVERRIDE"
  mkdir -p "$(dirname "$REPORT")"
  REPORT_LABEL="$REPORT"
fi

# ---------- Helpers ----------
# ---------------------------------------------------------------------------
# SOURCE_EXTS — the single list of source-code extensions.
#
# This file used to carry three hand-maintained extension lists, and they had
# drifted apart twice over: `dart` was absent from ALL THREE, so a 436-file
# Flutter app reported no Dart anywhere; `vue` and `svelte` were in the language
# census but absent from the LOC counter, so a 339-component Vue app reported
# lines for its TypeScript only. Both failures were silent — a missing row reads
# exactly like a language the project does not use.
#
# Add a language HERE and every section that counts source picks it up. The
# census in Section 1 appends docs/config extensions to this list; nothing else
# maintains its own.
# ---------------------------------------------------------------------------
SOURCE_EXTS="ts tsx js jsx vue svelte dart py rb php java kt swift go rs cs cpp c h hpp scala ex exs erl elm hs ml lua"
DOC_CONFIG_EXTS="sh sql graphql proto md yaml yml json toml"

count_files() {
  local pattern="$1"
  find "$TARGET" -type f -name "$pattern" \
    -not -path "*/node_modules/*" \
    -not -path "*/.git/*" \
    -not -path "*/dist/*" \
    -not -path "*/build/*" \
    -not -path "*/.next/*" \
    -not -path "*/__pycache__/*" \
    -not -path "*/.venv/*" \
    -not -path "*/vendor/*" \
    -not -path "*/.claude/backups/*" \
    -not -path "*/.dart_tool/*" \
    2>/dev/null | wc -l | tr -d ' '
}

ls_dirs() {
  local maxdepth="$1"
  find "$TARGET" -mindepth 1 -maxdepth "$maxdepth" -type d \
    -not -path "*/node_modules*" \
    -not -path "*/.git*" \
    -not -path "*/dist*" \
    -not -path "*/build*" \
    -not -path "*/.next*" \
    -not -path "*/.nuxt*" \
    -not -path "*/.output*" \
    -not -path "*/.dart_tool*" \
    -not -path "*/__pycache__*" \
    -not -path "*/.venv*" \
    -not -path "*/vendor*" \
    -not -path "*/.claude/backups*" \
    2>/dev/null | sort
}

# ---------- Build report ----------
{
  printf '# Codebase deep scan — %s\n\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  printf '%s\n\n' "$TARGET_LINE"
  printf 'Generated by: scripts/deep-codebase-scan.sh\n\n'
  printf '> **MANDATORY for REFRESH / REFINE / ENHANCE.** Phase 0.0 runs this script. Phase 4.6 anchors generated content to its findings. Phase 5 audit FAILS the run if any **semantic question below is left unanswered (`<TBD>`)** — those questions require LLM judgment that the script cannot do mechanically, but Phase 4 cannot proceed without the answers.\n\n'
  printf -- '---\n\n'

  # ----- Section 1: File count by language -----
  printf '## 1. File count by language (mechanical)\n\n'
  printf '```\n'
  for ext in $SOURCE_EXTS $DOC_CONFIG_EXTS; do
    n=$(count_files "*.$ext")
    [[ "$n" -gt 0 ]] && printf '%-8s %d\n' "$ext" "$n"
  done
  printf '```\n\n'

  # ----- Section 2: Top-level directories -----
  printf '## 2. Top-level directories (depth 2)\n\n'
  printf '```\n'
  # Non-hidden first, hidden after — then cap. A flat `sort | head -40` put every
  # dot-directory ahead of real source, because "." sorts before every letter. MEASURED on a
  # live Nuxt 4 storefront: all 40 slots went to .agent/ and .claude/* and .nuxt/*, and NOT ONE
  # of components/ (22 files), composables/ (109), pages/ (19), stores/ (9), themes/ (82) or
  # utils/ (14) appeared. § 2 is the list apply-anchors.sh resolves a source root from, so the
  # anchor injector found nothing that looked like source, wrote its `<none — no top-level
  # source dir resolved on disk>` placeholder into the artifacts it generated, and the leak
  # detector then reported that placeholder as a cross-project leak. One truncation, three
  # wrong answers downstream.
  #
  # Built in a variable rather than piped into `head`: this script runs under `set -euo
  # pipefail`, and `head` closing the pipe early sends SIGPIPE to the producer, which pipefail
  # turns into a failed pipeline and set -e turns into an aborted run — mid-write, leaving a
  # report truncated at § 2 with sections 8-15 gone. Measured: it did exactly that once.
  _dirs_all="$(ls_dirs 2)"
  _dirs_visible="$(printf '%s\n' "$_dirs_all" | grep -vE '(^|/)\.[^/]' || true)"
  _dirs_hidden="$(printf '%s\n' "$_dirs_all" | grep -E '(^|/)\.[^/]' || true)"
  printf '%s\n%s\n' "$_dirs_visible" "$_dirs_hidden" \
    | grep -v '^$' | awk 'NR<=40' | sed "s|$TARGET/||"
  printf '```\n\n'

  # ----- Section 3: Manifest / config files detected -----
  printf '## 3. Manifests + framework markers\n\n'
  printf '```\n'
  for f in package.json package-lock.json pnpm-lock.yaml yarn.lock bun.lockb \
           pyproject.toml requirements.txt Pipfile poetry.lock setup.py \
           Gemfile Gemfile.lock composer.json composer.lock \
           go.mod go.sum Cargo.toml Cargo.lock \
           pom.xml build.gradle build.gradle.kts settings.gradle \
           tsconfig.json next.config.js next.config.mjs nuxt.config.ts \
           vite.config.ts vite.config.js webpack.config.js rollup.config.js \
           tailwind.config.js tailwind.config.ts postcss.config.js \
           .eslintrc.json .eslintrc.js eslint.config.js \
           jest.config.js jest.config.ts vitest.config.ts \
           playwright.config.ts cypress.config.ts \
           Dockerfile docker-compose.yml docker-compose.yaml \
           .gitignore .env.example; do
    if find "$TARGET" -maxdepth 3 -name "$f" -not -path "*/node_modules/*" -not -path "*/.git/*" 2>/dev/null | head -1 | grep -q .; then
      paths=$(find "$TARGET" -maxdepth 3 -name "$f" -not -path "*/node_modules/*" -not -path "*/.git/*" 2>/dev/null | head -3 | sed "s|$TARGET/||")
      printf '%-30s %s\n' "$f" "$paths"
    fi
  done
  printf '```\n\n'

  # ----- Section 4: Suffix patterns (file-naming convention detection) -----
  printf '## 4. Suffix patterns (file-naming conventions visible)\n\n'
  printf 'Counts files matching common architectural suffixes:\n\n'
  printf '```\n'
  for suffix in service controller repository repo entity model dto schema view module hook composable provider middleware guard interceptor handler validator factory mapper builder helper util store reducer slice action page layout component widget screen route api migration test spec; do
    for ext in ts tsx js jsx py rb go; do
      n=$(find "$TARGET" -type f -name "*.$suffix.$ext" \
        -not -path "*/node_modules/*" -not -path "*/.git/*" 2>/dev/null | wc -l | tr -d ' ')
      [[ "$n" -ge 3 ]] && printf '%-25s %d files\n' "*.$suffix.$ext" "$n"
    done
    # Dart/Flutter separates the layer with an UNDERSCORE (auth_service.dart), never a
    # dot, so the dotted pass above finds nothing on a Flutter repo however many
    # services it has. Same convention in Python and Go packages; kept to dart here
    # because those two already surface through the dotted/plain passes.
    n=$(find "$TARGET" -type f -name "*_$suffix.dart" \
      -not -path "*/.dart_tool/*" -not -path "*/build/*" -not -path "*/.git/*" 2>/dev/null | wc -l | tr -d ' ')
    [[ "$n" -ge 3 ]] && printf '%-25s %d files\n' "*_$suffix.dart" "$n"
  done
  printf '```\n\n'

  # ----- Section 5: Source LOC -----
  printf '## 5. Lines of code (excluding comments + tests)\n\n'
  printf 'Approximate (counts all lines incl. blank/comments — finer counts need cloc):\n\n'
  printf '```\n'
  # The test/spec exclusions below are anchored to $TARGET. Unanchored, `-not -path
  # "*test*"` matches the ABSOLUTE path, so a repo checked out under any directory
  # containing "test" or "spec" (~/testing/app, a CI workspace, a scratch copy)
  # silently reported 0 lines for EVERY language — no error, just an empty section.
  for ext in $SOURCE_EXTS; do
    total_lines=$(find "$TARGET" -type f -name "*.$ext" \
      -not -path "*/node_modules/*" -not -path "*/.git/*" \
      -not -path "*/dist/*" -not -path "*/build/*" \
      -not -path "*/.next/*" -not -path "*/__pycache__/*" \
      -not -path "*/.venv/*" -not -path "*/vendor/*" \
      -not -path "*/.dart_tool/*" \
      -not -path "$TARGET/*test*" -not -path "$TARGET/*spec*" \
      2>/dev/null -exec cat {} + | wc -l | tr -d ' ')
    [[ "$total_lines" -gt 0 ]] && printf '%-8s %s lines\n' "$ext" "$total_lines"
  done
  printf '```\n\n'

  # ----- Section 6: Patterns to grep (potential base classes / repeated structures) -----
  printf '## 6. Pattern grep — potential base classes (3+ extenders)\n\n'
  printf '```\n'
  # TS/JS class extenders. `|| true` keeps the pipeline alive under pipefail
  # when grep finds nothing.
  { grep -rEo "class [A-Z][A-Za-z0-9_]+ extends [A-Z][A-Za-z0-9_]+" "$TARGET" \
    --include="*.ts" --include="*.tsx" --include="*.js" --include="*.jsx" \
    --exclude-dir=node_modules --exclude-dir=.git --exclude-dir=dist --exclude-dir=build \
    2>/dev/null || true; } | sed -E 's/.*extends //' | sort | uniq -c | sort -rn | awk '$1 >= 3' | head -10
  { grep -rEo "class [A-Z][A-Za-z0-9_]+\([A-Z][A-Za-z0-9_]+" "$TARGET" \
    --include="*.py" \
    --exclude-dir=__pycache__ --exclude-dir=.venv --exclude-dir=.git \
    2>/dev/null || true; } | sed -E 's/.*\(//' | sort | uniq -c | sort -rn | awk '$1 >= 3' | head -10
  printf '```\n\n'

  # ----- Section 7: Existing .claude/+ai/ summary (cross-reference for drift detection) -----
  printf '## 7. Setup artifact summary (cross-reference)\n\n'
  printf '```\n'
  for path in CLAUDE.md AGENTS.md ai/conventions.md ai/architecture.md ai/modules.md ai/business-domain.md ai/status.md; do
    if [[ -f "$TARGET/$path" ]]; then
      printf '%-30s %d lines\n' "$path" "$(wc -l < "$TARGET/$path" | tr -d ' ')"
    fi
  done
  for kind in agents commands skills rules; do
    if [[ -d "$TARGET/.claude/$kind" ]]; then
      # Dual-form: flat `<name>.md` plus Agent Skills `<name>/SKILL.md`, else skills read 0.
      n=$({ find "$TARGET/.claude/$kind" -maxdepth 1 -name '*.md' -not -name '_*' 2>/dev/null
            find "$TARGET/.claude/$kind" -mindepth 2 -maxdepth 2 -name 'SKILL.md' -not -path "$TARGET/.claude/$kind/_*" 2>/dev/null
          } | wc -l | tr -d ' ')
      printf '%-30s %d files\n' ".claude/$kind/" "$n"
    fi
  done
  if [[ -d "$TARGET/ai/patterns" ]]; then
    n=$(find "$TARGET/ai/patterns" -maxdepth 1 -name '*.md' -not -name '_*' -not -name 'README*' 2>/dev/null | wc -l | tr -d ' ')
    printf '%-30s %d files\n' "ai/patterns/" "$n"
  fi
  if [[ -d "$TARGET/ai/decisions" ]]; then
    n=$(find "$TARGET/ai/decisions" -maxdepth 1 -name '*.md' -not -name '_*' -not -name 'README*' -not -name '_template*' 2>/dev/null | wc -l | tr -d ' ')
    printf '%-30s %d ADRs\n' "ai/decisions/" "$n"
  fi
  printf '```\n\n'

  # ----- Section 8-15: Semantic questions (LLM must answer; empty = Phase 5 fails) -----
  cat <<'PROSE'
---

## 8. Module map — what's actually in the code (LLM must fill)

> List top-level features / bounded contexts visible in the codebase. Cite directory paths. For each: 1-line responsibility. Cross-reference with `ai/modules.md` — flag anything in code but missing from the map (and vice versa).

<TBD>

## 9. Architecture pattern detected (LLM must fill)

> What architectural style is the code actually following (clean / hexagonal / layered / MVC / mod-mono / event-driven)? Cite the directory boundaries that prove it (e.g., `core/` imports nothing from framework lib X). Compare to `ai/architecture.md` declaration — flag drift.

<TBD>

## 10. Conventions visible in code (LLM must fill)

> Top 10 conventions visible in the code (file naming, folder structure, import style, error handling, validation, testing, logging, etc.). Cite real file paths as evidence. Compare to `ai/conventions.md` — flag rules in convention file that the code does NOT follow, AND code patterns that aren't documented.

<TBD>

## 11. Patterns repeated 3+ times (LLM must fill)

> Patterns appearing 3+ times that should be in `ai/patterns/<name>.md` but aren't. Examples: "every list endpoint paginates the same way", "every form uses `<schema>.parse(input)` for validation", "every service emits a domain event on success". Cite file paths.

<TBD>

## 12. Decisions implicit in code (LLM must fill)

> Architectural choices visible in the code but NOT documented as ADRs. Examples: "chose Drizzle over Prisma" (verifiable from imports), "auth via NextAuth not Clerk" (verifiable from session-handling code). Each: 1-2 line rationale + which file shows the decision. Phase 4 may propose ADRs for the most important.

<TBD>

## 13. Drift between rules and code (LLM must fill)

> For each rule in `.claude/rules/*.md`, sample-check against the code. Examples: rule says "always use parameterized queries" — does the code? rule says "no any types" — grep `: any` and report count. Flag rules the code violates AND rules that are too vague to enforce.

<TBD>

## 14. Stale references in setup (LLM must fill)

> References to files / classes / paths in `ai/*` and `.claude/*.md` that no longer exist in the code. Examples: `ai/architecture.md` cites `src/legacy/auth.ts` but it's been removed; an agent's pre-flight references a pattern file that was deleted.

<TBD>

## 15. Recommended structural improvements (LLM must fill)

> Concrete proposals at the system level — NOT minor isolated changes. Format per item:
>
> - **What**: <one-line description>
> - **Why**: <evidence from sections 8-14>
> - **Where**: <files / modules affected>
> - **Effort**: <small/medium/large>
> - **Risk**: <low/medium/high>
>
> Examples that QUALIFY as structural:
> - "Extract `services/` from `controllers/` — 4 controllers contain inline business logic that should move to a service layer per architecture style declared in ai/architecture.md."
> - "Add `ai/patterns/parallel-io.md` — found 8 places where independent awaits run sequentially; document the parallel pattern + cite the project's helper at `lib/concurrent.ts`."
> - "Update `ai/conventions.md` § Naming — current rule says PascalCase but 12 files use kebab-case; either update the rule or rename the files."
>
> Examples that do NOT qualify (these are minor / isolated):
> - "Add a comment to function X."
> - "Rename one file."
> - "Update a single import."

<TBD>
PROSE

  printf '\n---\n\n'
  printf '## Phase 5 audit gates this report\n\n'
  printf 'Phase 5 (verify) FAILS the run if:\n\n'
  printf -- '- Any of sections 8-15 is left as `<TBD>`.\n'
  printf -- '- Section 15 contains < 3 structural recommendations on a non-trivial codebase (≥1000 LOC).\n'
  printf -- '- Section 15 recommendations are minor / isolated (rejected per the qualifying examples above).\n\n'
  printf 'These gates exist because the historic bug was: refresh / refine / enhance ran shallow — touched ≤5 surface files, never compared rules to code, never proposed structural changes. M16 makes that pattern impossible to ship as "complete."\n'
} > "$REPORT"

# Semantic-half fingerprint. _codebase-scan.md has two halves that mean different
# things: sections 1-7 are a mechanical census, and sections 8-15 are the analysis that
# ai/ knowledge files are actually derived from. audit-setup.sh's STALE_KNOWLEDGE check
# used the whole FILE's mtime, so regenerating the census — which provably cannot change
# what a knowledge file should say — marked every knowledge file stale and demanded a
# rewrite of content that was still correct. This sidecar moves only when the semantic
# half does, and is written idempotently so an unchanged half leaves the mtime alone.
_write_semantic_fingerprint() {
  local report="$1" dir sha tmp cur
  [[ -f "$report" ]] || return 0
  dir="$(dirname "$report")"
  grep -q '^## 8\.' "$report" || return 0
  sha=$(sed -n '/^## 8\./,$p' "$report" | shasum -a 256 2>/dev/null | cut -d' ' -f1) || return 0
  [[ -n "$sha" ]] || return 0
  tmp="$dir/_codebase-scan.semantic.sha"
  cur=$(cat "$tmp" 2>/dev/null || true)
  [[ "$cur" == "$sha" ]] && return 0   # unchanged -> do NOT touch the mtime
  printf '%s\n' "$sha" > "$tmp"
}

# --refresh-mechanical: drop the freshly templated 8-15 and restore the real ones.
if [[ -n "$MECH_STASH" && -s "$MECH_STASH" ]]; then
  _spliced=$(mktemp "${TMPDIR:-/tmp}/scan-spliced.XXXXXX")
  sed '/^## 8\./,$d' "$REPORT" > "$_spliced"
  cat "$MECH_STASH" >> "$_spliced"
  mv "$_spliced" "$REPORT"
  rm -f "$MECH_STASH"
  MECH_STASH=""
fi

[[ $SINK_STDOUT -eq 1 ]] || _write_semantic_fingerprint "$REPORT"

# --stdout: the report was buffered off-target; emit it now and leave $TARGET untouched.
# The two summary lines move to stderr so the report file stays clean — run-preflight.sh
# reads them with `| tail -2` from stdout on the DEFAULT path, which is unchanged.
if [[ -n "$REPORT_TMP" ]]; then
  cat "$REPORT_TMP"
  rm -f "$REPORT_TMP"
  REPORT_TMP=""
fi
say() { if [[ $SINK_STDOUT -eq 1 ]]; then echo "$@" >&2; else echo "$@"; fi; }
[[ $SINK_STDOUT -eq 1 ]] || stamp_incomplete_banner "$REPORT" >/dev/null
say "Codebase scan written: $REPORT_LABEL"
if [[ "$REFRESH_MECHANICAL" -eq 1 ]]; then
  say "Mechanical sections (1-7) REGENERATED; sections 8-15 preserved verbatim from the previous report."
else
  say "Mechanical sections (1-7) auto-filled. LLM must fill sections 8-15."
fi
say "INCOMPLETE until they are: an ⚠ banner is stamped at the top of the file and removes itself when the sections are written. Phase 5 C2c refuses the run until then."
exit 0
