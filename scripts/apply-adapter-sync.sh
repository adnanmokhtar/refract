#!/usr/bin/env bash
# apply-adapter-sync.sh — multi-tool deterministic adapter synchronizer.
#
# `.claude/` is the source-of-truth artifact tree. This script keeps every
# enabled adapter's NATIVE folder (.opencode/, .cursor/, .github/, …) in
# sync with `.claude/` — the same drop-in-replacement guarantee that lets a
# user close Claude Code, open OpenCode (or Cursor / Copilot), and get the
# SAME feature surface.
#
# This is the missing 4th leg of the deterministic-propagation tripod:
#
#   apply-study-decisions.sh — packs/<track>/<kind>/<name>.md → .claude/<kind>/<name>.md         (Phase 4.2)
#   apply-baseline-sync.sh   — repo-baseline/{ai,/.claude}/   → target ai/ + .claude/             (Phase 4.1)
#   apply-anchors.sh         — `## Project-specific` blocks IN pack-derived artifacts             (Phase 4.6)
#   apply-adapter-sync.sh    — .claude/<kind>/<name>.md → adapter native paths (per adapter.md)   (Phase 4.8)  ← THIS
#
# Why this exists: the agent often translates 1-2 adapters and silently skips
# the rest, leaving users with claude-only setup masquerading as multi-tool.
# This script removes LLM judgment from the deterministic part of adapter
# translation: skills, commands and agents, each in the tool's own format
# (scripts/_adapter-emit.sh). What needs a person or a model to write it (a
# rule file's scope, a hook wrapper) is reported as MISSING-AUTHOR and
# `/setup-project-adapters` finishes it.
#
# Modes:
#   - .claude/<file> exists, adapter native target missing → ADD (cp + suffix)
#   - .claude/<file> exists, adapter native target present + identical → NO-OP
#   - .claude/<file> exists, adapter native present + different → REFRESH (overwrite)
#   - Format-conversion target missing (e.g., .cursor/rules/NN-X.mdc) → MISSING-AUTHOR (report; not handled here)
#   - Files an older version wrote where the tool no longer looks → LEFTOVER (one line; never deleted)
#
# Adapter detection: an adapter is "enabled" when its native folder OR config
# file exists in target. Selecting adapters explicitly is /setup-project's job.
#
# Usage:
#   apply-adapter-sync.sh <target-repo> [--apply] [--strict] [--adapters=<list>]
#
# Flags:
#   --apply            write changes (without it: dry-run)
#   --strict           exit 1 if any MISSING-AUTHOR row found
#   --adapters=<list>  comma-separated list to force-process (default: auto-detect)
#
# Exit codes:
#   0 — clean (or successful --apply)
#   1 — target missing OR --strict tripped
#   2 — usage error

set -euo pipefail
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ${OSTYPE:-} != msys ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
export LC_ALL=C

# Resolve through the global-install symlink so SCRIPT_ROOT is the CHECKOUT, never ~/.claude.
# ~/.claude/scripts/<name> is a symlink INTO this repo, so an unresolved BASH_SOURCE makes
# dirname() report ~/.claude/scripts and every sibling asset reached for below resolves only
# if it, too, happens to have been linked. That is exactly how the merge engine went missing:
# scripts/merge-decide.py existed at HEAD, sync-to-global.sh had not been re-run since it
# landed, and $SCRIPT_ROOT/scripts/merge-decide.py pointed at a link that was never created — so
# 238 MERGE rows across two live repos degraded to "listed, not decided" and the run still
# exited 0. See CONTRIBUTING § "Scripts run from two places". Gate: lint-setup-contracts.sh Rule 10.
_ss="${BASH_SOURCE[0]}"
while [ -L "$_ss" ]; do _sd="$(cd -P "$(dirname "$_ss")" && pwd)"; _ss="$(readlink "$_ss")"; case "$_ss" in /*) ;; *) _ss="$_sd/$_ss" ;; esac; done
SCRIPT_ROOT="$(cd -P "$(dirname "$_ss")/.." && pwd)"; unset _ss _sd
# Shared emitters — the SAME file scripts/sync-to-global.sh sources. Supplies
# emit_exec_body / yaml_scalar / cmd_description / opencode_classify_command_agent /
# frontmatter_parse_error / emit_*. Two lanes, one definition per artifact
# shape: the global lane and this one used to generate the same shapes separately and
# drift (opposite OpenCode `agent:` modes for /refine-prompt; working Codex and Gemini
# generators here that this lane punted to an LLM instead of calling).
# shellcheck source=scripts/_adapter-emit.sh
. "$SCRIPT_ROOT/scripts/_adapter-emit.sh"
# Artifacts written by THIS lane trace to the project's own .claude/, not to Refract.
ADAPTER_EMIT_MARK_PREFIX="source: .claude/commands/"

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <target-repo> [--apply] [--strict] [--adapters=<list>]" >&2
  exit 2
fi

TARGET="$1"; shift
APPLY=0
STRICT=0
ADAPTERS=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --apply)       APPLY=1; shift ;;
    --strict)      STRICT=1; shift ;;
    --adapters=*)  ADAPTERS="${1#--adapters=}"; shift ;;
    *)             echo "unknown arg: $1" >&2; exit 2 ;;
  esac
done

[[ -d "$TARGET" ]] || { echo "ERR: target not found: $TARGET" >&2; exit 1; }
TARGET="$(cd "$TARGET" && pwd)"   # a relative path breaks the finds that run after a cd
[[ -d "$TARGET/.claude" ]] || { echo "ERR: $TARGET/.claude/ missing — run /setup-project first" >&2; exit 1; }

ts=$(date +%Y%m%d-%H%M%S)
backup_dir="$TARGET/.claude/backups/adapter-sync-$ts"

# ── Adapter detection ──────────────────────────────────────────────────────
# Detect which adapters are enabled in the target.
# Each tool's signature: a folder OR config file unique to that tool.
detect_adapters() {
  local detected=""
  [[ -d "$TARGET/.opencode" ]]                   && detected+=" opencode"
  [[ -d "$TARGET/.cursor"   ]] || [[ -f "$TARGET/.cursorrules" ]]  && detected+=" cursor"
  [[ -d "$TARGET/.github/agents" ]] || [[ -d "$TARGET/.github/prompts" ]] || [[ -f "$TARGET/.github/copilot-instructions.md" ]] && detected+=" copilot"
  { [[ -d "$TARGET/.clinerules" ]] || [[ -d "$TARGET/.cline" ]]; } && detected+=" cline"
  { [[ -d "$TARGET/.windsurf" ]] || [[ -d "$TARGET/.devin" ]]; }   && detected+=" windsurf"
  [[ -d "$TARGET/.continue"   ]]                 && detected+=" continue"
  [[ -f "$TARGET/.aider.conf.yml" ]] || [[ -f "$TARGET/.aiderignore" ]] && detected+=" aider"
  uses_codex "$TARGET"                           && detected+=" codex"
  [[ -f "$TARGET/GEMINI.md" ]]                   && detected+=" gemini"
  { [[ -d "$TARGET/.kimi-code" ]] || [[ -d "$TARGET/.kimi" ]]; }   && detected+=" kimi"
  [[ -d "$TARGET/.qwen" ]]                       && detected+=" qwen"
  echo "$detected" | tr -s ' ' | sed 's/^ //'
}

# Resolve which adapters to process.
if [[ -n "$ADAPTERS" ]]; then
  SELECTED_ADAPTERS=$(echo "$ADAPTERS" | tr ',' ' ')
else
  SELECTED_ADAPTERS=$(detect_adapters)
  [[ -d "$TARGET/.agents/skills" && "$SELECTED_ADAPTERS" != *codex* ]] && \
    echo "(info: .agents/skills/ is here for another tool. This repo uses Codex too? Name it once: --adapters=codex)"
fi

if [[ -z "$SELECTED_ADAPTERS" ]]; then
  echo "No adapters enabled in $TARGET (and none specified via --adapters=)."
  echo "Nothing to sync. Run /setup-project-adapters to enable adapters."
  exit 0
fi

# ── Counters ───────────────────────────────────────────────────────────────
total_added=0
total_refreshed=0
total_nooped=0
total_deferred=0
total_missing_author=0

# ── Helpers ────────────────────────────────────────────────────────────────

# Extract a real project-specific block (lines between markers, anchored).
# Matches only when markers appear on their own line — never matches prose
# mentions inside backticks like "the `<!-- project-specific:start -->` block".
# Returns block content (including markers) on stdout; empty if no real block.
extract_project_specific_block() {
  local f="$1"
  [[ -f "$f" ]] || return 0
  awk '
    /^<!-- project-specific:start -->[[:space:]]*$/ { in_block=1 }
    in_block { print }
    /^<!-- project-specific:end -->[[:space:]]*$/ && in_block { exit }
  ' "$f"
}

# strip_for_compare <file> [strip_agent] — emit a file's body with the THREE intentional,
# sync-preserved adapter additions discounted, so the drift comparison reflects only REAL
# body changes (one awk pass per side keeps the per-file fork count low on 480-file sweeps):
#   (1) the injected EXECUTE NOW preamble — command-skills carry it, the
#       .claude source does not. TWO forms exist in the ecosystem and BOTH are discounted:
#       the `<!-- EXECUTE NOW preamble ... -->` HTML-comment block (apply-
#       adapter-sync form) AND the bare `> # EXECUTE NOW` blockquote (sync-to-global /
#       LLM-authored form).
#   (2) the anchored `<!-- project-specific:start --> ... :end -->` block — sync_file
#       PRESERVES it across overwrites (extract + re-inject below), so a block in the dst
#       but not the source is an intentional per-tool addition, NOT drift.
#   (3) (only when strip_agent=1, i.e. OpenCode command targets) the load-bearing
#       frontmatter `agent:` line the .claude source never carries, AND — the reverse —
#       the Claude-only orchestrator fields (`kind:`, `pack:`, `allowed-tools:`) the
#       .claude source DOES carry but that are meaningless to OpenCode and are stripped
#       from the translated file on --apply. Both sides of the compare pass strip_agent=1
#       for OpenCode commands so a clean dst matches a source that still has those fields.
# Each is also re-injected on --apply, so without discounting them every faithfully-synced
# artifact false-flags as REFRESH forever (the C2h/C2m churn) even though --apply is
# idempotent. Anchored project-specific markers only (mirrors extract_project_specific_block)
# so a backtick mention of the marker in prose is not treated as a real block. Blank-line
# count differences vs the source are tolerated by `diff -B` at the call site.
strip_for_compare() {
  awk -v sa="${2:-0}" '
    /<!-- EXECUTE NOW preamble/                           { inpre=1; next }
    inpre && /<!-- \/EXECUTE NOW preamble -->/            { inpre=0; next }
    inpre                                                 { next }
    /^>[[:space:]]*#[[:space:]]*EXECUTE NOW[[:space:]]*$/ { inbq=1; next }
    inbq && /^>/                                          { next }
    inbq                                                  { inbq=0 }
    /^<!-- project-specific:start -->[[:space:]]*$/       { inps=1; next }
    inps && /^<!-- project-specific:end -->[[:space:]]*$/ { inps=0; next }
    inps                                                  { next }
    NR==1 && /^---[[:space:]]*$/                          { fm=1; print; next }
    fm && /^---[[:space:]]*$/                             { fm=0; print; next }
    sa==1 && fm && /^agent:[[:space:]]/                   { next }
    sa==1 && fm && /^(kind|pack|allowed-tools|disable-model-invocation):[[:space:]]/ { next }
    { print }
  ' "$1"
}

# Extract the frontmatter `agent:` line (whole line) from a file, if present.
extract_frontmatter_agent_line() {
  awk '
    NR==1 && /^---[[:space:]]*$/ { fm=1; next }
    fm && /^---[[:space:]]*$/    { exit }
    fm && /^agent:[[:space:]]/   { print; exit }
  ' "$1"
}

# Re-inject an `agent:` line into the frontmatter (immediately after the opening ---).
# No-op if the file already carries one (src already had it) or the line is empty.
reinject_frontmatter_agent_line() {
  local f="$1" line="$2"
  [[ -n "$line" ]] || return 0
  [[ -f "$f" ]] || return 0
  grep -q '^agent:' "$f" 2>/dev/null && return 0
  local tmp; tmp=$(mktemp "${TMPDIR:-/tmp}/refract.XXXXXX")
  awk -v al="$line" 'NR==1 && /^---[[:space:]]*$/ { print; print al; next } { print }' "$f" > "$tmp"
  mv "$tmp" "$f"
}

# Strip Claude-only command frontmatter fields (`kind:`, `pack:`, `allowed-tools:`,
# `disable-model-invocation:`) from a translated command file in .opencode/commands/ or
# .qwen/commands/. Neither has a field for it, and only the person types a command there;
# a SKILL keeps the flag, in every tool. OpenCode command frontmatter is `description:` +
# `agent:` (+ optional model/subtask); the orchestrator's `kind:`/`pack:` metadata and
# Claude's `allowed-tools:` are meaningless there and read as leaked Claude-isms. Stripping
# them on --apply keeps native files clean and stops the drift-compare from false-flagging a
# hand-cleaned file forever. Frontmatter block only — the markdown body is never touched.
strip_claude_command_fields() {
  local f="$1"
  [[ -f "$f" ]] || return 0
  local tmp; tmp=$(mktemp "${TMPDIR:-/tmp}/refract.XXXXXX")
  awk '
    NR==1 && /^---[[:space:]]*$/ { fm=1; print; next }
    fm && /^---[[:space:]]*$/    { fm=0; print; next }
    fm && /^(kind|pack|allowed-tools|disable-model-invocation):[[:space:]]/ { next }
    { print }
  ' "$f" > "$tmp"
  mv "$tmp" "$f"
}

# Extract just the injected EXECUTE NOW preamble so a real refresh can re-inject it
# after the body is overwritten. Handles BOTH forms (mirrors strip_for_compare): the
# `<!-- EXECUTE NOW preamble ... -->` HTML-comment block AND the bare `> # EXECUTE NOW`
# blockquote (LLM-authored kimi/cursor/opencode command-skills). Capturing only the HTML
# form silently dropped blockquote preambles on --apply REFRESH → MISSING-AUTHOR churn.
extract_injected_preamble() {
  awk '
    /<!-- EXECUTE NOW preamble/                           { inpre=1; print; next }
    inpre && /<!-- \/EXECUTE NOW preamble -->/            { print; exit }
    inpre                                                 { print; next }
    /^>[[:space:]]*#[[:space:]]*EXECUTE NOW[[:space:]]*$/ { inbq=1; print; next }
    inbq && /^>/                                          { print; next }
    inbq                                                  { exit }
  ' "$1"
}

# Re-inject a captured EXECUTE NOW preamble after the frontmatter, before the body.
# No-op if the file already carries one (src may already include it) or block is empty.
reinject_injected_preamble() {
  local f="$1" pre_file="$2"
  [[ -s "$pre_file" ]] || return 0
  [[ -f "$f" ]] || return 0
  grep -q "<!-- EXECUTE NOW preamble" "$f" 2>/dev/null && return 0
  grep -qE '^>[[:space:]]*#[[:space:]]*EXECUTE NOW' "$f" 2>/dev/null && return 0
  local tmp; tmp=$(mktemp "${TMPDIR:-/tmp}/refract.XXXXXX")
  awk -v pf="$pre_file" '
    function emit(   line) { print ""; while ((getline line < pf) > 0) print line; close(pf) }
    BEGIN { state="start"; done=0 }
    NR==1 && /^---[[:space:]]*$/        { state="fm"; print; next }
    state=="fm" && /^---[[:space:]]*$/  { state="body"; print; emit(); done=1; next }
    state=="fm"                          { print; next }
    state=="start"                       { emit(); done=1; state="body"; print; next }
    { print }
  ' "$f" > "$tmp"
  mv "$tmp" "$f"
}

# Re-inject a project-specific block into a file at the canonical insertion
# point: after frontmatter (if any), after first H1, before first H2.
# If the file already has a real block (e.g. caller used a fresh src that
# already carries one), this is a no-op to avoid double-injection.
# Block is passed via temp file (awk -v cannot accept newlines in values).
reinject_project_specific_block() {
  local f="$1" block_file="$2"
  [[ -f "$block_file" ]] || return 0
  [[ -s "$block_file" ]] || return 0
  [[ -f "$f" ]] || return 0
  # Skip if the destination already carries a real (anchored) block.
  if grep -qE '^<!-- project-specific:start -->[[:space:]]*$' "$f" 2>/dev/null; then
    return 0
  fi
  local tmp; tmp=$(mktemp "${TMPDIR:-/tmp}/refract.XXXXXX")
  awk -v bf="$block_file" '
    function emit_block(   line) {
      print ""
      while ((getline line < bf) > 0) print line
      close(bf)
      print ""
    }
    BEGIN { state="start"; injected=0 }
    NR == 1 && /^---[[:space:]]*$/ { state="fm"; print; next }
    state == "fm" && /^---[[:space:]]*$/ { state="body"; print; next }
    state == "body" && /^# / && !h1 { h1=1; print; next }
    state == "body" && /^## / && !injected { emit_block(); injected=1 }
    state == "start" && /^# / && !h1 { h1=1; state="body"; print; next }
    state == "start" && /^## / && !injected { emit_block(); injected=1 }
    { print }
    END { if (!injected) emit_block() }
  ' "$f" > "$tmp"
  mv "$tmp" "$f"
}

# A copy sits in another folder than its source, so a relative link to a page that is not copied
# (`../templates/`, `../rules/`, `../lenses/`, …) reaches nothing. Point it at `.claude/` from where
# the copy is. Links between commands, agents and skills stay: every tool folder holds those.
retarget_claude_links() {  # $1 = composed file, $2 = its destination
  local rel="${2#"$TARGET"/}" up="" i depth
  depth=$(printf '%s' "$rel" | tr -cd '/' | wc -c | tr -d ' ')
  for (( i = 0; i < depth; i++ )); do up="$up../"; done
  grep -qE '\]\((\.\./)+(templates|rules|lenses|hooks|scripts|codebase-profile\.md)' "$1" 2>/dev/null || return 0
  UP="$up" perl -i -pe 's{\]\((?:\.\./)+(templates/|rules/|lenses/|hooks/|scripts/|codebase-profile\.md)}{]($ENV{UP}.claude/$1}g' "$1"
}

# The pages beside a SKILL.md travel with it: it opens them by a relative link. Its scripts are named
# by their `.claude/` path, so they are not copied.
sync_skill_folder() {  # $1 = .claude/skills/<name>, $2 = <tool>/skills/<name>
  local side rel
  sync_skill_file "$1/SKILL.md" "$2"
  while IFS= read -r side; do
    [[ -n "$side" ]] || continue
    rel="${side#"$1"/}"
    [[ "$rel" == SKILL.md ]] || sync_file "$side" "$2/$rel"
  done < <(cd "$1" && find "$1" -type f -name '*.md' -not -path '*/evals/*' -not -path '*/tests/*' | sort)
}

sync_skill_file() {  # $1 = the source file, $2 = <tool>/skills/<name>
  if [[ "$2" == "$TARGET/.agents/"* ]]; then
    sync_generated emit_shared_skill "$2/SKILL.md" "$1"
    sync_codex_policy "$1" "$2"
    has_field "$1" name || report_missing_author "skill-name" "$(rel_to_target "$2")/SKILL.md" "the source has no 'name:', which the Agent Skills format requires; add it to $(rel_to_target "$1")"
  else
    sync_file "$1" "$2/SKILL.md"
  fi
}

# Every skill, in both forms (skills/<name>/SKILL.md and skills/<name>.md).
sync_skills() {  # $1 = the tool's skills folder
  local dir f
  for dir in "$TARGET"/.claude/skills/*/; do
    [[ -f "$dir/SKILL.md" ]] || continue
    sync_skill_folder "${dir%/}" "$1/$(basename "$dir")"
  done
  for f in "$TARGET"/.claude/skills/*.md; do
    [[ -f "$f" ]] || continue
    sync_skill_file "$f" "$1/$(basename "$f" .md)"
  done
}

# Every command as a skill. One whose name is a skill's too is left out: the skill owns the folder.
sync_command_skills() {  # $1 = the tool's skills folder
  local f name slug emitter=emit_command_skill dotted=""
  [[ "$1" == "$TARGET/.agents/"* ]] && emitter=emit_shared_command_skill
  for f in "$TARGET"/.claude/commands/*.md; do
    [[ -f "$f" ]] || continue
    name=$(basename "$f" .md); slug=$(skill_slug "$name")
    if command_name_collides_with_skill "$slug"; then continue; fi
    sync_generated "$emitter" "$1/$slug/SKILL.md" "$f" "$slug" ""
    if [[ "$emitter" == emit_shared_command_skill ]]; then sync_codex_policy "$f" "$1/$slug"; fi
    if [[ "$slug" != "$name" && -d "$1/$name" ]]; then dotted+="$name "; fi
  done
  [[ -z "$dotted" ]] || note_leftover "$(rel_to_target "$1")/<name with a dot>" "$(wc -w <<<"$dotted")" "the same name with a hyphen; a dot is not allowed in a skill's name"
}

# Codex, Devin (Windsurf), Kimi and Gemini read one folder: write it once, whoever asks first.
shared_skills_done=0; shared_commands_done=0
sync_shared_skills() {
  if [[ $shared_skills_done -eq 0 ]]; then shared_skills_done=1; sync_skills "$TARGET/.agents/skills"; fi
}
sync_shared_command_skills() {
  if [[ $shared_commands_done -eq 0 ]]; then shared_commands_done=1; sync_command_skills "$TARGET/.agents/skills"; fi
}

# Codex keeps person-only in agents/openai.yaml beside the skill, not in its frontmatter.
sync_codex_policy() {  # $1 = source, $2 = .agents/skills/<name>
  local file="$2/agents/openai.yaml"
  if person_only "$1"; then
    if [[ ! -f "$file" ]] || grep -qF "$CODEX_POLICY_MARK" "$file"; then
      sync_generated emit_codex_policy "$file" false
    elif ! grep -qE 'allow_implicit_invocation:[[:space:]]*false' "$file"; then
      report_missing_author "codex-policy" "$(rel_to_target "$file")" "the person's file: add 'policy: allow_implicit_invocation: false', or Codex starts a skill that only the person may start"
    fi
  elif [[ -f "$file" ]] && grep -qF "$CODEX_POLICY_MARK" "$file"; then
    sync_generated emit_codex_policy "$file" true
  fi
}

# Every agent, through one emitter.
sync_agents() {  # $1 = tool, $2 = folder, $3 = suffix
  local f name
  for f in "$TARGET"/.claude/agents/*.md; do
    [[ -f "$f" ]] || continue
    name=$(basename "$f" .md)
    case "$1" in
      opencode) sync_generated emit_opencode_agent "$TARGET/$2/$name$3" "$f" "$name" ;;
      codex)    sync_generated emit_codex_agent "$TARGET/$2/$name$3" "$f" "$name" ;;
      *)        sync_generated emit_agent_md "$TARGET/$2/$name$3" "$f" "$name" "$1" ;;
    esac
  done
}

# Copy src → dst with backup of overwritten file.
# **Preserves project-specific blocks** in dst (added 2026-05): if dst has a
# real `<!-- project-specific:start --> ... <!-- project-specific:end -->`
# block (anchored on its own line), the block is extracted before overwrite
# and re-injected into the freshly-copied src content. Single chokepoint
# that protects per-tool blocks across ALL adapters (.cursor/, .opencode/,
# .qwen/, .agents/, .github/, .clinerules/, .continue/, etc.).
sync_file() {
  local src="$1" dst="$2"
  # OpenCode command targets carry an intentional, contract-required `agent:`
  # frontmatter field that the .claude source lacks — discount + preserve it
  # (same treatment as the EXECUTE NOW preamble) so it is neither false-flagged
  # as drift nor stripped on --apply.
  local oc_cmd=0
  [[ "$dst" == *"/.opencode/commands/"* ]] && oc_cmd=1
  # Qwen command frontmatter is `description:` only (qwen/adapter.md § .qwen/commands/<name>.md),
  # so the Claude-only orchestrator fields get the SAME strip OpenCode's do — and the same
  # discount in the drift compare, or every cleaned file false-flags REFRESH forever.
  local strip_claude=$oc_cmd
  [[ "$dst" == *"/.qwen/commands/"* ]] && strip_claude=1
  if [[ ! -f "$dst" ]]; then
    if [[ $APPLY -eq 1 ]]; then
      mkdir -p "$(dirname "$dst")"
      cp "$src" "$dst"
      [[ $strip_claude -eq 1 ]] && strip_claude_command_fields "$dst"
      retarget_claude_links "$dst" "$dst"
    fi
    echo "    ADD       $(rel_to_target "$dst")"
    total_added=$((total_added + 1))
  elif diff -q -B <(strip_for_compare "$dst" "$strip_claude") <(strip_for_compare "$src" "$strip_claude") >/dev/null 2>&1; then
    # Bodies match once the injected EXECUTE NOW preamble (and, for OpenCode commands,
    # the load-bearing `agent:` field) plus blank-line noise is discounted — the dst
    # differs ONLY by intentional, contract-required additions. Not real drift.
    total_nooped=$((total_nooped + 1))
  else
    # Real body drift. Extract the project-specific block, any injected preamble, AND
    # (for OpenCode commands) the agent: field from dst BEFORE overwrite, then re-inject
    # after copying the fresh source — so a legitimate refresh never strips them.
    #
    # The result is COMPOSED first and compared with what is on disk: the compare above discounts
    # only some of the transforms, so a file a previous run wrote read as drift on every run after
    # (MEASURED: a second refresh re-copied all 223 `.opencode/` files and wrote an 11 MB backup
    # with nothing changed). A file whose composed result is byte-identical is a NO-OP, and no
    # backup is made.
    local block_tmp pre_tmp new_tmp agent_line=""
    block_tmp=$(mktemp "${TMPDIR:-/tmp}/adapter-blk.XXXXXX"); pre_tmp=$(mktemp "${TMPDIR:-/tmp}/adapter-pre.XXXXXX")
    new_tmp=$(mktemp "${TMPDIR:-/tmp}/adapter-new.XXXXXX")
    extract_project_specific_block "$dst" > "$block_tmp"
    extract_injected_preamble "$dst" > "$pre_tmp"
    [[ $oc_cmd -eq 1 ]] && agent_line=$(extract_frontmatter_agent_line "$dst")
    cp "$src" "$new_tmp"
    # Strip Claude-only orchestrator fields so the translated OpenCode command stays clean.
    [[ $strip_claude -eq 1 ]] && strip_claude_command_fields "$new_tmp"
    retarget_claude_links "$new_tmp" "$dst"
    # Re-inject extracted block + preamble + agent field (each a no-op if src already carries one OR empty).
    reinject_project_specific_block "$new_tmp" "$block_tmp"
    reinject_injected_preamble "$new_tmp" "$pre_tmp"
    [[ $oc_cmd -eq 1 ]] && reinject_frontmatter_agent_line "$new_tmp" "$agent_line"
    if cmp -s "$new_tmp" "$dst"; then
      total_nooped=$((total_nooped + 1))
    else
      if [[ $APPLY -eq 1 ]]; then
        mkdir -p "$backup_dir/$(dirname "${dst#$TARGET/}")"
        cp "$dst" "$backup_dir/${dst#$TARGET/}"
        cp "$new_tmp" "$dst"
      fi
      echo "    REFRESH   $(rel_to_target "$dst")"
      total_refreshed=$((total_refreshed + 1))
    fi
    rm -f "$block_tmp" "$pre_tmp" "$new_tmp"
  fi
}

rel_to_target() { echo "${1#$TARGET/}"; }

# Report a target as needing format-conversion (LLM authoring required).
report_missing_author() {
  local kind="$1" expected_path="$2" reason="$3"
  echo "    MISSING-AUTHOR $expected_path  ($reason)"
  total_missing_author=$((total_missing_author + 1))
}

# True when the target project ships real hooks worth translating to a native adapter
# hook config (any `.claude/hooks/*.sh`). No hooks → nothing to translate, so the
# native-hook reporting below is skipped entirely (a hookless project never false-flags).
project_has_hooks() {
  compgen -G "$TARGET/.claude/hooks/*.sh" > /dev/null 2>&1
}

# Report a full-native-hook tool's hook surface as needing LLM authoring — ONLY when the
# project ships `.claude/hooks/*.sh` AND that native surface is absent (or, for a shared
# settings file, carries no `"hooks"` block yet). Translating `.claude/hooks/*.sh` needs
# per-tool schema knowledge + a payload shim (see each adapter's § Hooks), so the CONTENT
# stays LLM-authored via /setup-project-adapters — this helper just makes the sync DRIVE
# hook coverage for EVERY native-hook tool instead of only Cursor.
#   path ending in `/`            → directory target: present when it holds ≥1 file.
#   path ending in `settings.json`→ shared config: present when it exists AND has "hooks".
#   otherwise                     → dedicated file: present when it exists.
report_hooks_missing() {
  local kind="$1" path="$2" reason="$3"
  project_has_hooks || return 0
  local full="$TARGET/$path"
  if [[ "$path" == */ ]]; then
    compgen -G "$full"'*' > /dev/null 2>&1 && return 0
  elif [[ "$path" == *settings.json ]]; then
    [[ -f "$full" ]] && grep -q '"hooks"' "$full" 2>/dev/null && return 0
  else
    [[ -f "$full" ]] && return 0
  fi
  report_missing_author "$kind" "$path" "$reason"
}

# Cursor, Copilot and Devin (Windsurf) also run the hooks in .claude/settings.json, and every source
# runs. So that file wins: the tool's own hook file is asked for only when it has no hooks.
claude_hooks_win() { grep -q '"hooks"' "$TARGET/.claude/settings.json" 2>/dev/null; }

# One WARN line for the hooks that run twice because the tool's own file ($1, or a folder) repeats them.
warn_hooks_run_twice() {  # $1 = path, $2 = hook to leave out, $3 = what to do
  local h twice=""
  claude_hooks_win && [[ -e "$TARGET/$1" ]] || return 0
  for h in "$TARGET"/.claude/hooks/*.sh; do
    [[ -f "$h" ]] || continue
    h=$(basename "$h" .sh)
    [[ "$h" == "$2" ]] && continue
    grep -qF "$h" "$TARGET/.claude/settings.json" && grep -rqF "$h" "$TARGET/$1" && twice+=" $h"
  done
  [[ -z "$twice" ]] || echo "    WARN      $1  (.claude/settings.json runs here too, so these run twice:$twice. $3)"
}

# What an older version wrote where this tool no longer looks. Never deleted: the person does that.
note_leftover() {  # $1 = old place, $2 = how many, $3 = where it is now
  [[ "$2" -gt 0 ]] && echo "    LEFTOVER  $1  ($(tr -d ' ' <<<"$2") from an older version; now: $3)"
  return 0
}

count_old() {  # $1 = old folder, $2 = prefix, $3 = suffix, $4 = kind whose names count
  local f n=0
  for f in "$TARGET/.claude/$4"/*.md; do
    [[ -f "$f" && -f "$TARGET/$1/$2$(basename "$f" .md)$3" ]] && n=$((n + 1))
  done
  echo "$n"
}

# The frontmatter of a file has this field.
has_field() { [[ -n "$(fm_value "$1" "$2")" ]]; }

# ── Per-adapter sync recipes ───────────────────────────────────────────────

# opencode_classify_command_agent lives in scripts/_adapter-emit.sh — sourced above and
# shared with the GLOBAL lane. It used to be defined here AND, differently, in
# sync-to-global.sh: this lane classified /refine-prompt `build` (it writes
# ai/prompts/<YYYYMMDD>-<slug>.md) while the global lane's hard-coded list pinned it
# `plan`, the one mode that blocks its write. One definition, so the same command cannot
# be classified two ways again.

# Write a generated artifact through sync_file, so a derived file still gets the backup,
# drift-compare and project-specific-block preservation a 1:1 copy gets. $1 = generator
# command line (evaluated), $2 = destination.
sync_generated() {  # $1 = emitter function, $2 = destination, $3.. = emitter args
  local gen="$1" dst="$2"; shift 2
  local tmp; tmp=$(mktemp "${TMPDIR:-/tmp}/refract.XXXXXX")
  if ! "$gen" "$@" > "$tmp"; then
    echo "  WARN  $gen failed for $dst — destination left as it was." >&2
    rm -f "$tmp"; return 1
  fi
  # An emitter that exits 0 having produced NOTHING used to blank the destination and report a
  # normal REFRESH. Refuse to write emptiness over content: a generator with nothing to say is a
  # bug in the generator, never an instruction to delete.
  if [[ ! -s "$tmp" ]]; then
    echo "  WARN  $gen produced no output for $dst — destination left as it was." >&2
    rm -f "$tmp"; return 1
  fi
  sync_file "$tmp" "$dst"
  rm -f "$tmp"
}

# True when a command name also names a skill in .claude/skills/. Both would write the
# SAME <adapter>/skills/<name>/SKILL.md, so the on-disk file can match only ONE source
# and the other false-flags drift forever. The skill owns the path (it is the reference
# procedure); the command keeps whatever secondary surface that adapter has.
command_name_collides_with_skill() {
  local name="$1"
  [[ -f "$TARGET/.claude/skills/$name.md" || -f "$TARGET/.claude/skills/$name/SKILL.md" ]]
}

# The project's rules. A `_`-prefixed file under rules/ is a generated report (`_unloaded.md`), not a rule.
rule_names() {
  local f
  for f in "$TARGET"/.claude/rules/*.md; do
    [[ -f "$f" ]] || continue
    case "$(basename "$f")" in _*) ;; *) basename "$f" .md ;; esac
  done
}

sync_opencode() {
  echo "  [opencode]"
  local f cdst
  sync_agents opencode .opencode/agents .md
  for f in "$TARGET"/.claude/commands/*.md; do
    [[ -f "$f" ]] || continue
    cdst="$TARGET/.opencode/commands/$(basename "$f")"
    sync_file "$f" "$cdst"
    # `agent:` frontmatter is load-bearing — without it OpenCode describes instead of executes.
    # Deterministically classify + inject it from the source (build|plan) so no LLM authoring
    # step is required. A hand-authored agent: already in the dst is preserved by sync_file's
    # extract+reinject path, so this only fills a genuinely missing field.
    if [[ $APPLY -eq 1 && -f "$cdst" ]] && ! grep -q "^agent:" "$cdst"; then
      reinject_frontmatter_agent_line "$cdst" "agent: $(opencode_classify_command_agent "$f")"
    fi
  done
  sync_skills "$TARGET/.opencode/skills"
  # opencode.json + AGENTS.md require composition (LLM-authored).
  [[ -f "$TARGET/opencode.json" ]] || report_missing_author "config" "opencode.json" "schema-valid JSON config; run /setup-project-adapters"
  [[ -f "$TARGET/AGENTS.md"      ]] || report_missing_author "agents-md" "AGENTS.md" "cross-tool composite; run /setup-project-adapters"
  # OpenCode runs no shell hooks: this plugin runs the ones .claude/settings.json lists.
  if project_has_hooks; then
    sync_file "$SCRIPT_ROOT/templates/tool-adapters/opencode/guardrails.ts" "$TARGET/.opencode/plugins/guardrails.ts"
  fi
}

sync_cursor() {
  echo "  [cursor]"
  local f name
  sync_command_skills "$TARGET/.cursor/skills"
  # A second copy of each command; the skill is the main one.
  for f in "$TARGET"/.claude/commands/*.md; do
    [[ -f "$f" ]] || continue
    sync_file "$f" "$TARGET/.cursor/commands/$(basename "$f")"
  done
  sync_agents cursor .cursor/agents .md
  note_leftover ".cursor/commands/agent-<name>.md" "$(count_old .cursor/commands agent- .md agents)" ".cursor/agents/<name>.md, called /<name>, with a fresh view"
  sync_skills "$TARGET/.cursor/skills"
  # Rules → .mdc with YAML frontmatter (format conversion — LLM required). Any name Cursor loads counts.
  while IFS= read -r name; do
    [[ -n "$name" ]] || continue
    [[ -f "$TARGET/.cursor/rules/$name.mdc" ]] || compgen -G "$TARGET/.cursor/rules/[0-9][0-9]-$name.mdc" >/dev/null || \
      report_missing_author "rule.mdc" ".cursor/rules/30-$name.mdc" ".mdc with YAML frontmatter (description, globs, alwaysApply) — needs author"
  done < <(rule_names)
  if claude_hooks_win; then
    # `ask` counts only on beforeShellExecution, and .claude/settings.json reaches Cursor as preToolUse.
    if grep -qF guard-irreversible "$TARGET/.claude/settings.json" && ! grep -qsF guard-irreversible "$TARGET/.cursor/hooks.json"; then
      report_missing_author "cursor-hooks" ".cursor/hooks.json" "only guard-irreversible, on beforeShellExecution: .claude/settings.json runs the other hooks here, but Cursor ignores its 'ask' — see cursor/adapter.md § Hooks"
    fi
    warn_hooks_run_twice .cursor/hooks.json guard-irreversible "Take them out of .cursor/hooks.json"
  else
    report_hooks_missing "cursor-hooks" ".cursor/hooks.json" "translate .claude/hooks/*.sh → Cursor hooks.json (real events + per-tool payload shim) — run /setup-project-adapters"
  fi
}

sync_copilot() {
  echo "  [copilot]"
  local f
  # Copilot takes Claude Code's agent file as it is, tool names included.
  for f in "$TARGET"/.claude/agents/*.md; do
    [[ -f "$f" ]] || continue
    sync_file "$f" "$TARGET/.github/agents/$(basename "$f" .md).agent.md"
  done
  sync_command_skills "$TARGET/.github/skills"
  sync_skills "$TARGET/.github/skills"
  note_leftover ".github/prompts/<name>.prompt.md" "$(count_old .github/prompts "" .prompt.md commands)" ".github/skills/<name>/SKILL.md, typed /<name>"
  # Repo-wide instructions composite.
  [[ -f "$TARGET/.github/copilot-instructions.md" ]] || report_missing_author "instructions" ".github/copilot-instructions.md" "composite from CLAUDE.md + rules; run /setup-project-adapters"
  # Path-scoped instructions.
  [[ -d "$TARGET/.github/instructions" ]] || report_missing_author "instructions-dir" ".github/instructions/" "per-domain instructions w/ applyTo glob; run /setup-project-adapters"
  if claude_hooks_win; then
    [[ -d "$TARGET/.github/hooks" ]] || echo "    (info: the CLI and VS Code run the hooks in .claude/settings.json; only the cloud agent needs .github/hooks/, see copilot/adapter.md § Hooks)"
    warn_hooks_run_twice .github/hooks "" "Keep .github/hooks/ only if this repo uses the cloud agent, which reads nothing else"
  else
    report_hooks_missing "copilot-hooks" ".github/hooks/" "translate .claude/hooks/*.sh → Copilot .github/hooks/*.json (per-tool payload shim) — run /setup-project-adapters"
  fi
}

sync_cline() {
  echo "  [cline]"
  local f name copy
  sync_command_skills "$TARGET/.cline/skills"
  # A second copy of each command; the skill is the main one.
  for f in "$TARGET"/.claude/commands/*.md; do
    [[ -f "$f" ]] || continue
    sync_file "$f" "$TARGET/.clinerules/workflows/$(basename "$f")"
  done
  sync_skills "$TARGET/.cline/skills"
  # Rules → .clinerules/<NN>-<name>.md; a person or a model picks the load-order number ({10..79}).
  while IFS= read -r name; do
    [[ -n "$name" ]] || continue
    copy=$(find "$TARGET/.clinerules" -maxdepth 1 -name "[1-7][0-9]-$name.md" 2>/dev/null | head -1 || true)
    if [[ -z "$copy" ]]; then
      report_missing_author "cline-rule" ".clinerules/<NN>-$name.md" "rule needs a <NN>- load-order prefix ({10..79}); keep its paths:, without them it loads in every session — run /setup-project-adapters"
    elif has_field "$TARGET/.claude/rules/$name.md" paths && ! has_field "$copy" paths; then
      report_missing_author "cline-rule-paths" "$(rel_to_target "$copy")" "it lost the paths: of .claude/rules/$name.md, so it loads in every session: copy them back"
    fi
  done < <(rule_names)
  # Composite + index files (LLM-authored).
  [[ -f "$TARGET/.clinerules/00-project.md" ]] || report_missing_author "cline-project" ".clinerules/00-project.md" "always-loaded project rules + driver-gap disclosure — run /setup-project-adapters"
  [[ -f "$TARGET/.clinerules/81-agents.md" ]]  || report_missing_author "cline-agents-index" ".clinerules/81-agents.md" "agent persona index (every agent) — run /setup-project-adapters"
  [[ -f "$TARGET/.clinerules/82-skills.md" ]]  || report_missing_author "cline-skills-index" ".clinerules/82-skills.md" "skill procedure catalog/index (PRIMARY surface is .cline/skills/) — run /setup-project-adapters"
  # One executable file per event, and each place is read by a different Cline.
  report_hooks_missing "cline-hooks" ".clinerules/hooks/PreToolUse" "VS Code: the guards of .claude/hooks/*.sh in one file per event — run /setup-project-adapters"
  report_hooks_missing "cline-cli-hooks" ".cline/hooks/PreToolUse.sh" "the CLI reads only this one: the same guards, its own payload — run /setup-project-adapters"
}

sync_windsurf() {  # now Devin Desktop
  echo "  [windsurf]"
  local name copy f old=0
  sync_shared_command_skills
  sync_shared_skills
  sync_agents windsurf .devin/agents .md
  note_leftover ".windsurf/workflows/<name>.md" "$(count_old .windsurf/workflows "" .md commands)" ".agents/skills/<name>/SKILL.md; only the JetBrains plugin still reads workflows"
  for f in rules/81-agents.md rules/82-skills.md hooks.json; do [[ -f "$TARGET/.windsurf/$f" ]] && old=$((old + 1)); done
  note_leftover ".windsurf/{rules/81-agents.md,rules/82-skills.md,hooks.json}" "$old" "Devin finds .devin/agents/ and .agents/skills/ by itself, and runs .claude/settings.json"
  # Rules → <NN>-<name>.md with a trigger: a person or a model picks it. .devin/rules/ loads as well.
  while IFS= read -r name; do
    [[ -n "$name" ]] || continue
    copy=$(find "$TARGET/.windsurf/rules" "$TARGET/.devin/rules" -maxdepth 1 \( -name "[1-7][0-9]-$name.md" -o -name "$name.md" \) 2>/dev/null | head -1 || true)
    if [[ -z "$copy" ]]; then
      report_missing_author "windsurf-rule" ".windsurf/rules/<NN>-$name.md" "rule needs trigger: (glob with globs, always_on, model_decision or manual) — run /setup-project-adapters"
    elif ! has_field "$copy" trigger; then
      report_missing_author "windsurf-rule-trigger" "$(rel_to_target "$copy")" "it has no trigger: (activation_mode is not read any more): glob with globs, always_on, model_decision or manual"
    fi
  done < <(rule_names)
  if claude_hooks_win; then
    warn_hooks_run_twice .devin/hooks.v1.json "" "Take them out of .devin/hooks.v1.json"
  else
    report_hooks_missing "windsurf-hooks" ".devin/hooks.v1.json" "translate .claude/hooks/*.sh → Devin hooks (per-tool payload shim) — run /setup-project-adapters"
  fi
}

sync_continue() {
  echo "  [continue]"
  local f name ctgt skill_dir
  # Command prompts → .continue/prompts/<name>.md WITH `invokable: true` + name/description
  # frontmatter (format conversion — raw copy lacks the frontmatter Continue needs to invoke it).
  for f in "$TARGET"/.claude/commands/*.md; do
    [[ -f "$f" ]] || continue
    name=$(basename "$f" .md)
    ctgt=""
    [[ -f "$TARGET/.continue/prompts/$name.md" ]] && ctgt="$TARGET/.continue/prompts/$name.md"
    [[ -z "$ctgt" && -f "$TARGET/.continue/prompts/$name.prompt.md" ]] && ctgt="$TARGET/.continue/prompts/$name.prompt.md"
    if [[ -n "$ctgt" ]]; then
      grep -q "invokable:" "$ctgt" || report_missing_author "continue-prompt-frontmatter" ".continue/prompts/$name.md" "add 'invokable: true' + name/description frontmatter — run /setup-project-adapters"
    else
      report_missing_author "continue-prompt" ".continue/prompts/$name.md" "command→prompt with 'invokable: true' frontmatter — run /setup-project-adapters"
    fi
  done
  # Agents → agent-<name>.md prompts (LLM-authored).
  for f in "$TARGET"/.claude/agents/*.md; do
    [[ -f "$f" ]] || continue
    name=$(basename "$f" .md)
    [[ -f "$TARGET/.continue/prompts/agent-$name.md" ]] || report_missing_author "continue-agent-prompt" ".continue/prompts/agent-$name.md" "agent→prompt — run /setup-project-adapters"
  done
  # Skills → skill-<name>.md prompts (LLM-authored).
  for skill_dir in "$TARGET"/.claude/skills/*/; do
    [[ -d "$skill_dir" ]] || continue
    name=$(basename "$skill_dir")
    [[ -f "$skill_dir/SKILL.md" ]] || continue
    [[ -f "$TARGET/.continue/prompts/skill-$name.md" ]] || report_missing_author "continue-skill-prompt" ".continue/prompts/skill-$name.md" "skill→prompt — run /setup-project-adapters"
  done
  # Rules → .continue/rules/<name>.md. Its scope is what counts (globs / alwaysApply); the docs ask for
  # `name:` only in a YAML rule, and we write it so that the rule has a name in the list.
  while IFS= read -r name; do
    [[ -n "$name" ]] || continue
    if [[ ! -f "$TARGET/.continue/rules/$name.md" ]]; then
      report_missing_author "continue-rule" ".continue/rules/$name.md" "rule→.continue/rules with name:, and globs: or alwaysApply: — run /setup-project-adapters"
    elif ! has_field "$TARGET/.continue/rules/$name.md" name; then
      report_missing_author "continue-rule-frontmatter" ".continue/rules/$name.md" "it loads, but has no 'name:' (our own convention) — run /setup-project-adapters"
    fi
  done < <(rule_names)
  # config.yaml + .continueignore composites (LLM-authored).
  [[ -f "$TARGET/.continue/config.yaml" ]] || report_missing_author "config" ".continue/config.yaml" "YAML schema (models/rules/docs); run /setup-project-adapters"
  [[ -f "$TARGET/.continueignore" ]]       || report_missing_author "continueignore" ".continueignore" "sensitive-file fallback (.env*, *.lock, migrations dirs) — run /setup-project-adapters"
}

sync_aider() {
  echo "  [aider]"
  # Aider has no native skills/commands/agents — single config + CONVENTIONS.md.
  if [[ ! -f "$TARGET/.aider.conf.yml" ]]; then
    report_missing_author "config" ".aider.conf.yml" "YAML schema, with git-commit-verify: true; run /setup-project-adapters"
  elif ! grep -qE '^[[:space:]]*git-commit-verify:[[:space:]]*true' "$TARGET/.aider.conf.yml"; then
    report_missing_author "aider-commit-verify" ".aider.conf.yml" "add 'git-commit-verify: true': without it Aider's own commits skip every pre-commit guard"
  fi
  [[ -f "$TARGET/CONVENTIONS.md" ]]   || report_missing_author "conventions" "CONVENTIONS.md" "compact rules digest; run /setup-project-adapters"
  # Command sections fold into CONVENTIONS.md under `## User-invoked procedures`, EACH with an
  # EXECUTE NOW imperative preamble — without it "run optimize" gets described, not executed.
  if [[ -f "$TARGET/CONVENTIONS.md" ]] && ls "$TARGET"/.claude/commands/*.md >/dev/null 2>&1; then
    grep -q "## User-invoked procedures" "$TARGET/CONVENTIONS.md" || report_missing_author "aider-procedures" "CONVENTIONS.md" "add '## User-invoked procedures' section — run /setup-project-adapters"
    grep -q "EXECUTE NOW" "$TARGET/CONVENTIONS.md" || report_missing_author "aider-preamble" "CONVENTIONS.md" "command sections need EXECUTE NOW imperative preamble — run /setup-project-adapters"
  fi
}

sync_codex() {
  echo "  [codex]"
  # Codex consumes AGENTS.md + AGENTS.override.md; both are composites.
  [[ -f "$TARGET/AGENTS.md" ]]          || report_missing_author "agents-md" "AGENTS.md" "cross-tool composite; run /setup-project-adapters"
  [[ -f "$TARGET/AGENTS.override.md" ]] || echo "    (info: AGENTS.override.md is optional; only present if codex-specific rules diverge from AGENTS.md)"
  sync_shared_command_skills
  sync_shared_skills
  sync_agents codex .codex/agents .toml
  # Hooks → native .codex/hooks.json (or [hooks] in .codex/config.toml; events PreToolUse/PostToolUse/…; /hooks trust model). Format conversion.
  report_hooks_missing "codex-hooks" ".codex/hooks.json" "translate .claude/hooks/*.sh → Codex .codex/hooks.json (per-tool payload shim; user must trust via /hooks) — run /setup-project-adapters"
}

sync_gemini() {
  echo "  [gemini]"
  local f name
  [[ -f "$TARGET/GEMINI.md" ]] || report_missing_author "gemini-md" "GEMINI.md" "single-file composite; run /setup-project-adapters"
  # Commands stay TOML: only the person starts one. As a skill the model could, and Gemini has no switch.
  for f in "$TARGET"/.claude/commands/*.md; do
    [[ -f "$f" ]] || continue
    name=$(basename "$f" .md)
    sync_generated emit_gemini_toml "$TARGET/.gemini/commands/$name.toml" "$f" "$name" ""
  done
  sync_shared_skills
  sync_agents gemini .gemini/agents .md
  # Hooks → native .gemini/settings.json "hooks" block (events BeforeTool/AfterTool/…; timeouts in MS). Format conversion.
  report_hooks_missing "gemini-hooks" ".gemini/settings.json" "translate .claude/hooks/*.sh → Gemini .gemini/settings.json hooks block (ms timeouts, per-tool payload shim) — run /setup-project-adapters"
}

sync_kimi() {
  echo "  [kimi]"
  sync_shared_command_skills
  sync_shared_skills
  sync_agents kimi .kimi-code/agents .md
  if [[ -d "$TARGET/.kimi" ]]; then
    note_leftover ".kimi/" "$(find "$TARGET/.kimi" -type f | wc -l)" ".agents/skills/ and .kimi-code/agents/; only the archived Kimi CLI reads .kimi/"
  fi
  # Rules → AGENTS.md (composite — LLM-authored).
  [[ -f "$TARGET/AGENTS.md" ]] || report_missing_author "agents-md" "AGENTS.md" "cross-tool composite; run /setup-project-adapters"
}

sync_qwen() {
  echo "  [qwen]"
  local f name
  for f in "$TARGET"/.claude/commands/*.md; do
    [[ -f "$f" ]] || continue
    sync_file "$f" "$TARGET/.qwen/commands/$(basename "$f")"
  done
  sync_agents qwen .qwen/agents .md
  sync_skills "$TARGET/.qwen/skills"
  # A rule with paths: is Claude Code's format there too. The others are in AGENTS.md: a copy would load twice.
  while IFS= read -r name; do
    if [[ -n "$name" ]] && has_field "$TARGET/.claude/rules/$name.md" paths; then
      sync_file "$TARGET/.claude/rules/$name.md" "$TARGET/.qwen/rules/$name.md"
    fi
  done < <(rule_names)
  # Rules → QWEN.md (composite — LLM-authored).
  [[ -f "$TARGET/QWEN.md" ]] || report_missing_author "qwen-md" "QWEN.md" "cross-tool composite; run /setup-project-adapters"
  # Hooks → native .qwen/settings.json "hooks" block (16 events incl. hookSpecificOutput.additionalContext; richest schema). Format conversion.
  report_hooks_missing "qwen-hooks" ".qwen/settings.json" "translate .claude/hooks/*.sh → Qwen .qwen/settings.json hooks block (16 events, additionalContext supported, per-tool payload shim) — run /setup-project-adapters"
}

# ── Main loop ──────────────────────────────────────────────────────────────

echo "=== apply-adapter-sync ==="
echo "Target:           $TARGET"
echo "Mode:             $([[ $APPLY -eq 1 ]] && echo APPLY || echo dry-run)"
echo "Selected adapters: $SELECTED_ADAPTERS"
echo ""

# ── Dual-form skill collision guard ────────────────────────────────────────
# A skill present as BOTH a flat `.claude/skills/<name>.md` AND a folder
# `.claude/skills/<name>/SKILL.md` is a latent bug: every adapter's skills sync
# writes BOTH into the SAME `<adapter>/skills/<name>/SKILL.md` (folder loop then
# flat loop), so the flat copy silently wins on --apply and the other form's
# content is lost. Warn loudly — this is exactly the failure that let a stale
# visual-check body keep clobbering the correct one. Non-fatal; reconcile to ONE form.
total_dual_form=0
if [[ -d "$TARGET/.claude/skills" ]]; then
  for sd in "$TARGET"/.claude/skills/*/; do
    [[ -d "$sd" ]] || continue
    sn=$(basename "$sd")
    if [[ -f "$sd/SKILL.md" && -f "$TARGET/.claude/skills/$sn.md" ]]; then
      echo "  WARN  skill '$sn' exists in BOTH forms (.claude/skills/$sn.md + $sn/SKILL.md) — they collide on one adapter target (flat wins on --apply); reconcile to ONE form"
      total_dual_form=$((total_dual_form + 1))
    fi
  done
  if [[ $total_dual_form -gt 0 ]]; then echo ""; fi
fi

# ── Malformed-frontmatter guard ─────────────────────────────────────────────
# Frontmatter that does not PARSE is malformed, and "parses" is not the same as
# "has two fences". The old guard counted `---` fences only. It could not see the
# defect that actually shipped: a description containing an unquoted colon-space
# (`Anti-triggers (do NOT fire): a plain "implement X"`) makes YAML read the rest of
# the value as a nested mapping, so the whole block fails in every target tool while
# both fences sit there looking correct. This now runs a real parser where one exists
# and a narrower structural check where none does, and it says which ran.
#
# Two failure modes, both non-fatal (warn so the SOURCE is repaired):
#   - unterminated fence — reinject_injected_preamble loops in the frontmatter state
#     and SILENTLY DROPS the EXECUTE NOW preamble on --apply (root cause of an observed
#     kimi command-skill corruption; a historical pipeline left 24 such commands in a
#     real target);
#   - unparseable YAML — name/description are unreadable in every translated copy.
total_bad_fm=0
fm_engine="$(frontmatter_check_engine)"
FM_SHOW_MAX=10
while IFS= read -r f; do
  [[ -f "$f" ]] || continue
  fm_err="$(frontmatter_parse_error "$f")"
  if [[ -n "$fm_err" ]]; then
    total_bad_fm=$((total_bad_fm + 1))
    # Two DIFFERENT defects reach this branch and they need different fixes. Count them apart
    # so the summary can say which — see the summary line below for what happened when it
    # could not.
    case "$fm_err" in
      *'never closed'*) bad_fm_unclosed=$(( ${bad_fm_unclosed:-0} + 1 )) ;;
      *)                bad_fm_parse=$(( ${bad_fm_parse:-0} + 1 )) ;;
    esac
    if [[ $total_bad_fm -le $FM_SHOW_MAX ]]; then
      echo "  WARN  frontmatter does not parse: ${f#$TARGET/} — $fm_err"
    fi
  fi
done < <( { ls "$TARGET"/.claude/commands/*.md 2>/dev/null; find "$TARGET"/.claude/skills -name '*.md' 2>/dev/null; find "$TARGET"/.claude/agents -name '*.md' 2>/dev/null; find "$TARGET"/.claude/rules -name '*.md' 2>/dev/null; } )
if [[ $total_bad_fm -gt 0 ]]; then
  [[ $total_bad_fm -gt $FM_SHOW_MAX ]] && echo "  WARN  ... and $((total_bad_fm - FM_SHOW_MAX)) more (list capped at $FM_SHOW_MAX)"
  echo "        Every one of these is copied 1:1 into tools that parse YAML strictly (qwen commands,"
  echo "        cursor commands, copilot prompts, windsurf/cline workflows) — name/description are"
  echo "        unreadable there, and an unterminated fence also drops the EXECUTE NOW preamble on"
  echo "        --apply. Repair the SOURCE: single-quote the value. Generated artifacts are already"
  echo "        safe (the emitters quote), so this is about the 1:1 copy paths only."
  echo "        (checked with: $fm_engine)"
  [[ "$fm_engine" == "structural-fallback" ]] && echo "        NOTE: no YAML parser on this box — the structural check is NARROWER than a parse and can miss classes it does not model."
  echo ""
fi

# ── AGENTS.md discipline-enforcement block ─────────────────────────────────
# `_discipline-enforcement.md` says "`/setup-project --refresh` re-syncs it" — and nothing did.
# Nine adapters share ONE marker-bracketed block in AGENTS.md, so every improvement to it
# reached new projects only, and existing ones kept whatever they were installed with forever.
# That is the same shape as the import-graph warm: a mechanism documented as automatic, owned by
# an agent, therefore not happening. Markers make it mechanical, so it runs here.
#
# Content OUTSIDE the markers is never touched. AGENTS.md with no markers is reported, not
# guessed at: the contract places the block "after Project overview, before Architecture", and a
# script cannot see where that is.
sync_discipline_block() {
  local src="$SCRIPT_ROOT/templates/tool-adapters/_discipline-enforcement.md"
  local tgt="$TARGET/AGENTS.md"
  [[ -f "$src" ]] || return 0
  [[ -f "$tgt" ]] || return 0                     # no AGENTS.md: the per-adapter sync reports it
  if ! grep -qF '<!-- discipline-enforcement:start -->' "$tgt"; then
    report_missing_author "discipline-block" "AGENTS.md" \
      "no <!-- discipline-enforcement:start --> markers — paste the block from templates/tool-adapters/_discipline-enforcement.md after Project overview, before Architecture"
    return 0
  fi
  # THE BLOCK IS MERGED, NEVER OVERWRITTEN. MEASURED on a months-old install: replacing it whole
  # from the template brought back three commands the project had taken out of its list and two
  # lines it had deleted. It is a three-way merge against the template version the project's block
  # was copied from (exact, from both git histories); a block the project edited with no such
  # version is listed, not written. _merge-marked-block.py holds the rule.
  if ! command -v python3 >/dev/null 2>&1; then
    echo "  [shared] DEFER    AGENTS.md discipline-enforcement block — no python3 to merge it; left untouched"
    return 0
  fi
  local res status
  local args=("$src" "$tgt" "--start=<!-- discipline-enforcement:start -->"
              "--end=<!-- discipline-enforcement:end -->"
              "--ledger=$TARGET/.claude/_refresh-decisions.md" "--key=AGENTS.md/discipline-enforcement")
  [[ $APPLY -eq 1 && -d "$TARGET/.claude" ]] || args=("${args[@]:0:4}")
  [[ $APPLY -eq 1 ]] && args+=("--apply")
  res=$(python3 "$SCRIPT_ROOT/scripts/_merge-marked-block.py" "${args[@]}") || {
    echo "  [shared] WARN     AGENTS.md discipline-enforcement block — the merge failed; left untouched"
    return 0
  }
  status=$(printf '%s\n' "$res" | head -1)
  local dry=""; [[ $APPLY -eq 0 ]] && dry=" (dry-run)"
  case "$status" in
    NO-OP*)
      echo "  [shared] NO-OP    AGENTS.md discipline-enforcement block"
      total_nooped=$((total_nooped + 1)) ;;
    REFRESH*)
      echo "  [shared] REFRESH  AGENTS.md discipline-enforcement block — merged with the project's edits$dry"
      total_refreshed=$((total_refreshed + 1)) ;;
    DEFER*)
      echo "  [shared] DEFER    AGENTS.md discipline-enforcement block — ${status#DEFER }; left untouched, listed"
      total_deferred=$((total_deferred + 1)) ;;
    *)
      echo "  [shared] NO-OP    AGENTS.md discipline-enforcement block ($status)" ;;
  esac
  printf '%s\n' "$res" | sed -n '2,$p' | sed 's/^/           /'
}
sync_discipline_block

for adapter in $SELECTED_ADAPTERS; do
  case "$adapter" in
    opencode) sync_opencode ;;
    cursor)   sync_cursor   ;;
    copilot)  sync_copilot  ;;
    cline)    sync_cline    ;;
    windsurf) sync_windsurf ;;
    continue) sync_continue ;;
    aider)    sync_aider    ;;
    codex)    sync_codex    ;;
    gemini)   sync_gemini   ;;
    kimi)     sync_kimi     ;;
    qwen)     sync_qwen     ;;
    claude-code) ;; # Source of truth; no sync needed
    *) echo "  [unknown adapter: $adapter — skipping]" ;;
  esac
done

# ── Summary ────────────────────────────────────────────────────────────────
echo ""
echo "=== summary ==="
echo "ADD:                  $total_added"
echo "REFRESH (overwrite):  $total_refreshed"
echo "NO-OP:                $total_nooped"
if [[ $total_deferred -gt 0 ]]; then echo "DEFER (listed):       $total_deferred  (a block the project edited with no exact base — nothing written)"; fi
echo "MISSING-AUTHOR:       $total_missing_author  (need /setup-project-adapters for format conversions)"
if [[ $total_dual_form -gt 0 ]]; then echo "DUAL-FORM SKILLS:     $total_dual_form  (same-named flat + folder skill collide on one adapter target — reconcile to one form)"; fi
# THE SUMMARY MUST NOT NAME A CAUSE IT DID NOT MEASURE.
# MEASURED: this line read "(opening --- never closed — add the closing --- to the source)" for
# every failure, and on a live run all 11 files it counted had a perfectly closed fence — two
# `^---$` lines, at 1 and 3. The real defect was a YAML mapping-value error at line 1 column 91
# (an unquoted description containing a colon-space). Eleven readers were sent to fix something
# that was not wrong. frontmatter_parse_error() distinguishes the two cases; the summary now
# reports what it actually counted instead of hard-coding one of the two branches.
if [[ ${total_bad_fm:-0} -gt 0 ]]; then
  _fm_unclosed=${bad_fm_unclosed:-0}
  _fm_parse=${bad_fm_parse:-0}
  _fm_detail=""
  [[ $_fm_unclosed -gt 0 ]] && _fm_detail="$_fm_unclosed with an unterminated opening \`---\` (add the closing \`---\`)"
  if [[ $_fm_parse -gt 0 ]]; then
    [[ -n "$_fm_detail" ]] && _fm_detail="$_fm_detail; "
    _fm_detail="$_fm_detail$_fm_parse whose YAML does not parse — the usual cause is an unquoted value containing a colon-space (\`description: … Output: …\`); quote the value. The exact parser message is on each WARN above."
  fi
  echo "MALFORMED FRONTMATTER: $total_bad_fm  ($_fm_detail)"
  # AND IT MUST MOVE THE EXIT CODE. This block counted, named and explained the defect and then
  # returned 0, so every caller read the run as clean: a live run reported "MALFORMED
  # FRONTMATTER: 5" followed by EXIT=0, and Phase 5 C2e downgraded the related condition to a
  # WARN ("adapter coverage: 1 adapter(s) below 80%"). Five adapter artifacts were silently
  # degraded — an artifact whose YAML does not parse does not register in the tool it was
  # translated for — and no gate anywhere caught it. Exit 3, which is the framework's
  # "files DID land, and something needs a human" code (see
  # templates/phases/phase-4.0-preflight.md § Exit-code contract): the projection is on disk
  # and correct except for these N, so the orchestrator continues and reports them.
  ADAPTER_FM_RC=3
fi

if [[ $APPLY -eq 1 && ($total_added -gt 0 || $total_refreshed -gt 0) ]]; then
  echo ""
  # Only announce a backup directory that EXISTS — the guard apply-baseline-sync.sh documents.
  # Its counters include rows whose write path never creates the dir, so this printed a path that
  # was not there and a user who went to roll back found nothing. That comment says "two scripts
  # shipped that bug; both now check" — this was the one that still did not.
  if [[ -d "$backup_dir" ]]; then
    echo "Backups: $backup_dir/"
  fi
fi

if [[ $APPLY -eq 0 ]]; then
  echo ""
  echo "Dry run — pass --apply to execute."
fi

if [[ $STRICT -eq 1 && $total_missing_author -gt 0 ]]; then
  echo ""
  echo "REFUSED — --strict + $total_missing_author MISSING-AUTHOR row(s)." >&2
  exit 1
fi

if [[ "${ADAPTER_FM_RC:-0}" -eq 3 ]]; then
  echo ""
  echo "EXIT 3 — the projection landed, but $total_bad_fm artifact(s) above carry frontmatter that does"
  echo "         not parse. Those are silently degraded in the tool they were translated for."
  echo "         ORCHESTRATOR: this is NOT a stop — the files are on disk and the rest of the sync is"
  echo "         correct. Fix the named files (usually one unquoted colon-space value) and re-run."
  exit 3
fi

exit 0
