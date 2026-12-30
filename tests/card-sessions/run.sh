#!/usr/bin/env bash
# tests/card-sessions/run.sh — pins card-sessions.py: the session that builds one card is opened with the
# same words each time, waited on by what it does and not by its label, and woken as itself, not as a copy.
# `claude` is a stand-in that answers from files, so nothing is started.
#
# Usage:  bash tests/card-sessions/run.sh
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
CS="$ROOT/scripts/card-sessions.py"
command -v python3 >/dev/null 2>&1 && command -v git >/dev/null 2>&1 || { echo "needs python3 and git"; exit 2; }
W=$(mktemp -d); trap 'rm -r "$W"' EXIT
pass=0; fail=0
ok() { if [ "$1" = "$2" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  $3 — expected '$2', got '$1'"; fi; }

mkdir -p "$W/bin" "$W/conf/projects/p" "$W/repo/ops-local/refine/K1"
git -C "$W/repo" init -q
cat > "$W/bin/claude" <<'C'
#!/usr/bin/env python3
import json, os, sys
w = os.environ["FAKE"]; a = sys.argv[1:]
with open(w + "/calls", "a") as f: f.write(json.dumps(a) + "\n")
rows = json.load(open(w + "/rows"))
if a[0] == "agents":
    n = int(open(w + "/left").read()) if os.path.exists(w + "/left") else None   # reads left before a stop shows
    if n == 0:
        for r in rows: r.pop("pid", None); r["state"] = "stopped"
        json.dump(rows, open(w + "/rows", "w"))
    elif n: open(w + "/left", "w").write(str(n - 1))
    print(json.dumps(rows))
elif a[0] == "stop": open(w + "/left", "w").write("2")
elif "--resume" in a: print("backgrounded · " + ("cccccccc" if any(r.get("pid") for r in rows) else open(w + "/next").read() if os.path.exists(w + "/next") else "aaaaaaaa"))
else: print("\x1b[2mbackgrounded\x1b[0m · \x1b[1mbbbbbbbb\x1b[0m · name")
C
chmod +x "$W/bin/claude"
export FAKE="$W" PATH="$W/bin:$PATH" CLAUDE_CONFIG_DIR="$W/conf"
T="$W/conf/projects/p/aaaaaaaa-1.jsonl"
HERE="$W/repo"; BARE=/usr/bin:/bin
if [[ ${OSTYPE:-} =~ ^(msys|cygwin) ]]; then HERE="$(cygpath -m "$HERE")"; BARE="$(dirname "$(type -P python)"):$(dirname "$(type -P git)"):$BARE"; fi # the list gives its folders as Windows does
rows() { printf '[{"id":"aaaaaaaa","sessionId":"aaaaaaaa-1","cwd":"%s","state":"%s"%s}]' "$HERE" "$1" "${2:-}" > "$W/rows"; }
say() { printf '{"type":"assistant","timestamp":"t1","message":{"role":"assistant","content":[{"type":"text","text":"%s"}]}}\n' "$1" >> "$T"; }
end() { printf '{"type":"system","subtype":"turn_duration","pendingBackgroundAgentCount":%s}\n' "$1" >> "$T"; }
old() { python3 -c 'import os,sys,time; t=time.time()-int(sys.argv[2]); os.utime(sys.argv[1],(t,t))' "$T" "$1"; }
# one reading of the list, as the wait makes it: `over` or `works`, with no clock a busy machine can miss
wait_() { python3 - "$CS" <<'P'
import importlib.util, sys
spec = importlib.util.spec_from_file_location("cs", sys.argv[1]); cs = importlib.util.module_from_spec(spec); spec.loader.exec_module(cs)
known = cs.sessions()
print("works" if known is None or not cs.why_over(known, "aaaaaaaa", 1200) else "over")
P
}

# 1. a session listed as working whose turn ended long ago is over; the label alone kept one waiting for hours
rows working; : > "$T"; say "done"; end 0; old 3000
ok "$(wait_)" over "a-finished-turn-is-over-though-listed-working"
# 2. …not while an agent of it works, not while it was heard lately, not in the middle of a turn
: > "$T"; say "the architect writes"; end 1; old 3000
ok "$(wait_)" works "a-session-waiting-for-its-agent-works"
: > "$T"; say "tests run"; end 0; old 60
ok "$(wait_)" works "a-session-heard-lately-works"
: > "$T"; end 0; say "still going"; old 3000
ok "$(wait_)" works "a-session-in-the-middle-of-a-turn-works"
# 3. a state other than working ends the wait at once
rows blocked; old 0; ok "$(wait_)" over "a-blocked-session-is-told"
printf '[]' > "$W/rows"; ok "$(wait_)" over "a-missing-session-is-told"
printf 'not json' > "$W/rows"; ok "$(wait_)" works "a-list-that-cannot-be-read-says-nothing"
rows 'done'; ok "$(python3 "$CS" wait aaaaaaaa --every=0.1)" "aaaaaaaa: done" "the-wait-ends-and-says-why"
# …and one listed as working that never began: no process and no transcript, two minutes after it was opened
rm "$T"; now=$(python3 -c 'import time; print(int(time.time()*1000))')
rows working ",\"startedAt\":$((now-300000))"; ok "$(wait_)" over "a-session-that-never-began-is-told"
rows working ",\"startedAt\":$now"; ok "$(wait_)" works "a-session-just-opened-is-given-time"
rows working ",\"startedAt\":$((now-300000)),\"pid\":7"; ok "$(wait_)" works "a-session-with-a-process-works"
# …and one whose turn ended a minute ago is over when its process runs nothing, not while a test of it runs
: > "$T"; say "done"; end 0; old 60
if command -v pgrep >/dev/null; then # Git Bash on Windows has none, and its `ps` tells no parent: there the quiet time alone ends a wait
sleep 60 & lone=$!; bash -c 'sleep 60 & wait' & busy=$!
until pgrep -P "$busy" >/dev/null; do sleep 0.1; done
rows working ",\"status\":\"idle\",\"pid\":$lone"; ok "$(wait_)" over "an-idle-session-that-runs-nothing-is-over"
rows working ",\"status\":\"idle\",\"pid\":$busy"; ok "$(wait_)" works "an-idle-session-waiting-for-its-test-works"
kill $(pgrep -P "$busy") "$busy" "$lone" 2>/dev/null; wait 2>/dev/null
fi
# 4. last words
rows working; : > "$T"; say "first"; say "the last thing"; end 0
ok "$(python3 "$CS" last aaaaaaaa | tail -1)" "the last thing" "last-words"
# 5. a resume waits until the process is gone, so it wakes the same session
rows working ',"pid":7'; : > "$W/calls"
ok "$(python3 "$CS" resume aaaaaaaa "fix F-1" 2>/dev/null)" aaaaaaaa "a-resume-wakes-the-same-session"
ok "$(grep -c '"stop"' "$W/calls")" 1 "a-resume-stops-it-first"
rm -f "$W/left"; rows 'done'; : > "$W/calls"
ok "$(python3 "$CS" resume aaaaaaaa "fix F-1")/$(grep -c '"stop"' "$W/calls")" "aaaaaaaa/0" "a-finished-session-is-not-stopped-again"
full=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))[0]["sessionId"])' "$W/rows"); : > "$W/calls"
ok "$(python3 "$CS" resume "$full" "fix F-1" 2>/dev/null)/$(python3 "$CS" wait "$full" --every=0.1)" "aaaaaaaa/$full: done" "a-full-session-id-is-the-same-session"
mkdir -p "$W/repo/ops-local/refine/K9"; printf 'card K9\nsession: aaaaaaaa (opened 2026-01-01)\n\nThe brief.\n' > "$W/repo/ops-local/refine/K9/brief.md"
printf eeeeeeee > "$W/next"
ok "$(python3 "$CS" resume aaaaaaaa "x" 2>/dev/null)/$(sed -n 2p "$W/repo/ops-local/refine/K9/brief.md" | cut -c1-17)" "eeeeeeee/session: eeeeeeee" "a-new-id-is-written-in-the-brief"
rm "$W/next"
rc=0; python3 "$CS" resume dddddddd "x" >/dev/null 2>&1 || rc=$?; ok "$rc" 1 "a-resume-of-an-unknown-session-is-refused"
# 6. the opening: the words are one text, the id lands in the brief above its first blank line, once
printf 'card K1 · status: approved\n\nThe brief.\nsession: not a header\n' > "$W/repo/ops-local/refine/K1/brief.md"
: > "$W/calls"
o() { python3 "$CS" open K1 https://b/c/1 --title="a card" --mode=auto --model=m --words="--test=once" --beside="K2 (orders)" --repo="$W/repo"; }
ok "$(o)$(o)" bbbbbbbbbbbbbbbb "open-prints-the-id"
ok "$(grep -c '^session: bbbbbbbb' "$W/repo/ops-local/refine/K1/brief.md")/$(sed -n 2p "$W/repo/ops-local/refine/K1/brief.md" | cut -c1-17)/$(tail -1 "$W/repo/ops-local/refine/K1/brief.md")" \
   "1/session: bbbbbbbb/session: not a header" "the-id-is-in-the-brief-once"
for word in "/task https://b/c/1 --test=once This session is the card's own: build this one card here and open no session" \
            "K2 (orders)" "Nobody is watching to answer" '\"bgIsolation\":\"none\"'; do
  ok "$(grep -cF -- "$word" "$W/calls")" 2 "the-opening-says: $word"
done
# 7. without `claude`, it says so
: > "$W/calls"; python3 "$CS" open K1 r --title=t --mode=auto --model=m --words="--no-comment" --repo="$W/repo" >/dev/null 2>&1
ok "$(grep -c -- '--no-comment --test=once This session' "$W/calls")" 1 "no-test-word-means-once"
: > "$W/calls"; python3 "$CS" open K1 r --title=t --mode=auto --model=m --words="--test=ready" --repo="$W/repo" >/dev/null 2>&1
ok "$(grep -c -- 'test=once' "$W/calls")" 0 "a-test-word-given-is-kept"
said=$(PATH=$BARE python3 "$CS" open K1 r --title=t --mode=auto --model=m --repo="$W/repo" 2>&1 || true)
ok "$(grep -o 'not on the PATH' <<<"$said" || printf '%s' "$said" | tail -3)" "not on the PATH" "no-claude-is-said"
ok "$(cmp -s "$CS" "$ROOT/templates/repo-baseline/.claude/scripts/card-sessions.py" && echo same)" same "project-and-global-copies-are-identical"

echo "card-sessions: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
