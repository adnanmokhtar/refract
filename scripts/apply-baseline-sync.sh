#!/usr/bin/env bash
# apply-baseline-sync.sh — deterministic ai/ + .claude/ baseline synchronizer.
#
# Walks every file in templates/repo-baseline/ and ensures the target has it
# AND that the managed regions are up-to-date with the latest pack source. This
# is the missing third leg of the propagation tripod:
#
#   apply-study-decisions.sh — packs/<track>/{commands,agents,skills,rules}/   (Phase 4.2)
#   apply-anchors.sh         — `## Project-specific` blocks in pack-derived    (Phase 4.6)
#   apply-baseline-sync.sh   — repo-baseline/{ai/,.claude/}/                   (Phase 4.1)  ← THIS
#
# Why this exists: the agent often regens .claude/agents (via apply-study-
# decisions.sh) but skips ai/_session-digest.md / ai/conventions.md / ai/stack.md
# / ai/modules.md — the knowledge layer. That ships incomplete refresh runs.
# This script is shell-deterministic; the agent CANNOT skip it once invoked.
#
# Modes:
#   - file MISSING in target              → ADD (cp from baseline)
#   - file PRESENT, no managed markers    → KEEP-OURS (user owns it; never overwrite)
#   - file PRESENT, managed markers exist → SYNC managed region only (preserve user content outside markers)
#   - file PRESENT, identical to baseline → NO-OP
#
# Usage:
#   apply-baseline-sync.sh <target-repo> [--apply] [--strict] [--mode=<setup mode>]
#
# Flags:
#   --apply   write changes (without it: dry-run, prints decisions only)
#   --strict  exit 1 on any KEEP-OURS row (use only when you EXPECT a clean slate)
#   --mode=   /setup-project's Phase 1 mode. Only CREATE writes the recommended askPolicy; any
#             other mode (or none) leaves a project without one on today's behaviour and prints
#             the command that sets it (templates/snippets/ask-policy.md § 1).
#
# Exit codes:
#   0 — clean (dry-run by default, or --apply succeeded)
#   1 — target missing OR --strict tripped on KEEP-OURS
#   2 — usage error

set -euo pipefail
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ${OSTYPE:-} != msys ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
command -v shasum >/dev/null 2>&1 || shasum() { if [ "${1:-}" = -a ]; then shift 2; sha256sum "$@"; else sha1sum "$@"; fi; }  # Git Bash may have no shasum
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
BASELINE_ROOT="$REPO_ROOT/templates/repo-baseline"

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <target-repo> [--apply] [--strict]" >&2
  exit 2
fi

# Symlink-resolved (Rule 10): `pwd -P` resolves the DIRECTORY, not the symlinked FILE, so
# `dirname "${BASH_SOURCE[0]}"` still reports ~/.claude/scripts when invoked through the global
# install — which is how apply-baseline-sync.sh came to print "WARN wire-rule-imports.sh not
# found beside this script" while the script sat in the checkout all along, leaving every rule
# in the target unimported (not unloaded, it turned out — Claude Code loads rules on its own).
_ss="${BASH_SOURCE[0]}"
while [ -L "$_ss" ]; do _sd="$(cd -P "$(dirname "$_ss")" && pwd)"; _ss="$(readlink "$_ss")"; case "$_ss" in /*) ;; *) _ss="$_sd/$_ss" ;; esac; done
SELF_DIR="$(cd -P "$(dirname "$_ss")" && pwd)"; unset _ss _sd
TARGET="$1"; shift
APPLY=0
STRICT=0
WIRE=0
MODE=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --apply)  APPLY=1; shift ;;
    --strict) STRICT=1; shift ;;
    --wire-hooks) WIRE=1; shift ;;
    --mode=*) MODE="$(printf '%s' "${1#--mode=}" | tr '[:upper:]' '[:lower:]')"; shift ;;
    *)        echo "unknown arg: $1" >&2; exit 2 ;;
  esac
done

[[ -d "$TARGET" ]] || { echo "ERR: target not found: $TARGET" >&2; exit 1; }
[[ -d "$BASELINE_ROOT" ]] || { echo "ERR: baseline source missing: $BASELINE_ROOT" >&2; exit 1; }

ts=$(date +%Y%m%d-%H%M%S)
backup_dir="$TARGET/.claude/backups/baseline-sync-$ts"

added=0
updated=0
wire_failed=0
synced=0
kept=0
nooped=0
processed=0
strict_violations=0

# KEEP-OURS rows that are EXECUTABLE guards, not prose. Collected so the run can say what it
# is withholding — see the advisory block after the summary for why silence here is not safe.
kept_executables=()

# Markers used by Phase 4 idempotency.
MARK_OPEN='<!-- setup-project:managed start'
MARK_CLOSE='<!-- setup-project:managed end -->'

# Detect whether file has managed markers (sync-eligible) or not (KEEP-OURS).
has_markers() {
  grep -qF "$MARK_OPEN" "$1" 2>/dev/null
}

# Compare two files; returns 0 if identical (NO-OP), else non-zero.
# is_shipped_version <rel> <target-file> — true when the target's content is a version THIS REPO
# published. Reads templates/repo-baseline/.baseline-hashes (generated by gen-baseline-hashes.py).
# A missing manifest returns false, so every diverged file is treated as the user's: failing
# closed here costs an update, never someone's edits.
is_shipped_version() {
  local rel="$1" tgt="$2" h
  [[ -f "$BASELINE_ROOT/.baseline-hashes" ]] || return 1
  h=$(shasum -a 256 "$tgt" 2>/dev/null | awk '{print $1}')
  [[ -n "$h" ]] || return 1
  grep -qF -- "$rel  $h" "$BASELINE_ROOT/.baseline-hashes"
}

files_identical() {
  cmp -s "$1" "$2"
}

# Sync only the managed region from baseline → target. Unmanaged content in
# target is preserved verbatim.
#
# This is the "merge" path: we replace each `<!-- managed start id=X v=Y -->...`
# block in target with the corresponding block from baseline, by id. Blocks in
# target with no matching id in baseline are left alone (user-defined sections).
sync_managed_regions() {
  local baseline="$1" target="$2" tmp
  tmp=$(mktemp "${TMPDIR:-/tmp}/baseline-sync.XXXXXX")
  awk -v BASELINE="$baseline" '
    BEGIN {
      # Pre-load baseline blocks keyed by id="X"
      while ((getline line < BASELINE) > 0) {
        if (line ~ /<!-- setup-project:managed start id=/) {
          id = ""
          if (match(line, /id=[^ >]+/)) {
            id = substr(line, RSTART, RLENGTH)
            sub(/^id=/, "", id)
          }
          if (id != "") {
            current_id = id
            blocks[current_id] = line "\n"
            in_block = 1
            continue
          }
        }
        if (in_block) {
          blocks[current_id] = blocks[current_id] line "\n"
          if (line ~ /<!-- setup-project:managed end -->/) {
            in_block = 0
            current_id = ""
          }
        }
      }
      close(BASELINE)
    }
    /<!-- setup-project:managed start id=/ {
      id = ""
      if (match($0, /id=[^ >]+/)) {
        id = substr($0, RSTART, RLENGTH)
        sub(/^id=/, "", id)
      }
      if (id != "" && (id in blocks)) {
        printf "%s", blocks[id]
        in_skip = 1
        skip_id = id
        next
      }
    }
    in_skip && /<!-- setup-project:managed end -->/ {
      in_skip = 0
      skip_id = ""
      next
    }
    in_skip { next }
    { print }
  ' "$target" > "$tmp"
  if ! files_identical "$target" "$tmp"; then
    if [[ $APPLY -eq 1 ]]; then
      mkdir -p "$backup_dir/$(dirname "${target#$TARGET/}")"
      cp "$target" "$backup_dir/${target#$TARGET/}"
      mv "$tmp" "$target"
    else
      rm -f "$tmp"
    fi
    return 0  # changes were made (or would be in --apply)
  fi
  rm -f "$tmp"
  return 1  # no changes needed
}

# THE PROJECT'S ADR HOME, not ours. The baseline ships `ai/decisions/{README,_template}.md`, and on
# a project that already keeps its decision records elsewhere that created a second, empty ADR
# folder beside the real one — MEASURED on a project with 46 ADRs in docs/decisions/: the refresh
# added ai/decisions/, and /add-adr then had two folders to choose from ("never split the canon").
# When the project has ADRs under one of the usual homes and no ai/decisions/, the baseline's
# ai/decisions/ files are not installed; the home is named so the reader knows where ADRs live.
# The home is the folder holding the most records (README, index and `_`-prefixed templates are
# not records), so an ai/decisions/ that holds only our scaffold does not outvote the real one.
adr_count() {
  [[ -d "$TARGET/$1" ]] || { echo 0; return 0; }
  { find "$TARGET/$1" -maxdepth 1 -name '*.md' ! -name '_*' ! -iname 'README*' ! -iname 'index.md' 2>/dev/null || true; } \
    | wc -l | tr -d ' '
}
ADR_HOME="ai/decisions"; _best=$(adr_count ai/decisions)
for _h in docs/decisions docs/adr docs/adrs doc/adr doc/architecture/decisions docs/architecture/decisions adr; do
  [[ -d "$TARGET/$_h" ]] || continue
  _n=$(adr_count "$_h")
  if [[ "$_n" -gt "$_best" ]]; then ADR_HOME="$_h"; _best="$_n"; fi
done

# A RETIRED PACK GETS NO NEW FILES. A finished port retires the migration pack (study-existing.sh
# § A FINISHED PORT, the same test): its precedent file `precedents/migration.md` is the pack's
# own guidance, and ADDing it to a project whose port is over put it back beside commands the
# project had removed. An existing copy is the project's and is left as it is.
RETIRED_PACKS=""
_mig="$TARGET/ai/migration/_v2-anchors.md"
if [[ -f "$_mig" ]]; then
  _st=$(sed -nE 's/^v1_status:[[:space:]]*([A-Za-z-]+).*/\1/p' "$_mig" | head -1)
  _lg=$(sed -nE 's/^ledger_path:[[:space:]]*([^[:space:]#]+).*/\1/p' "$_mig" | head -1)
  if [[ "$_st" == "reference" || ( -n "$_lg" && ! -e "$TARGET/$_lg" ) ]]; then RETIRED_PACKS="migration"; fi
fi

echo "=== apply-baseline-sync ==="
echo "Target:   $TARGET"
echo "Baseline: $BASELINE_ROOT"
echo "Mode:     $([[ $APPLY -eq 1 ]] && echo APPLY || echo dry-run)"
echo "ADR home: $ADR_HOME/"
echo ""

# Walk every file under repo-baseline (preserves dir structure relative to root).
while IFS= read -r src; do
  rel="${src#$BASELINE_ROOT/}"
  # Skip *.tpl files — those are templated by the agent at scaffold time
  # (PROJECTS.md.tpl) and are not direct copies. scripts/lint-orphan-templates.sh keeps this
  # list honest: a .tpl no phase, command or script renders is a FAIL, not a quiet passenger.
  [[ "$rel" == *.tpl ]] && continue

  tgt="$TARGET/$rel"
  processed=$((processed + 1))

  if [[ "$ADR_HOME" != "ai/decisions" && "$rel" == ai/decisions/* && ! -f "$tgt" ]]; then
    echo "  SKIP-ADR  $rel  (this project keeps its ADRs in $ADR_HOME/)"
    nooped=$((nooped + 1))
    continue
  fi

  if [[ ! -f "$tgt" && -n "$RETIRED_PACKS" && "$rel" == .claude/templates/snippets/precedents/* ]] \
     && [[ " $RETIRED_PACKS " == *" $(basename "$rel" .md) "* ]]; then
    echo "  SKIP-RETIRED  $rel  (the $(basename "$rel" .md) pack is retired here)"
    nooped=$((nooped + 1))
    continue
  fi

  if [[ ! -f "$tgt" ]]; then
    # ADD
    if [[ $APPLY -eq 1 ]]; then
      mkdir -p "$(dirname "$tgt")"
      cp "$src" "$tgt"
    fi
    echo "  ADD       $rel"
    added=$((added + 1))
    continue
  fi

  if files_identical "$src" "$tgt"; then
    nooped=$((nooped + 1))
    continue
  fi

  if has_markers "$tgt" && has_markers "$src"; then
    # Both sides have managed markers — sync managed regions only.
    if sync_managed_regions "$src" "$tgt"; then
      echo "  SYNC      $rel  (managed regions updated; user content preserved)"
      synced=$((synced + 1))
    else
      nooped=$((nooped + 1))
    fi
    continue
  fi

  # The file exists and differs. That is TWO situations needing opposite answers, and collapsing
  # them is why a shipped fix never reached an installed project: a hook carrying a command
  # injection was reported KEEP-OURS and left exactly as it was, the run exiting 0.
  #
  #   an OLDER VERSION OF OURS  → the user never touched it; update it, they are owed the fix
  #   something a HUMAN WROTE   → theirs; keep it
  #
  # `.baseline-hashes` records every version this repo has shipped, which turns the question into
  # a lookup instead of a guess. An unknown hash counts as user content.
  if is_shipped_version "$rel" "$tgt"; then
    if [[ $APPLY -eq 1 ]]; then
      mkdir -p "$backup_dir/$(dirname "${tgt#$TARGET/}")"
      cp "$tgt" "$backup_dir/${tgt#$TARGET/}"
      cp "$src" "$tgt"
    fi
    echo "  UPDATE    $rel  (an older version we shipped — not user content)"
    updated=$((updated + 1))
    continue
  fi

  echo "  KEEP-OURS $rel  (differs from every version we shipped — treated as yours)"
  # /ship once offered a note slot inside the file for the project's delivery rules. A project that
  # filled it keeps the file forever and takes no later /ship fix; the rules belong in CLAUDE.md.
  if [[ "$rel" == .claude/commands/ship.md ]] && grep -qE '^> \*\*In this repo' "$tgt"; then
    echo "            → its '> **In this repo**' note holds the project's delivery rules: move them into CLAUDE.md, then delete $rel to take the baseline's /ship"
  fi
  kept=$((kept + 1))
  case "$rel" in
    .claude/hooks/*.sh|.claude/scripts/*.py) kept_executables+=("$rel") ;;
  esac
  if [[ $STRICT -eq 1 ]]; then
    strict_violations=$((strict_violations + 1))
  fi
# Every file of the baseline is delivered; the exceptions are named. An extension list used to stand
# here and dropped, in silence, each kind it did not know: first the `*.py` scripts the Stop hook
# calls, then the extensionless git hooks and `.claude/.gitignore`.
done < <(find -L "$BASELINE_ROOT" -type f ! -name '.baseline-hashes' ! -name '.gitkeep' ! -name '.DS_Store' ! -name '*.tpl' ! -name '*.pyc' | sort)

echo ""
echo "=== summary ==="
echo "Processed:        $processed"
echo "ADD:              $added"
echo "UPDATE (stale):   $updated"
echo "SYNC (managed):   $synced"
echo "KEEP-OURS:        $kept"
echo "NO-OP:            $nooped"

# The rule imports run BEFORE the hook proposal below: wire-rule-imports.sh registers
# inject-path-rules.sh itself, and a proposal computed before that offered it, then dropped it
# on the next run — a second refresh that changed the ledger with nothing new decided.
# --- Make the rules this script just installed actually LOAD -------------------------------
# `.claude/rules/` is inert without `@.claude/rules/…` imports in the project CLAUDE.md — see
# .claude/rules/README.md and scripts/wire-rule-imports.sh for the full history. Baseline sync
# is where a CLAUDE.md is decided, so it is where the imports belong. This never rewrites the
# user's CLAUDE.md: wire-rule-imports.sh only maintains one clearly-marked managed block.
if [[ -d "$TARGET/.claude/rules" ]]; then
  echo ""
  echo "=== rule imports (the reviewable always-on list; Claude Code loads rules without paths: on its own) ==="
  if [[ -x "$SELF_DIR/wire-rule-imports.sh" || -f "$SELF_DIR/wire-rule-imports.sh" ]]; then
    # `|| true` swallowed everything, including wire-rule-imports.sh's DELIBERATE refusals — its
    # "refusing to write an empty CLAUDE.md" guard exits 1, and this parent then printed a clean
    # summary and exited 0 while the rules were never imported. A refusal that nobody can hear is
    # not a guard. Report it and carry it into this script's exit status.
    # Capture the status BEFORE testing it. Inside `if ! cmd; then`, `$?` is the result of the
    # negated test — always 0 — so this line reported "exit 0" for every refusal and every crash
    # alike. A diagnostic that cannot be right is worse than none: it says the run succeeded
    # inside the sentence explaining that it failed.
    wire_rc=0
    bash "$SELF_DIR/wire-rule-imports.sh" "$TARGET" $([[ $APPLY -eq 1 ]] && echo --apply) || wire_rc=$?
    # Exit 3 is DOCUMENTED as advisory: the foundational rules were wired and only the pack rules
    # overflow the token budget — a deliberate refusal to import ~45k tokens on every turn, not a
    # breakage. Escalating it to a failed run marked a healthy sync INCOMPLETE and returned 1, which
    # is how a real failure stops being distinguishable from a working project with many rules.
    if [[ $wire_rc -eq 3 ]]; then
      echo "  NOTE wire-rule-imports.sh wired the foundational rules; pack rules exceed the budget"
      echo "       and were deliberately NOT imported. See its output above to scope them by path."
    elif [[ $wire_rc -ne 0 ]]; then
      echo "  WARN wire-rule-imports.sh refused or failed (exit $wire_rc) — .claude/rules/ may not load."
      wire_failed=1
    fi
  else
    echo "  WARN wire-rule-imports.sh not found beside this script — run it manually or .claude/rules/ will not load."
  fi
fi

# --- When a run stops to ask the person: askPolicy (templates/snippets/ask-policy.md) ----------
# A tracked setting in .claude/task-flow.json. Only a CREATE run writes the recommended policy: a
# refresh or an enhance that set one would switch an existing project from ask-and-wait to
# decide/park/end in the middle of its work, and its cards in flight would then fail the close for
# a Decisions list they were never asked to keep. Any other mode dry-runs it and prints the one
# command that sets it; a project's own value is never touched. A refusal is reported, never swallowed.
echo ""
echo "=== ask policy (.claude/task-flow.json askPolicy) ==="
if [[ -f "$SELF_DIR/task-file.py" ]] && command -v python3 >/dev/null 2>&1; then
  policy_rc=0
  policy_apply=""
  [[ $APPLY -eq 1 && "$MODE" == "create" ]] && policy_apply="--apply"
  policy_out="$(python3 "$SELF_DIR/task-file.py" policy --init --repo="$TARGET" $policy_apply 2>&1)" || policy_rc=$?
  # A run that sets nothing here prints only the closing line: the dry-run text of the command it
  # asked would read as if this whole run were dry.
  [[ -z "$policy_apply" && $APPLY -eq 1 && $policy_rc -eq 0 ]] || printf '%s\n' "$policy_out" | sed 's/^/  /'
  if [[ $policy_rc -ne 0 ]]; then
    echo "  WARN askPolicy not written (exit $policy_rc) — runs keep today's behaviour until it is set by hand."
  elif [[ -z "$policy_apply" ]] && grep -qE "would (write|add)" <<<"$policy_out"; then
    echo "  askPolicy: not set — runs keep today's behaviour (ask and wait). To set the recommended policy: python3 \"$SELF_DIR/task-file.py\" policy --init --apply --repo=\"$TARGET\""
  fi
else
  echo "  WARN task-file.py or python3 missing — askPolicy not written; runs keep today's behaviour."
fi

# KEEP-OURS is the right call for a file a human edited — but staying SILENT about it is not.
# These are executable guards that run on every edit, not prose. Ours have changed since the
# copy in this repo was taken, and a change to a guard is usually a fix to something it failed
# to catch. Keeping the user's version while saying nothing means a fix we shipped is withheld
# and nobody knows. MEASURED: on a real installed project, 4 hooks sat in this state — one of
# them a security guard — while the run printed a clean summary and exited 0.
#
# This does not overwrite anything. It names what is being withheld so the choice is the
# user's rather than the script's.
# A hook DELIVERED but NOT WIRED never runs. `settings.json` is where every hook is registered,
# and it is almost always KEEP-OURS — the user has edited it, and overwriting it would take their
# permissions and env with it. So a hook added by this run lands on disk and stays inert, with the
# ADD row above reading like a success.
#
# MEASURED: module-boundaries.sh was ADDed to three installed projects; two never wired it. Nothing
# said so. The withheld-guards advisory below does not cover this — settings.json is not a *.sh
# under .claude/hooks, so it is invisible to that list. This is the check that sees it.
if [[ -f "$TARGET/.claude/settings.json" && -f "$BASELINE_ROOT/.claude/settings.json" ]]; then
  unwired=()
  while IFS= read -r hook_rel; do
    [[ -n "$hook_rel" ]] || continue
    hb="$(basename "$hook_rel")"
    # only worth reporting when the file is actually present in the target
    [[ -f "$TARGET/.claude/hooks/$hb" ]] || continue
    # A user may register hooks in settings.local.json instead — checking only settings.json
    # would report a wired hook as inert. VERIFIED on two installed projects: local settings
    # there carry `permissions` and no hooks, so the finding below is real, not an artifact.
    wired_somewhere=0
    for sf in "$TARGET/.claude/settings.json" "$TARGET/.claude/settings.local.json"; do
      [[ -f "$sf" ]] || continue
      grep -q "hooks/$hb" "$sf" 2>/dev/null && { wired_somewhere=1; break; }
    done
    [[ $wired_somewhere -eq 0 ]] && unwired+=("$hb")
  done < <(grep -oE '\.claude/hooks/[a-z0-9-]+\.sh' "$BASELINE_ROOT/.claude/settings.json" | sort -u)

  # --wire-hooks REGISTERS the missing ones. Opt-in and separate from --apply on purpose:
  # settings.json holds the user's permissions and their own hook entries, and merging into it is
  # a different kind of act than replacing a file we shipped. The merge is additive and matches on
  # hook BASENAME, so an entry the user wrote their own way — `bash .claude/hooks/x.sh` where we
  # ship `cd "$CLAUDE_PROJECT_DIR" && .claude/hooks/x.sh` — is left exactly as it is, not doubled.
  # A hook wired for SOME of its tools is not wired: the merge goes per (event, matcher, hook)
  # (_merge-hook-wiring.py), so it runs whenever settings exist, not only when a name is missing.
  if [[ $WIRE -eq 1 && $APPLY -eq 1 ]] && command -v python3 >/dev/null 2>&1; then
    cp "$TARGET/.claude/settings.json" "${TMPDIR:-/tmp}/settings-before.$$"
    if _wired=$(python3 "$SELF_DIR/_merge-hook-wiring.py" --only-present="$TARGET/.claude/hooks" \
         "$BASELINE_ROOT/.claude/settings.json" "$TARGET/.claude/settings.json"); then
      if [[ -n "$_wired" ]]; then
        mkdir -p "$backup_dir/.claude"
        cp "${TMPDIR:-/tmp}/settings-before.$$" "$backup_dir/.claude/settings.json"
        echo ""
        _n_wired=$(printf '%s\n' "$_wired" | grep -c .) || _n_wired=0
        echo "=== wired $_n_wired hook entr(ies) into .claude/settings.json ==="
        printf '%s\n' "$_wired" | sed 's/^/  /'
        echo "Backup of the previous settings.json: $backup_dir/.claude/settings.json"
      fi
      unwired=()
    else
      echo "WARN — could not merge hook wiring; settings.json left untouched." >&2
    fi
    rm -f "${TMPDIR:-/tmp}/settings-before.$$"
  fi

  # THE PROPOSAL IS A FILE, NOT A SENTENCE. The project's settings.json is never written without
  # --wire-hooks, so the exact merge is written beside the ledger as a diff a person applies with
  # one command (`git apply .claude/_proposed-settings-hooks.diff`), and the ledger names it.
  # MEASURED: a refresh installed the orchestrator's four guards (artifact-ownership, test-lock,
  # persist-review, persist-verdict) unwired while its Premise says they enforce P6 and P12.
  # Built from the merge itself, so it is complete: test-lock on `Bash` and the
  # `Read|Grep|Glob|Agent|Task` group are proposed even when the hook's name is wired elsewhere.
  _proposed=""
  if [[ ! ( $WIRE -eq 1 && $APPLY -eq 1 ) && -f "$TARGET/.claude/settings.json" ]] && command -v python3 >/dev/null 2>&1; then
    _prop_dir=$(mktemp -d "${TMPDIR:-/tmp}/settings-proposal.XXXXXX")
    cp "$TARGET/.claude/settings.json" "$_prop_dir/settings.json"
    _proposed=$(python3 "$SELF_DIR/_merge-hook-wiring.py" --only-present="$TARGET/.claude/hooks" --with-deny \
      "$BASELINE_ROOT/.claude/settings.json" "$_prop_dir/settings.json") || _proposed=""
    if [[ -z "$_proposed" && $APPLY -eq 1 && -f "$TARGET/.claude/_proposed-settings-hooks.diff" ]]; then
      # Applied (or wired by hand) since the last run: the proposal and its ledger row are spent.
      rm -f "$TARGET/.claude/_proposed-settings-hooks.diff"
      if [[ -f "$TARGET/.claude/_refresh-decisions.md" ]]; then
        grep -vF '`settings/hooks` → PROPOSED' "$TARGET/.claude/_refresh-decisions.md" > "$_prop_dir/ledger" || true
        cp "$_prop_dir/ledger" "$TARGET/.claude/_refresh-decisions.md"
      fi
    fi
    if [[ -n "$_proposed" ]]; then
      _prop="$TARGET/.claude/_proposed-settings-hooks.diff"
      _n_prop=$(printf '%s\n' "$_proposed" | grep -c .) || _n_prop=0
      _names_prop=$(printf '%s\n' "$_proposed" | sed 's/^+ //' | tr '\n' ';' | sed 's/;$//; s/;/; /g')
      if [[ $APPLY -eq 1 ]]; then
        diff -u --label a/.claude/settings.json --label b/.claude/settings.json \
          "$TARGET/.claude/settings.json" "$_prop_dir/settings.json" > "$_prop_dir/proposal.diff" || true
        cmp -s "$_prop_dir/proposal.diff" "$_prop" 2>/dev/null || cp "$_prop_dir/proposal.diff" "$_prop"
        _ledger="$TARGET/.claude/_refresh-decisions.md"
        [[ -f "$_ledger" ]] || printf '# Refresh decisions ledger (M35)\n\n---\n' > "$_ledger"
        # The row is updated WHERE IT STANDS, and only when its content changed (the date aside):
        # deleting it and appending it at the end on every run moved it past the merge engine's
        # rows, so each writer reordered what the other wrote and the ledger never settled.
        _row=$(printf -- '- `settings/hooks` → PROPOSED (%s) — %d baseline hook entr(ies) not wired for their tools, or permission denial(s) missing (%s): DECISION FOR THE PERSON — `git apply .claude/_proposed-settings-hooks.diff` wires them; settings.json was not written' \
          "$(date +%Y-%m-%d)" "$_n_prop" "$_names_prop")
        python3 -c '
import re, sys
path, row = sys.argv[1], sys.argv[2]
key = "`settings/hooks` →"
lines = open(path, encoding="utf-8").read().split("\n")
undated = lambda l: re.sub(r"\(\d{4}-\d{2}-\d{2}\)", "()", l)
hit = [i for i, l in enumerate(lines) if key in l]
if hit and undated(lines[hit[0]]) == undated(row):
    sys.exit(0)
if hit:
    lines[hit[0]] = row
    for i in reversed(hit[1:]):
        del lines[i]
else:
    while lines and not lines[-1].strip():
        lines.pop()
    lines += [row, ""]
open(path, "w", encoding="utf-8").write("\n".join(lines))
' "$_ledger" "$_row"
        echo ""
        echo "=== proposed wiring written to .claude/_proposed-settings-hooks.diff (named in the ledger) ==="
      else
        echo ""
        echo "=== would write the proposed wiring to .claude/_proposed-settings-hooks.diff ==="
      fi
    fi
    rm -r "$_prop_dir"
  fi

  # VERIFICATION IS OFF until persist-verdict.sh runs. The verifier holds no Write tool: its verdict
  # reaches ai/runs/<run_id>/verdict.json only through that SubagentStop hook, and the card's record
  # (requirements-check record 10) refuses a card with none. A project whose settings.json is its
  # own gets the wiring as a proposal above — said here once, loudly, never buried in the ledger.
  _verdict_off=0
  if printf '%s\n' "${unwired[@]:-}" | grep -qx 'persist-verdict.sh' \
     || printf '%s\n' "$_proposed" | grep -q 'persist-verdict.sh'; then
    _verdict_off=1
  fi
  if [[ $_verdict_off -eq 1 ]]; then
    echo ""
    echo "=== VERIFICATION IS OFF — persist-verdict.sh is not wired in .claude/settings.json ==="
    echo "The verifier cannot write its verdict without it: /add-feature (T1-T3) and /fix-bug get no"
    echo "verdict.json, and every card built under /task is refused at its PR and review move until it"
    echo "is wired. Wire it: git apply .claude/_proposed-settings-hooks.diff (or --apply --wire-hooks)."
  fi

  if [[ ${#unwired[@]} -gt 0 ]]; then
    echo ""
    echo "=== ${#unwired[@]} hook(s) on disk but NOT WIRED — they will never run ==="
    echo "Your .claude/settings.json is yours and was not touched, so a hook this run added is"
    echo "present but unregistered. Copy its entry from the baseline to switch it on:"
    for u in "${unwired[@]}"; do
      echo "  $u   — see $BASELINE_ROOT/.claude/settings.json"
    done
    echo "Or re-run with --apply --wire-hooks to merge the missing entries (additive; backed up)."
  fi
fi

if [[ ${#kept_executables[@]} -gt 0 ]]; then
  echo ""
  echo "=== withheld from ${#kept_executables[@]} guard(s) — yours, so not touched ==="
  echo "These run on every edit and differ from every version we shipped, so they are treated as"
  echo "yours. Our copies have changed since; a change to a guard is usually a fix. Diff each"
  echo "against the baseline and port what you want — nothing here was modified:"
  for k in "${kept_executables[@]}"; do
    echo "  diff \"$TARGET/$k\" \"$BASELINE_ROOT/$k\""
  done
fi

if [[ $APPLY -eq 1 && ($added -gt 0 || $synced -gt 0 || $updated -gt 0) ]]; then
  echo ""
  # Only announce a backup directory that EXISTS. HISTORY: this line printed unconditionally
  # from the counters, and the counters include rows whose write path never created the dir —
  # so a user who trusted the message and went to roll back found nothing at the advertised
  # path. Two scripts shipped that bug; both now check.
  if [[ -d "$backup_dir" ]]; then
    echo "Backups: $backup_dir/"
  else
    echo "Backups: (none taken — every change was an ADD of a file that did not exist)"
  fi
fi

if [[ $APPLY -eq 0 ]]; then
  echo ""
  echo "Dry run — pass --apply to execute."
fi

if [[ $STRICT -eq 1 && $strict_violations -gt 0 ]]; then
  echo ""
  echo "REFUSED — --strict + $strict_violations KEEP-OURS row(s)." >&2
  exit 1
fi

# A rules-import refusal is a real failure of this run: the baseline landed but .claude/rules/ is
# not wired, so the project loads none of them. Exiting 0 on that reported a success that had not
# happened.
if [[ $wire_failed -eq 1 ]]; then
  echo ""
  echo "INCOMPLETE — baseline synced, but wire-rule-imports.sh did not complete; .claude/rules/ may not load." >&2
  exit 1
fi

exit 0
