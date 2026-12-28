#!/usr/bin/env bash
# audit-adapter-coverage.sh — verify per-adapter translation coverage in a target.
#
# After /setup-project --refresh runs and chains into /setup-project-adapters
# (per M34a hard contract), this script audits the result. For each adapter
# the project enabled (detected by folder presence), it counts how many of
# the .claude/<kind>/<name>.md sources have a corresponding native file in
# the adapter's expected layout.
#
# Output:
#   <target>/.claude/_adapter-coverage-audit.md
#   — stdout under --stdout, <path> under --report=<path>
# Stderr summary.
#
# Coverage thresholds:
#   ≥95%   ok
#   ≥80%   warn (some artifacts didn't translate)
#   <80%   err  (significant drift — adapter is stale)
#
# Two verdicts are not percentages, and both exist so a row cannot read as coverage it does not
# have. `skip` = nothing of that kind exists to translate. `anchor` = the tool was never selected
# as a full adapter, so the only gradeable thing is the cross-tool anchor this repo writes anyway
# (AGENTS.md, GEMINI.md); grading its whole native surface would report ~1% for files nobody asked
# for, and reporting `ok | 1/1 (100%)` would sit beside a real `249/249 (100%)` and read as fully
# translated. Same measurement either way — the word is what changes.
#
# Usage:
#   audit-adapter-coverage.sh <target> [--strict] [--stdout | --report=<path>]
#
# Flags:
#   --strict        exit 1 if any adapter is under threshold.
#   --stdout        READ-ONLY mode (alias: --no-write). Report goes to stdout and NOTHING
#                   is created under <target> — not the report, not `.claude/`. The only
#                   way to audit a repo you are not permitted to modify.
#   --report=<path> Write the report to <path> instead. Must use `=`.
#
# Exit codes:
#   0 — clean (or warn-only)
#   1 — --strict + at least one adapter under threshold
#   2 — usage error

set -euo pipefail
export LC_ALL=C

# Symlink-resolved: ~/.claude/scripts/<name> links into this repo (see CONTRIBUTING
# § "Scripts run from two places"). Gate: lint-setup-contracts.sh Rule 10.
_ss="${BASH_SOURCE[0]}"
while [ -L "$_ss" ]; do _sd="$(cd -P "$(dirname "$_ss")" && pwd)"; _ss="$(readlink "$_ss")"; case "$_ss" in /*) ;; *) _ss="$_sd/$_ss" ;; esac; done
SCRIPT_ROOT="$(cd -P "$(dirname "$_ss")/.." && pwd)"; unset _ss _sd
# frontmatter_parse_error / fm_value / skill_slug / uses_codex: the producer (apply-adapter-sync.sh)
# runs the same code, so the two cannot disagree about what parses or what a file is called.
# shellcheck source=scripts/_adapter-emit.sh
. "$SCRIPT_ROOT/scripts/_adapter-emit.sh"

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <target-repo> [--strict] [--stdout|--report=<path>]" >&2
  echo "       --stdout = read-only: report on stdout, nothing written under <target-repo>." >&2
  exit 2
fi

TARGET="$1"; shift
STRICT=0
SINK_STDOUT=0
REPORT_OVERRIDE=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --strict) STRICT=1; shift ;;
    --stdout|--no-write) SINK_STDOUT=1; shift ;;
    --report=*) REPORT_OVERRIDE="${1#*=}"; shift ;;
    # The catch-all below SWALLOWS unknown args. Left alone, `--report /tmp/x` would be
    # silently dropped and the report would land in the target anyway — the exact
    # silent-write this flag exists to prevent. Refuse the space form explicitly.
    --report) echo "ERR: use --report=<path> (with '='), not --report <path>" >&2; exit 2 ;;
    *) shift ;;
  esac
done

[[ -d "$TARGET" ]] || { echo "ERR: target not found: $TARGET" >&2; exit 2; }

# ── Report sink ────────────────────────────────────────────────────────────
# The default sink is a file INSIDE the target, which made merely RUNNING this audit a
# write to the audited repo. Observed 2026-08-22: this script regenerated its report
# inside a declared read-only target purely because someone ran it to verify a fix — the
# verification WAS the write, and the regenerated verdict table even flipped an adapter
# from `ok 4/4` to `err 140/205`. --stdout / --report= remove every write under $TARGET,
# `.claude/` included — the mkdir below creates it in a repo that has none.
REPORT="$TARGET/.claude/_adapter-coverage-audit.md"
REPORT_TMP=""
if [[ $SINK_STDOUT -eq 1 ]]; then
  REPORT_TMP=$(mktemp "${TMPDIR:-/tmp}/adapter-coverage-audit.XXXXXX")
  trap '[ -n "${REPORT_TMP:-}" ] && rm -f "$REPORT_TMP"; :' EXIT
  REPORT="$REPORT_TMP"
  REPORT_LABEL="(stdout — nothing written under $TARGET)"
else
  [[ -n "$REPORT_OVERRIDE" ]] && REPORT="$REPORT_OVERRIDE"
  mkdir -p "$(dirname "$REPORT")"
  REPORT_LABEL="$REPORT"
fi

# List artifact NAMES (no extension, no form) per kind. Dual-form: a flat `<name>.md` and
# an Agent Skills `<name>/SKILL.md` both reduce to `<name>`, which is exactly the token every
# adapter target path is built from. Missing the dir-form branch is a silent FALSE-GREEN:
# SRC_SKILLS collapses to 0, skills drop out of `expected`, and every adapter grades ~100%
# while zero skills were actually translated.
list_basenames_kind() {
  local kind="$1"
  [[ -d "$TARGET/.claude/$kind" ]] || return 0
  { find "$TARGET/.claude/$kind" -maxdepth 1 -name '*.md' -not -name '_*' 2>/dev/null \
      | xargs -I {} basename {} .md 2>/dev/null
    find "$TARGET/.claude/$kind" -mindepth 2 -maxdepth 2 -name 'SKILL.md' \
      -exec sh -c 'for p; do n=$(basename "$(dirname "$p")"); case $n in _*) ;; *) echo "$n" ;; esac; done' _ {} + 2>/dev/null
  } | sort -u
}

# Count source artifacts in .claude/. Defined in terms of list_basenames_kind so `expected`
# can never drift from the number of items actually graded below (one loop iteration each).
# Guard the missing-dir case: under `set -euo pipefail`, `find <missing> | …` exits non-zero
# and aborts the command substitution before the report is ever written. A project may
# legitimately ship without one kind (e.g. no rules/), so treat a missing dir as 0, not fatal.
count_source_kind() {
  list_basenames_kind "$1" | wc -l | tr -d ' '
}
SRC_COMMANDS=$(count_source_kind commands)
SRC_AGENTS=$(count_source_kind agents)
SRC_SKILLS=$(count_source_kind skills)
SRC_RULES=$(count_source_kind rules)

# How many commands have their skill in this folder. A skill's name takes no dot: skill_slug, as the sync.
command_skills_in() {  # $1 = the tool's skills folder
  local b n=0
  while IFS= read -r b; do
    [[ -f "$TARGET/$1/$(skill_slug "$b")/SKILL.md" ]] && n=$((n + 1))
  done < <(list_basenames_kind commands)
  echo "$n"
}
# How many sources of one kind have their file.
files_in() {  # $1 = kind, $2 = folder, $3 = suffix
  local b n=0
  while IFS= read -r b; do
    [[ -f "$TARGET/$2/$b$3" ]] && n=$((n + 1))
  done < <(list_basenames_kind "$1")
  echo "$n"
}

# Per-adapter coverage check
declare -a SUMMARY_ROWS  # one line per adapter: "verdict|adapter|details"

# ---------- cursor ----------
audit_cursor() {
  [[ -d "$TARGET/.cursor" ]] || return 1
  local hits=0 expected=$((SRC_COMMANDS + SRC_AGENTS + SRC_SKILLS + SRC_RULES))
  # The skill is graded, not the second copy in .cursor/commands/, which is always written: counting
  # either would let a missing skill grade ok while Cursor's picker never shows the command (#6).
  hits=$(( $(command_skills_in .cursor/skills) + $(files_in agents .cursor/agents .md) ))
  while IFS= read -r b; do
    [[ -f "$TARGET/.cursor/skills/$b/SKILL.md" || -f "$TARGET/.cursor/skills/$b.md" ]] && hits=$((hits + 1))
  done < <(list_basenames_kind skills)
  while IFS= read -r b; do
    # Cursor rules use the documented numeric-prefix ordering convention
    # (.cursor/rules/<NN>-<name>.mdc — see tool-adapters/cursor/adapter.md § Rules);
    # accept both the prefixed and bare forms so the audit doesn't false-flag a correct sync.
    { [[ -f "$TARGET/.cursor/rules/$b.mdc" ]] || compgen -G "$TARGET/.cursor/rules/[0-9]*-$b.mdc" >/dev/null; } && hits=$((hits + 1))
  done < <(list_basenames_kind rules)
  echo "$hits|$expected"
}

# An .opencode/agents/<name>.md counts toward coverage ONLY if OpenCode reads it as we mean it:
# `mode:` declared (else it is not a subagent), `model:` with its provider, no V1 `tools:` (it
# restricts nothing), and `permissions` (V2) with `permission` (V1) when the source names its tools.
# A file that merely EXISTS but is off-contract loaded BROKEN in the field, so it must not score.
opencode_agent_frontmatter_ok() {  # $1 = the file, $2 = its source
  local f="$1"
  [[ -f "$f" ]] || return 1
  [[ -n "$(fm_value "$f" mode)" && -z "$(fm_value "$f" tools)" ]] || return 1
  case "$(fm_value "$f" model)" in ''|*/*) ;; *) return 1 ;; esac
  if [[ -n "$(fm_value "$2" tools)" ]]; then
    grep -q '^permissions:' "$f" && grep -q '^permission:' "$f" || return 1
  fi
  return 0
}

# ---------- opencode ----------
audit_opencode() {
  [[ -d "$TARGET/.opencode" || -f "$TARGET/opencode.json" ]] || return 1
  local hits=0 expected=$((SRC_COMMANDS + SRC_AGENTS + SRC_SKILLS))
  while IFS= read -r b; do
    # The `agent:` frontmatter is load-bearing — without it OpenCode routes the command to a no-tool
    # mode and it DESCRIBES instead of EXECUTES. A command file that lacks it is not a real hit, so
    # require BOTH presence AND an `agent:` line (any value, mirroring apply-adapter-sync.sh tolerance).
    [[ -f "$TARGET/.opencode/commands/$b.md" ]] && grep -q "^agent:" "$TARGET/.opencode/commands/$b.md" 2>/dev/null && hits=$((hits + 1))
  done < <(list_basenames_kind commands)
  while IFS= read -r b; do
    # Presence is necessary but NOT sufficient — the frontmatter must be contract-valid
    # (permissions + mode + provider-form model), else the agent loads broken in OpenCode.
    opencode_agent_frontmatter_ok "$TARGET/.opencode/agents/$b.md" "$TARGET/.claude/agents/$b.md" && hits=$((hits + 1))
  done < <(list_basenames_kind agents)
  while IFS= read -r b; do
    [[ -f "$TARGET/.opencode/skills/$b/SKILL.md" ]] && hits=$((hits + 1))
  done < <(list_basenames_kind skills)
  echo "$hits|$expected"
}

# ---------- copilot ----------
audit_copilot() {
  [[ -d "$TARGET/.github/prompts" || -d "$TARGET/.github/skills" || -d "$TARGET/.github/agents" || -d "$TARGET/.github/instructions" ]] || return 1
  local hits=0 expected=$((SRC_COMMANDS + SRC_AGENTS + SRC_SKILLS + SRC_RULES))
  hits=$(( $(command_skills_in .github/skills) + $(files_in skills .github/skills /SKILL.md) + $(files_in agents .github/agents .agent.md) ))
  while IFS= read -r b; do
    [[ -f "$TARGET/.github/instructions/$b.instructions.md" ]] && hits=$((hits + 1))
  done < <(list_basenames_kind rules)
  echo "$hits|$expected"
}

# ---------- cline ----------
audit_cline() {
  [[ -d "$TARGET/.clinerules" || -d "$TARGET/.cline" ]] || return 1
  local hits=0 expected=$((SRC_COMMANDS + SRC_RULES + SRC_SKILLS))
  # The skill is graded, not the second copy in .clinerules/workflows/, which is always written.
  hits=$(command_skills_in .cline/skills)
  while IFS= read -r b; do
    [[ -f "$TARGET/.cline/skills/$b/SKILL.md" || -f "$TARGET/.cline/skills/$b.md" ]] && hits=$((hits + 1))
  done < <(list_basenames_kind skills)
  while IFS= read -r b; do
    # Cline uses NN-name.md naming; check by suffix match
    if find "$TARGET/.clinerules" -maxdepth 1 -name "*-$b.md" 2>/dev/null | grep -q .; then
      hits=$((hits + 1))
    fi
  done < <(list_basenames_kind rules)
  echo "$hits|$expected"
}

# ---------- windsurf (now Devin Desktop) ----------
audit_windsurf() {
  [[ -d "$TARGET/.windsurf" || -d "$TARGET/.devin" ]] || return 1
  local hits expected=$((SRC_COMMANDS + SRC_SKILLS + SRC_AGENTS + SRC_RULES))
  hits=$(( $(command_skills_in .agents/skills) + $(files_in skills .agents/skills /SKILL.md) + $(files_in agents .devin/agents .md) ))
  while IFS= read -r b; do
    # A rule without `trigger:` is not scoped the way the source is.
    if grep -qsE '^trigger:' "$TARGET"/.windsurf/rules/*-"$b".md "$TARGET"/.windsurf/rules/"$b".md "$TARGET"/.devin/rules/*"$b".md; then
      hits=$((hits + 1))
    fi
  done < <(list_basenames_kind rules)
  echo "$hits|$expected"
}

# ---------- continue ----------
audit_continue() {
  [[ -d "$TARGET/.continue" ]] || return 1
  local hits=0 expected=$((SRC_COMMANDS + SRC_RULES))
  while IFS= read -r b; do
    [[ -f "$TARGET/.continue/prompts/$b.prompt.md" || -f "$TARGET/.continue/prompts/$b.md" ]] && hits=$((hits + 1))
  done < <(list_basenames_kind commands)
  while IFS= read -r b; do
    [[ -f "$TARGET/.continue/rules/$b.md" ]] && hits=$((hits + 1))
  done < <(list_basenames_kind rules)
  echo "$hits|$expected"
}

# ---------- single-doc adapter: aider (genuinely rule-only) ----------
# The old grader scored 4 points for four `grep` patterns, and TWO of them were the
# same alternation: `^##.*[Cc]ommand|^##.*[Pp]rocedure` and `^##.*[Ss]kill|##.*[Pp]rocedure`
# BOTH match a single `## Named procedures` heading. So `## Named procedures` +
# `## Named personas` + 100 lines scored 4/4 = "ok 100%" with zero of the project's
# commands actually written down and zero skills documented — a false green by
# construction, on the weakest tool in the set. Worse, sync_aider REQUIRES an EXECUTE NOW
# preamble on the command sections and the grader never looked for one.
#
# Aider is a single-doc tool, so "translated" means "named in CONVENTIONS.md". That is
# per-artifact checkable exactly like every other adapter: one point per command, agent
# and skill actually mentioned, plus the structural anchors the 4.8.0 contract names.
# Each anchor below is a DISTINCT pattern — no heading can score two points.
audit_aider() {
  local file="$TARGET/CONVENTIONS.md"
  [[ -f "$file" ]] || return 1
  local hits=0 expected=$((SRC_COMMANDS + SRC_AGENTS + SRC_SKILLS + 4))
  # Per-artifact: is each source artifact actually named in the single doc?
  while IFS= read -r b; do
    [[ -n "$b" ]] && grep -qF -- "$b" "$file" && hits=$((hits + 1))
  done < <(list_basenames_kind commands)
  while IFS= read -r b; do
    [[ -n "$b" ]] && grep -qF -- "$b" "$file" && hits=$((hits + 1))
  done < <(list_basenames_kind agents)
  while IFS= read -r b; do
    [[ -n "$b" ]] && grep -qF -- "$b" "$file" && hits=$((hits + 1))
  done < <(list_basenames_kind skills)
  # Structural anchors from the Phase 4.8.0 aider row + sync_aider's own requirements.
  # Disjoint patterns: procedures, personas, the safety disclosure, the preamble.
  grep -qE '^##.*([Pp]rocedure|[Cc]ommand)' "$file" && hits=$((hits + 1))
  grep -qE '^##.*([Pp]ersona|[Aa]gent)'     "$file" && hits=$((hits + 1))
  grep -qE '^##.*[Dd]river-dependent'       "$file" && hits=$((hits + 1))
  # sync_aider (apply-adapter-sync.sh) reports MISSING-AUTHOR without this; grading it
  # closes the gap where the producer required something the grader never checked.
  grep -qF 'EXECUTE NOW' "$file" && hits=$((hits + 1))
  echo "$hits|$expected"
}

# ---------- codex: AGENTS.md + skills + agents ----------
audit_codex() {
  [[ -f "$TARGET/AGENTS.md" ]] || return 1
  # AGENTS.md is ALWAYS written (the codex page owns it and 8+ other tools read it), so it is graded
  # as an anchor unless this repo uses Codex itself. uses_codex is the sync's own test.
  if ! uses_codex "$TARGET"; then
    echo "1|1|anchor"
    return
  fi
  local hits expected=$((SRC_COMMANDS + SRC_SKILLS + SRC_AGENTS + 1))
  hits=$(( 1 + $(command_skills_in .agents/skills) + $(files_in skills .agents/skills /SKILL.md) + $(files_in agents .codex/agents .toml) ))
  echo "$hits|$expected"
}

# ---------- gemini: GEMINI.md + TOML commands + shared skills + agents ----------
audit_gemini() {
  [[ -f "$TARGET/GEMINI.md" ]] || return 1
  # GEMINI.md is always written (cross-tool anchor / thin pointer), even when gemini is NOT a
  # selected tool. Only grade the full native TOML command surface when gemini was actually
  # selected — i.e. its .gemini/commands/ dir exists. Otherwise grade the anchor at 1/1, so an
  # unselected gemini isn't scored ~3% and false-REFUSED under --strict (#5; mirrors audit_codex).
  if [[ ! -d "$TARGET/.gemini/commands" ]]; then
    echo "1|1|anchor"
    return
  fi
  local hits expected=$((SRC_COMMANDS + SRC_SKILLS + SRC_AGENTS + 1))
  hits=$(( 1 + $(files_in commands .gemini/commands .toml) + $(files_in skills .agents/skills /SKILL.md) + $(files_in agents .gemini/agents .md) ))
  echo "$hits|$expected"
}

# ---------- kimi: shared skills (commands too) + agents ----------
audit_kimi() {
  [[ -d "$TARGET/.kimi-code" || -d "$TARGET/.kimi" ]] || return 1
  local hits expected=$((SRC_COMMANDS + SRC_SKILLS + SRC_AGENTS))
  hits=$(( $(command_skills_in .agents/skills) + $(files_in skills .agents/skills /SKILL.md) + $(files_in agents .kimi-code/agents .md) ))
  echo "$hits|$expected"
}

# A .qwen/commands/<name>.md counts toward coverage ONLY if it satisfies the contract in
# tool-adapters/qwen/adapter.md § `.qwen/commands/<name>.md`: frontmatter is `description:`
# (the Claude-only orchestrator fields `kind:`/`pack:`/`allowed-tools:` read as leaked
# Claude-isms exactly as they do in OpenCode, and apply-adapter-sync.sh strips them), and
# the frontmatter must actually PARSE — a description with an unquoted colon-space makes
# Qwen read the rest of the value as a nested mapping and the whole block fails.
#
# Presence-only was the gap: a verbatim copy carrying `compatibility:`, `kind:` and `pack:`
# with no args token scored 100%. Only OpenCode had a content check; the pattern existed
# and was applied to exactly one of eleven adapters.
qwen_command_ok() {
  local f="$1"
  [[ -f "$f" ]] || return 1
  local fmt
  fmt=$(awk 'BEGIN{fm=0} /^---[[:space:]]*$/{fm++; next} fm>=2{exit} fm==1{print}' "$f")
  grep -qE '^(kind|pack|allowed-tools|disable-model-invocation):[[:space:]]' <<<"$fmt" && return 1
  [[ -n "$(frontmatter_parse_error "$f")" ]] && return 1
  return 0
}

# ---------- qwen: commands + agents + skills + rules with paths ----------
audit_qwen() {
  [[ -d "$TARGET/.qwen" ]] || return 1
  local hits=0 expected=$((SRC_COMMANDS + SRC_AGENTS + SRC_SKILLS))
  while IFS= read -r b; do
    [[ -n "$(fm_value "$TARGET/.claude/rules/$b.md" paths)" ]] || continue
    expected=$((expected + 1))
    [[ -f "$TARGET/.qwen/rules/$b.md" ]] && hits=$((hits + 1))
  done < <(list_basenames_kind rules)
  while IFS= read -r b; do
    qwen_command_ok "$TARGET/.qwen/commands/$b.md" && hits=$((hits + 1))
  done < <(list_basenames_kind commands)
  while IFS= read -r b; do
    [[ -f "$TARGET/.qwen/agents/$b.md" ]] && hits=$((hits + 1))
  done < <(list_basenames_kind agents)
  while IFS= read -r b; do
    [[ -f "$TARGET/.qwen/skills/$b/SKILL.md" ]] && hits=$((hits + 1))
  done < <(list_basenames_kind skills)
  echo "$hits|$expected"
}

# Run all adapters; record verdicts
verdict_for() {
  local hits="$1" expected="$2"
  if [[ $expected -eq 0 ]]; then echo "skip"; return; fi
  local pct=$((hits * 100 / expected))
  if   [[ $pct -ge 95 ]]; then echo "ok|$pct"
  elif [[ $pct -ge 80 ]]; then echo "warn|$pct"
  else echo "err|$pct"
  fi
}

# Tracks fail count for --strict
fails=0
warns=0

run_one() {
  local name="$1" fn="$2"
  local result
  if ! result=$($fn 2>/dev/null); then
    return  # adapter not present
  fi
  local hits expected mode
  IFS='|' read -r hits expected mode <<<"$result"
  local v kind pct
  # `anchor` = the tool was NOT selected as a full adapter, and only its always-on cross-tool
  # anchor (AGENTS.md / GEMINI.md) is gradeable. Scoring it 1/1 is right — grading the whole
  # native surface would report ~1% for a surface nobody asked to be written. Reporting it as
  # `ok` is not: `1/1 (100%)` sits in the table beside `249/249 (100%)` and reads as "fully
  # translated" when the truth is "never selected". Same verdict, different word.
  if [[ "$mode" == "anchor" ]]; then
    SUMMARY_ROWS+=("anchor|$name|anchor only — not selected as a full adapter")
    return
  fi
  v=$(verdict_for "$hits" "$expected")
  IFS='|' read -r kind pct <<<"$v"
  case "$kind" in
    ok)   SUMMARY_ROWS+=("ok|$name|$hits/$expected ($pct%)") ;;
    warn) SUMMARY_ROWS+=("warn|$name|$hits/$expected ($pct%)"); warns=$((warns + 1)) ;;
    err)  SUMMARY_ROWS+=("err|$name|$hits/$expected ($pct%)"); fails=$((fails + 1)) ;;
    skip) SUMMARY_ROWS+=("skip|$name|no source artifacts") ;;
  esac
}

run_one cursor    audit_cursor
run_one opencode  audit_opencode
run_one copilot   audit_copilot
run_one cline     audit_cline
run_one windsurf  audit_windsurf
run_one continue  audit_continue
run_one aider     audit_aider
run_one codex     audit_codex
run_one gemini    audit_gemini
run_one kimi      audit_kimi
run_one qwen      audit_qwen

# ---------- report ----------
{
  printf '# Adapter coverage audit — %s\n\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  printf 'Target: `%s`\n\n' "$TARGET"
  printf 'Generated by: scripts/audit-adapter-coverage.sh\n\n'
  printf 'Source artifacts in `.claude/`:\n'
  printf -- '- commands: **%d**\n' "$SRC_COMMANDS"
  printf -- '- agents:   **%d**\n' "$SRC_AGENTS"
  printf -- '- skills:   **%d**\n' "$SRC_SKILLS"
  printf -- '- rules:    **%d**\n\n' "$SRC_RULES"
  printf -- '---\n\n## Per-adapter coverage\n\n'
  if [[ ${#SUMMARY_ROWS[@]} -eq 0 ]]; then
    printf '_No adapter native files detected. Run `/setup-project-adapters` to translate._\n'
  else
    printf '| Verdict | Adapter | Coverage |\n|---|---|---|\n'
    for row in "${SUMMARY_ROWS[@]}"; do
      IFS='|' read -r v name detail <<<"$row"
      case "$v" in
        ok)   printf '| ✅ ok | `%s` | %s |\n' "$name" "$detail" ;;
        warn) printf '| ⚠️  warn | `%s` | %s |\n' "$name" "$detail" ;;
        err)  printf '| ❌ err | `%s` | %s |\n' "$name" "$detail" ;;
        skip)   printf '| ➖ skip | `%s` | %s |\n' "$name" "$detail" ;;
        anchor) printf '| 🔗 anchor | `%s` | %s |\n' "$name" "$detail" ;;
      esac
    done
    printf '\n## Thresholds\n\n'
    printf -- '- **≥95%%** = ok\n- **≥80%%** = warn (some artifacts missing)\n- **<80%%** = err (adapter is stale; re-run `/setup-project-adapters`)\n- **anchor** = only the always-on cross-tool anchor (`AGENTS.md` / `GEMINI.md`) is gradeable; the tool was never selected as a full adapter, so there is no native surface to score\n- **skip** = no source artifacts of that kind exist to translate\n'
  fi
} > "$REPORT"

# --stdout: the report was buffered off-target; emit it now and leave $TARGET untouched.
if [[ -n "$REPORT_TMP" ]]; then
  cat "$REPORT_TMP"
  rm -f "$REPORT_TMP"
  REPORT_TMP=""
fi

# stderr summary
echo "Adapter coverage audit: $(echo "${SUMMARY_ROWS[*]:-(no adapters)}")" >&2
echo "Report: $REPORT_LABEL" >&2

if [[ $STRICT -eq 1 && $fails -gt 0 ]]; then
  echo "REFUSED — $fails adapter(s) below 80% coverage (--strict)." >&2
  exit 1
fi
exit 0
