#!/usr/bin/env bash
# tests/remember/run.sh — pins remember.py and the first half of recall-inject.sh: what a person said once speaks up when the
# work touches it, and a message that teaches is not passed over.
#
#   1. An entry is woken by the ask's words (Arabic too), by a file or by a changed line; by nothing else.
#   2. `check` names an entry that cannot speak: no pattern, a bad one, a file that moved, nothing to do.
#   3. The hook says an entry once a session, says the note on a message that teaches, and is silent on the rest.
#   5. A file being opened brings the rules and cards that name it, once a session and once a helper, by any tool.
#   4. `said` lists the person's own teaching messages, no tool notice, no agent's.
#
# Usage:  bash tests/remember/run.sh
# Exit:   0 every check holds · 1 any check failed.
set -uo pipefail
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
export LC_ALL=C.UTF-8 2>/dev/null || export LC_ALL=C
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
S="$ROOT/scripts/remember.py"
T="$(mktemp -d "${TMPDIR:-/tmp}/remember.XXXXXX")" || exit 1
export TMPDIR="$T/tmp" CLAUDE_CONFIG_DIR="$T/home"; mkdir -p "$TMPDIR"
R="$T/repo"; mkdir -p "$R/.claude/hooks" "$R/.claude/scripts" "$R/src/auth"
pass=0; fail=0
ok()  { pass=$((pass+1)); }
bad() { fail=$((fail+1)); echo "FAIL: $*"; }
says() { # says <name> <pattern, or - for silence> <command>…
  local name="$1" pat="$2" out; shift 2
  out="$(cd "$R" && "$@" 2>&1)"
  if [[ "$pat" == - ]]; then if [[ -z "$out" ]]; then ok; else bad "$name: want silence — $out"; fi
  elif grep -qE -- "$pat" <<<"$out"; then ok; else bad "$name: lacks /$pat/ — $out"; fi
}
kept() { printf '%s' "$1" > "$R/.claude/remember.json"; }
git -C "$R" init -q; echo x > "$R/src/auth/login.ts"; git -C "$R" add src

# 1
says "a project that kept nothing" - python3 "$S" for "the login page"
kept '{"own domain": {"do": "open it on a customer domain too", "asks": "login|دخول|رابط", "files": "/auth/", "lines": "href="}}'
says "the ask's words" "^- own domain: open it on a customer domain too" python3 "$S" for "Fix the Login page"
says "the ask in arabic" "own domain" python3 "$S" for "صلح صفحة الدخول"
says "a file" "own domain" python3 "$S" for "change the colour" src/auth/login.ts
says "nothing it touches" - python3 "$S" for "change the colour" src/pages/home.ts
# 2
says "every entry can speak" "1 entries, each can speak" python3 "$S" check
kept '{"a": {"do": "open it on a customer domain"}, "b": {"do": "open it on a customer domain", "asks": "("}, "c": {"do": "open it on a customer domain", "files": "gone/"}, "d": {"do": "mind", "asks": "x"}}'
for want in "a: no .asks" "b: .asks. is no pattern" "c: no file of the repository" "d: .do. does not say"; do says "check: $want" "$want" python3 "$S" check; done
(cd "$R" && python3 "$S" check >/dev/null); [[ $? -eq 1 ]] && ok || bad "check does not fail"
# 3
cp "$ROOT"/templates/repo-baseline/.claude/hooks/{recall-inject,_python}.sh "$R/.claude/hooks/"
cp -R "$S" "$ROOT/templates/repo-baseline/.claude/scripts/windows" "$R/.claude/scripts/" # as a project has them
kept '{"own domain": {"do": "open it on a customer domain too", "asks": "login|دخول"}}'
prompt() { python3 -c 'import json,sys; print(json.dumps({"session_id": sys.argv[1], "prompt": sys.argv[2]}))' "$1" "$2" > "$T/payload"; bash .claude/hooks/recall-inject.sh < "$T/payload"; }
says "the message wakes it" "Said before.*|^- own domain" prompt s1 "fix the login page"
says "once a session" - prompt s1 "fix the login page again"
says "in the next session again" "^- own domain" prompt s2 "fix the login page"
for word in "خلي بالك من الحتة دي" "متنساش الجوال" "كل مرة تعمل كده" "From now on check the phone" "always check the phone"; do says "teaches: $word" "settle which" prompt s3 "$word"; done
says "a plain ask" - prompt s3 "ابني الصفحة الجديدة"
says "a notice of the tool" - prompt s3 "<task-notification>always remember login</task-notification>"
kept 'not json'; says "a broken file is said" "did not run" prompt s4 "fix the login page"
touch "$R/.claude/.no-remember"; says "switched off" - prompt s5 "always check the login"
# 5
payload() { python3 -c 'import json,sys; print(json.dumps({"session_id": sys.argv[1], "agent_id": sys.argv[2], "hook_event_name": "PreToolUse", "cwd": ".", "tool_input": {sys.argv[3]: sys.argv[4]}}))' "$@" > "$T/payload"; bash .claude/hooks/recall-inject.sh < "$T/payload"; }
rm "$R/.claude/.no-remember"; kept '{}'; mkdir -p "$R/ai/cards"
printf '# Rules\n\n- A guest stays signed in for a day —\n  `auth/login.ts:12` · the owner.\n- Another thing — `src/pages/home.ts`.\n- Every index — `index.ts`.\n' > "$R/ai/business-rules.md"
printf '# 12 — the login page keeps its word\n\n- [x] `src/auth/login.ts`\n' > "$R/ai/cards/12.md"
says "what is decided about a file, over two lines" "^- A guest stays signed in for a day.*business-rules.md:3" python3 "$S" about src/auth/login.ts
says "its card by title" "^- ai/cards/12.md: 12 — the login page keeps its word" python3 "$S" about src/auth/login.ts
says "a file nobody named" "no page of the project names" python3 "$S" about src/index.ts
printf '# Rules\n\n- A guest stays signed in for a day —\n  `auth/login.ts:12`, held by `login.test.ts` · the owner.\n- Another thing — `src/pages/home.ts`.\n- Nobody knows.\n- Agreed, no code.\n- Old — `src/old.ts`.\n' > "$R/ai/business-rules.md"
echo 1 > "$R/src/auth/login.test.ts"; git -C "$R" add src
says "the test that holds the rule" "^src/auth/login.test.ts$" python3 "$S" held src/auth/login.ts
says "no rule, no test" - python3 "$S" held src/pages/home.ts
for want in "business-rules.md:6 names no file" "business-rules.md:8 gone: src/old.ts"; do says "unnamed: $want" "$want" python3 "$S" unnamed; done
(cd "$R" && python3 "$S" unnamed | grep -q ":7 ") && bad "a rule with no code is asked for a file" || ok
says "opening the file brings it" "PreToolUse.*A guest stays signed in" payload o1 "" file_path "$R/src/auth/login.ts"
says "once a session" - payload o1 "" file_path "$R/src/auth/login.ts"
says "a helper is told too" "A guest stays" payload o1 h7 file_path "$R/src/auth/login.ts"
says "a shell command that reads it" "A guest stays" payload o2 "" command "sed -n 1,5p src/auth/login.ts"
says "a command that opens no code" - payload o2 "" command "git status"
# 4
# The folder is named after the path as the system itself writes it: `D:\a` on Windows, never Git Bash's `/d/a`.
D="$CLAUDE_CONFIG_DIR/projects/$(cd "$R" && python3 -c 'import os, re; print(re.sub(r"[^A-Za-z0-9]", "-", os.path.realpath(".")))')"; mkdir -p "$D"
python3 - "$D/a.jsonl" <<'P'
import json, sys, time
now = time.strftime("%Y-%m-%dT%H:%M:%S", time.gmtime())
row = lambda text, **more: json.dumps({"type": "user", "timestamp": now, "message": {"content": text}, **more}, separators=(",", ":"), ensure_ascii=False)
open(sys.argv[1], "w", encoding="utf-8").write("\n".join([row("خلي بالك من الجوال"), row("build the page"), row("always do it", isSidechain=True), row("<x>never</x>")]) + "\n")
P
out="$(cd "$R" && python3 "$S" said 1)"
[[ "$out" == *"خلي بالك من الجوال" && $(wc -l <<<"$out") -eq 1 ]] && ok || bad "said: $out"
cmp -s "$S" "$ROOT/templates/repo-baseline/.claude/scripts/remember.py" && ok || bad "project copy of remember.py differs"
echo "remember: $pass passed, $fail failed"
[[ $fail -eq 0 ]]
