#!/usr/bin/env bash
# test-baseline-sync-advisory.sh — apply-baseline-sync must SAY what it is withholding.
#
# WHY THIS EXISTS. KEEP-OURS is the correct decision for a file a human edited: overwriting it
# would destroy their work. But the decision was reported and then dropped, so a project whose
# guard had been edited stopped receiving every later fix to that guard and the run still printed
# a clean summary and exited 0.
#
# MEASURED on three real installed projects before the advisory existed: 4 / 1 / 0 executable
# guards sat in exactly that state. One was a security guard.
#
# What is asserted here is the DIFFERENCE between "kept, and you were told" and "kept, silently".
# Overwriting is NOT asserted — keeping the user's file is the behaviour we want to preserve.
set -euo pipefail
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ${OSTYPE:-} != msys ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}

SCRIPT_DIR="$(cd "$(dirname "$(readlink "${BASH_SOURCE[0]}" || echo "${BASH_SOURCE[0]}")")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
BASELINE="$REPO_ROOT/templates/repo-baseline"

pass=0; fail=0
ok()  { pass=$((pass+1)); printf '  ok   %s\n' "$1"; }
bad() { fail=$((fail+1)); printf '  FAIL %s\n' "$1"; }

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

# ---- case A: a guard the user edited -> KEEP-OURS *and named in the advisory* -------------------
A="$TMP/edited"; mkdir -p "$A/.claude/hooks"
printf '#!/usr/bin/env bash\n# my own version\nexit 0\n' > "$A/.claude/hooks/session-start.sh"
out="$(bash "$REPO_ROOT/scripts/apply-baseline-sync.sh" "$A" 2>&1)" || true

grep -q "KEEP-OURS .claude/hooks/session-start.sh" <<<"$out" \
  && ok "user-edited guard is kept, not overwritten" \
  || bad "user-edited guard was not reported KEEP-OURS"

grep -q "withheld from" <<<"$out" \
  && ok "the run announces that something is being withheld" \
  || bad "SILENT KEEP-OURS: no advisory printed for an edited guard"

echo "$out" | sed -n '/withheld from/,$p' | grep -q "session-start.sh" \
  && ok "the advisory names the specific guard" \
  || bad "advisory printed but does not name the guard"

grep -q "my own version" "$A/.claude/hooks/session-start.sh" \
  && ok "the user's content is still on disk (dry run wrote nothing)" \
  || bad "the user's file was modified"

# ---- case B: no edited guards -> no advisory, and no empty-array crash under set -u -------------
B="$TMP/clean"; mkdir -p "$B/.claude/hooks"
cp "$BASELINE/.claude/hooks/session-start.sh" "$B/.claude/hooks/session-start.sh"
rc=0; out2="$(bash "$REPO_ROOT/scripts/apply-baseline-sync.sh" "$B" 2>&1)" || rc=$?

[ "$rc" -eq 0 ] && ok "clean target exits 0" || bad "clean target exited $rc"
grep -qiE "unbound variable|bad substitution" <<<"$out2" \
  && bad "empty-array path errored (bash 3.2 set -u trap)" \
  || ok "empty advisory list does not trip set -u"
grep -q "withheld from" <<<"$out2" \
  && bad "advisory printed when nothing was withheld" \
  || ok "no advisory when nothing is withheld"

# ---- case C: a hook DELIVERED but not registered -> reported as inert ---------------------------
# A hook that no settings file names never runs. settings.json is nearly always KEEP-OURS, so a
# hook this script ADDs lands on disk and stays dead while the ADD row reads like a success.
# MEASURED: 7 and 11 such hooks on two installed projects, including secret-scan and pre-edit-guard.
C="$TMP/unwired"; mkdir -p "$C/.claude/hooks"
cp "$BASELINE/.claude/hooks/secret-scan.sh" "$C/.claude/hooks/secret-scan.sh"
printf '{"permissions":{}}\n' > "$C/.claude/settings.json"
out3="$(bash "$REPO_ROOT/scripts/apply-baseline-sync.sh" "$C" 2>&1)" || true

grep -q "NOT WIRED" <<<"$out3" \
  && ok "a delivered-but-unregistered hook is reported" \
  || bad "SILENT: hook on disk, absent from settings.json, not reported"

echo "$out3" | sed -n '/NOT WIRED/,$p' | grep -q "secret-scan.sh" \
  && ok "the unwired report names the hook" \
  || bad "unwired report does not name the hook"

# ---- case D: wired in settings.local.json -> NOT reported (precision) ---------------------------
# A user may register hooks in local settings. Reading only settings.json would call a live hook
# dead — a false alarm on a healthy project, which is worse than saying nothing.
D="$TMP/localwired"; mkdir -p "$D/.claude/hooks"
cp "$BASELINE/.claude/hooks/secret-scan.sh" "$D/.claude/hooks/secret-scan.sh"
printf '{"permissions":{}}\n' > "$D/.claude/settings.json"
printf '{"hooks":{"PreToolUse":[{"hooks":[{"command":".claude/hooks/secret-scan.sh"}]}]}}\n' > "$D/.claude/settings.local.json"
out4="$(bash "$REPO_ROOT/scripts/apply-baseline-sync.sh" "$D" 2>&1)" || true

echo "$out4" | sed -n '/NOT WIRED/,$p' | grep -q "secret-scan.sh" \
  && bad "false alarm: hook wired in settings.local.json reported as inert" \
  || ok "a hook wired in local settings is not called dead"

# ---- case E: --wire-hooks registers what is missing, and touches nothing else -------------------
# The file being edited holds the user's permissions and their own hook entries. Adding to it must
# not reformat their entries, duplicate a hook they wired their own way, or drop a key.
E="$TMP/wire"; mkdir -p "$E/.claude/hooks"
cp "$BASELINE"/.claude/hooks/*.sh "$E/.claude/hooks/" 2>/dev/null || true
cat > "$E/.claude/settings.json" <<'JSON'
{
  "permissions": { "allow": ["Bash(ls:*)"] },
  "hooks": {
    "PostToolUse": [
      { "matcher": "Edit", "hooks": [ { "type": "command", "command": "bash .claude/hooks/post-edit-check.sh" } ] }
    ]
  }
}
JSON
before="$(cat "$E/.claude/settings.json")"
bash "$REPO_ROOT/scripts/apply-baseline-sync.sh" "$E" >/dev/null 2>&1 || true
[ "$before" = "$(cat "$E/.claude/settings.json")" ] \
  && ok "without --wire-hooks, settings.json is not touched" \
  || bad "settings.json changed without --wire-hooks"

bash "$REPO_ROOT/scripts/apply-baseline-sync.sh" "$E" --apply --wire-hooks >/dev/null 2>&1 || true
python3 - "$E/.claude/settings.json" <<'PYCHK'
import json, re, sys
d = json.load(open(sys.argv[1]))
names, runs_for = [], []
for ev, gs in (d.get("hooks") or {}).items():
    for g in gs:
        for e in g.get("hooks") or []:
            hs = re.findall(r"hooks/([a-z0-9-]+\.sh)", e.get("command", ""))
            names += hs
            for t in (g.get("matcher") or "*").split("|"):
                runs_for += [(ev, t, h) for h in hs]
checks = {
    "permissions survived": d.get("permissions", {}).get("allow") == ["Bash(ls:*)"],
    # A hook may sit in two groups (test-lock on the edit tools AND on Bash, as the baseline wires
    # it); what must never happen is one hook running twice for the same tool.
    "no hook runs twice for one tool": len(runs_for) == len(set(runs_for)),
    "user's own command form kept": any(
        e.get("command") == "bash .claude/hooks/post-edit-check.sh"
        for gs in d["hooks"].values() for g in gs for e in (g.get("hooks") or [])),
    "missing hooks added": "secret-scan.sh" in names,
}
for k, v in checks.items():
    print(("ok   " if v else "FAIL ") + k)
sys.exit(0 if all(checks.values()) else 1)
PYCHK
if [ $? -eq 0 ]; then pass=$((pass+4)); else fail=$((fail+1)); fi

# ---- case F: an advisory rules-import code is not a failed run ----------------------------------
# wire-rule-imports.sh exit 3 is documented as advisory: foundational rules wired, pack rules left
# out because importing them would cost ~45k tokens every turn. Treating it as a failure marked a
# healthy sync INCOMPLETE and returned 1. MEASURED on a real monorepo with 20 rules on disk.
F="$TMP/advisory"; mkdir -p "$F/.claude/rules"
cp "$BASELINE"/.claude/rules/*.md "$F/.claude/rules/" 2>/dev/null || true
# The baseline ships ~6k tokens of rules — under the 12k budget, so copying it alone never reaches
# the over-budget branch and this case silently asserted nothing. Pad past the budget on purpose.
i=0
while [ $i -lt 8 ]; do
  {
    printf '# Padding rule %s\n\n' "$i"
    j=0; while [ $j -lt 200 ]; do
      printf 'This line exists to push the always-tier rule set past the import budget.\n'
      j=$((j+1))
    done
  } > "$F/.claude/rules/zz-padding-$i.md"
  i=$((i+1))
done
printf '# Project\n' > "$F/CLAUDE.md"
rcF=0; outF="$(bash "$REPO_ROOT/scripts/apply-baseline-sync.sh" "$F" 2>&1)" || rcF=$?
[ "$rcF" -eq 0 ] && ok "an over-budget rule set is not a failed run" \
                 || bad "advisory rules-import code escalated to exit $rcF"
grep -q "INCOMPLETE" <<<"$outF" \
  && bad "healthy sync reported INCOMPLETE over an advisory code" \
  || ok "no INCOMPLETE banner on an advisory code"

# ---- case G: the reported exit code is the REAL one ---------------------------------------------
# `$?` inside `if ! cmd; then` is the result of the negated test — always 0 — so the WARN line
# printed "exit 0" for every refusal and every crash alike: a diagnostic that says the run
# succeeded inside the sentence explaining that it failed.
grep -q 'wire_rc=\$?' "$REPO_ROOT/scripts/apply-baseline-sync.sh" \
  && ok "wire-rule-imports status is captured before it is tested" \
  || bad "exit status read after the test — it can only ever report 0"

# ---- case H: unwired hooks become a proposed settings.json diff, named in the ledger -----------
# settings.json is the project's: a refresh never writes it without --wire-hooks. The merge it
# would make is written as a diff beside the ledger, the ledger names it, and the diff applies.
H="$TMP/unwired"; mkdir -p "$H/.claude"
# inject-path-rules is pre-wired: wire-rule-imports.sh registers that one hook itself (announced,
# backed up), which is a separate, older contract from the proposal this case pins.
printf '{\n  "permissions": { "allow": ["Bash(ls:*)"] },\n  "hooks": { "PreToolUse": [ { "matcher": "Edit|Write|MultiEdit", "hooks": [ { "type": "command", "command": ".claude/hooks/inject-path-rules.sh" } ] } ] }\n}\n' > "$H/.claude/settings.json"
cp "$H/.claude/settings.json" "$TMP/settings.orig"
( cd "$H" && git init -q && git add -A && git -c user.email=t@t -c user.name=t commit -qm base ) >/dev/null 2>&1
outH="$(bash "$REPO_ROOT/scripts/apply-baseline-sync.sh" "$H" --apply 2>&1)" || true
grep -q "=== VERIFICATION IS OFF — persist-verdict.sh is not wired" <<<"$outH" \
  && ok "the run says loudly that verification is off until persist-verdict.sh is wired" \
  || bad "persist-verdict.sh left unwired and the run did not say verification is off"
cmp -s "$H/.claude/settings.json" "$TMP/settings.orig" \
  && ok "settings.json was not written" || bad "settings.json was written without --wire-hooks"
[ -s "$H/.claude/_proposed-settings-hooks.diff" ] \
  && ok "the proposed wiring is a diff file" || bad "no proposed diff written"
grep -q '`settings/hooks` → PROPOSED' "$H/.claude/_refresh-decisions.md" 2>/dev/null \
  && ok "the ledger names the proposal for a person" || bad "ledger does not name the proposal"
( cd "$H" && git apply --check .claude/_proposed-settings-hooks.diff ) >/dev/null 2>&1 \
  && ok "the proposal applies cleanly with git apply" || bad "the proposed diff does not apply"

# ---- case I: a hook wired for SOME of its tools is proposed for the rest (Q3-b) -----------------
# The baseline wires test-lock on the edit tools AND on Bash, and artifact-ownership on the edit
# tools AND on Read|Grep|Glob|Agent|Task. A dedupe by hook name proposed neither second entry: a
# test lock a Bash `sed -i` walks past. The proposal goes per (event, matcher, hook).
I="$TMP/partial"; mkdir -p "$I/.claude/hooks"
for h in test-lock artifact-ownership inject-path-rules judge-bash-guard; do
  printf '#!/bin/sh\nexit 0\n' > "$I/.claude/hooks/$h.sh"
done
printf '{\n  "hooks": { "PreToolUse": [ { "matcher": "Edit|Write|MultiEdit", "hooks": [ { "type": "command", "command": ".claude/hooks/inject-path-rules.sh" }, { "type": "command", "command": ".claude/hooks/test-lock.sh" }, { "type": "command", "command": ".claude/hooks/artifact-ownership.sh" } ] } ] }\n}\n' > "$I/.claude/settings.json"
( cd "$I" && git init -q && git add -A && git -c user.email=t@t -c user.name=t commit -qm base ) >/dev/null 2>&1
bash "$REPO_ROOT/scripts/apply-baseline-sync.sh" "$I" --apply >/dev/null 2>&1 || true
( cd "$I" && git apply .claude/_proposed-settings-hooks.diff ) >/dev/null 2>&1
outI="$(bash "$REPO_ROOT/scripts/apply-baseline-sync.sh" "$I" 2>&1)" || true
grep -q "VERIFICATION IS OFF" <<<"$outI" \
  && bad "verification reported off where persist-verdict.sh is wired" \
  || ok "no verification-off banner once persist-verdict.sh is wired"
python3 - "$I/.claude/settings.json" <<'PYCHK'
import json, sys
d = json.load(open(sys.argv[1]))
def runs(hook, tool):
    return any(tool in (g.get("matcher") or "*").split("|") and
               any(hook in (e.get("command") or "") for e in g.get("hooks") or [])
               for g in d["hooks"].get("PreToolUse", []))
def count(hook, tool):
    return sum(1 for g in d["hooks"].get("PreToolUse", []) if tool in (g.get("matcher") or "").split("|")
               for e in g.get("hooks") or [] if hook in (e.get("command") or ""))
checks = {
    "test-lock proposed on Bash": runs("test-lock.sh", "Bash"),
    "artifact-ownership proposed on Read": runs("artifact-ownership.sh", "Read"),
    "judge-bash-guard proposed on Task": runs("judge-bash-guard.sh", "Task"),
    "test-lock not doubled on Edit": count("test-lock.sh", "Edit") == 1,
    # The review stamps' write denials ride in the same proposal (a permissions hunk).
    "the baseline's env lines proposed": d.get("env", {}).get("PYTHONUTF8") == "1",
    "reviews/** write denial proposed": "Write(ai/runs/**/reviews/**)" in d.get("permissions", {}).get("deny", []),
}
for k, v in checks.items():
    print(("ok   " if v else "FAIL ") + k)
sys.exit(0 if all(checks.values()) else 1)
PYCHK
if [ $? -eq 0 ]; then pass=$((pass+4)); else fail=$((fail+1)); fi

# ---- case J: a project's delivery rules never freeze /ship ----------------------------------------
# A slot for the project's release and branch rules inside commands/ship.md made the file the
# project's the moment it was filled: KEEP-OURS on every refresh, never another /ship fix. The rules
# live in the project (CLAUDE.md, task-flow.json's git block), and /ship reads them there, so a
# project that wrote them still takes an upstream /ship change.
SHIP=".claude/commands/ship.md"
grep -q "live in the project, never in this file" "$BASELINE/$SHIP" \
  && ok "/ship reads the project's delivery rules from the project, not from itself" \
  || bad "/ship invites the project to write its rules into the baseline file"
prev="$(git -C "$REPO_ROOT" log --format=%H -- "templates/repo-baseline/$SHIP" | sed -n 2p)"
J="$TMP/delivery"; mkdir -p "$J/.claude/commands"
git -C "$REPO_ROOT" show "$prev:templates/repo-baseline/$SHIP" > "$J/$SHIP"
printf '# Project\n\n## Delivery\n- release: the project release script, never /ship\n- PRs into staging and main\n' > "$J/CLAUDE.md"
cp "$J/CLAUDE.md" "$TMP/claude.orig"
outj="$(bash "$REPO_ROOT/scripts/apply-baseline-sync.sh" "$J" --apply 2>&1)" || true
grep -q "UPDATE    $SHIP" <<<"$outj" \
  && ok "an older /ship is updated while the project's rules sit in CLAUDE.md" \
  || bad "an older /ship was not updated: $(echo "$outj" | grep "$SHIP")"
cmp -s "$J/$SHIP" "$BASELINE/$SHIP" && ok "/ship now carries the upstream change" || bad "/ship did not take the upstream change"
# The sync may add its own managed rule-import block to CLAUDE.md; the project's lines must all stay.
missing="$(grep -vxF -f "$J/CLAUDE.md" "$TMP/claude.orig" || true)"
[ -z "$missing" ] && ok "the project's delivery rules are untouched" || bad "CLAUDE.md lost the project's lines: $missing"

# ---- case J2: a project that already wrote its rules into ship.md is told how to move them ------
J2="$TMP/delivery-in-ship"; mkdir -p "$J2/.claude/commands"
{ sed -n 1,7p "$BASELINE/$SHIP"; printf '> **In this repo (wins over the generic flow below).** Releases go through the project script.\n\n'; sed -n '8,$p' "$BASELINE/$SHIP"; } > "$J2/$SHIP"
outj2="$(bash "$REPO_ROOT/scripts/apply-baseline-sync.sh" "$J2" 2>&1)" || true
grep -q "KEEP-OURS $SHIP" <<<"$outj2" && ok "a ship.md holding the project's note is kept" || bad "a ship.md with the note was not kept"
echo "$outj2" | grep -A1 "KEEP-OURS $SHIP" | grep -q "move them into CLAUDE.md, then delete" \
  && ok "the run says how to move the note and take the baseline's /ship" || bad "SILENT: nothing tells the project to move its ship.md note"
grep -q "move them into CLAUDE.md" <<<"$out2" && bad "the move advice printed for a project with no note" || ok "no move advice without the note"

# ---- case J3: the devops pack's /release never stands in for the project's own release ----------
# A project whose "release" is its own script or pipeline met a pack command of the same name that
# planned and executed a release of its own. /release now reads the project's rule where /ship does
# (CLAUDE.md and its imports, task-flow.json's git block) and, where the project names its own flow,
# says so first, refuses --execute and --resume (both move production traffic) and ends with a
# PROJECT-OWNED result.
REL="$REPO_ROOT/templates/packs/devops/commands/release.md"
rel_head="$(sed -n '1,/^## The Premise/p' "$REL")"
if grep -q "lives in the project, never in" <<<"$rel_head" \
   && grep -q 'CLAUDE.md' <<<"$rel_head" && grep -q 'task-flow.json' <<<"$rel_head" \
   && grep -q -- '`--execute` and `--resume`' <<<"$rel_head" && grep -q 'are refused' <<<"$rel_head" \
   && grep -q '^- \*\*`PROJECT-OWNED`\*\*' "$REL"; then
  ok "/release reads the project's release rule first, refuses --execute and --resume where the project names one, and ends PROJECT-OWNED"
else
  bad "/release runs its own flow without reading the project's release rule (CLAUDE.md, task-flow.json)"
fi

# ---- case K: the ask policy (templates/snippets/ask-policy.md) ----------------------------------
# Only a CREATE run writes the recommended askPolicy into the tracked .claude/task-flow.json. A
# refresh or an enhance (any other mode, or none) that set one would switch an existing project to
# decide/park/end mid-work, and its cards in flight would fail the close for a Decisions list they
# never kept: it writes nothing and names the command that sets it. A project's own askPolicy is
# kept byte for byte, and a dry run writes nothing. Case H above was synced with --apply and no
# mode, the way a refresh runs.
[ ! -e "$H/.claude/task-flow.json" ] \
  && ok "a refresh with --apply sets no askPolicy" || bad "a refresh wrote an askPolicy: $(cat "$H/.claude/task-flow.json")"
outH="$(bash "$REPO_ROOT/scripts/apply-baseline-sync.sh" "$H" --apply --mode=refresh 2>&1)" || true
[ ! -e "$H/.claude/task-flow.json" ] && grep -q "askPolicy: not set .* policy --init --apply --repo=" <<<"$outH" \
  && ok "a refresh names the command that sets the policy" || bad "a refresh set the policy or did not name the command"
C="$TMP/created"; mkdir -p "$C"
( cd "$C" && git init -q && git -c user.email=t@t -c user.name=t commit -q --allow-empty -m base ) >/dev/null 2>&1
bash "$REPO_ROOT/scripts/apply-baseline-sync.sh" "$C" --apply --mode=CREATE >/dev/null 2>&1 || true
python3 -c 'import json,sys; p=json.load(open(sys.argv[1]))["askPolicy"]; sys.exit(0 if p=={"technical":"decide","business":"ask","plan":"approve","midRun":"park","report":"end"} else 1)' \
  "$C/.claude/task-flow.json" 2>/dev/null \
  && ok "a CREATE run writes the recommended askPolicy" || bad "no recommended askPolicy after --apply --mode=create"
lost=""; for f in .claude/.gitignore .claude/git-hooks/post-commit .claude/git-hooks/post-merge; do [ -f "$C/$f" ] || lost="$lost $f"; done
[ -z "$lost" ] && [ ! -e "$C/.baseline-hashes" ] \
  && ok "files without an extension are delivered, the template's own hash list is not" || bad "not delivered:$lost"
JP="$TMP/own-policy"; mkdir -p "$JP/.claude"
printf '{\n  "pickFrom": ["Approved"],\n  "askPolicy": {"technical": "ask", "midRun": "ask"}\n}\n' > "$JP/.claude/task-flow.json"
cp "$JP/.claude/task-flow.json" "$TMP/flow.orig"
( cd "$JP" && git init -q && git add -A && git -c user.email=t@t -c user.name=t commit -qm base ) >/dev/null 2>&1
outJ="$(bash "$REPO_ROOT/scripts/apply-baseline-sync.sh" "$JP" --apply --mode=create 2>&1)" || true
cmp -s "$JP/.claude/task-flow.json" "$TMP/flow.orig" \
  && ok "even CREATE keeps the project's own askPolicy" || bad "the sync rewrote the project's askPolicy"
grep -q "askPolicy: kept" <<<"$outJ" && ok "the run says it kept it" || bad "the run did not say it kept the askPolicy"
N="$TMP/not-a-repo"; mkdir -p "$N"
bash "$REPO_ROOT/scripts/apply-baseline-sync.sh" "$N" --apply --mode=create >/dev/null 2>&1 || true
python3 -c 'import json,sys; sys.exit(0 if json.load(open(sys.argv[1]))["askPolicy"]["midRun"]=="park" else 1)' "$N/.claude/task-flow.json" 2>/dev/null \
  && ok "a CREATE run on a folder that is not a git repository still gets its askPolicy" || bad "no askPolicy on a CREATE target that is not a git repository"
KP="$TMP/dry-policy"; mkdir -p "$KP"
( cd "$KP" && git init -q && git -c user.email=t@t -c user.name=t commit -q --allow-empty -m base ) >/dev/null 2>&1
outK="$(bash "$REPO_ROOT/scripts/apply-baseline-sync.sh" "$KP" --mode=create 2>&1)" || true
[ ! -e "$KP/.claude/task-flow.json" ] && grep -q "askPolicy: would write" <<<"$outK" \
  && ok "a dry run says what it would write and writes nothing" || bad "a dry run wrote task-flow.json or said nothing"

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
