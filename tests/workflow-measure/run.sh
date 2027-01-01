#!/usr/bin/env bash
# tests/workflow-measure/run.sh — pins workflow-measure.py: minutes go to what was running, a page opened after
# the first code edit is told apart from one opened before it, a card counts what its readers found, and the
# next review goes on from the last row kept. The transcripts are written here; no real session is read.
#
# Usage:  bash tests/workflow-measure/run.sh
# Exit:   0 every check holds · 1 any check failed · 2 python3 or git is missing.
set -uo pipefail
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
export LC_ALL=C
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
command -v python3 >/dev/null 2>&1 && command -v git >/dev/null 2>&1 || { echo "needs python3 and git"; exit 2; }
W=$(mktemp -d "${TMPDIR:-/tmp}/workflow-measure.XXXXXX") || exit 1; W=$(cd "$W" && pwd -P) || exit 1; trap 'rm -r "$W"' EXIT
pass=0; fail=0
has() { if grep -qE -- "$1" <<<"$out"; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  $2 — no line matches '$1'"; fi; }
hasnt() { if grep -qE -- "$1" <<<"$out"; then fail=$((fail+1)); echo "FAIL  $2 — a line matches '$1'"; else pass=$((pass+1)); fi; }
rc_is() { if [ "$1" = "$2" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  $3 — exit $1, expected $2"; fi; }

# Under a folder named tmp on purpose: a path is judged from its own checkout.
R="$W/tmp/repo"; mkdir -p "$R/ai/cards"; git -C "$R" init -q
printf '# K1\nSize: medium\nTime: total 40 min\n\n## Review\n- reader: 7 found, 7 fixed\n\n## After\n- x: 9 found\n' > "$R/ai/cards/K1.md"
git -C "$R" add -A; git -C "$R" -c user.name=t -c user.email=t@t.invalid commit -qm one
printf '# K2\nSize: small\nStarted: 2026-12-30 10:00\nTime: total 9 min\n\n- Goal: the total\n- Cases: twice → once\n\n## Review\n- app-tester: 0 found, 0 fixed, walked 4 of 4, played 3\n\nFor the user: x\nRules: none changed: a colour\n' > "$R/ai/cards/K2.md"
git -C "$R" add -A; git -C "$R" -c user.name=t -c user.email=t@t.invalid commit -qm two
main=$(git -C "$R" branch --show-current)
for b in fix/no-card chore/tidy; do   # one branch brought code and no card's file, one is not a card's work
  git -C "$R" checkout -q -b "$b"; mkdir -p "$R/src"; echo x > "$R/src/${b#*/}.ts"; git -C "$R" add -A
  git -C "$R" -c user.name=t -c user.email=t@t.invalid commit -qm "$b"; git -C "$R" checkout -q "$main"
  git -C "$R" -c user.name=t -c user.email=t@t.invalid merge -q --no-ff -m "Merge pull request #1 from org/$b" "$b"
done
mkdir -p "$R/.claude/agents" "$R/.claude/commands" "$R/ai/patterns"
for s in ran-scan left-scan alone-scan far-scan; do mkdir -p "$R/.claude/skills/$s"; printf -- '---\nname: %s\ndescription: finds faults\n---\n' "$s" > "$R/.claude/skills/$s/SKILL.md"; done
printf 'Run `ran-scan`, then `left-scan`.\n' > "$R/.claude/agents/reader.md"
printf 'Uses far-scan.\n' > "$R/.claude/agents/idle.md"
printf -- '---\ndescription: typed\n---\n' | tee "$R/.claude/commands/typed.md" > "$R/.claude/commands/never.md"
printf 'x\n' > "$R/ai/patterns/cache.md"
export CLAUDE_CONFIG_DIR="$W/conf"
measure() { out="$(python3 "$ROOT/scripts/workflow-measure.py" --repo="$R" "$@" 2>&1)"; rc=$?; }

measure; rc_is "$rc" 1 "nothing to read is said"
measure --what; rc_is "$rc" 2 "an unknown flag is refused"

python3 - "$W/conf/projects" "$R" <<'P'
import datetime, json, os, re, sys
folder = os.path.join(sys.argv[1], re.sub(r"[^A-Za-z0-9]", "-", sys.argv[2]))
os.makedirs(folder)
def session(name, steps, days=0):
    at = datetime.datetime.now(datetime.timezone.utc) - datetime.timedelta(days=days, hours=3)
    with open(os.path.join(folder, name + ".jsonl"), "w") as f:
        def row(kind, content, **more):
            f.write(json.dumps(dict(type=kind, timestamp=at.isoformat().replace("+00:00", "Z"), message={"content": content}, **more)) + "\n")
        row("user", "do the card")
        if name.startswith("bbbb"):
            row("user", "<command-name>/typed</command-name>")
        for n, (tool, given, minutes, answer, error) in enumerate(steps):
            row("assistant", [{"type": "tool_use", "id": "t%d" % n, "name": tool, "input": given}])
            at += datetime.timedelta(minutes=minutes)
            row("user", [{"type": "tool_result", "tool_use_id": "t%d" % n, "content": answer, "is_error": error}])
red = ("Bash", {"command": "cd /x && pnpm test orders"}, 30, "FAIL test/orders-total.spec.ts", True)
session("aaaaaaaa-1", [("Read", {"file_path": sys.argv[2] + "/ai/early.md"}, 0, "ok", False),
                       ("Bash", {"command": "cat src/a.ts 2>/dev/null"}, 0, "ok", False),
                       ("Read", {"file_path": sys.argv[2] + "/ai/also-early.md"}, 0, "ok", False),
                       ("Edit", {"file_path": sys.argv[2] + "/src/a.ts"}, 0, "ok", False),
                       ("Read", {"file_path": sys.argv[2] + "/ai/late.md"}, 0, "ok", False),
                       red, ("Bash", {"command": "sleep 600"}, 10, "", False)])
session("bbbbbbbb-1", [red, ("Agent", {"subagent_type": "reader"}, 0, "ok", False),
                       ("Bash", {"command": "cat .claude/skills/ran-scan/SKILL.md .claude/agents/idle.md"}, 0, "ok", False)])
session("cccccccc-1", [("Bash", {"command": "make old"}, 5, "ok", False)], days=5)
# An agent of the first session, and the same record again in a fork's: a call and a turn are counted once.
for name in ("aaaaaaaa-1", "dddddddd-1"):
    folder = os.path.join(sys.argv[1], re.sub(r"[^A-Za-z0-9]", "-", sys.argv[2]), name, "subagents")
    os.makedirs(folder)
    at = datetime.datetime.now(datetime.timezone.utc) - datetime.timedelta(hours=2)
    with open(os.path.join(folder, "agent-1.jsonl"), "w") as f:
        for n, (command, minutes, answer) in enumerate((("sleep 170; tail -1 run.log", 6, "running"), ("grep -r x --include=*.zz .", 0, "(eval):1: no matches found: --include=*.zz"),
                                                        ("cat big.txt", 0, "<persisted-output> Output too large"), ("echo no matches found: in a text", 0, "no matches found: in a text"))):
            for kind, content, more in (("assistant", [{"type": "tool_use", "id": "g%d" % n, "name": "Bash", "input": {"command": command}}],
                                         {"id": "m%d" % n, "usage": {"input_tokens": 0, "cache_read_input_tokens": 5000000, "output_tokens": 100000}}),
                                        ("user", [{"type": "tool_result", "tool_use_id": "g%d" % n, "content": answer}], {})):
                f.write(json.dumps({"type": kind, "isSidechain": True, "timestamp": at.isoformat().replace("+00:00", "Z"), "message": dict(more, content=content)}) + "\n")
                at += datetime.timedelta(minutes=minutes if kind == "assistant" else 0)
P

measure --since=2
rc_is "$rc" 0 "it measures"
has "2 sessions, 2 agents" "a session older than the date is left out"
has "86%  1.0 h  tests" "a test's minutes are counted as tests"
has "14%  10 min  waiting" "a sleep is counted as waiting"
has "2  orders-total.spec.ts" "a test red in two sessions is named once"
has "1 · 0  ai/early.md" "a page opened before the code"
has "1 · 0  ai/also-early.md" "reading a code file is not the first edit"
has "0 · 1  ai/late.md" "a page opened only after it"
has "  7 · medium · total 40 min  K1" "a card counts its Review section alone"
has "\| 2 \| 2 \| 4 \| 86% \| 14% \| 2 \| 1 \|" "the row to keep"
has "  used by a tester: 1 of 2 cards" "a stage a card's size owes and its file does not show is counted"
has "K1 · \? · medium: understood, cases, plan read, code read, used by a tester, rules, closed" "and named on the card"
has "K2 · 2026-12-30 · small: every one" "a card that went through all of them"
has "  1 branches brought code and no card's file: fix/no-card" "code with no card's file, a chore left out"
hasnt "do the card" "the person's words stay out unless asked"
has "  16 min of waiting with a sleep, in 2 calls: 25% of all tokens" "an agent's wait counts, a forked record once"
has "  agents: starts with .* questions a step" "what an agent starts with and asks in one step"
has "  1 results cut" "a result cut for its length"
has "  1 commands the shell stopped" "a pattern the shell refused, and not a text that says so"
has "Under it: 4 M tokens" "the agents' tokens stand under the row"
has "agents: 2 there, 1 used, 1 never" "an agent whose page was read did not run"
has "skills: 4 there, 1 used, 3 never .*1 passed over" "a skill nobody opened is told with why"
has "1 their caller never ran" "its caller never ran"
has "1 named by nothing" "no page names it"
has "commands: 2 there, 1 used, 1 never .1 waiting for a person" "a command the person typed is used"
has "reader · 1: left-scan" "what ran and what it passed over"
has "[0-9]+ characters describe the skills" "the size of the list each session gets"
measure --since=2 --words; has "do the card" "and are printed when asked"
measure --since=2 --session=bbbb; has "1 sessions" "one session alone"
printf '| date |\n|---|\n| %s |\n' "$(python3 -c 'import datetime as d; print(d.date.today() - d.timedelta(days=8))')" > "$R/ai/workflow-reviews.md"
measure; has "3 sessions" "no date goes on from the last row kept"

echo "workflow-measure: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
