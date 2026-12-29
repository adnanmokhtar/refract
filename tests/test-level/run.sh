#!/usr/bin/env bash
# tests/test-level/run.sh — pins test-level.py: which stages each word runs, and that the full run
# is never reached unless it was named.
#
#   1. Words → level: nothing said is stage2; «جاهز»/ready, «من غير تيست»/no-test, «تيست كامل»/full;
#      «من غير كومنت» turns comments off; two levels at once is an error; a bare "full" ending a
#      build command's prose is NOT a level; a level word in the middle of the text is not read.
#   2. Plan + run in a scratch repo whose testing.json commands append their stage name to a log:
#      default runs stage2 alone with <base> filled in; ready runs stage1 then stage2 and earns the
#      mark; no-test runs nothing; full runs full alone; a red stage1 skips stage2 and drops the
#      mark; a missing stage drops the mark; no testing.json runs nothing.
#   2b. The mark goes on the commit, never on an untested one: refused after a non-ready or red run,
#      on a dirty tree, on a commit made after the run, and before the push; posted (through a fake
#      gh) on exactly the pushed, tested HEAD.
#   3. "full" never appears in the log of any level but full.
#   4. The level in force lives in the git dir (never in `git status`), and plan follows it.
#   5. gate-check.py's G1 runs the level's stages, not the project's whole suite.
#   5c. envFiles: `set` copies each into a worktree from the main checkout, never over one that is there;
#      a file git does not ignore, one outside the repository, or one the main checkout lacks is
#      refused, except that a level that runs nothing asks for none.
#   6. The project copy and the global copy are byte-identical.
#   7. Control: a wrong expectation must fail — a harness that cannot fail proves nothing.
#
# Usage:  bash tests/test-level/run.sh [--quiet]
# Exit:   0 every check holds · 1 any check failed · 2 a script or git is missing.
set -uo pipefail
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
export LC_ALL=C

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TL="$ROOT/templates/repo-baseline/.claude/scripts/test-level.py"
GC="$ROOT/templates/repo-baseline/.claude/scripts/gate-check.py"
QUIET=0; [ "${1:-}" = "--quiet" ] && QUIET=1
for f in "$TL" "$GC" "$ROOT/scripts/test-level.py"; do
  [ -f "$f" ] || { echo "test-level test: missing $f"; exit 2; }
done
command -v git >/dev/null 2>&1 || { echo "test-level test: git is not on PATH"; exit 2; }
# A CI runner has no git identity, and its hostname has no domain to guess one from, so every
# commit here failed there while passing on a machine with ~/.gitconfig. Name one for this test.
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.invalid
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.invalid

WORK="$(mktemp -d "${TMPDIR:-/tmp}/test-level-test.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
pass=0; fail=0
ok()  { pass=$((pass + 1)); [ $QUIET -eq 1 ] || echo "  ok    $1"; }
bad() { fail=$((fail + 1)); echo "  FAIL  $1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/        /' | head -20; }
expect() { [ "$2" = "$3" ] && ok "$1" || bad "$1" "want: $3"$'\n'"got:  $2"; }
field() { python3 -c 'import json,sys; v=json.load(sys.stdin)[sys.argv[1]]; print(json.dumps(v, ensure_ascii=False) if not isinstance(v, str) else v)' "$1"; }

# ── 1. words ──────────────────────────────────────────────────────────────────────────────────
w() { python3 "$TL" words "$@" | field "$WORD_FIELD"; }
WORD_FIELD=level
expect "nothing said → stage2"                 "$(w next --drain)"                   "stage2"
expect "«جاهز» → ready"                         "$(w next --drain جاهز)"               "ready"
expect "ready → ready"                         "$(w next ready)"                      "ready"
expect "«من غير تيست» → no-test"                "$(w next من غير تيست)"                "no-test"
expect "no-test → no-test"                     "$(w next no-test)"                    "no-test"
expect "«تيست كامل» → full"                     "$(w next تيست كامل)"                  "full"
expect "--test=full anywhere → full"           "$(w --test=full next)"                "full"
expect "prose: a bare 'full' is not a level"   "$(w --prose show the address in full)" "stage2"
expect "prose: «تيست كامل» still is"            "$(w --prose fix the filter تيست كامل)" "full"
expect "a level word mid-text is not read"     "$(w --prose make it ready for the demo)" "stage2"
WORD_FIELD=comment
expect "comments on by default"                "$(w next)"                            "true"
expect "«من غير كومنت» → comments off"          "$(w next جاهز من غير كومنت)"         "false"
expect "--no-comment → comments off"           "$(w next --no-comment)"               "false"
WORD_FIELD=rest
expect "the words leave the refs intact"       "$(w next --drain --max=3 جاهز)"       "next --drain --max=3"
python3 "$TL" words next جاهز من غير تيست >/dev/null 2>&1
expect "two levels at once → exit 2"           "$?"                                   "2"

# ── 2–4. plan + run against a scratch repo ───────────────────────────────────────────────────────
R="$WORK/repo"; LOG="$WORK/ran.log"
mkdir -p "$R/.claude" && git -C "$R" init -q && git -C "$R" commit -q --allow-empty -m init
config() {   # config <stage1-cmd|-> <readyStatus|->
  python3 - "$R/.claude/testing.json" "$LOG" "$1" "$2" <<'EOF'
import json, sys
path, log, s1, label = sys.argv[1:]
cfg = {"stage2": "echo stage2 <base> >> %s" % log, "full": "echo full >> %s" % log, "base": "origin/main"}
if s1 != "-": cfg["stage1"] = s1.replace("LOG", log)
if label != "-": cfg["readyStatus"] = label
json.dump(cfg, open(path, "w"))
EOF
}
runlvl() { : > "$LOG"; python3 "$TL" run --repo="$R" --json "$@"; }   # prints the plan JSON, leaves the log
ran() { tr '\n' '|' < "$LOG"; }

config "echo stage1 >> LOG" -
out=$(runlvl); rc=$?
expect "default runs stage2 alone, <base> filled"  "$(ran)"                          "stage2 origin/main|"
expect "default earns no mark"                     "$(echo "$out" | field mark)"     "null"
expect "default exits 0 on green"                  "$rc"                             "0"
out=$(runlvl --level=ready)
expect "ready runs stage1 then stage2"             "$(ran)"                          "stage1|stage2 origin/main|"
expect "ready earns the default mark"              "$(echo "$out" | field mark)"     "tested-locally"
out=$(runlvl --level=no-test)
expect "no-test runs nothing"                      "$(ran)"                          ""
expect "no-test says so in its line"               "$(echo "$out" | field line)"     "tests: none on this machine (no-test)"
out=$(runlvl --level=full)
expect "full runs full alone"                      "$(ran)"                          "full|"
full_seen=0
for lv in stage2 ready no-test; do runlvl --level=$lv >/dev/null; grep -q '^full' "$LOG" && full_seen=1; done
expect "full never runs under another level"       "$full_seen"                      "0"

config "echo stage1 >> LOG; exit 3" "custom-label"
out=$(runlvl --level=ready); rc=$?
expect "a red stage1 skips stage2"                 "$(ran)"                          "stage1|"
expect "a red stage exits 1"                       "$rc"                             "1"
expect "a red stage drops the mark"                "$(echo "$out" | field mark)"     "null"
config - "custom-label"
out=$(runlvl --level=ready)
expect "a missing stage1 drops the mark"           "$(echo "$out" | field mark)"     "null"
config "echo stage1 >> LOG" "custom-label"
out=$(runlvl --level=ready)
expect "readyStatus is the project's"              "$(echo "$out" | field mark)"     "custom-label"

# 2b. the mark — a bare remote and a fake gh that logs what it would post
GHLOG="$WORK/gh.log"; printf '#!/bin/sh\necho "$@" >> %s\n' "$GHLOG" > "$WORK/gh"; chmod +x "$WORK/gh"
export TEST_LEVEL_GH="$WORK/gh"
git init -q --bare "$WORK/remote.git" && git -C "$R" remote add origin "$WORK/remote.git"
printf '.claude/\n' > "$R/.gitignore"; git -C "$R" add .gitignore && git -C "$R" commit -q -m ignore
markrc() { : > "$GHLOG"; python3 "$TL" mark --repo="$R" >/dev/null 2>&1; echo $?; }
config "echo stage1 >> LOG" -
runlvl --level=stage2 >/dev/null
expect "mark refused after a non-ready run"        "$(markrc)"                       "1"
config "echo stage1 >> LOG; exit 3" -
runlvl --level=ready >/dev/null
expect "mark refused after a red ready run"        "$(markrc)"                       "1"
config "echo stage1 >> LOG" -
echo dirty > "$R/work.txt"; runlvl --level=ready >/dev/null
expect "mark refused when the run saw a dirty tree" "$(markrc)"                      "1"
git -C "$R" add work.txt && git -C "$R" commit -q -m work
runlvl --level=ready >/dev/null
expect "mark refused before the push"              "$(markrc)"                       "1"
git -C "$R" push -q origin HEAD:refs/heads/card 2>/dev/null
expect "mark posted on the pushed, tested HEAD"    "$(markrc)"                       "0"
expect "the status names that SHA and the context" "$(grep -c "statuses/$(git -C "$R" rev-parse HEAD) .*context=tested-locally" "$GHLOG")" "1"
echo more > "$R/work.txt"; git -C "$R" commit -qam more; git -C "$R" push -q origin HEAD:refs/heads/card 2>/dev/null
expect "a commit after the run is never marked"    "$(markrc)"                       "1"
expect "nothing posted for it"                     "$(wc -l < "$GHLOG" | tr -d ' ')" "0"
unset TEST_LEVEL_GH

python3 "$TL" set ready --repo="$R"
expect "set → get"                                 "$(python3 "$TL" get --repo="$R")" "ready"
expect "plan follows the level in force"           "$(python3 "$TL" plan --repo="$R" | field level)" "ready"
expect "the level in force is not in git status"   "$(git -C "$R" status --porcelain -- . ':!.claude/testing.json')" ""
python3 "$TL" clear --repo="$R"
expect "clear → back to stage2"                    "$(python3 "$TL" get --repo="$R")" "stage2"

mv "$R/.claude/testing.json" "$WORK/testing.json"
out=$(runlvl --level=full)
expect "no testing.json: not configured"           "$(echo "$out" | field configured)" "false"
expect "no testing.json: nothing runs"             "$(ran)"                          ""
mv "$WORK/testing.json" "$R/.claude/testing.json"

# ── 5. gate-check G1 follows the level ──────────────────────────────────────────────────────────
printf '{"scripts":{"test":"echo whole-suite >> %s"}}\n' "$LOG" > "$R/package.json"
g1() { : > "$LOG"; python3 "$GC" --local --only=G1 --repo="$R" --json --no-evidence 2>/dev/null \
       | sed -n '/^{/,$p' \
       | python3 -c 'import json,sys; print(next(x["verdict"] for x in json.load(sys.stdin)["records"] if x["gate"]=="G1" and x["check"]=="tests"))'; }
expect "G1 by default: PASS on stage2"             "$(g1)"                           "PASS"
expect "G1 by default: the whole suite never ran"  "$(ran)"                          "stage2 origin/main|"
python3 "$TL" set no-test --repo="$R"
expect "G1 under no-test: UNVERIFIED, not PASS"    "$(g1)"                           "UNVERIFIED"
expect "G1 under no-test: nothing ran"             "$(ran)"                          ""
python3 "$TL" clear --repo="$R"

# ── 5b. testing.json's `default` ────────────────────────────────────────────────────────────────
python3 - "$R/.claude/testing.json" <<'PYEOF'
import json, sys
p = sys.argv[1]; c = json.load(open(p)); c["default"] = "ready"; json.dump(c, open(p, "w"))
PYEOF
python3 "$TL" clear --repo="$R"
expect "default: nothing said → the project's default"  "$(python3 "$TL" words --repo="$R" next --drain | field level)" "ready"
expect "default: a said word still wins"                "$(python3 "$TL" words --repo="$R" next من غير تيست | field level)" "no-test"
expect "default: --repo never leaks into the rest"      "$(python3 "$TL" words --repo="$R" next --drain | field rest)" "next --drain"
expect "default: the level in force with no marker"     "$(python3 "$TL" get --repo="$R")" "ready"
python3 - "$R/.claude/testing.json" <<'PYEOF'
import json, sys
p = sys.argv[1]; c = json.load(open(p)); c["default"] = "full"; json.dump(c, open(p, "w"))
PYEOF
expect "default: full is never a default"               "$(python3 "$TL" words --repo="$R" next | field level)" "stage2"
expect "--test=once is read, not refused"               "$(python3 "$TL" words next --drain --test=once | field once)" "true"
expect "--test=once leaves the level alone"             "$(python3 "$TL" words next --drain --test=once | field level)" "stage2"
python3 - "$R/.claude/testing.json" <<'PYEOF'
import json, sys
p = sys.argv[1]; c = json.load(open(p)); c.pop("default", None); json.dump(c, open(p, "w"))
PYEOF

# ── 5c. envFiles ──────────────────────────────────────────────────────────────────────────────
E="$WORK/env"; EW="$WORK/env-wt"; mkdir -p "$E/.claude" "$E/api"
git -C "$E" init -q -b main; echo '.env' > "$E/.gitignore"
env_cfg() { printf '{"stage2": "true", "envFiles": %s}\n' "$1" > "$EW/.claude/testing.json"; }
echo '{"stage2": "true"}' > "$E/.claude/testing.json"; echo keep > "$E/api/keep"; echo open > "$E/open.txt"
git -C "$E" add -A; git -C "$E" commit -qm start; git -C "$E" worktree add -q -b card "$EW"
echo 'DB=main' > "$E/api/.env"; chmod 600 "$E/api/.env"
set_env() { python3 "$TL" set "$1" --repo="$EW" 2>&1; echo "rc $?"; }
env_cfg '["api/.env"]'
expect "envFiles: set copies it into the worktree"     "$(set_env stage2)" "copied into this worktree: api/.env"$'\n'"rc 0"
expect "envFiles: with the main checkout's content"    "$(cat "$EW/api/.env")" "DB=main"
echo 'DB=mine' > "$EW/api/.env"
expect "envFiles: one that is there is left alone"     "$(set_env stage2; cat "$EW/api/.env")" "rc 0"$'\n'"DB=mine"
env_cfg '["web/.env"]'
expect "envFiles: the main checkout lacks it"          "$(set_env stage2 | grep -c 'main checkout has no web/.env')" "1"
expect "envFiles: no-test asks for none"               "$(set_env no-test | tail -1)" "rc 0"
rm "$EW/open.txt"; env_cfg '["open.txt"]'
expect "envFiles: a file git does not ignore"          "$(set_env stage2 | grep -c 'does not ignore')" "1"
env_cfg '["../outside/.env"]'
expect "envFiles: a path outside the repository"       "$(set_env stage2 | grep -c 'not a path inside the repository')" "1"
env_cfg "[\"$E/api/.env\"]"
expect "envFiles: an absolute path"                    "$(set_env stage2 | grep -c 'not a path inside the repository')" "1"
for v in '"api/.env"' '[1]' '[null]' '[""]' 'true'; do
  env_cfg "$v"; expect "envFiles: $v is no list of paths"     "$(set_env stage2 | grep -c 'envFiles is a list of paths')" "1"
done
mkdir "$WORK/outside"; rm "$EW/api/.env"; ln -s "$WORK/outside/planted" "$EW/api/.env" 2>/dev/null; env_cfg '["api/.env"]'
# Windows makes no link to a file that is not there
[ ! -L "$EW/api/.env" ] || expect "envFiles: a dangling link is never written through" "$(set_env stage2; ls -A "$WORK/outside")" "rc 0"
rm -f "$EW/api/.env"
# a project below the git root: its paths start where its .claude is, as its commands do
mkdir -p "$E/app/.claude" "$EW/app/.claude"; echo 'DB=app' > "$E/app/.env"
echo '{"stage2": "true", "envFiles": [".env"]}' > "$EW/app/.claude/testing.json"
python3 "$TL" set stage2 --repo="$EW/app" >/dev/null 2>&1
expect "envFiles: a project below the git root"        "$(cat "$EW/app/.env" 2>&1; ls "$EW/.env" 2>/dev/null)" "DB=app"
echo '{"stage2": "true", "envFiles": ["web/.env"]}' > "$E/.claude/testing.json"
expect "envFiles: the main checkout copies nothing"    "$(python3 "$TL" set stage2 --repo="$E" 2>&1; echo "rc $?")" "rc 0"

# ── 6. the two copies ─────────────────────────────────────────────────────────────────────────
cmp -s "$TL" "$ROOT/scripts/test-level.py" && ok "project and global copies are identical" \
  || bad "scripts/test-level.py differs from templates/repo-baseline/.claude/scripts/test-level.py"

# ── 7. control ────────────────────────────────────────────────────────────────────────────────
before=$fail
expect "control (must fail)" "$(w next)" "full" >/dev/null 2>&1
if [ $fail -eq $((before + 1)) ]; then fail=$before; ok "control: a wrong expectation fails"
else bad "control: a wrong expectation passed — the harness cannot fail"; fi

echo "test-level: $pass passed, $fail failed"
[ $fail -eq 0 ]
