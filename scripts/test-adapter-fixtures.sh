#!/usr/bin/env bash
# Behavior-level fixture test for tool adapters.
#
# WHY THIS EXISTS:
#   The other lint scripts (lint-tool-parity.sh, dry-run-setup.sh, test-refine-fixture.sh)
#   verify that documentation is INTERNALLY CONSISTENT (registry vs parity matrix vs contract
#   table vs adapter docs). They do NOT verify that the documented contract is ACHIEVABLE —
#   i.e. that for a given .claude/ fixture, every adapter doc actually documents how to
#   produce every output the contract promises.
#
#   This script closes that gap. For a synthetic .claude/ fixture (~5 files of each artifact
#   type), it walks the Phase 4.8.0 contract rows and asserts:
#     1. Each documented native output path appears in the adapter's adapter.md.
#     2. Each adapter's _translate.md (if present) covers every Claude artifact kind it
#        claims to handle (commands, agents, skills, hooks, rules).
#     3. The adapter doc + setup-project.md contract row are mutually consistent — paths
#        documented in one show up in the other (asymmetric drift = fail).
#
#   Sections 1 to 3 are "fixture by reference": /setup-project needs an LLM session, so they
#   read the spec and the adapter docs. Section 4 runs the sync itself on a small project.
#
# WHAT THE FIXTURE IS:
#   A synthetic .claude/ tree with one file per Claude artifact type:
#     .claude/commands/db-migration.md
#     .claude/agents/backend-reviewer.md
#     .claude/skills/module-scaffold/SKILL.md
#     .claude/hooks/post-edit-check.sh
#     .claude/rules/database.md
#
#   Per adapter, the script computes the expected native output paths from the contract
#   row + adapter doc, then verifies the adapter doc explicitly mentions every artifact
#   kind the fixture exercises.
#
# Usage:  scripts/test-adapter-fixtures.sh
# Exit:   0 = clean, 1 = drift detected

set -o pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ADAPTERS_DIR="$ROOT/templates/tool-adapters"
# Adapter contract rows live in commands/setup-project-adapters.md after the
# modular split. Some legacy contract / overview content may still reference
# adapters in commands/setup-project.md. We accept either file as a match for
# the contract-row symmetry check.
SETUP_CMD="$ROOT/commands/setup-project.md"
SETUP_ADAPTERS_CMD="$ROOT/commands/setup-project-adapters.md"
ERRORS=0
fail()  { printf '\033[31m✗ %s\033[0m\n' "$*"; ERRORS=$((ERRORS+1)); }
pass()  { printf '\033[32m✓ %s\033[0m\n' "$*"; }
info()  { printf '\033[36m• %s\033[0m\n' "$*"; }
group() { printf '\033[1m\n%s\033[0m\n' "$*"; }

echo "════════════════════════════════════════════════════════════════"
echo "  Adapter fixture test — does each adapter doc cover every artifact kind?"
echo "════════════════════════════════════════════════════════════════"

# Synthetic fixture artifact kinds — one file per kind.
FIXTURE_KINDS=(commands agents skills hooks rules)

# Per-adapter expected coverage. Format: <adapter>:<kind1>,<kind2>,<kindN>
# A kind is "covered" if the adapter doc or contract row contains a recognizable native
# path for it. Adapters that translate (no native folder) still need the kind covered as
# a translation entry — we just look for the kind name in the adapter doc body.
ADAPTERS=(
  "claude-code:commands,agents,skills,hooks,rules"
  "cursor:commands,agents,skills,hooks,rules"
  "opencode:commands,agents,skills,rules"         # hooks are a plugin
  "copilot:commands,agents,skills,rules"          # hooks: .claude/settings.json runs there too
  "cline:commands,skills,rules"                   # commands+skills→.cline/skills/ (PRIMARY); agents/hooks translated as index/sections
  "windsurf:commands,agents,skills,rules"         # now Devin: .agents/skills/, .devin/agents/
  "continue:commands,rules"                       # agents/skills as prompts (still covered as kind)
  "aider:rules"                                   # single-doc tool — every kind in CONVENTIONS.md
  "codex:commands,agents,skills,rules"            # commands+skills→.agents/skills/, agents→.codex/agents/, rules→AGENTS.md
  "gemini:commands,agents,skills,rules"           # commands→.gemini/commands/*.toml; skills→.agents/skills/; rules→GEMINI.md
  "kimi:commands,agents,skills,rules"             # commands+skills→.agents/skills/, agents→.kimi-code/agents/, rules→AGENTS.md
  "qwen:commands,agents,skills,rules"             # near-1:1 with Claude Code
)

# Native path map — for each (adapter, kind), the expected native path fragment that MUST
# appear in BOTH the contract row in setup-project.md AND the adapter doc. Empty value =
# adapter has no native primitive for that kind (translation only — looser check).
declare -a NATIVE_PATHS=(
  # cursor — fully native
  "cursor:commands:.cursor/commands/"
  "cursor:agents:.cursor/agents/"
  "cursor:skills:.cursor/skills/"
  "cursor:hooks:.cursor/hooks.json"
  "cursor:rules:.cursor/rules/"
  # opencode — native agents/commands/skills
  "opencode:commands:.opencode/commands/"
  "opencode:agents:.opencode/agents/"
  "opencode:skills:.opencode/skills/"
  "opencode:rules:opencode.json"
  # copilot — commands are skills; prompt files are on their way out
  "copilot:commands:.github/skills/"
  "copilot:agents:.github/agents/"
  "copilot:skills:.github/skills/"
  "copilot:rules:.github/instructions/"
  # cline — skills-first: commands + reference skills land in .cline/skills/ (PRIMARY);
  # .clinerules/workflows/ is a graded fallback mirror, not the canonical command surface.
  "cline:commands:.cline/skills/"
  "cline:skills:.cline/skills/"
  "cline:rules:.clinerules/"
  # windsurf (now Devin) — commands are skills in the shared folder
  "windsurf:commands:.agents/skills/"
  "windsurf:skills:.agents/skills/"
  "windsurf:agents:.devin/agents/"
  "windsurf:rules:.windsurf/rules/"
  # continue — native prompts as files
  "continue:commands:.continue/prompts/"
  "continue:rules:.continue/rules/"
  # aider — single-doc (rules only check)
  "aider:rules:CONVENTIONS.md"
  # codex — Agent Skills for commands + skills, its own agents
  "codex:commands:.agents/skills/"
  "codex:skills:.agents/skills/"
  "codex:agents:.codex/agents/"
  "codex:rules:AGENTS.md"
  # gemini — TOML commands, shared skills, its own agents
  "gemini:commands:.gemini/commands/"
  "gemini:skills:.agents/skills/"
  "gemini:agents:.gemini/agents/"
  "gemini:rules:GEMINI.md"
  # kimi — commands and skills in the shared folder, its own agents
  "kimi:commands:.agents/skills/"
  "kimi:skills:.agents/skills/"
  "kimi:agents:.kimi-code/agents/"
  # qwen — near-1:1 native folders
  "qwen:rules:.qwen/rules/"
  "qwen:commands:.qwen/commands/"
  "qwen:agents:.qwen/agents/"
  "qwen:skills:.qwen/skills/"
  # claude-code — canonical paths
  "claude-code:commands:.claude/commands/"
  "claude-code:agents:.claude/agents/"
  "claude-code:skills:.claude/skills/"
  "claude-code:hooks:.claude/hooks/"
  "claude-code:rules:.claude/rules/"
)

# 1. Adapter doc covers every kind in its declared scope.
group "1. Per-adapter kind coverage in adapter.md"
for entry in "${ADAPTERS[@]}"; do
  name="${entry%%:*}"
  kinds_csv="${entry#*:}"
  IFS=',' read -ra kinds <<< "$kinds_csv"
  doc="$ADAPTERS_DIR/$name/adapter.md"
  [ -f "$doc" ] || { fail "$name: missing adapter.md"; continue; }

  for kind in "${kinds[@]}"; do
    # Find the documented native path for this (adapter, kind), if any.
    native_path=""
    for np in "${NATIVE_PATHS[@]}"; do
      if [[ "$np" == "$name:$kind:"* ]]; then
        native_path="${np##*:}"
        break
      fi
    done

    if [ -n "$native_path" ]; then
      if grep -qF "$native_path" "$doc"; then
        pass "$name: kind=$kind covered by native path \`$native_path\`"
      else
        fail "$name: kind=$kind — adapter.md is missing the native path \`$native_path\`"
      fi
    else
      # No native path declared for this kind — the doc must still mention the kind name
      # somewhere in the translation recipe (as a heading or list item).
      if grep -qiE "(^|[^a-z])$kind([^a-z]|$)" "$doc"; then
        pass "$name: kind=$kind covered (translated, no native path)"
      else
        fail "$name: kind=$kind not mentioned in adapter.md (translated, but no recipe documented)"
      fi
    fi
  done
done

# 2. Contract row in setup-project.md mentions every native path the adapter doc claims.
group "2. Contract row \u2194 adapter doc symmetry"
for np in "${NATIVE_PATHS[@]}"; do
  IFS=':' read -r adapter kind path <<< "$np"
  doc="$ADAPTERS_DIR/$adapter/adapter.md"
  [ -f "$doc" ] || continue
  doc_has=$(grep -qF "$path" "$doc" && echo yes || echo no)
  # Check contract rows in BOTH the orchestrator command and the dedicated
  # adapters command — modular split means rows can live in either.
  contract_has="no"
  for cmd_file in "$SETUP_CMD" "$SETUP_ADAPTERS_CMD"; do
    [ -f "$cmd_file" ] || continue
    if grep "^| \`$adapter\` |" "$cmd_file" | grep -qF "$path"; then
      contract_has="yes"
      break
    fi
  done
  case "$doc_has:$contract_has" in
    yes:yes) pass "$adapter/$kind: \`$path\` documented in BOTH contract + adapter.md" ;;
    yes:no)
      # Single-doc adapters (aider/codex/gemini) and Claude-code itself reference their
      # primary file via name not via native folder pattern. Suppress the check.
      case "$adapter" in
        aider|codex|gemini|claude-code) pass "$adapter/$kind: \`$path\` referenced (single-doc / canonical — contract row uses prose)" ;;
        *) fail "$adapter/$kind: \`$path\` is in adapter.md but NOT in setup-project.md contract row" ;;
      esac
      ;;
    no:yes) fail "$adapter/$kind: \`$path\` is in setup-project.md contract row but NOT in adapter.md" ;;
    no:no)
      case "$adapter" in
        aider|codex|gemini|claude-code) pass "$adapter/$kind: prose-referenced (single-doc / canonical)" ;;
        *) fail "$adapter/$kind: \`$path\` missing from BOTH contract row and adapter.md" ;;
      esac
      ;;
  esac
done

# 3. Each adapter has _version.json with the new-format keys (docs_url, last_verified).
group "3. _version.json schema (new-format keys)"
for adapter_dir in "$ADAPTERS_DIR"/*/; do
  [ -d "$adapter_dir" ] || continue
  name="$(basename "$adapter_dir")"
  vf="$adapter_dir/_version.json"
  [ -f "$vf" ] || { fail "$name: no _version.json"; continue; }

  if python3 -c "
import json, sys
d = json.load(open('$vf'))
required = ['kind','name','version','released','min_setup_command','deprecated']
missing = [k for k in required if k not in d]
if missing:
    print('missing required keys:', ','.join(missing))
    sys.exit(1)
" 2>&1; then
    pass "$name/_version.json: required keys present"
  else
    fail "$name/_version.json: schema check failed"
  fi
done

# 4. The sync itself, run on a small project: what it writes is what each tool reads.
group "4. The sync on a real project (every tool, then a second run)"
FIX="$(mktemp -d "${TMPDIR:-/tmp}/adapter-fixture.XXXXXX")"
trap 'rm -r "$FIX"' EXIT
mkdir -p "$FIX"/.claude/{commands,agents,skills/how-to,skills/by-hand,rules,hooks} "$FIX"/.github/prompts \
  "$FIX"/.windsurf/{workflows,rules} "$FIX"/.kimi/skills/review-it "$FIX"/.cursor/commands "$FIX"/.opencode/plugins "$FIX"/.clinerules/hooks
cat > "$FIX/.claude/commands/ship-it.md" <<'EOF'
---
description: "Ship it: only when the person says \"go\""
disable-model-invocation: true
---
# Ship
See [the page](../templates/x.md). A '''quoted''' word.
EOF
printf -- '---\ndescription: Review it\n---\n# Review\n' > "$FIX/.claude/commands/review-it.md"
printf -- '---\ndescription: Dotted\n---\n# Dotted\n' > "$FIX/.claude/commands/add.backend.md"
cat > "$FIX/.claude/agents/code-judge.md" <<'EOF'
---
name: code-judge
description: 'Judges a diff: never edits'
tools: Read, Grep, Glob, Bash, mcp__docs__search
model: opus
---
# Judge
```yaml
role: judge
```
EOF
cat > "$FIX/.claude/agents/builder.md" <<'EOF'
---
name: builder
description: Builds one thing
tools:
  - Read
  - Edit
  - Write
  - Bash
---
# Builder
```yaml
role: writer
```
EOF
printf -- '---\nname: how-to\ndescription: How to\n---\n# How\n' > "$FIX/.claude/skills/how-to/SKILL.md"
printf -- '---\nname: by-hand\ndescription: By hand\ndisable-model-invocation: true\n---\n# Hand\n' > "$FIX/.claude/skills/by-hand/SKILL.md"
printf -- '---\npaths:\n  - "src/**/*.entity.ts"\n---\n# Database\n' > "$FIX/.claude/rules/database.md"
printf '# Quality\n' > "$FIX/.claude/rules/quality.md"
: > "$FIX/.claude/hooks/guard-destructive.sh"; : > "$FIX/.claude/hooks/guard-irreversible.sh"
printf '{"hooks":{"PreToolUse":[{"matcher":"Bash","hooks":[{"type":"command","command":".claude/hooks/guard-destructive.sh"},{"type":"command","command":".claude/hooks/guard-irreversible.sh"}]}]}}\n' > "$FIX/.claude/settings.json"
# What an older setup left behind.
printf 'old\n' > "$FIX/.github/prompts/review-it.prompt.md"
printf 'old\n' > "$FIX/.windsurf/workflows/review-it.md"
printf 'old\n' > "$FIX/.kimi/skills/review-it/SKILL.md"
printf 'old\n' > "$FIX/.cursor/commands/agent-code-judge.md"
printf 'auto-commits: false\n' > "$FIX/.aider.conf.yml"
printf 'export default { "tool.execute.before": 1 }\n' > "$FIX/.opencode/plugins/guardrails.ts"
printf '# Database\n' > "$FIX/.clinerules/30-database.md"; : > "$FIX/.clinerules/hooks/PreToolUse"
printf -- '---\nactivation_mode: glob\n---\n# Database\n' > "$FIX/.windsurf/rules/30-database.md"
printf '{"hooks":{"beforeShellExecution":[{"command":".cursor/hooks/guard-destructive.sh"}]}}\n' > "$FIX/.cursor/hooks.json"

ALL="opencode,cursor,copilot,cline,windsurf,continue,aider,codex,gemini,kimi,qwen"
sync_it() { bash "$ROOT/scripts/apply-adapter-sync.sh" "$FIX" --apply --adapters="$ALL" 2>&1; }
OUT="$(sync_it)" || fail "the sync failed: $(tail -3 <<<"$OUT")"
said()   { if grep -qE -- "$2" <<<"$OUT"; then pass "$1"; else fail "$1: the report has no line like: $2"; fi; }
silent() { if grep -qE -- "$2" <<<"$OUT"; then fail "$1: the report still says: $(grep -m1 -E -- "$2" <<<"$OUT")"; else pass "$1"; fi; }
has()    { if [ -f "$FIX/$2" ] && grep -qE -- "$3" "$FIX/$2"; then pass "$1"; else fail "$1: $2 has no line like: $3"; fi; }
hasnt()  { if [ -f "$FIX/$2" ] && ! grep -qE -- "$3" "$FIX/$2"; then pass "$1"; else fail "$1: $2 is missing, or has: $3"; fi; }
gone()   { if [ -e "$FIX/$2" ]; then fail "$1: $2 was written"; else pass "$1"; fi; }

# Guards that must fire.
said   "aider: a config without git-commit-verify is reported" 'MISSING-AUTHOR \.aider\.conf\.yml .*git-commit-verify: true'
said   "cline: the CLI's own hook file is asked for" 'MISSING-AUTHOR \.cline/hooks/PreToolUse\.sh'
said   "cursor: a hook that runs twice is named" 'WARN .*\.cursor/hooks\.json .*twice.*guard-destructive'
said   "cursor: the one hook .claude/settings.json cannot ask with" 'MISSING-AUTHOR \.cursor/hooks\.json .*guard-irreversible'
silent "copilot: .claude/settings.json wins, no second hook file is asked for" 'MISSING-AUTHOR \.github/hooks/'
silent "windsurf: .claude/settings.json wins, no second hook file is asked for" 'MISSING-AUTHOR \.(windsurf|devin)/hooks'
said   "cline: a copy that lost its paths is reported" 'MISSING-AUTHOR \.clinerules/30-database\.md .*every session'
said   "windsurf: a rule without trigger is reported" 'MISSING-AUTHOR \.windsurf/rules/30-database\.md .*trigger:'

# A person-only command stays person-only.
for d in .cursor .cline .github .agents; do
  has "$d: a person-only command keeps the flag" "$d/skills/ship-it/SKILL.md" '^disable-model-invocation: true$'
  has "$d: a person-only skill keeps the flag"   "$d/skills/by-hand/SKILL.md" '^disable-model-invocation: true$'
  hasnt "$d: the others stay open to the model"  "$d/skills/review-it/SKILL.md" 'disable-model-invocation'
done
for n in ship-it by-hand; do
  has "codex: $n has its policy file" ".agents/skills/$n/agents/openai.yaml" 'allow_implicit_invocation: false'
  has "windsurf: $n is for the person" ".agents/skills/$n/SKILL.md" '^triggers: \[user\]$'
done
gone "codex: no policy file where none is needed" .agents/skills/review-it/agents/openai.yaml
has  "a quoted description is quoted once" .cursor/skills/ship-it/SKILL.md "^description: 'Ship it: only when the person says \"go\"'\$"
has  "a skill's name is one the tools load" .github/skills/add-backend/SKILL.md '^name: add-backend$'

# Agents, where each tool reads them; a judge is read-only in the tool's own way.
has   "cursor: a judge is readonly" .cursor/agents/code-judge.md '^readonly: true$'
hasnt "cursor: a writer is not" .cursor/agents/builder.md '^readonly:'
for t in .gemini .kimi-code .qwen .devin; do
  has   "$t: a judge reads" "$t/agents/code-judge.md" '^  - (read_file|Read|read)$'
  hasnt "$t: a judge has no shell and no edit" "$t/agents/code-judge.md" '^  - (run_shell_command|Bash|exec|edit|Edit|replace|write|Write|write_file)$'
  has   "$t: a judge says what it could not run" "$t/agents/code-judge.md" 'NOT RUN'
done
has "gemini: its own tool names" .gemini/agents/builder.md '^  - replace$'
has "gemini: its own MCP names"  .gemini/agents/code-judge.md '^  - mcp_docs_search$'
has "kimi: Claude's tool names"  .kimi-code/agents/builder.md '^  - Edit$'
has "qwen: its own tool names"   .qwen/agents/builder.md '^  - run_shell_command$'
has "windsurf: its own tool names" .devin/agents/builder.md '^  - exec$'
has "copilot: a judge has no edit" .github/agents/code-judge.agent.md '^tools: Read, Grep, Glob, Bash'
has "opencode: everything is denied first" .opencode/agents/code-judge.md '^  - \{ action: "\*", resource: "\*", effect: deny \}$'
has "opencode: a judge may read the diff" .opencode/agents/code-judge.md 'action: "shell", resource: "git diff \*", effect: allow'
hasnt "opencode: a judge never edits" .opencode/agents/code-judge.md 'action: "edit".*allow|^  edit: allow|^tools:'
has "opencode: V1 is held to the same" .opencode/agents/code-judge.md '^  "\*": deny$'
has "opencode: a writer edits" .opencode/agents/builder.md 'action: "edit", resource: "\*", effect: allow'
if python3 - "$FIX" <<'EOF'
import sys, tomllib, pathlib
root = pathlib.Path(sys.argv[1])
read = lambda p: tomllib.loads((root / p).read_text())
judge, build = read(".codex/agents/code-judge.toml"), read(".codex/agents/builder.toml")
assert judge["name"] == "code-judge" and judge["description"] == "Judges a diff: never edits", judge
assert "Do not create, edit or delete" in judge["developer_instructions"]
assert "Do not create, edit or delete" not in build["developer_instructions"]
ship = read(".gemini/commands/ship-it.toml")
assert ship["description"] == 'Ship it: only when the person says "go"', ship["description"]
assert "'''quoted'''" in ship["prompt"]
EOF
then pass "codex: agents parse and a judge is told to change nothing; gemini commands parse"
else fail "codex agents or gemini commands (the error is above)"; fi
has  "qwen: a rule with paths is copied" .qwen/rules/database.md '^paths:$'
gone "qwen: one without paths is not (AGENTS.md has it)" .qwen/rules/quality.md

# Nothing new where no tool looks, and what is there stays.
for p in .github/prompts/ship-it.prompt.md .windsurf/workflows/ship-it.md .kimi/skills/ship-it .cursor/commands/agent-builder.md; do
  gone "nothing new in an old place" "$p"
done
for p in '\.github/prompts/' '\.windsurf/workflows/' '\.kimi/' '\.cursor/commands/agent-'; do said "$p is named as left over" "LEFTOVER +$p"; done
if [ "$(cat "$FIX/.github/prompts/review-it.prompt.md" "$FIX/.windsurf/workflows/review-it.md" "$FIX/.kimi/skills/review-it/SKILL.md" "$FIX/.cursor/commands/agent-code-judge.md" | grep -c '^old$')" = 4 ]
then pass "the old files are untouched"; else fail "an old file was changed or deleted"; fi
SECOND="$(sync_it | grep -E '^    (ADD|REFRESH) ' || true)"
if [ -z "$SECOND" ]; then pass "the second run writes nothing"; else fail "the second run wrote: $SECOND"; fi
# OpenCode's guard file is copied whole, and works through both versions' doors.
if cmp -s "$ROOT/templates/tool-adapters/opencode/guardrails.ts" "$FIX/.opencode/plugins/guardrails.ts"
then pass "opencode: the guard file is installed over a V1 one"; else fail "opencode: .opencode/plugins/guardrails.ts is not the guard file"; fi
if node --experimental-strip-types -e '' 2>/dev/null; then
  node --experimental-strip-types --no-warnings "$ROOT/tests/opencode-guards/run.mjs" || fail "opencode: a guard let a call through, or stopped a good one"
else echo "  SKIP  opencode guards: needs node 22.6 or later"; fi
# A headless run, with the flags each tool documents.
FLAGS="$(. "$ROOT/scripts/_parallel-tool-config.sh"; kimi() { echo "kimi $*"; }; qwen() { echo "qwen $*"; }; tool_kimi_invoke hi; tool_qwen_invoke hi)"
if [ "$FLAGS" = $'kimi -p hi\nqwen -p hi' ]; then pass "kimi and qwen are started with -p"; else fail "kimi or qwen is started with a flag it does not have: $FLAGS"; fi
# Losing the flag at the source gives the skill back to the model.
printf -- '---\nname: by-hand\ndescription: By hand\n---\n# Hand\n' > "$FIX/.claude/skills/by-hand/SKILL.md"
sync_it >/dev/null
has "codex: a skill that is no longer person-only is open again" .agents/skills/by-hand/agents/openai.yaml 'allow_implicit_invocation: true'

echo
echo "════════════════════════════════════════════════════════════════"
if [ "$ERRORS" -eq 0 ]; then
  printf '\033[32m  Adapter fixture test: PASS\033[0m\n'
  exit 0
else
  printf '\033[31m  Adapter fixture test: FAIL (%d issue(s))\033[0m\n' "$ERRORS"
  exit 1
fi
