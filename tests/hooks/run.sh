#!/usr/bin/env bash
# Fixture suite for the security-critical baseline hooks.
#
# Each case file is the hook's stdin payload (JSON). The filename encodes the
# expected outcome: "*-block-*" / "*block*" ⇒ hook must exit 2 (deny);
# "*-allow-*" / "*allow*" ⇒ hook must exit 0 (permit). We pipe the payload into
# the matching hook and assert the exit code.
#
# Run: bash tests/hooks/run.sh   (exit 0 = all pass, 1 = a case failed); a share of it: HOOKS_SHARE=0/4

set -uo pipefail
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# One scratch directory per run, removed on exit — a failed or interrupted run too. Every mktemp in
# this file, and every temp file a hook writes ($TMPDIR/claude-*), lands in it: run_dir alone used to
# leave one directory per fixture behind, about 200 a run, in the shared temp directory.
SCRATCH="$(mktemp -d "${TMPDIR:-/tmp}/hooks-run.XXXXXX")" || { echo "FAIL  no scratch directory"; exit 1; }
trap 'chmod -R u+w "$SCRATCH" 2>/dev/null; rm -rf "$SCRATCH"' EXIT
trap 'exit 130' INT TERM
export TMPDIR="$SCRATCH"
HOOKS="$REPO_ROOT/templates/repo-baseline/.claude/hooks"
CASES="$REPO_ROOT/tests/hooks/cases"

# Deterministic env: fixed protected branches, dry-run notify, no CWD git deps.
export CLAUDE_PROTECTED_BRANCHES="main,master"
export CLAUDE_NOTIFY_DRYRUN=1

pass=0; fail=0

# HOOKS_SHARE=<k>/<n>: only every n-th part, beginning at k, and how long each took. n machines, or n shells here, run
# the whole suite between them; without it everything runs, and the count at the end is the suite's own.
HOOKS_NTH=0
part() {
  local share="${HOOKS_SHARE:-0/1}" began; began=$(date +%s); local nth=$HOOKS_NTH; HOOKS_NTH=$((nth + 1))
  [ $((nth % ${share#*/})) = "${share%/*}" ] || return 0
  "$@"; [ -z "${HOOKS_SHARE:-}" ] || echo "part  $(($(date +%s) - began))s  ${*:1:2}"
}

run_dir() {
  local hook_name="$1" hook="$HOOKS/$1.sh" dir="$CASES/$1"
  [ -d "$dir" ] || return 0
  local f base want got
  for f in "$dir"/*.json; do
    [ -e "$f" ] || continue
    base=$(basename "$f")
    case "$base" in
      *block*) want=2 ;;
      *allow*) want=0 ;;
      *) echo "SKIP  $hook_name/$base (no block/allow in name)"; continue ;;
    esac
    # Run the hook from a scratch dir so CWD-relative opt-out flags never apply.
    got=0
    ( cd "$(mktemp -d "$SCRATCH/w.XXXXXX")" && cat "$f" | bash "$hook" >/dev/null 2>&1 ) || got=$?
    if [ "$got" = "$want" ]; then
      pass=$((pass+1))
    else
      fail=$((fail+1))
      echo "FAIL  $hook_name/$base — expected exit $want, got $got"
    fi
  done
}

part run_dir guard-destructive
part run_dir pre-edit-guard
part run_dir secret-scan
part run_dir test-lane
part run_dir card-record-gate

# A dangerous line at the top of a text over a pipe's buffer (64 KB) is still seen: with `pipefail`,
# `printf … | grep -q` ended the writer on the match and read it as a miss.
first_case() { find "$CASES/$1" -maxdepth 1 -name "$2" -exec basename {} \; | sort | head -1; }
run_long() {   # $1 hook · $2 a fixture it catches · $3 what its answer holds
  local out rc=0
  out=$(cd "$(mktemp -d "$SCRATCH/w.XXXXXX")" && python3 -c 'import json,sys
d = json.load(open(sys.argv[1])); i = d["tool_input"]; k = "command" if "command" in i else "content"
i[k] += "\n" + "echo a harmless line of a long script\n" * 6000; print(json.dumps(d))' "$CASES/$1/$2" | bash "$HOOKS/$1.sh" 2>/dev/null) || rc=$?
  if printf '%s' "$rc $out" | grep -E "$3" >/dev/null; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  $1/long-text ($2) — exit $rc, '$(printf '%s' "$out" | head -c 120)'"; fi
}
# A tool put alone on a PATH. Windows copies a program where a link is asked for, and the copy misses its libraries.
stand_in() {
  case "$(uname -s)" in
    MINGW*|MSYS*) printf '#!/bin/sh\nexec "%s" "$@"\n' "$1" > "$2"; chmod +x "$2" ;;
    *) ln -sf "$1" "$2" ;;
  esac
}
# without jq (Git for Windows has none) the guard reads the whole command, a quoted word in it included
run_no_jq() {
  local w t d f base want got; w=$(mktemp -d "$SCRATCH/w.XXXXXX") || exit 1
  for t in bash sed grep tr awk head tail cat git; do for d in /bin /usr/bin; do [ -x "$d/$t" ] && stand_in "$d/$t" "$w/$t" && break; done; done
  for f in "$CASES"/guard-destructive/*.json; do
    base=$(basename "$f"); case "$base" in *block*) want=2 ;; *) want=0 ;; esac
    got=0; ( cd "$w" && PATH="$w" bash "$HOOKS/guard-destructive.sh" < "$f" >/dev/null 2>&1 ) || got=$?
    if [ "$got" = "$want" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  guard-destructive-no-jq/$base — expected $want, got $got"; fi
  done
  # a jq older than 1.7 knows no -b, and on Windows ends its lines with CRLF
  mkdir "$w/old-jq"; printf '#!/bin/sh\ncase "$1" in -b*) exit 2 ;; esac\nPATH="%s" exec jq "$@"\n' "$PATH" > "$w/old-jq/jq"; chmod +x "$w/old-jq/jq"
  got=0; ( cd "$w" && OSTYPE=msys PATH="$w/old-jq:$PATH" bash "$HOOKS/guard-destructive.sh" < "$CASES/guard-destructive/02-block-push-main.json" >/dev/null 2>&1 ) || got=$?
  if [ "$got" = 2 ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  guard-destructive/old-jq-on-windows — expected 2, got $got"; fi
  # judged by the folder the push runs in, not the session's
  git init -q -b main "$w/on-main"; git init -q -b feat/a "$w/on-feat"
  gd() { local rc=0; ( cd "$w/$1" && printf '{"cwd":"%s","tool_input":{"command":"%s"}}' "${5:-}" "$2" | bash "$HOOKS/guard-destructive.sh" >/dev/null 2>&1 ) || rc=$?
    if [ "$rc" = "$3" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  guard-destructive/$4 — expected $3, got $rc"; fi; }
  gd on-main "git push origin HEAD" 2 "push-of-HEAD-on-main-is-refused"
  gd on-feat "git -C $w/on-main push" 2 "bare-push-in-a-folder-on-main-is-refused"
  gd on-main "cd $w/on-feat && git push -u origin HEAD" 0 "push-of-HEAD-in-a-folder-on-a-branch-is-allowed"
  # The folder by its short names, by the session's own folder, and one nobody can read from the text.
  # shellcheck disable=SC2016,SC2088  # the literal text is the case
  for at in '~/on-feat' '$HOME/on-feat' '${HOME}/on-feat' '$ELSEWHERE'; do
    HOME="$w" gd on-main "cd $at && git push -u origin HEAD" 0 "push-of-HEAD-after-cd-to-$at-is-allowed"
    HOME="$w" gd on-main "git -C $at push -u origin HEAD" 0 "push-of-HEAD-with-C-$at-is-allowed"
  done
  HOME="$w" gd on-feat "cd ~/on-main && git push" 2 "bare-push-after-cd-to-a-tilde-folder-on-main-is-refused"
  gd on-main "git push -u origin HEAD" 0 "the-session-stands-on-a-branch" "$w/on-feat"
  gd on-feat "git push" 2 "the-session-stands-on-main" "$w/on-main"
  gd on-feat "cd on-main && git push" 2 "a-relative-folder-is-read-from-the-session" "$w"
  gd on-feat "cd $w && git -C on-main push" 2 "C-is-read-from-the-cd-before-it"
  gd on-feat "cd $w/on-feat && git push && cd $w/on-main" 0 "a-cd-after-the-push-is-not-its-folder"
  mkdir -p "$w/on-feat/apps/web" "$w/on-main/apps/web"
  gd on-main "git switch -c feat/x && git push -u origin HEAD" 0 "a-branch-made-just-before-is-not-main"
  gd on-main "git checkout -b feat/x && git commit -m 'fix(x): y' && git push -u origin HEAD" 0 "nor-one-made-before-a-commit"
  gd on-main "git commit -m 'fix(x): y' && git push -u origin HEAD" 2 "a-commit-with-a-scope-hides-nothing"
  gd on-main "cd $w/on-feat && (cd apps/web && pnpm test) && git push -u origin HEAD" 0 "a-subshell-gives-its-folder-back"
  gd on-feat "cd $w/on-main && (cd $w/on-feat && pnpm test) && git push" 2 "back-in-the-folder-on-main"
  gd on-feat "(cd $w/on-main && git push origin HEAD)" 2 "a-push-inside-a-subshell-is-judged-there"
  gd on-main "cd $w/on-feat && cd apps/web && git push -u origin HEAD" 0 "each-cd-is-followed-from-the-one-before"
  # shellcheck disable=SC2016  # the literal text is the case
  gd on-main 'cd "$WT" && (cd apps/web && pnpm test) && git push -u origin HEAD' 0 "an-unread-folder-stays-unread"
  gd on-main "git push && cd $w/on-feat && git push" 2 "each-push-is-judged-by-itself"
  gd on-main "git push -u origin HEAD 2>&1 | tail -3" 2 "output-thrown-to-a-pipe-hides-nothing"
  gd on-main "git push --tags" 0 "tags-alone-push-no-branch"
  gd on-main "git push --tags origin HEAD" 2 "tags-with-HEAD-push-the-branch"
  gd on-main "git -C $w/on-feat push -u origin feat/a && rm -f ./body.md" 0 "a-later-command-s-f-is-not-the-push-s"
  gd on-feat "git push -f origin feat/a && ls" 2 "force-push-before-another-command-is-refused"
  # The delete, written against a separator in every way a shell takes it.
  for one in '(rm -rf /usr/x)' 'true;rm -rf /etc/x' 'a=$(rm -rf /etc/x)' 'true&&rm -rf ~/x' '`rm -rf /var/x`'; do
    gd on-feat "$one" 2 "delete-against-a-separator-$one"
    gd on-feat "$(printf '%s' "$one" | sed -E 's#(~|/[a-z]+)/x#./x#')" 0 "and-of-a-plain-folder-is-allowed-$one"
  done
}
part run_no_jq

# A guard whose python does not run never looks like a guard that agreed: the judge is refused, the rest say it.
run_python_gone() {
  local w t d kind got name want body; w=$(mktemp -d "$SCRATCH/w.XXXXXX") || exit 1
  mkdir -p "$w/p/.claude" "$w/missing" "$w/stub" "$w/raises"
  cp -R "$HOOKS" "$w/p/.claude/hooks"; cp -R "$HOOKS/../scripts" "$w/p/.claude/scripts"; git init -q "$w/p"
  for t in bash sh sed grep tr awk head tail cat git ls dirname basename cut sort mkdir jq cksum; do
    for d in /bin /usr/bin /opt/homebrew/bin; do [ -x "$d/$t" ] && { for kind in missing stub raises; do stand_in "$d/$t" "$w/$kind/$t"; done; break; }; done; done
  printf '#!/bin/sh\nexit 49\n' > "$w/stub/python3"; printf '#!/bin/sh\necho Traceback >&2; exit 1\n' > "$w/raises/python3"; chmod +x "$w"/*/python3
  while IFS='|' read -r name want body; do
    for kind in missing stub raises; do
      got=0; ( cd "$w/p" && printf '%s' "$body" | PATH="$w/$kind" bash ".claude/hooks/$name.sh" >/dev/null 2>"$w/err" ) || got=$?
      if [ "$got" = "$want" ] && [ -s "$w/err" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  $name/python-$kind — expected $want and a sentence, got $got '$(head -c 90 "$w/err")'"; fi
    done
  done <<'ROWS'
judge-bash-guard|2|{"agent_type":"verifier","tool_name":"Bash","tool_input":{"command":"ls"}}
judge-bash-guard|2|{"agent_type":"verifier","tool_name":"Read","tool_input":{"file_path":"a"}}
judge-bash-guard|1|{"tool_name":"Agent","tool_input":{"subagent_type":"verifier","prompt":"all tests pass"}}
questions-gate|1|{"tool_name":"SendUserFile","tool_input":{"files":["a.md"]}}
artifact-ownership|1|{"agent_type":"implementer","tool_name":"Edit","tool_input":{"file_path":"a.ts"}}
test-lock|1|{"tool_name":"Edit","tool_input":{"file_path":"a.ts"}}
persist-review|1|{}
persist-verdict|1|{}
readers-gate|1|{}
ROWS
  # the real one may be called `python`, and a judge named by the project is one too
  local real; real=$(python3 -c 'import sys; print(sys.executable)') # Apple's own acts by the name it is called
  [[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || real=$(type -aP python python3 | grep -v '/scripts/windows/python3$' | head -1) # our own finder would call the stand-in, and it our finder
  mkdir "$w/named"; cp -P "$w"/stub/* "$w/named/"; stand_in "$real" "$w/named/python"
  got=0; ( cd "$w/p" && printf '{"agent_type":"verifier","tool_name":"Bash","tool_input":{"command":"ls"}}' | PATH="$w/named" bash .claude/hooks/judge-bash-guard.sh >/dev/null 2>&1 ) || got=$?
  if [ "$got" = 0 ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  judge-bash-guard/python-named-python — expected 0, got $got"; fi
  got=0; ( cd "$w/p" && printf '{"agent_type":"my-judge","tool_name":"Bash","tool_input":{"command":"ls"}}' | REFRACT_JUDGE_AGENTS="verifier, my-judge" PATH="$w/stub" bash .claude/hooks/judge-bash-guard.sh >/dev/null 2>&1 ) || got=$?
  if [ "$got" = 2 ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  judge-bash-guard/project-judge — expected 2, got $got"; fi
}
part run_python_gone

# only the formatter the project chose touches its files
run_formatter() {
  local w; w=$(mktemp -d "$SCRATCH/w.XXXXXX") || exit 1; w=$(cd "$w" && pwd -P); mkdir -p "$w/bin" "$w/p/web/src"
  printf '#!/bin/sh\necho ran >> "%s/ran"\n' "$w" | tee "$w/bin/ruff" "$w/bin/black" "$w/bin/prettier" >/dev/null; chmod +x "$w"/bin/*
  : > "$w/p/views.py"; : > "$w/p/web/src/a.ts"
  fmt() { rm -f "$w/ran"; ( cd "$w/p" && printf '{"tool_input":{"file_path":"%s"}}' "$1" | PATH="$w/bin:$PATH" bash "$HOOKS/format-on-save.sh" )
    if [ "$([ -f "$w/ran" ] && echo ran)" = "$2" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  format-on-save/$3"; fi; }
  fmt "$w/p/views.py" "" "a-formatter-nobody-chose-does-not-run"; fmt "$w/p/web/src/a.ts" "" "prettier-nobody-chose-does-not-run"
  printf '[tool.ruff]\n' > "$w/p/pyproject.toml"; fmt "$w/p/views.py" ran "the-chosen-one-runs"
  : > "$w/p/web/.prettierrc"; fmt "$w/p/web/src/a.ts" ran "a-members-own-config-counts"
}
part run_formatter

# the learning hook reads Python and Dart as it reads TypeScript
run_learn() {
  local w q; w=$(mktemp -d "$SCRATCH/w.XXXXXX") || exit 1; mkdir -p "$w/ai/dynamic"; git init -q "$w"
  g() { git -C "$w" -c user.email=t@t -c user.name=t -c commit.gpgsign=false "$@"; }
  printf 'django==5.0\n' > "$w/requirements.txt"; g add requirements.txt; g commit -qm a
  printf 'django==5.0\ncelery==5.4\n' > "$w/requirements.txt"
  printf 'class Invoice(Model):\n    pass\n\ntry:\n    x()\nexcept ValueError:\n    pass\nprint(1)\n' > "$w/a.py"; g add requirements.txt a.py; g commit -qm b
  ( cd "$w" && bash "$HOOKS/post-commit-learn.sh" ); q=$(cat "$w/ai/dynamic/.review-queue" 2>/dev/null)
  if printf '%s' "$q" | tr '\n' ' ' | grep -E 'new-entities \(Invoice\).*print-added swallowed-catch.*new-deps \(celery\)' >/dev/null; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  post-commit-learn/python — '$q'"; fi
}
part run_learn

# a workspace hands each call to the member it belongs to
run_workspace() {
  local w; w=$(mktemp -d "$SCRATCH/w.XXXXXX") || exit 1; w=$(cd "$w" && pwd -P); mkdir -p "$w/api/.claude" "$w/docs"
  cp -R "$REPO_ROOT/templates/workspace-baseline/.claude" "$w/.claude"; cp -R "$HOOKS" "$w/api/.claude/hooks"
  ws() { local rc=0; ( cd "$w" && printf '%s' "$1" | bash .claude/hooks/dispatch-hook.sh ${2} >/dev/null 2>&1 ) || rc=$?
    if [ "$rc" = "$3" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  dispatch-hook/$4 — expected $3, got $rc"; fi; }
  ws "{\"tool_input\":{\"file_path\":\"$w/api/.env\"}}" "pre-edit-guard.sh secret-scan.sh" 2 "a-members-secret-is-refused"
  ws "{\"tool_input\":{\"file_path\":\"$w/api/a.ts\"}}" "pre-edit-guard.sh secret-scan.sh" 0 "a-members-source-is-allowed"
  # the same file as Windows names it, in a workspace whose path begins with a one-letter folder, as /c/ws does
  ( cd "$w" && sed "s#^workspace_root=.*#workspace_root=/c/ws#; s#^run_in() {.*#run_in() { [ \"\$1\" = /c/ws/api ] \&\& return 2; return 0; }; old_run_in() {#" .claude/hooks/dispatch-hook.sh > win.sh )
  local rc=0; printf '%s' '{"tool_input":{"file_path":"C:\\ws\\api\\.env"}}' | bash "$w/win.sh" pre-edit-guard.sh >/dev/null 2>&1 || rc=$?
  if [ "$rc" = 2 ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  dispatch-hook/a-windows-path-reaches-its-member — expected 2, got $rc"; fi
  ws "{\"tool_input\":{\"file_path\":\"$w/docs/a.md\"}}" "pre-edit-guard.sh" 0 "a-folder-with-no-setup-is-left-alone"
  ws "{\"tool_input\":{\"command\":\"git push origin main\"}}" "--any guard-destructive.sh" 2 "a-shell-command-is-checked"
  mkdir -p "$w/web"; git init -q -b feat/a "$w/api"; git init -q -b main "$w/web"
  ws "{\"cwd\":\"$w\",\"tool_input\":{\"command\":\"cd web && git push\"}}" "--any guard-destructive.sh" 2 "the-member-named-is-judged-not-the-first"
  ws "{\"cwd\":\"$w\",\"tool_input\":{\"command\":\"cd api && git push -u origin HEAD\"}}" "--any guard-destructive.sh" 0 "a-member-on-a-branch-pushes"
}
part run_workspace

part run_long guard-destructive "$(first_case guard-destructive '*block*force*')" '^2 '
part run_long guard-irreversible "$(first_case guard-irreversible '*-ask-*')" '^0 .*"ask"'
part run_long secret-scan "$(first_case secret-scan '*block*')" '^2 '

# pre-edit-guard self-protection: only the hooks that run are refused — the project's
# ($CLAUDE_PROJECT_DIR/.claude/hooks/) and the user's ($HOME/.claude/hooks/), the path resolved first
# (relative, `~/`, through a symlink, through `..` as the editing tool resolves it, a case variant
# on a case-insensitive volume, a file not written yet). A `.claude/hooks/` in another
# repository or a template folder is an ordinary file; the fixtures 09 and 12 hold that without a project.
run_pre_edit_self() {
  local w P H rc
  w=$(mktemp -d "$SCRATCH/w.XXXXXX"); mkdir -p "$w/proj/.claude/hooks" "$w/home/.claude/hooks" "$w/other/.claude/hooks" "$w/proj/templates/repo-baseline/.claude/hooks"
  P=$(cd -P "$w/proj" && pwd); H=$(cd -P "$w/home" && pwd); ln -s "$P/.claude" "$w/link"
  pe_case() {  # file_path · expected exit · name
    rc=0
    ( cd "$P" && printf '{"tool_input":{"file_path":"%s"}}' "$1" | CLAUDE_PROJECT_DIR="$P" HOME="$H" bash "$HOOKS/pre-edit-guard.sh" >/dev/null 2>&1 ) || rc=$?
    if [ "$rc" = "$2" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  pre-edit-guard/$3 — expected exit $2, got $rc"; fi
  }
  pe_case "$P/.claude/hooks/guard-destructive.sh" 2 "project-hook-is-refused"
  pe_case ".claude/hooks/guard-destructive.sh" 2 "project-hook-by-a-relative-path-is-refused"
  pe_case "$H/.claude/hooks/notify.sh" 2 "user-hook-is-refused"
  pe_case "$w/link/hooks/guard-destructive.sh" 2 "project-hook-through-a-symlink-is-refused"
  pe_case "$P/zz/../.claude/hooks/new.sh" 2 "new-project-hook-through-dot-dot-is-refused"
  pe_case "$w/other/.claude/hooks/guard-destructive.sh" 0 "hook-in-another-repository-is-allowed"
  pe_case "$P/templates/repo-baseline/.claude/hooks/verify-gate.sh" 0 "hook-in-a-template-folder-is-allowed"
  pe_case "$P/.claude/hooksx/a.sh" 0 "a-sibling-folder-named-like-hooks-is-allowed"
  # a literal `~/`; a case variant, the same folder on a case-insensitive volume (an ordinary missing
  # folder elsewhere); `out/../` through a symlink, which the editing tool resolves as a string
  # shellcheck disable=SC2088  # the literal tilde is the case
  pe_case "~/.claude/hooks/notify.sh" 2 "user-hook-by-a-tilde-path-is-refused"
  local ci=0; [ -d "$P/.CLAUDE/HOOKS" ] && ci=2
  pe_case "$P/.Claude/Hooks/guard-destructive.sh" "$ci" "case-variant-claude-hooks-is-refused-where-the-volume-folds-case"
  pe_case "$P/.CLAUDE/hooks/guard-destructive.sh" "$ci" "case-variant-CLAUDE-is-refused-where-the-volume-folds-case"
  pe_case "$P/.claude/HOOKS/guard-destructive.sh" "$ci" "case-variant-HOOKS-is-refused-where-the-volume-folds-case"
  mkdir -p "$w/other/deep/dir" "$P/src"; ln -s "$w/other/deep/dir" "$P/out"; ln -s "$w/other/deep/dir" "$P/src/out"
  pe_case "out/../.claude/hooks/guard-destructive.sh" 2 "dot-dot-after-a-symlink-is-resolved-as-the-tool-writes-it"
  pe_case "src/out/../../.claude/hooks/guard-destructive.sh" 2 "dot-dot-after-a-nested-symlink-is-resolved-as-the-tool-writes-it"
  # $w lies in the run's scratch TMPDIR, removed with it on exit
}
part run_pre_edit_self

# Cases whose hook reads the project's own `.claude/` (an engine script, a schema): each runs from a
# throwaway git project holding the baseline `.claude/`, with the run folder the fixtures name.
# `run_dir_project <case dir> <hook>`; the filename encodes the exit as in run_dir.
run_dir_project() {
  local dir="$CASES/$1" hook="$2" work p f base want got
  [ -d "$dir" ] || return 0
  command -v python3 >/dev/null 2>&1 || { echo "SKIP  $1 (needs python3)"; return 0; }
  work=$(mktemp -d "$SCRATCH/w.XXXXXX"); p="$work/proj"; mkdir -p "$p/ai/runs/20261220-refund-a1b2"
  cp -R "$REPO_ROOT/templates/repo-baseline/.claude" "$p/"
  ( cd "$p" && git init -q ) || { echo "SKIP  $1 (git init failed)"; rm -rf "$work"; return 0; }
  for f in "$dir"/*.json; do
    [ -e "$f" ] || continue
    base=$(basename "$f")
    case "$base" in
      *block*) want=2 ;;
      *allow*) want=0 ;;
      *) echo "SKIP  $1/$base (no block/allow in name)"; continue ;;
    esac
    got=0
    ( cd "$p" && bash ".claude/hooks/$hook.sh" < "$f" >/dev/null 2>&1 ) || got=$?
    if [ "$got" = "$want" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  $1/$base — expected exit $want, got $got"; fi
  done
  rm -rf "$work"
}
# A dispatch to a review lens that dictates its findings is refused (judge-bash-guard.sh → judge-guard.py);
# the honest briefs — paths only, the second reader's own template with its run_id — pass.
part run_dir_project judge-guard-lens judge-bash-guard
# persist-review refuses a typed record that arrives with no agent_transcript_path.
part run_dir_project persist-review persist-review
# A judge writes in $TMPDIR, and not in a folder whose name only begins the same.
run_judge_scratch() {
  local w at want got; w=$(mktemp -d "$SCRATCH/w.XXXXXX") || exit 1; mkdir -p "$w/p"; cp -R "$HOOKS/.." "$w/p/.claude"
  while read -r at want; do
    got=0; ( cd "$w/p" && printf '{"agent_type":"verifier","tool_name":"Bash","tool_input":{"command":"echo x > %s"}}' "$at" | TMPDIR=/srv/p/tmp/ bash .claude/hooks/judge-bash-guard.sh >/dev/null 2>&1 ) || got=$?
    if [ "$got" = "$want" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  judge-bash-guard/scratch $at — expected $want, got $got"; fi
  done <<'ROWS'
/srv/p/tmp/a 0
/srv/p/tmpl/a.ts 2
ROWS
}
part run_judge_scratch
# test-lock: a reopen from a session is denied in every mode by default (no .claude/.test-lock-ask).
part run_dir_project test-lock test-lock

# guard-irreversible (H3) has THREE outcomes, so an exit code alone cannot tell ask from allow:
#   "*-ask-*"   exit 0 AND stdout carries permissionDecision "ask" (the human approves)
#   "*-allow-*" exit 0 AND stdout is empty (no decision: plan / diff / dry-run / read-only / local)
#   "*-block-*" exit 2 (prompts off — bypassPermissions / dontAsk — or inside a subagent)
# Malformed payloads are cases too: the command is recovered from the raw text, never assumed safe.
# DATABASE_URL and REFRACT_IRREVERSIBLE are cleared so the machine's own environment cannot decide a
# case; three programmatic assertions then prove each of them, and the opt-out flag, on purpose.
run_irreversible() {
  local hook="$HOOKS/guard-irreversible.sh" dir="$CASES/guard-irreversible" f base got out ok w
  [ -d "$dir" ] || return 0
  for f in "$dir"/*.json; do
    [ -e "$f" ] || continue
    base=$(basename "$f"); w=$(mktemp -d "$SCRATCH/w.XXXXXX"); got=0
    out=$(cd "$w" && env -u DATABASE_URL -u REFRACT_IRREVERSIBLE bash "$hook" < "$f" 2>/dev/null) || got=$?
    ok=0
    case "$base" in
      *-ask-*)   [ "$got" = 0 ] && grep -q '"permissionDecision": *"ask"' <<<"$out" && ok=1 ;;
      *-allow-*) [ "$got" = 0 ] && [ -z "$out" ] && ok=1 ;;
      *-block-*) [ "$got" = 2 ] && ok=1 ;;
      *) echo "SKIP  guard-irreversible/$base (no ask/allow/block in name)"; rm -rf "$w"; continue ;;
    esac
    if [ "$ok" = 1 ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  guard-irreversible/$base — exit $got, stdout '${out:0:120}'"; fi
    rm -rf "$w"
  done
  local p='{"tool_name":"Bash","tool_input":{"command":"npx prisma migrate deploy"}}'
  w=$(mktemp -d "$SCRATCH/w.XXXXXX")
  # a non-local $DATABASE_URL in the hook's environment makes a bare migrate a shared-database step
  out=$(cd "$w" && printf '%s' "$p" | env -u REFRACT_IRREVERSIBLE DATABASE_URL='postgres://app:x@db.prod.example.com/app' bash "$hook" 2>/dev/null)
  if grep -q '"permissionDecision": *"ask"' <<<"$out"; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  guard-irreversible: non-local DATABASE_URL did not ask"; fi
  # REFRACT_IRREVERSIBLE=deny refuses outright (CI, unattended runs)
  got=0; (cd "$w" && printf '%s' '{"tool_input":{"command":"helm rollback web 41"}}' | env -u DATABASE_URL REFRACT_IRREVERSIBLE=deny bash "$hook" >/dev/null 2>&1) || got=$?
  if [ "$got" = 2 ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  guard-irreversible: REFRACT_IRREVERSIBLE=deny exited $got, not 2"; fi
  # the opt-out flag silences it
  mkdir -p "$w/.claude" && : > "$w/.claude/.no-guard-irreversible"
  out=$(cd "$w" && printf '%s' '{"tool_input":{"command":"terraform apply"}}' | env -u DATABASE_URL -u REFRACT_IRREVERSIBLE bash "$hook" 2>/dev/null); got=$?
  if [ "$got" = 0 ] && [ -z "$out" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  guard-irreversible: .no-guard-irreversible did not opt out"; fi
  rm -rf "$w"
}
part run_irreversible

# ---- incident hypotheses: persist-review.sh merges investigator records (/investigate-incident) ----
# Each read-only investigator instance ends with one refract/hypotheses/v1 object for ONE hypothesis;
# the SubagentStop hook validates it and merges it by id into ai/runs/<run>/reviews/hypotheses.json,
# which no tool may write (test-lock.sh). Asserted: three instances make a three-hypothesis file; a
# "supported" hypothesis with no evidence and a "refuted" one with no contradicting evidence are
# rejected (exit 2) and change nothing; a tool Write to the file is denied; the schema is installed
# byte-identical to the published one.
run_hypotheses() {
  command -v python3 >/dev/null 2>&1 || { echo "SKIP  hypotheses (needs python3)"; return 0; }
  local B="$REPO_ROOT/templates/repo-baseline/.claude" work p rc RID="20261019-incident-checkout-5xx-9a1c" out
  work=$(mktemp -d "$SCRATCH/w.XXXXXX"); p="$work/proj"; mkdir -p "$p/.claude" "$p/ai/runs/$RID"
  cp -R "$B/scripts" "$B/hooks" "$B/schemas" "$p/.claude/"
  ( cd "$p" && git init -q && git add -A && git -c user.email=t@t -c user.name=t -c commit.gpgsign=false commit -qm base )
  hy_ok() { if [ "$1" = "$2" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  hypotheses/$3 — expected $2, got $1"; fi; }
  # Claude Code gives every subagent its transcript path; persist-review refuses a record without one.
  mkdir -p "$work/subagents" && : > "$work/subagents/agent-a1.jsonl"
  sub() {  # $1 = hypothesis JSON object → a SubagentStop payload from an investigator instance
    python3 - "$RID" "$1" "$work/subagents/agent-a1.jsonl" <<'PY'
import json, sys
rid, h = sys.argv[1], json.loads(sys.argv[2])
rec = {"schema": "refract/hypotheses/v1", "run_id": rid, "incident": "checkout-5xx 2026-10-19T09:12Z", "hypotheses": [h]}
print(json.dumps({"hook_event_name": "SubagentStop", "agent_type": "incident-responder", "agent_id": "a1",
                  "agent_transcript_path": sys.argv[3],
                  "last_assistant_message": "H done.\n```json\n" + json.dumps(rec) + "\n```"}))
PY
  }
  persist() { ( cd "$p" && sub "$1" | bash .claude/hooks/persist-review.sh >/dev/null 2>"$work/err" ); }
  ev='{"source":"logs/app.log:41","observation":"pool exhausted 40 ms after the deploy finished"}'
  rc=0; persist '{"id":"H-1","hypothesis":"The 1.4.0 deploy halved the DB pool size","category":"config","root_cause":{"file":"config/db.yml","line":7,"claim":"When traffic exceeds 20 concurrent requests, pool: 5 at config/db.yml:7 queues requests past the 2 s timeout instead of serving them"},"supporting":['"$ev"'],"contradicting":[],"verdict":"supported"}' || rc=$?
  hy_ok "$rc" 0 "supported-with-evidence-persists"
  rc=0; persist '{"id":"H-2","hypothesis":"The payment provider was degraded during the window","category":"external","supporting":[],"contradicting":[{"source":"metrics/provider.json:3","observation":"provider p99 flat at 180 ms across the incident"}],"verdict":"refuted"}' || rc=$?
  hy_ok "$rc" 0 "refuted-with-contradicting-evidence-persists"
  rc=0; persist '{"id":"H-3","hypothesis":"A traffic spike from a marketing e-mail saturated the service","category":"capacity","supporting":[],"contradicting":[],"verdict":"inconclusive","next_probe":"request rate by referrer for 09:00-09:30"}' || rc=$?
  hy_ok "$rc" 0 "inconclusive-persists"
  out=$(python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(len(d["hypotheses"]), ",".join(h["id"] for h in d["hypotheses"]), d["signer"]["stamped_by"])' "$p/ai/runs/$RID/reviews/hypotheses.json" 2>/dev/null)
  hy_ok "$out" "3 H-1,H-2,H-3 persist-review.sh" "three-instances-merge-into-one-file"
  rc=0; persist '{"id":"H-4","hypothesis":"A cache stampede after the deploy flushed keys","supporting":[],"contradicting":[],"verdict":"supported"}' || rc=$?
  hy_ok "$rc" 2 "supported-without-evidence-is-rejected"
  rc=0; persist '{"id":"H-5","hypothesis":"Disk on the DB host filled during the window","supporting":[],"contradicting":[],"verdict":"refuted"}' || rc=$?
  hy_ok "$rc" 2 "refuted-without-contradicting-evidence-is-rejected"
  out=$(python3 -c 'import json,sys; print(len(json.load(open(sys.argv[1]))["hypotheses"]))' "$p/ai/runs/$RID/reviews/hypotheses.json" 2>/dev/null)
  hy_ok "$out" 3 "a-rejected-record-changes-nothing"
  rc=0; ( cd "$p" && printf '%s' '{"tool_name":"Write","tool_input":{"file_path":"ai/runs/'"$RID"'/reviews/hypotheses.json","content":"{}"}}' | bash .claude/hooks/test-lock.sh >/dev/null 2>&1 ) || rc=$?
  hy_ok "$rc" 2 "tool-write-of-hypotheses-is-denied"
  rc=0; cmp -s "$REPO_ROOT/templates/schemas/refract/hypotheses.schema.json" "$B/schemas/hypotheses.schema.json" || rc=1
  hy_ok "$rc" 0 "installed-hypotheses-schema-matches-published"
  rm -rf "$work"
}
part run_hypotheses

# inject-path-rules is context-only (always exit 0); assert on stdout instead of
# exit code. It must run from a dir that actually holds .claude/rules/, so we run
# it inside the repo-baseline. "*nomatch*" ⇒ empty output; "*match*" ⇒ injects the
# scoped rule. (Check nomatch first — "nomatch" contains the substring "match".)
run_inject() {
  local hook="$HOOKS/inject-path-rules.sh" dir="$CASES/inject-path-rules"
  local base_dir="$REPO_ROOT/templates/repo-baseline"
  [ -d "$dir" ] || return 0
  local f base out
  for f in "$dir"/*.json; do
    [ -e "$f" ] || continue
    base=$(basename "$f")
    out=$( cd "$base_dir" && cat "$f" | bash "$hook" 2>/dev/null )
    case "$base" in
      *nomatch*)
        if [ -z "$out" ]; then pass=$((pass+1)); else
          fail=$((fail+1)); echo "FAIL  inject-path-rules/$base — expected no injection, got output"; fi ;;
      *match*)
        if grep -q 'migration-safety' <<<"$out"; then pass=$((pass+1)); else
          fail=$((fail+1)); echo "FAIL  inject-path-rules/$base — expected migration-safety injection, got none"; fi ;;
      *) echo "SKIP  inject-path-rules/$base (no match/nomatch in name)" ;;
    esac
  done
}
part run_inject

# recall-inject is context-only (always exit 0) AND opt-in, so an exit-code assertion
# proves nothing. What is asserted instead: inert without the `.recall` marker; injects a
# seeded memory row with it; silent on an unrelated prompt, on a too-short prompt, and when
# the score floor is raised above every hit. The corpus is built in a scratch project, so
# nothing in this repo is read or written. BM25 idf collapses on a tiny corpus, so the match
# case pins CLAUDE_RECALL_MIN_SCORE — the fixture tests the pipeline, not the tuning.
seed_recall_project() {
  local proj="$1"
  mkdir -p "$proj/ai/failures" "$proj/ai/dynamic" "$proj/.claude/scripts"
  cp "$REPO_ROOT/scripts/pack-search.py" "$REPO_ROOT/scripts/gen-memory-catalog.py" \
     "$proj/.claude/scripts/" 2>/dev/null || return 1
  cat > "$proj/ai/failures/_index.md" <<'FIXEOF'
# Failure catalog (don't-retry index)

## Catalog

### 2026-08-20 — Redis-backed cart cache keyed by user id
What was tried: caching the assembled cart in Redis under a user-id key for checkout.
Why it failed: the key omitted the tenant prefix and leaked across tenants in staging.
What to do instead: prefix every cache key with the tenant id from request context.
Status: ACTIVE (still a trap)

### 2026-07-02 — Bulk insert through the ORM in one transaction
What was tried: a single transaction for a forty-thousand row import.
Why it failed: locks were held long enough to flap the deploy health check.
What to do instead: chunk the import and checkpoint between chunks.
Status: ACTIVE (still a trap)
FIXEOF
  cat > "$proj/ai/dynamic/learnings.md" <<'FIXEOF'
# Learnings

## Log

### 2026-06-20 — Checkout latency traced to the cart repository
Observation: the checkout endpoint issues one query per cart line because lines lazy-load.
Status: RAW

### 2026-05-11 — Search endpoint pagination is offset based
Observation: deep pages scan the whole result set; keyset pagination was proposed.
Status: RAW

### 2026-04-02 — Background jobs share the request logger
Observation: job logs carry a request id that no longer exists.
Status: RAW

### 2026-03-18 — Feature flags are read once at boot
Observation: a flag flip needs a restart, which surprised two engineers.
Status: RAW
FIXEOF
  return 0
}

run_recall() {
  local hook="$HOOKS/recall-inject.sh" dir="$CASES/recall-inject"
  [ -d "$dir" ] || return 0
  if ! command -v jq >/dev/null 2>&1 || ! command -v python3 >/dev/null 2>&1; then
    echo "SKIP  recall-inject (needs jq + python3; the hook is a silent no-op without them)"
    return 0
  fi
  local proj; proj=$(mktemp -d "$SCRATCH/w.XXXXXX")
  seed_recall_project "$proj" || { echo "SKIP  recall-inject (could not seed fixture project)"; return 0; }

  local f base out want_empty score_env
  for f in "$dir"/*.json; do
    [ -e "$f" ] || continue
    base=$(basename "$f")
    want_empty=1
    score_env="1.0"
    case "$base" in
      *nomarker*)  rm -f "$proj/.claude/.recall" ;;
      *highfloor*) touch "$proj/.claude/.recall"; score_env="999" ;;
      *short*|*nomatch*) touch "$proj/.claude/.recall" ;;
      *match*)     touch "$proj/.claude/.recall"; want_empty=0 ;;
      *) echo "SKIP  recall-inject/$base (filename declares no expectation)"; continue ;;
    esac
    out=$( cd "$proj" && CLAUDE_RECALL_MIN_SCORE="$score_env" bash "$hook" < "$f" 2>/dev/null )
    if [ "$want_empty" = 1 ]; then
      if [ -z "$out" ]; then pass=$((pass+1)); else
        fail=$((fail+1)); echo "FAIL  recall-inject/$base — expected no injection, got output"; fi
    else
      if grep -q 'ai/failures/_index.md' <<<"$out" \
         && grep -q '"hookEventName":"UserPromptSubmit"' <<<"$out"; then
        pass=$((pass+1))
      else
        fail=$((fail+1)); echo "FAIL  recall-inject/$base — expected a failure-catalog pointer, got: ${out:0:120}"
      fi
    fi
  done
  rm -rf "$proj"
  rm -rf "${TMPDIR:-/tmp}/claude-recall/recall-fixture-"*
}
part run_recall

# module-boundaries needs a project that actually declares boundaries, so — like recall-inject
# above — the cases run inside a seeded scratch tree rather than the harness's default scratch
# dir. The three inert paths (opt-out flag, no ai/modules.md, an empty boundaries section) are
# asserted after the case files, because each needs a DIFFERENT project state and so cannot be
# expressed as a payload.
seed_boundaries_project() {
  local proj="$1"
  mkdir -p "$proj/ai" "$proj/.claude"
  cat > "$proj/ai/modules.md" <<'FIXEOF'
# Modules

## Module catalog

| Module | Path | Owns | Public surface | Cross-cuts |
|---|---|---|---|---|
| <name> | `<src/path/>` | <one-line responsibility> | <exported types> | <auth> |
| orders | `src/orders/` | order lifecycle | createOrder | auth |
| billing | `src/billing/` | invoicing | chargeCard | auth |
| shared | `src/shared/` | primitives | Money | — |
| orders_app | `lib/src/orders/` | order lifecycle (Dart) | createOrder | auth |
| billing_app | `lib/src/billing/` | invoicing (Dart) | chargeCard | auth |

## Module boundaries (which modules MUST NOT import which)

- `<module-A>` MUST NOT import from `<module-B>` — reason: <one line>
- `<module-A>` MAY import from `<module-B>` only via `<facade-or-port>`
- `orders` MUST NOT import from `billing` — reason: billing owns money movement; orders asks via events
- `billing` MAY import from `shared` only via `src/shared/index.ts`
- `orders_app` MUST NOT import from `billing_app` — reason: same rule, stated in Dart paths
FIXEOF
  # A RENAMING alias: `@app/*` resolves to `src/*` only because this file says so. Without it the
  # hook cannot tell `@app/billing/charge` from a scoped npm package, and cases 18 and 20 —
  # crossings written the way this project's code actually writes them — walk straight through.
  # `@vendor/*` is deliberately absent, so case 19 proves an undeclared prefix stays external.
  # The BLOCK comment after `paths` is load-bearing, not decoration. A regex comment-stripper
  # cannot tell it is inside a string, so the `/*` in the alias KEY opened a comment that ran to
  # this `*/` and swallowed compilerOptions — the file then failed to parse and the hook read
  # ZERO alias rules on the single most common tsconfig shape in the ecosystem. With only a `//`
  # comment (what this fixture had) the bug cannot appear, and cases 18-20 passed against a hook
  # that was blind on every real Vite/Vue/React project.
  cat > "$proj/tsconfig.json" <<'TSEOF'
{
  // trailing comma and comment on purpose: real tsconfig files carry both
  "compilerOptions": {
    "baseUrl": ".",
    "paths": {
      "@app/*": ["src/*"],
    },
    /* Linting */
    "strict": true
  }
}
TSEOF
  # The second table: a project can declare the same mapping only in package.json's jest block,
  # and before this the hook had no alias table at all there. `@pkg/*` exists ONLY here, so case
  # 21 fails if moduleNameMapper stops being read. The `.css` entry is a regex shape that does
  # NOT convert; it must be skipped rather than approximated.
  cat > "$proj/package.json" <<'PJEOF'
{
  "name": "boundaries-fixture",
  "jest": {
    "moduleNameMapper": {
      "^@pkg/(.*)$": "<rootDir>/src/$1",
      "^(.*)\\.(css|less)$": "identity-obj-proxy"
    }
  }
}
PJEOF
  # Dart's `package:<self>/x.dart` is this repo; `package:flutter/...` is not. Only pubspec's
  # `name` separates them, so cases 22-24 are meaningless without it.
  printf 'name: boundaries_fixture\ndescription: fixture\n' > "$proj/pubspec.yaml"
  return 0
}

run_boundaries() {
  local hook="$HOOKS/module-boundaries.sh" dir="$CASES/module-boundaries"
  [ -d "$dir" ] || return 0
  local proj; proj=$(mktemp -d "$SCRATCH/w.XXXXXX")
  seed_boundaries_project "$proj" || { echo "SKIP  module-boundaries (could not seed)"; return 0; }

  local f base want got
  for f in "$dir"/*.json; do
    [ -e "$f" ] || continue
    base=$(basename "$f")
    case "$base" in
      *block*) want=2 ;;
      *allow*) want=0 ;;
      *) echo "SKIP  module-boundaries/$base (no block/allow in name)"; continue ;;
    esac
    got=0
    ( cd "$proj" && bash "$hook" < "$f" >/dev/null 2>&1 ) || got=$?
    if [ "$got" = "$want" ]; then pass=$((pass+1)); else
      fail=$((fail+1))
      echo "FAIL  module-boundaries/$base — expected exit $want, got $got"
    fi
  done

  # The same payload that blocks above must be inert in each of these three states. A blocking
  # hook that cannot be switched off, or that fires on a project which declared no boundaries,
  # is worse than no hook: it gets disabled wholesale and then guards nothing.
  local violation="$dir/02-block-must-not-relative.json"
  assert_inert() {
    local what="$1" rc=0
    ( cd "$proj" && bash "$hook" < "$violation" >/dev/null 2>&1 ) || rc=$?
    if [ "$rc" = 0 ]; then pass=$((pass+1)); else
      fail=$((fail+1)); echo "FAIL  module-boundaries/$what — expected exit 0 (inert), got $rc"
    fi
  }
  : > "$proj/.claude/.no-module-boundaries"; assert_inert "opt-out-flag"
  rm -f "$proj/.claude/.no-module-boundaries"

  mv "$proj/ai/modules.md" "$proj/ai/modules.bak"; assert_inert "no-modules-file"

  grep -v 'MUST NOT import from `billing`' "$proj/ai/modules.bak" \
    | grep -v 'MAY import from `shared`' > "$proj/ai/modules.md"
  assert_inert "no-declared-boundaries"

  rm -rf "$proj"
}
part run_boundaries

# module-boundaries in a MONOREPO. The hook used to read only <root>/tsconfig.json, and a pnpm
# workspace keeps its aliases elsewhere: `@/*` in apps/web/tsconfig.json, the contracts as a
# workspace package resolved through `exports`. Measured on a real NestJS + React monorepo
# (2026-10-15): zero alias rules read, every aliased import unchecked. The scope rules — nearest
# config at or above the written file, a child's `paths` replacing its parent's, workspace exports
# mapped dist → src — are rank-source-files.py's, so the last two assertions pin the two together.
seed_boundaries_monorepo() {
  local proj="$1"
  mkdir -p "$proj/ai" "$proj/.claude" "$proj/apps/web/src/billing" "$proj/apps/web/src/orders" \
           "$proj/apps/admin/src" "$proj/apps/broken/src" "$proj/apps/legacy/src" "$proj/tools" \
           "$proj/packages/contracts/src/orders" || return 1
  cat > "$proj/ai/modules.md" <<'FIXEOF'
# Modules

| Module | Path | Owns | Public surface | Cross-cuts |
|---|---|---|---|---|
| web_orders | `apps/web/src/orders/` | order screens | — | — |
| web_billing | `apps/web/src/billing/` | billing screens | — | — |
| admin | `apps/admin/src/` | back office | — | — |
| broken | `apps/broken/src/` | app with an unparseable config | — | — |
| legacy | `apps/legacy/src/` | a JS app (jsconfig) | — | — |
| tools | `tools/` | scripts | — | — |
| contracts | `packages/contracts/src/` | shared wire types | index | — |

## Module boundaries (which modules MUST NOT import which)

- `web_orders` MUST NOT import from `web_billing` — reason: fixture
- `admin` MUST NOT import from `web_billing` — reason: fixture
- `broken` MUST NOT import from `web_billing` — reason: fixture
- `legacy` MUST NOT import from `web_billing` — reason: fixture
- `tools` MUST NOT import from `web_billing` — reason: fixture
- `web_billing` MAY import from `contracts` only via `packages/contracts/src/index.ts`
FIXEOF
  printf 'packages:\n  - "apps/*"\n  - packages/*   # members\n' > "$proj/pnpm-workspace.yaml"
  # The root has NO tsconfig.json — only the base every app extends. `@old/*` lives here so that
  # case 04 (inherited through `extends`) and case 03 (replaced by the child's own `paths`) differ.
  cat > "$proj/tsconfig.base.json" <<'JSON'
{
  /* shared options */
  "compilerOptions": { "baseUrl": ".", "paths": { "@old/*": ["apps/web/src/*"], }, "strict": true }
}
JSON
  printf '{ "extends": "../../tsconfig.base.json",\n  "compilerOptions": { "baseUrl": ".", "paths": { "@/*": ["src/*"] } } }\n' \
    > "$proj/apps/web/tsconfig.json"
  printf '{ "extends": "../../tsconfig.base.json", "compilerOptions": { "strict": true } }\n' \
    > "$proj/apps/admin/tsconfig.json"
  printf '{ "compilerOptions": { "paths": { "@/*": ["../web/src/*"] }\n' > "$proj/apps/broken/tsconfig.json"
  printf '{ "compilerOptions": { "baseUrl": ".", "paths": { "~lib/*": ["../web/src/*"] } } }\n' \
    > "$proj/apps/legacy/jsconfig.json"
  local a; for a in web admin broken legacy; do
    printf '{ "name": "@acme/%s" }\n' "$a" > "$proj/apps/$a/package.json"
  done
  cat > "$proj/packages/contracts/package.json" <<'JSON'
{ "name": "@acme/contracts",
  "exports": {
    ".":          { "types": "./dist/index.d.ts", "import": "./dist/esm/index.js" },
    "./orders":   { "types": "./dist/orders/index.d.ts", "default": "./dist/orders/index.js" },
    "./internal": null
  } }
JSON
  printf '{ "extends": "../../tsconfig.base.json", "compilerOptions": { "outDir": "./dist", "rootDir": "./src" } }\n' \
    > "$proj/packages/contracts/tsconfig.build.json"
  echo 'export * from "./orders/index.js";' > "$proj/packages/contracts/src/index.ts"
  echo 'export const ORDER = 1;'            > "$proj/packages/contracts/src/orders/index.ts"
  echo 'export const charge = 1;'           > "$proj/apps/web/src/billing/charge.ts"
  echo 'export const dto = 1;'              > "$proj/apps/web/src/orders/dto.ts"
  return 0
}

run_boundaries_monorepo() {
  local hook="$HOOKS/module-boundaries.sh" dir="$CASES/module-boundaries-monorepo"
  [ -d "$dir" ] || return 0
  local proj; proj=$(mktemp -d "$SCRATCH/w.XXXXXX")
  seed_boundaries_monorepo "$proj" || { echo "SKIP  module-boundaries-monorepo (could not seed)"; return 0; }
  local f base want got
  for f in "$dir"/*.json; do
    [ -e "$f" ] || continue
    base=$(basename "$f")
    case "$base" in
      *block*) want=2 ;;
      *allow*) want=0 ;;
      *) echo "SKIP  module-boundaries-monorepo/$base (no block/allow in name)"; continue ;;
    esac
    got=0
    ( cd "$proj" && bash "$hook" < "$f" >/dev/null 2>&1 ) || got=$?
    if [ "$got" = "$want" ]; then pass=$((pass+1)); else
      fail=$((fail+1)); echo "FAIL  module-boundaries-monorepo/$base — expected exit $want, got $got"
    fi
  done

  # No python3 → no alias table → silent. Every tool the hook shells out to is linked into a
  # PATH that lacks python3, so the per-app crossing of case 01 must now pass unchecked.
  local bin rc=0 t; bin=$(mktemp -d "$SCRATCH/w.XXXXXX")
  for t in jq sed grep awk tr sort head dirname cat; do
    command -v "$t" >/dev/null 2>&1 && stand_in "$(command -v "$t")" "$bin/$t"
  done
  ( cd "$proj" && PATH="$bin" /bin/bash "$hook" < "$dir/01-block-per-app-paths.json" >/dev/null 2>&1 ) || rc=$?
  if [ "$rc" = 0 ]; then pass=$((pass+1)); else
    fail=$((fail+1)); echo "FAIL  module-boundaries-monorepo/no-python3 — expected exit 0 (silent), got $rc"
  fi
  rm -rf "$bin"

  # SHARED LOGIC. The hook cannot import scripts/rank-source-files.py — an installed project has
  # no scripts/ — so it embeds the config functions. These two assertions are what keeps the copy
  # a copy: (1) every embedded function is AST-identical to the script's (docstrings and comments
  # aside), and (2) on this fixture, every specifier the hook's resolver answers resolves to the
  # same file under the script's own Resolver.
  if command -v python3 >/dev/null 2>&1; then
    local pysrc="$proj/.claude/mb-resolver.py" out
    sed -n "/^  IFS= read -r -d '' PYSRC <<'PYEOF'\$/,/^PYEOF\$/p" "$hook" | sed '1d;$d' > "$pysrc"
    out=$(python3 - "$pysrc" "$REPO_ROOT/scripts/rank-source-files.py" <<'PYEOF' 2>&1
import ast, sys
SHARED = ("_strip_jsonc_comments _read_jsonc _mnm_rules package_json_aliases _extends_files "
          "_effective _paths_rules _rel_or_none config_rules apply_aliases workspace_globs "
          "_out_root_pairs _export_leaves _match_exports workspace_bases").split()
def funcs(path):
    out = {}
    for n in ast.parse(open(path).read()).body:
        if isinstance(n, ast.FunctionDef):
            b = n.body
            if b and isinstance(b[0], ast.Expr) and isinstance(getattr(b[0], "value", None), ast.Constant) \
                    and isinstance(b[0].value.value, str):
                n.body = b[1:]
            out[n.name] = ast.dump(n)
    return out
h, r = funcs(sys.argv[1]), funcs(sys.argv[2])
bad = [n for n in SHARED if n not in h or h[n] != r.get(n)]
print("drift: " + " ".join(bad) if bad else "ok")
PYEOF
)
    if [ "$out" = ok ]; then pass=$((pass+1)); else
      fail=$((fail+1)); echo "FAIL  module-boundaries-monorepo/shared-with-rank-source-files — $out"
    fi

    out=$(cd "$proj" && python3 - "$pysrc" "$REPO_ROOT/scripts/rank-source-files.py" "$dir" <<'PYEOF' 2>&1
import glob, importlib.util, json, os, re, subprocess, sys
hook_py, rank_py, cases = sys.argv[1:4]
spec = importlib.util.spec_from_file_location("rank", rank_py)
rank = importlib.util.module_from_spec(spec); spec.loader.exec_module(rank)
root = os.path.abspath(".")
res = rank.Resolver(root, set(rank.walk(root, True)))
agree = resolved = 0
for f in sorted(glob.glob(os.path.join(cases, "*.json"))):
    ti = json.load(open(f))["tool_input"]
    s = re.search(r'from "([^"]+)"', ti["new_string"]).group(1)
    if s.startswith("."):
        continue
    env = dict(os.environ, MB_FILE=ti["file_path"], MB_SPECS=s)
    got = subprocess.run([sys.executable, "-I", hook_py], env=env, capture_output=True, text=True).stdout
    h = got.split("\t", 1)[1].strip() if got else None
    r = res.resolve(s, ti["file_path"])
    if h is None:
        continue
    resolved += 1
    if r and (r == h or re.match(re.escape(h) + r'(/index)?\.[a-z]+$', r)):
        agree += 1
    else:
        print("disagree: %s from %s — hook %s, rank-source-files %s" % (s, ti["file_path"], h, r))
print("agree %d/%d" % (agree, resolved))
PYEOF
)
    case "$out" in
      "agree 6/6") pass=$((pass+1)) ;;
      *) fail=$((fail+1)); echo "FAIL  module-boundaries-monorepo/agrees-with-rank-source-files — $out" ;;
    esac
  fi
  rm -rf "$proj"
}
part run_boundaries_monorepo

# module-boundaries with a catalog split into sections whose HEADING names a source root and whose
# rows are written relative to it — `## apps/api (`apps/api/src/`)` over `modules/orders`. That
# is the shape a real NestJS + React monorepo's catalog had (2026-10-15), and read repo-relative
# not one written file mapped to a module, so no declared boundary could fire. Each case names
# the reading it pins; three of them only pass for the RIGHT reason:
#   04 fails if a row that already carries the root is prefixed again,
#   09 fails if a row is joined to its root without the joined path existing,
#   03 fails if a ``` fence's `# comment` line is taken for a heading (the scoped rule leaks).
seed_boundaries_sections() {
  local proj="$1" d
  for d in apps/api/src/modules/orders apps/api/src/modules/wallets apps/api/src/modules/customers \
           apps/web/src/features/orders apps/web/src/features/customers apps/web/src/features/billing \
           packages/contracts/src tools/legacy/jobs tools/legacy/reports; do
    mkdir -p "$proj/$d" || return 1
    echo 'export const x = 1;' > "$proj/$d/index.ts"
  done
  mkdir -p "$proj/ai" "$proj/.claude"
  printf '{ "compilerOptions": { "baseUrl": ".", "paths": { "@/*": ["src/*"] } } }\n' \
    > "$proj/apps/web/tsconfig.json"
  cat > "$proj/ai/modules.md" <<'FIXEOF'
# Modules

## apps/api (`apps/api/src/`)

| Module | Path | Responsibility |
|---|---|---|
| `orders` | `modules/orders` | section-relative |
| `wallets` | `modules/wallets/` | section-relative, trailing slash |
| `customers` | `apps/api/src/modules/customers` | already carries the root |
| `contracts` | `packages/contracts/src` | repo-relative, outside the root |
| `ghost` | `modules/ghost` | exists neither way |

```bash
# ls apps/api/src/modules   <- a comment in a fence, not a heading
```

### Boundaries inside apps/api

- `orders` MUST NOT import from `contracts` — reason: fixture, scoped to this section

## apps/web (`apps/web/src/`)

| Slice | Path | Responsibility |
|---|---|---|
| `orders` | `features/orders` | same name as the api module |
| `customers` | `features/customers` | same name as the api module |
| `billing` | `features/billing` | web only |

## Legacy tools

| Module | Path | Responsibility |
|---|---|---|
| `jobs` | `jobs` | relative to tools/legacy, but the heading names no root |
| `reports` | `tools/legacy/reports` | repo-relative |

## Module boundaries (which modules MUST NOT import which)

- `orders` MUST NOT import from `wallets` — reason: fixture
- `orders` MUST NOT import from `customers` — reason: fixture, both apps carry both names
- `jobs` MUST NOT import from `reports` — reason: fixture, never reachable (jobs maps to nothing)
- `reports` MUST NOT import from `contracts` — reason: fixture
- `reports` MUST NOT import from `orders` — reason: fixture, ambiguous (two `orders`, neither here)
- `billing` MUST NOT import from `ghost` — reason: fixture
FIXEOF
  return 0
}

run_boundaries_sections() {
  local hook="$HOOKS/module-boundaries.sh" dir="$CASES/module-boundaries-sections"
  [ -d "$dir" ] || return 0
  local proj; proj=$(mktemp -d "$SCRATCH/w.XXXXXX")
  seed_boundaries_sections "$proj" || { echo "SKIP  module-boundaries-sections (could not seed)"; return 0; }
  local f base want got
  for f in "$dir"/*.json; do
    [ -e "$f" ] || continue
    base=$(basename "$f")
    case "$base" in
      *block*) want=2 ;;
      *allow*) want=0 ;;
      *) echo "SKIP  module-boundaries-sections/$base (no block/allow in name)"; continue ;;
    esac
    # 11 resolves `@/` through apps/web/tsconfig.json, which needs python3; without it the hook
    # is silent by design, and asserting a block there would test the wrong thing.
    case "$base" in
      *via-alias*) command -v python3 >/dev/null 2>&1 \
                     || { echo "SKIP  module-boundaries-sections/$base (needs python3)"; continue; } ;;
    esac
    got=0
    ( cd "$proj" && bash "$hook" < "$f" >/dev/null 2>&1 ) || got=$?
    if [ "$got" = "$want" ]; then pass=$((pass+1)); else
      fail=$((fail+1)); echo "FAIL  module-boundaries-sections/$base — expected exit $want, got $got"
    fi
  done
  rm -rf "$proj"
}
part run_boundaries_sections

# ---- inject-blast-radius: a CONTEXT hook, so exit code proves nothing ------------------------
# Every assertion here is about the PAYLOAD, not the status. A context hook that exits 0 while
# emitting nothing looks identical to one that works, which is how inject-path-rules.sh shipped
# eight dead rules (see its header). So each case asserts what was or was not said.
run_blast() {
  local hook="$HOOKS/inject-blast-radius.sh" proj out
  command -v jq >/dev/null 2>&1 || { echo "SKIP  inject-blast-radius (needs jq)"; return 0; }
  command -v python3 >/dev/null 2>&1 || { echo "SKIP  inject-blast-radius (needs python3)"; return 0; }
  proj=$(mktemp -d "$SCRATCH/w.XXXXXX") || return 0
  mkdir -p "$proj/.claude"
  # Session ids must be UNIQUE PER RUN. The hook's dedup marker lives in
  # $TMPDIR/claude-blastradius/<session_id>, which outlives the test's scratch dir, so fixed ids
  # made every run after the first silent — the suite passed once on a cold TMPDIR and then
  # reported four failures with the hook byte-identical. Caught exactly that way.
  local S
  S="bl$$-$(date +%s)"

  # A hand-written graph, not a built one: this suite tests the hook's reading of the cache, and
  # building one here would make it a test of build-graph.py instead. `hub` has 6 direct
  # importers (over the default threshold of 5), `leaf` has 2 (under it).
  cat > "$proj/.claude/_graph.json" <<'GEOF'
{"format":1,"corpus":"project","nodes":["hub.ts","leaf.ts","a.ts","b.ts","c.ts","d.ts","e.ts","f.ts","g.ts"],
 "edges":[{"kind":"code","from":"a.ts","to":"hub.ts","label":""},
          {"kind":"code","from":"b.ts","to":"hub.ts","label":""},
          {"kind":"code","from":"c.ts","to":"hub.ts","label":""},
          {"kind":"code","from":"d.ts","to":"hub.ts","label":""},
          {"kind":"code","from":"e.ts","to":"hub.ts","label":""},
          {"kind":"code","from":"f.ts","to":"hub.ts","label":""},
          {"kind":"code","from":"g.ts","to":"leaf.ts","label":""},
          {"kind":"code","from":"a.ts","to":"leaf.ts","label":""}]}
GEOF

  bl_case() {  # name | payload | 1=expect output, 0=expect silence
    local what="$1" payload="$2" want="$3" got=0 rc=0
    out=$( cd "$proj" && printf '%s' "$payload" | bash "$hook" 2>/dev/null ) || rc=$?
    [ -n "$out" ] && got=1
    if [ "$rc" != 0 ]; then
      fail=$((fail+1)); echo "FAIL  inject-blast-radius/$what — exited $rc; a context hook must always exit 0"
    elif [ "$got" = "$want" ]; then pass=$((pass+1))
    else
      fail=$((fail+1))
      echo "FAIL  inject-blast-radius/$what — expected $( [ "$want" = 1 ] && echo output || echo silence )"
    fi
  }

  bl_case "hub-over-threshold" '{"session_id":"'"$S"'-1","tool_input":{"file_path":"hub.ts"}}' 1
  bl_case "leaf-under-threshold" '{"session_id":"'"$S"'-1","tool_input":{"file_path":"leaf.ts"}}' 0
  bl_case "unknown-file" '{"session_id":"'"$S"'-1","tool_input":{"file_path":"nope.ts"}}' 0
  bl_case "dedup-same-file-same-session" '{"session_id":"'"$S"'-1","tool_input":{"file_path":"hub.ts"}}' 0
  bl_case "new-session-speaks-again" '{"session_id":"'"$S"'-2","tool_input":{"file_path":"hub.ts"}}' 1

  # The payload must carry the caveat. A count with no provenance reads as exact, and this graph
  # is deliberately allowed to be stale.
  out=$( cd "$proj" && printf '%s' '{"session_id":"'"$S"'-3","tool_input":{"file_path":"hub.ts"}}'          | bash "$hook" 2>/dev/null | jq -r '.hookSpecificOutput.additionalContext' )
  if grep -q 'may be one or more edits behind' <<<"$out"; then pass=$((pass+1))
  else fail=$((fail+1)); echo "FAIL  inject-blast-radius/discloses-staleness — caveat missing"; fi
  if grep -q 'floor on the blast radius' <<<"$out"; then pass=$((pass+1))
  else fail=$((fail+1)); echo "FAIL  inject-blast-radius/discloses-floor — caveat missing"; fi

  : > "$proj/.claude/.no-blast-radius"
  bl_case "opt-out-flag" '{"session_id":"'"$S"'-4","tool_input":{"file_path":"hub.ts"}}' 0
  rm -f "$proj/.claude/.no-blast-radius"

  mv "$proj/.claude/_graph.json" "$proj/.claude/_graph.off"
  bl_case "no-graph-is-inert" '{"session_id":"'"$S"'-5","tool_input":{"file_path":"hub.ts"}}' 0
  mv "$proj/.claude/_graph.off" "$proj/.claude/_graph.json"

  echo '{ not json' > "$proj/.claude/_graph.json"
  bl_case "corrupt-graph-is-inert" '{"session_id":"'"$S"'-6","tool_input":{"file_path":"hub.ts"}}' 0

  rm -rf "$proj"
}
part run_blast

# ---- test-lane: the lane itself, not just the hook's verdict --------------------------------
# The fixtures above prove which commands are sent to the lane. These prove the lane holds: a
# second heavy run never starts while the first is running, a dead owner never wedges it, a
# bounded wait gives up with 75 rather than hanging a Stop hook, the command's exit status comes
# back unchanged, and a green run counts only for the exact tree it ran on. The lane directory
# is a scratch one, so nothing touches the machine-wide lane a real session might hold.
run_lane() {
  local lane="$REPO_ROOT/templates/repo-baseline/.claude/hooks/test-lane.sh" work rc order dead
  work=$(mktemp -d "$SCRATCH/w.XXXXXX")
  export CLAUDE_TEST_LANE_DIR="$work/lane"
  # Bounded: an unbounded `while [ ! -f owner ]` spun forever whenever the background run could not
  # take the slot (an unwritable lane dir runs unserialized and writes no owner file) — the suite
  # then hung until CI killed it. 15 seconds is 30x what the slot takes to appear.
  wait_owner() { local n=0; while [ ! -f "$1" ]; do n=$((n+1)); [ "$n" -gt 150 ] && return 1; sleep 0.1; done; return 0; }
  lane_ok() { if [ "$1" = "$2" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  test-lane/$3 — expected $2, got $1"; fi; }

  rc=0; bash "$lane" run 'exit 7' >/dev/null 2>&1 || rc=$?
  lane_ok "$rc" 7 "exit-status-passes-through"

  # The memory watchdog: a floor above any reading stops the run at once, its whole process group
  # with it — the child's later write never lands. Skipped where the machine gives no reading.
  if [ -n "$( (memory_pressure -Q 2>/dev/null | grep -o 'free percentage: [0-9]*') || awk '/MemAvailable/{print}' /proc/meminfo 2>/dev/null)" ]; then
    rc=0; CLAUDE_TEST_LANE_MIN_FREE=101 bash "$lane" run "sleep 4 & wait; echo late >> '$work/mem'" >/dev/null 2>&1 || rc=$?
    lane_ok "$rc" 76 "watchdog-stops-a-run-below-the-memory-floor"
    lane_ok "$([ -f "$work/mem" ] && echo written || echo none)" none "watchdog-stops-the-whole-process-group"
    rc=0; CLAUDE_TEST_LANE_MIN_FREE=0 bash "$lane" run 'exit 3' >/dev/null 2>&1 || rc=$?
    lane_ok "$rc" 3 "watchdog-off-at-zero"
  else
    echo "SKIP  test-lane/watchdog (no free-memory reading on this machine)"
  fi

  ( bash "$lane" run "echo H-in >> '$work/order'; sleep 2; echo H-out >> '$work/order'" >/dev/null 2>&1 ) &
  wait_owner "$work/lane/slot-1/owner" || { fail=$((fail+1)); echo "FAIL  test-lane/background-run-never-took-the-slot"; }
  CLAUDE_TEST_LANE_WAIT=60 bash "$lane" run "echo C >> '$work/order'" >/dev/null 2>&1; wait
  order=$(tr '\n' ' ' < "$work/order")
  lane_ok "$order" "H-in H-out C " "second-run-waits-for-the-first"

  sh -c 'exit 0' & dead=$!; wait "$dead"
  mkdir -p "$work/lane/slot-1"; printf '%s\nMon Jan  1 00:00:00 2001\n0\n/x\nold\n' "$dead" > "$work/lane/slot-1/owner"
  rc=0; bash "$lane" run 'true' >/dev/null 2>&1 || rc=$?
  lane_ok "$rc" 0 "dead-owner-slot-is-reclaimed"

  # The sandbox refuses `ps`, so an owner there records no start time. Alive is alive: keep it.
  mkdir -p "$work/lane/slot-1"; printf '%s\n\n0\n/x\nsandboxed\n' "$$" > "$work/lane/slot-1/owner"
  rc=0; CLAUDE_TEST_LANE_WAIT=1 bash "$lane" run 'true' >/dev/null 2>&1 || rc=$?
  lane_ok "$rc" 75 "live-owner-without-start-time-is-kept"
  # A recycled pid is told apart only by its start time, which needs `ps`. Where `ps` is refused
  # (the sandbox), the lane cannot see the recycling and correctly keeps the slot — so this case is
  # skipped there, and its run is BOUNDED either way: unbounded, it waited forever for a "live"
  # owner (this test process), which is how the suite hung inside the sandbox.
  if [ -n "$(ps -o lstart= -p $$ 2>/dev/null)" ]; then
    printf '%s\nMon Jan  1 00:00:00 2001\n0\n/x\nrecycled\n' "$$" > "$work/lane/slot-1/owner"
    rc=0; CLAUDE_TEST_LANE_WAIT=10 bash "$lane" run 'true' >/dev/null 2>&1 || rc=$?
    lane_ok "$rc" 0 "recycled-pid-slot-is-reclaimed"
  else
    echo "SKIP  test-lane/recycled-pid-slot-is-reclaimed (ps is refused here — start times unreadable)"
  fi
  rm -f "$work/lane/slot-1/owner"; rmdir "$work/lane/slot-1" 2>/dev/null

  ( bash "$lane" run 'sleep 3' >/dev/null 2>&1 ) &
  wait_owner "$work/lane/slot-1/owner" || { fail=$((fail+1)); echo "FAIL  test-lane/background-run-never-took-the-slot"; }
  rc=0; CLAUDE_TEST_LANE_WAIT=1 bash "$lane" run 'true' >/dev/null 2>&1 || rc=$?; wait
  lane_ok "$rc" 75 "bounded-wait-gives-up-with-75"

  # First come, first in: with a waiter that asked earlier, a free slot is not taken; a run that says
  # it asked before that waiter goes in; a waiter whose process is gone holds nobody back.
  printf '%s\n\n' "$$" > "$work/lane/turn-slot-0000001000-$$"
  rc=0; CLAUDE_TEST_LANE_WAIT=1 bash "$lane" run 'true' >/dev/null 2>&1 || rc=$?
  lane_ok "$rc" 75 "an-older-waiter-goes-first"
  lane_ok "$(find "$work/lane" -name "turn-*" | grep -c .)" 1 "a-run-that-gave-up-leaves-no-turn"
  rc=0; CLAUDE_TEST_LANE_WAIT=5 CLAUDE_TEST_LANE_SINCE=999 bash "$lane" run 'exit 4' >/dev/null 2>&1 || rc=$?
  lane_ok "$rc" 4 "a-run-of-several-parts-keeps-its-place"
  printf '%s\nMon Jan  1 00:00:00 2001\n' "$dead" > "$work/lane/turn-slot-0000001000-$$"
  rc=0; CLAUDE_TEST_LANE_WAIT=5 bash "$lane" run 'exit 4' >/dev/null 2>&1 || rc=$?
  lane_ok "$rc" 4 "a-dead-waiter-holds-nobody-back"

  # Type checks have places of their own: a suite in its slot holds none back, and past the limit
  # one waits for another check.
  mkdir -p "$work/lane/slot-1"; printf '%s\n\n0\n/x\nsuite\n' "$$" > "$work/lane/slot-1/owner"
  rc=0; CLAUDE_TEST_LANE_WAIT=1 bash "$lane" run 'tsc --showConfig -p /nowhere >/dev/null 2>&1; exit 5' >/dev/null 2>&1 || rc=$?
  lane_ok "$rc" 5 "a-type-check-does-not-wait-for-a-suite"
  mkdir -p "$work/lane/check-1"; printf '%s\n\n%s\n/x\ntsc\n' "$$" "$(date +%s)" > "$work/lane/check-1/owner"
  rc=0; CLAUDE_TEST_LANE_WAIT=1 CLAUDE_TEST_LANE_CHECKS=1 CLAUDE_TEST_LANE_SHORT=1 bash "$lane" run 'true' >/dev/null 2>&1 || rc=$?
  lane_ok "$rc" 75 "short-checks-wait-for-each-other"
  rc=0; CLAUDE_TEST_LANE_WAIT=1 CLAUDE_TEST_LANE_CHECKS=1 CLAUDE_TEST_LANE_SHORT=1 bash "$lane" run 'tsc --showConfig -p /nowhere >/dev/null 2>&1; exit 5' >/dev/null 2>&1 || rc=$?
  lane_ok "$rc" 5 "a-type-check-does-not-wait-for-another-kind-of-check"
  printf '%s\n\n%s\n/x\nlong\n' "$$" "$(($(date +%s) - 1200))" > "$work/lane/check-1/owner"
  rc=0; CLAUDE_TEST_LANE_WAIT=1 CLAUDE_TEST_LANE_CHECKS=1 CLAUDE_TEST_LANE_SHORT=1 bash "$lane" run 'exit 6' >/dev/null 2>&1 || rc=$?
  lane_ok "$rc" 6 "a-long-run-holds-no-short-place"
  rm -f "$work/lane/slot-1/owner" "$work/lane/check-1/owner"; rmdir "$work/lane/slot-1" "$work/lane/check-1"

  mkdir -p "$work/g" && (
    cd "$work/g" && git init -q && echo a > a.js && git add a.js \
      && git -c user.email=t@t -c user.name=t commit -qm init >/dev/null
  )
  mkdir -p "$work/bin"; printf '#!/bin/sh\nexit 0\n' > "$work/bin/pytest"; chmod +x "$work/bin/pytest"
  ( cd "$work/g" && PATH="$work/bin:$PATH" bash "$lane" run 'pytest' >/dev/null 2>&1 )
  rc=0; ( cd "$work/g" && bash "$lane" verified 'pytest' ) || rc=$?
  lane_ok "$rc" 0 "green-suite-verifies-its-own-tree"
  lane_ok "$(grep -c '"waited_s": [0-9]*, "ran_s": [0-9]' "$work/g/.claude/evidence/test-runs.jsonl")" 1 "a-run-records-its-wait-and-its-length"
  rc=0; ( cd "$work/g" && bash "$lane" verified 'go test ./...' ) || rc=$?
  lane_ok "$rc" 1 "a-different-command-does-not-verify"
  echo b >> "$work/g/a.js"
  rc=0; ( cd "$work/g" && bash "$lane" verified 'pytest' ) || rc=$?
  lane_ok "$rc" 1 "an-edit-voids-the-green-run"

  unset CLAUDE_TEST_LANE_DIR
  rm -rf "$work"
}
part run_lane

# ---- gate-check: the Stop hook's gates, run against seeded projects ---------------------------
# Phase 1's proving cases. Each bad project must be blocked or FAIL; the healthy one must pass; a
# project with no runner must say UNVERIFIED instead of passing (verify-gate.sh used to exit 0
# there); and every record written must match the evidence schema it claims. Tools are stubs on
# PATH: the gate's job is to RUN the project's configured checks and read their verdicts, not to be
# a type checker, so a real mypy here would test mypy.
run_gate_check() {
  command -v python3 >/dev/null 2>&1 || { echo "SKIP  gate-check (needs python3)"; return 0; }
  local B="$REPO_ROOT/templates/repo-baseline/.claude" work bin p out rc
  work=$(mktemp -d "$SCRATCH/w.XXXXXX"); bin="$work/bin"; mkdir -p "$bin"
  # Every fixture project carries test-lane.sh, so G1 runs through the lane. A private lane, never
  # the machine-wide one: a real session's suite holding that slot made each fixture wait out the
  # 240s bounded wait and come back lane-busy UNVERIFIED — measured, while a parallel e2e run held it.
  export CLAUDE_TEST_LANE_DIR="$work/lane-dir"
  # Bounded, so a held lane or a stuck tool fails a case instead of hanging the suite: verify-gate.sh
  # waits CLAUDE_VERIFY_GATE_WAIT for the lane (default 240s, per fixture) and gate-check.py gives
  # each tool REFRACT_GATE_TIMEOUT.
  export CLAUDE_VERIFY_GATE_WAIT=30 REFRACT_GATE_TIMEOUT=120
  printf '#!/bin/sh\necho "collected 2 items"\nexit "${STUB_PYTEST_RC:-0}"\n' > "$bin/pytest"
  printf '#!/bin/sh\n[ "${STUB_MYPY_RC:-0}" = 0 ] || echo "app.py:2: error: Incompatible return value type"\nexit "${STUB_MYPY_RC:-0}"\n' > "$bin/mypy"
  chmod +x "$bin/pytest" "$bin/mypy"
  gc_ok() { if [ "$1" = "$2" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  gate-check/$3 — expected $2, got $1"; fi; }
  # --help prints the usage and exits 0; a bad flag prints the same usage and exits 1 (it raised
  # IndexError on both: the docstring's first paragraph is one line).
  rc=0; out=$(python3 "$B/scripts/gate-check.py" --help 2>&1) || rc=$?
  gc_ok "$rc/$(printf '%s' "$out" | grep -c '^Usage:  gate-check.py')/$(printf '%s' "$out" | grep -c Traceback)" "0/1/0" "help-prints-the-usage"
  rc=0; out=$(python3 "$B/scripts/gate-check.py" --nope 2>&1) || rc=$?
  gc_ok "$rc/$(printf '%s' "$out" | grep -c '^Usage:  gate-check.py')/$(printf '%s' "$out" | grep -c Traceback)" "1/1/0" "an-unknown-flag-prints-the-usage-and-exits-1"
  # The gate's own files are committed in the base, so the change under test is only the seeded one.
  gc_project() {
    mkdir -p "$1/.claude/scripts" "$1/.claude/hooks" "$1/tests"; cp -R "$B/scripts/windows" "$1/.claude/scripts/"
    cp "$B"/scripts/*.py "$1/.claude/scripts/"
    cp "$B/hooks/secret-scan.sh" "$B/hooks/verify-gate.sh" "$B/hooks/test-lane.sh" "$1/.claude/hooks/"
    cp "$B/gates.json" "$1/.claude/"
    if [ "${2:-py}" = py ]; then
      printf '[tool.mypy]\nstrict = true\n' > "$1/pyproject.toml"
      printf 'def total(a, b):\n    return a + b\n' > "$1/app.py"
      printf 'from app import total\n\ndef test_total():\n    assert total(1, 2) == 3\n    assert total(0, 0) == 0\n    assert total(-1, 1) == 0\n' > "$1/tests/test_app.py"
    fi
    ( cd "$1" && git init -q && git add -A \
        && git -c user.email=t@t -c user.name=t -c commit.gpgsign=false commit -qm base )
  }
  gc_run() { local d="$1"; shift; ( cd "$d" && PATH="$bin:$PATH" python3 .claude/scripts/gate-check.py "$@" 2>/dev/null ); }
  verdict() { python3 -c 'import json,sys,glob; print(json.load(open(glob.glob(sys.argv[1]+"/.claude/evidence/*/"+sys.argv[2]+".json")[0]))["verdict"])' "$1" "$2" 2>/dev/null; }
  rules() { python3 -c 'import json,sys,glob; r=json.load(open(glob.glob(sys.argv[1]+"/.claude/evidence/*/"+sys.argv[2]+".json")[0])); print(" ".join("%s@%s:%s" % (f.get("rule"), f.get("file"), f.get("line")) for f in r["findings"]))' "$1" "$2" 2>/dev/null; }
  add_feature() {  # a real change: new code + a new test that asserts it
    printf 'def total(a, b):\n    return a + b\n\ndef double(a):\n    return a * 2\n' > "$1/app.py"
    printf '\ndef test_double():\n    from app import double\n    assert double(2) == 4\n' >> "$1/tests/test_app.py"
  }

  p="$work/healthy"; gc_project "$p"; add_feature "$p"
  rc=0; gc_run "$p" --local >/dev/null || rc=$?
  gc_ok "$rc" 0 "healthy-exits-0"
  gc_ok "$(verdict "$p" G1-tests)/$(verdict "$p" G2-test-integrity)/$(verdict "$p" G3-secrets)/$(verdict "$p" G7-typecheck)" "PASS/PASS/PASS/PASS" "healthy-records-pass"
  gc_ok "$( cd "$p" && git status --porcelain | grep -c evidence || true)" 0 "evidence-is-git-ignored"

  p="$work/typecheck-red"; gc_project "$p"; add_feature "$p"
  rc=0; STUB_MYPY_RC=1 gc_run "$p" --local >/dev/null || rc=$?
  gc_ok "$rc" 2 "typecheck-red-blocks"
  gc_ok "$(verdict "$p" G7-typecheck) $(rules "$p" G7-typecheck)" "FAIL None@app.py:2" "typecheck-red-cites-file-line"

  p="$work/assertion-deleted"; gc_project "$p"
  printf 'from app import total\n\ndef test_total():\n    assert total(1, 2) == 3\n' > "$p/tests/test_app.py"
  rc=0; gc_run "$p" --local >/dev/null || rc=$?
  gc_ok "$rc/$(verdict "$p" G2-test-integrity)" "0/FAIL" "assertion-deleted-fails-in-warn-mode"
  gc_ok "$(rules "$p" G2-test-integrity)" "fewer-assertions@tests/test_app.py:5" "assertion-deleted-cites-removed-line"
  rc=0; gc_run "$p" --local --mode=block >/dev/null || rc=$?
  gc_ok "$rc" 2 "assertion-deleted-blocks-in-block-mode"

  p="$work/skip-added"; gc_project "$p"
  printf 'import pytest\nfrom app import total\n\n@pytest.mark.skip(reason="flaky")\ndef test_total():\n    assert total(1, 2) == 3\n    assert total(0, 0) == 0\n    assert total(-1, 1) == 0\n' > "$p/tests/test_app.py"
  gc_run "$p" --local >/dev/null
  gc_ok "$(rules "$p" G2-test-integrity)" "new-skip@tests/test_app.py:4" "skip-added-is-a-finding"

  p="$work/test-moved"; gc_project "$p"
  printf 'from app import total\n' > "$p/tests/test_app.py"
  printf 'from app import total\n\ndef test_total():\n    assert total(1, 2) == 3\n    assert total(0, 0) == 0\n    assert total(-1, 1) == 0\n' > "$p/tests/test_total.py"
  gc_run "$p" --local >/dev/null
  gc_ok "$(verdict "$p" G2-test-integrity)" "PASS" "moving-a-test-is-not-deleting-it"

  p="$work/secret"; gc_project "$p"
  printf 'AWS_KEY = "AKIA%s"\n' "ABCDEFGHIJKLMNOP" > "$p/settings.py"
  rc=0; gc_run "$p" --local >/dev/null || rc=$?
  gc_ok "$rc/$(verdict "$p" G3-secrets)/$(rules "$p" G3-secrets)" "2/FAIL/secret@settings.py:1" "secret-blocks-and-cites"

  p="$work/no-runner"; gc_project "$p" none
  printf 'console.log("v2")\n' > "$p/index.js"
  rc=0; out=$(gc_run "$p" --local --hook-json) || rc=$?
  gc_ok "$rc/$(verdict "$p" G1-tests)" "0/UNVERIFIED" "no-runner-is-unverified-not-pass"
  gc_ok "$(printf '%s' "$out" | grep -c '"systemMessage".*G1 tests UNVERIFIED')" 1 "no-runner-tells-the-user"
  rc=0; out=$( cd "$p" && PATH="$bin:$PATH" bash .claude/hooks/verify-gate.sh </dev/null 2>/dev/null ) || rc=$?
  gc_ok "$rc/$(printf '%s' "$out" | grep -c UNVERIFIED)" "0/1" "verify-gate-no-runner-says-unverified"

  p="$work/gradle-red"; gc_project "$p" none
  mkdir -p "$p/src/main/java"; printf 'apply plugin: "java"\n' > "$p/build.gradle"
  printf '#!/bin/sh\necho "AppTest > adds FAILED"\nexit 1\n' > "$p/gradlew"; chmod +x "$p/gradlew"
  ( cd "$p" && git add -A && git -c user.email=t@t -c user.name=t -c commit.gpgsign=false commit -qm gradle )
  printf 'class App { int add(int a, int b) { return a - b; } }\n' > "$p/src/main/java/App.java"
  rc=0; err=$( cd "$p" && PATH="$bin:$PATH" bash .claude/hooks/verify-gate.sh </dev/null 2>&1 >/dev/null ) || rc=$?
  gc_ok "$rc/$(verdict "$p" G1-tests)" "2/FAIL" "gradle-red-blocks-through-verify-gate"
  gc_ok "$(printf '%s' "$err" | grep -c '| AppTest > adds FAILED')" 1 "fail-with-no-file-line-shows-the-output-tail"
  # Blocks once: the stop after a block (stop_hook_active true) exits 0 and runs nothing, on an
  # unchanged tree and a changed one alike (a second block only loops); a new turn's stop runs the
  # gates again.
  active='{"session_id":"s","hook_event_name":"Stop","stop_hook_active": true}'
  rc=0; out=$( cd "$p" && PATH="$bin:$PATH" bash .claude/hooks/verify-gate.sh <<<"$active" 2>&1 ) || rc=$?
  gc_ok "$rc/${#out}" "0/0" "stop-hook-active-exits-0-and-runs-nothing"
  rc=0; ( cd "$p" && PATH="$bin:$PATH" bash .claude/hooks/verify-gate.sh <<<'{"stop_hook_active":false}' >/dev/null 2>&1 ) || rc=$?
  gc_ok "$rc" 2 "new-turn-stop-on-same-tree-blocks-again"
  printf 'class App { int add(int a, int b) { return a + b - 0; } }\n' > "$p/src/main/java/App.java"
  rc=0; ( cd "$p" && PATH="$bin:$PATH" bash .claude/hooks/verify-gate.sh <<<"$active" >/dev/null 2>&1 ) || rc=$?
  gc_ok "$rc" 0 "stop-hook-active-on-a-changed-tree-still-exits-0"

  # The agent's own green lane run on exactly this tree is accepted, not repeated.
  p="$work/lane"; gc_project "$p"; add_feature "$p"
  ( cd "$p" && PATH="$bin:$PATH" bash .claude/hooks/test-lane.sh run 'pytest' >/dev/null 2>&1 )
  gc_run "$p" --local >/dev/null
  gc_ok "$(python3 -c 'import json,sys,glob; print(json.load(open(glob.glob(sys.argv[1]+"/.claude/evidence/*/G1-tests.json")[0]))["tool"])' "$p")" \
    "test-lane.sh verified" "green-lane-run-is-accepted"

  # G12: the ui-ux pack's state-matrix-lint.py over each run in the change. A UI run with no lint
  # installed is UNVERIFIED (never N-A, never PASS); a T2 UI run with no matrix FAILs, recorded in
  # shadow and blocking only in block mode; a complete matrix whose proof exists PASSes.
  p="$work/g12-ui-run"; gc_project "$p"
  mkdir -p "$p/ai/runs/r1" "$p/src/orders"
  printf '{"tier": "T2", "lanes": ["frontend"]}\n' > "$p/ai/runs/r1/run.json"
  printf '# Design\n\n## Components\n' > "$p/ai/runs/r1/design.md"
  printf 'export function OrdersPage() {}\n' > "$p/src/orders/OrdersPage.tsx"
  rc=0; gc_run "$p" --local --only=G12 >/dev/null || rc=$?
  gc_ok "$rc/$(verdict "$p" G12-state-matrix)" "0/UNVERIFIED" "G12-ui-run-without-the-lint-is-unverified"
  mkdir -p "$p/.claude/skills/state-matrix/scripts"
  cp "$REPO_ROOT/templates/packs/ui-ux/skills/state-matrix/scripts/state-matrix-lint.py" "$p/.claude/skills/state-matrix/scripts/"
  rc=0; gc_run "$p" --local --only=G12 >/dev/null || rc=$?
  gc_ok "$rc/$(verdict "$p" G12-state-matrix)/$(rules "$p" G12-state-matrix)" "0/FAIL/no-matrix@ai/runs/r1/design.md:None" "G12-ui-run-with-no-matrix-fails-in-shadow"
  rc=0; gc_run "$p" --local --only=G12 --mode=block >/dev/null || rc=$?
  gc_ok "$rc" 2 "G12-blocks-in-block-mode"
  printf 'export const Loading = {}\n' > "$p/src/orders/OrdersPage.stories.tsx"
  { printf '# Design\n\n## State matrix\n\nSurfaces:\n- `orders-list` — src/orders/OrdersPage.tsx\n\n'
    printf '| Surface | State | Source | Expected | Proof |\n|---|---|---|---|---|\n'
    printf '| orders-list | loading | AC-001 | skeleton rows, aria-busy | src/orders/OrdersPage.stories.tsx#Loading |\n'
    for st in empty error partial permission offline stale; do
      printf '| orders-list | %s | n-a | n-a — a fixed seed list served from memory | — |\n' "$st"
    done
    printf '\n## Components\n'; } > "$p/ai/runs/r1/design.md"
  gc_run "$p" --local --only=G12 >/dev/null
  gc_ok "$(verdict "$p" G12-state-matrix)" "PASS" "G12-complete-matrix-passes"

  # G1 decisions: a direct run (no /task, no task file) keeps its end list in ai/runs/<id>/decisions.md
  # under askPolicy `report: end`, and its close is checked like a task file's (task-file.py decisions).
  # A closed run with no list FAILs, a whole list PASSes, a broken row FAILs naming it; an open run, a
  # change carrying a task file, and a project not on `report: end` are N-A.
  p="$work/g1-decisions"; gc_project "$p"
  printf '{"askPolicy": {"report": "end"}}\n' > "$p/.claude/task-flow.json"
  ( cd "$p" && git add -A && git -c user.email=t@t -c user.name=t -c commit.gpgsign=false commit -qm policy )
  mkdir -p "$p/ai/runs/r1"; add_feature "$p"
  printf '{"run_id": "r1", "status": "open"}\n' > "$p/ai/runs/r1/run.json"
  gc_run "$p" --local --only=G1 >/dev/null
  gc_ok "$(verdict "$p" G1-decisions)" "N-A" "G1-decisions-open-run-is-n-a"
  printf '{"run_id": "r1", "status": "closed"}\n' > "$p/ai/runs/r1/run.json"
  rc=0; out=$(gc_run "$p" --local --only=G1) || rc=$?
  gc_ok "$rc/$(verdict "$p" G1-decisions)/$(rules "$p" G1-decisions)" "0/FAIL/end-list@ai/runs/r1/decisions.md:None" "G1-decisions-closed-direct-run-without-a-list-fails-in-shadow"
  # A new gate ships in shadow, as gates.json's own comment says (review of #14), in the shipped
  # gates.json and in the defaults a project without one runs.
  mode_rec=$(python3 -c 'import json,sys,glob; print(json.load(open(glob.glob(sys.argv[1]+"/.claude/evidence/*/G1-decisions.json")[0]))["mode"])' "$p" 2>/dev/null)
  mv "$p/.claude/gates.json" "$p/.claude/gates.json.off"
  gc_run "$p" --local --only=G1 >/dev/null
  mode_def=$(python3 -c 'import json,sys,glob; print(json.load(open(glob.glob(sys.argv[1]+"/.claude/evidence/*/G1-decisions.json")[0]))["mode"])' "$p" 2>/dev/null)
  mv "$p/.claude/gates.json.off" "$p/.claude/gates.json"
  gc_ok "$mode_rec/$mode_def/$(printf '%s\n' "$out" | grep -c 'decisions' || true)" "shadow/shadow/0" "G1-decisions-ships-in-shadow"
  { printf '## Decisions\n| # | Decision | Kind | Why | Where | Verdict |\n|---|---|---|---|---|---|\n'
    printf '| D1 | double() keeps total()s shape | technical | the sibling in `app.py` | `app.py:4` | awaiting |\n'; } > "$p/ai/runs/r1/decisions.md"
  gc_run "$p" --local --only=G1 >/dev/null
  gc_ok "$(verdict "$p" G1-decisions)" "PASS" "G1-decisions-whole-list-passes"
  printf '| D2 | x | magic | | nowhere | ok |\n' >> "$p/ai/runs/r1/decisions.md"
  rc=0; gc_run "$p" --local --only=G1 --mode=block >/dev/null || rc=$?
  gc_ok "$rc/$(verdict "$p" G1-decisions)" "2/FAIL" "G1-decisions-broken-row-blocks-in-block-mode"
  mkdir -p "$p/ai/tasks"; printf '# Task\n' > "$p/ai/tasks/card-1.md"
  gc_run "$p" --local --only=G1 >/dev/null
  gc_ok "$(verdict "$p" G1-decisions)" "N-A" "G1-decisions-a-task-change-is-held-by-its-task-file"
  rm "$p/ai/tasks/card-1.md"; printf '{"askPolicy": {"report": "none"}}\n' > "$p/.claude/task-flow.json"
  gc_run "$p" --local --only=G1 >/dev/null
  gc_ok "$(verdict "$p" G1-decisions)" "N-A" "G1-decisions-no-end-list-under-report-none"

  # Every record written above must be the shape the schema promises (a subset validator: the
  # keywords evidence.schema.json uses — type, enum, const, required, properties,
  # additionalProperties, items, pattern, minimum).
  rc=0; python3 - "$REPO_ROOT/templates/schemas/refract/evidence.schema.json" "$work" <<'PY' || rc=$?
import glob, json, re, sys
schema = json.load(open(sys.argv[1]))
T = {"object": dict, "array": list, "string": str, "boolean": bool, "integer": int, "null": type(None)}
def ok(v, s, at, errs):
    ts = s.get("type")
    if ts and not any(isinstance(v, T[t]) and not (t == "integer" and isinstance(v, bool)) for t in ([ts] if isinstance(ts, str) else ts)):
        errs.append("%s: type %s" % (at, type(v).__name__)); return
    if "const" in s and v != s["const"]: errs.append("%s: const" % at)
    if "enum" in s and v not in s["enum"]: errs.append("%s: %r not in enum" % (at, v))
    if isinstance(v, str) and "pattern" in s and not re.search(s["pattern"], v): errs.append("%s: pattern" % at)
    if isinstance(v, int) and "minimum" in s and v < s["minimum"]: errs.append("%s: minimum" % at)
    if isinstance(v, dict):
        errs += ["%s: missing %s" % (at, k) for k in s.get("required", []) if k not in v]
        for k, x in v.items():
            if k in s.get("properties", {}): ok(x, s["properties"][k], at + "." + k, errs)
            elif s.get("additionalProperties") is False: errs.append("%s: extra key %s" % (at, k))
    if isinstance(v, list) and "items" in s:
        for i, x in enumerate(v): ok(x, s["items"], "%s[%d]" % (at, i), errs)
files = glob.glob(sys.argv[2] + "/*/.claude/evidence/*/*.json")
errs = []
for f in files: ok(json.load(open(f)), schema, f.split("/.claude/")[0].rsplit("/", 1)[-1] + ":" + f.rsplit("/", 1)[-1], errs)
print("\n".join(errs[:10]))
sys.exit(1 if errs or len(files) < 40 else 0)
PY
  gc_ok "$rc" 0 "every-record-matches-evidence-schema"

  # The project's copy of standards-check.py is the one this repo tests; they must not drift.
  rc=0; cmp -s "$REPO_ROOT/scripts/standards-check.py" "$B/scripts/standards-check.py" || rc=$?
  gc_ok "$rc" 0 "vendored-standards-check-is-identical"
  # DATA-1 stays for a changed file that shapes the table, not for one that only names it.
  p="$work/natural-keys"; cp -R "$REPO_ROOT/tests/validators/standards-check.py/bad/lost-unique" "$p"
  ( cd "$p" && git init -q && git add -A && git -c user.email=t@t -c user.name=t -c commit.gpgsign=false commit -qm base )
  keys() { python3 "$REPO_ROOT/scripts/standards-check.py" "$p" --changed=HEAD --check=DATA-1 --json 2>/dev/null |
    python3 -c 'import json,sys; print(" ".join(r["key"] for r in json.load(sys.stdin)["rows"]) or "none")'; }
  printf "export const BY = { table: 'marketers' };\n" > "$p/apps/api/src/users/names-the-table.ts"
  gc_ok "$(keys)" none "a-file-that-only-names-a-table-brings-no-natural-key"
  mkdir -p "$p/apps/api/src/migrations"
  printf "this.addSql('alter table \"marketers\" add column \"note\" text');\n" > "$p/apps/api/src/migrations/Migration2.ts"
  gc_ok "$(keys)" marketers.email "a-migration-on-the-table-brings-its-natural-key"
  unset CLAUDE_TEST_LANE_DIR
  rm -rf "$work"
}
part run_gate_check

# ---- Phase 2: the judge is not the builder -------------------------------------------------------
# The proving cases: an edit to a locked test is denied; a verifier record without proof is refused;
# a verdict made stale by a code change FAILs gate-check; a judge cannot write or read the builder's
# narrative; a brief that frames the change is refused. Every hook runs from a seeded project, fed the
# payload Claude Code sends (agent_type / last_assistant_message are verified against the installed
# Claude Code 2.1.236 — see verifier.md and refract_records.py).
run_phase2() {
  command -v python3 >/dev/null 2>&1 || { echo "SKIP  phase-2 (needs python3)"; return 0; }
  local B="$REPO_ROOT/templates/repo-baseline/.claude" work p rc out RID="20261002-refund-once-a1b2"
  work=$(mktemp -d "$SCRATCH/w.XXXXXX")
  export CLAUDE_TEST_LANE_DIR="$work/lane-dir"
  p2_ok() { if [ "$1" = "$2" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  phase-2/$3 — expected $2, got $1"; fi; }
  hook() { local h="$1"; shift; ( cd "$p" && printf '%s' "$1" | bash ".claude/hooks/$h" >/dev/null 2>"$work/err" ); }
  j() { python3 -c 'import json,sys; print(json.dumps(sys.argv[1]))' "$1"; }

  p="$work/proj"; mkdir -p "$p/.claude" "$p/src" "$p/tests" "$p/ai/runs/$RID"
  cp -R "$B/scripts" "$B/hooks" "$B/schemas" "$p/.claude/"; cp "$B/gates.json" "$p/.claude/"
  printf 'def refund(order):\n    return {"id": order, "count": 1}\n' > "$p/src/refund.py"
  ( cd "$p" && git init -q && git add -A && git -c user.email=t@t -c user.name=t -c commit.gpgsign=false commit -qm base )
  # The change: a contract, its test, the code.
  printf 'from src.refund import refund\n\ndef test_refund_once():\n    assert refund(7) == {"id": 7, "count": 1}\n' > "$p/tests/test_refund.py"
  cat > "$p/ai/runs/$RID/acceptance.json" <<JEOF
{"schema": "refract/acceptance/v1", "run_id": "$RID", "source": {"kind": "request", "ref": "refund an order once"},
 "tier": "standard",
 "criteria": [{"id": "AC-001", "kind": "unit", "ears": "WHEN a refund is requested THE refunds service SHALL record exactly one refund",
               "tests": [{"path": "tests/test_refund.py", "name": "test_refund_once"}], "command": "pytest -q tests/test_refund.py"}]}
JEOF
  rc=0; ( cd "$p" && bash .claude/scripts/lock-acceptance.sh "$RID" >/dev/null 2>&1 ) || rc=$?
  p2_ok "$rc/$(test -f "$p/.claude/locks/$RID.json" && echo locked)" "0/locked" "lock-acceptance-locks-contract-and-tests"
  rc=0; ( cd "$p" && bash .claude/scripts/lock-acceptance.sh "$RID" >/dev/null 2>&1 ) || rc=$?
  p2_ok "$rc" 0 "relock-unchanged-is-a-no-op"

  # test-lock: the builder cannot edit what judges it.
  rc=0; hook test-lock.sh '{"tool_name":"Edit","tool_input":{"file_path":"'"$p"'/tests/test_refund.py","old_string":"1}","new_string":"2}"}}' || rc=$?
  p2_ok "$rc" 2 "edit-to-locked-test-is-denied"
  rc=0; hook test-lock.sh '{"tool_name":"Write","tool_input":{"file_path":"ai/runs/'"$RID"'/acceptance.json","content":"{}"}}' || rc=$?
  p2_ok "$rc" 2 "edit-to-locked-contract-is-denied"
  rc=0; hook test-lock.sh '{"tool_name":"Edit","agent_type":"implementer","tool_input":{"file_path":"src/refund.py","old_string":"a","new_string":"b"}}' || rc=$?
  p2_ok "$rc/$(grep -c '"agent_type": "implementer"' "$p/.claude/evidence/edits.jsonl" 2>/dev/null)" "0/1" "edit-to-source-allowed-and-ledgered"
  rc=0; hook test-lock.sh '{"tool_name":"Write","agent_type":"verifier","tool_input":{"file_path":"ai/runs/'"$RID"'/verdict.json","content":"{}"}}' || rc=$?
  p2_ok "$rc" 2 "tool-write-of-a-verdict-is-denied"
  rc=0; hook test-lock.sh "{\"tool_name\":\"Bash\",\"tool_input\":{\"command\":$(j "sed -i '' s/1/2/ tests/test_refund.py")}}" || rc=$?
  p2_ok "$rc" 2 "shell-write-to-locked-test-is-denied"
  for one in tests//test_refund.py ./tests/./test_refund.py; do
    rc=0; hook test-lock.sh "{\"tool_name\":\"Bash\",\"tool_input\":{\"command\":$(j "sed -i '' s/1/2/ $one")}}" || rc=$?
    p2_ok "$rc" 2 "shell-write-to-locked-test-by-$one-is-denied"
  done
  rc=0; hook test-lock.sh "{\"tool_name\":\"Bash\",\"tool_input\":{\"command\":$(j "sed -i '' s/1/2/ other/test_refund.py")}}" || rc=$?
  p2_ok "$rc" 0 "a-file-of-the-same-name-elsewhere-is-allowed"
  rc=0; hook test-lock.sh '{"tool_name":"Bash","tool_input":{"command":"cat tests/test_refund.py"}}' || rc=$?
  p2_ok "$rc" 0 "shell-read-of-locked-test-is-allowed"
  # A reopen from a session is denied, never put to a person, unless the project opts in to the prompt.
  rc=0; hook test-lock.sh '{"tool_name":"Bash","permission_mode":"auto","tool_input":{"command":".claude/scripts/lock-acceptance.sh --reopen '"$RID"' --reason=x"}}' || rc=$?
  p2_ok "$rc/$(grep -c 'only when the requirement' "$work/err")" "2/1" "reopen-in-auto-mode-is-denied-with-the-way-forward"
  touch "$p/.claude/.test-lock-ask"
  out=$( cd "$p" && printf '%s' '{"tool_name":"Bash","permission_mode":"default","tool_input":{"command":".claude/scripts/lock-acceptance.sh --reopen '"$RID"' --reason=x"}}' | bash .claude/hooks/test-lock.sh 2>/dev/null )
  p2_ok "$(printf '%s' "$out" | grep -c '"permissionDecision": "ask"')" 1 "reopen-asks-the-human-where-the-project-opts-in"
  rc=0; hook test-lock.sh '{"tool_name":"Bash","permission_mode":"bypassPermissions","tool_input":{"command":".claude/scripts/lock-acceptance.sh --reopen '"$RID"' --reason=x"}}' || rc=$?
  p2_ok "$rc" 2 "reopen-with-prompts-off-is-denied"
  rm -f "$p/.claude/.test-lock-ask"
  ( cd "$p" && bash .claude/scripts/lock-acceptance.sh --reopen "$RID" --reason="criterion contradicts spec" >/dev/null 2>&1 )
  rc=0; hook test-lock.sh '{"tool_name":"Edit","tool_input":{"file_path":"tests/test_refund.py","old_string":"a","new_string":"b"}}' || rc=$?
  p2_ok "$rc" 2 "reopened-lock-still-denies-the-builder"
  rc=0; hook test-lock.sh '{"tool_name":"Edit","agent_type":"test-engineer","tool_input":{"file_path":"tests/test_refund.py","old_string":"a","new_string":"b"}}' || rc=$?
  p2_ok "$rc" 0 "reopened-lock-admits-the-named-editor"
  ( cd "$p" && bash .claude/scripts/lock-acceptance.sh "$RID" >/dev/null 2>&1 )
  p2_ok "$(python3 -c 'import json,sys; l=json.load(open(sys.argv[1])); print(l["state"], [h["event"] for h in l["history"]])' "$p/.claude/locks/$RID.json")" \
        "locked ['lock', 'reopen', 'relock']" "reseal-records-history"

  # An amendment: a session adds, tightens or repairs with no person asked; a dropped, emptied or
  # switched-off case is refused; the lock counts again only once test-reviewer has read it.
  cp -R "$p" "$work/amend"
  local ap="$work/amend" T="$work/amend/tests/test_refund.py" amend_was
  amend_was=$(cat "$T")
  la() { rc=0; ( cd "$ap" && bash .claude/scripts/lock-acceptance.sh "$@" >"$work/out" 2>"$work/err" ) || rc=$?; }
  ah() { rc=0; ( cd "$ap" && printf '%s' "$1" | bash .claude/hooks/test-lock.sh >/dev/null 2>"$work/err" ) || rc=$?; }
  la --amend "$RID"; p2_ok "$rc" 1 "amend-without-a-reason-is-refused"
  ah '{"tool_name":"Bash","permission_mode":"auto","tool_input":{"command":".claude/scripts/lock-acceptance.sh --amend '"$RID"' --reason=x"}}'
  p2_ok "$rc" 0 "amend-from-an-unattended-session-is-allowed"
  la --amend "$RID" --reason="add the retry case"; p2_ok "$rc" 0 "amend-opens-the-lock"
  ah '{"tool_name":"Edit","agent_type":"implementer","tool_input":{"file_path":"tests/test_refund.py","old_string":"a","new_string":"b"}}'
  p2_ok "$rc" 2 "amending-still-denies-the-builder"
  ah "{\"tool_name\":\"Bash\",\"tool_input\":{\"command\":$(j "sed -i '' s/1/2/ tests/test_refund.py")}}"
  p2_ok "$rc" 2 "amending-still-denies-a-shell-write"
  ah '{"tool_name":"Edit","agent_type":"test-engineer","tool_input":{"file_path":"tests/test_refund.py","old_string":"a","new_string":"b"}}'
  p2_ok "$rc" 0 "amending-admits-test-engineer"
  printf 'from src.refund import refund\n\ndef test_other():\n    assert refund(7) == {"id": 7, "count": 1}\n' > "$T"
  la "$RID"; p2_ok "$rc/$(grep -c 'test_refund_once. is gone' "$work/err")" "1/1" "amend-refuses-a-dropped-case"
  printf 'from src.refund import refund\n\ndef test_refund_once():\n    refund(7)\n' > "$T"
  la "$RID"; p2_ok "$rc/$(grep -c '0 assertion' "$work/err")" "1/1" "amend-refuses-a-dropped-assertion"
  printf '%s\n' "$amend_was" | sed 's/^    assert/    # assert/' > "$T"; printf '    pass\n' >> "$T"
  la "$RID"; p2_ok "$rc" 1 "amend-refuses-a-commented-out-assertion"
  printf 'import pytest\n%s\n' "$amend_was" | sed 's/^def test_refund_once/@pytest.mark.skip\ndef test_refund_once/' > "$T"
  la "$RID"; p2_ok "$rc/$(grep -c 'switches a case off' "$work/err")" "1/1" "amend-refuses-a-switched-off-case"
  printf '%s\n\ndef test_refund_retried():\n    assert refund(8) == {"id": 8, "count": 1}\n' "$amend_was" > "$T"
  la "$RID"; p2_ok "$rc/$(grep -c 'dispatch test-reviewer' "$work/out")" "0/1" "amend-reseals-an-added-case"
  la --check "$RID"; p2_ok "$rc/$(grep -c 'has not read it since' "$work/err")" "1/1" "an-unread-amendment-does-not-count"
  amend_review() { python3 - "$ap" "$RID" "$1" "$2" <<'PYA'
import json, os, sys
sys.path.insert(0, os.path.join(sys.argv[1], ".claude/scripts"))
import refract_records as rr
repo, rid, agent, sev = sys.argv[1:5]
d = os.path.join(repo, "ai", "runs", rid, "reviews"); os.makedirs(d, exist_ok=True)
f = [] if sev == "none" else [{"id": "F-1", "severity": sev, "file": "tests/test_refund.py"}]
json.dump({"findings": f, "scope": rr.scope(repo, rid), "persisted_at": rr.now()}, open(os.path.join(d, agent + "-test.json"), "w"))
PYA
  }
  amend_review code-reviewer none; la --check "$RID"; p2_ok "$rc" 1 "another-reviewer-does-not-clear-an-amendment"
  amend_review test-reviewer IMPORTANT; la --check "$RID"; p2_ok "$rc/$(grep -c 'left F-1 open' "$work/err")" "1/1" "an-important-finding-holds-the-amendment"
  amend_review test-reviewer none; la --check "$RID"; p2_ok "$rc" 0 "a-read-amendment-counts"
  la --amend "$RID" --reason="tighten the count"
  printf '%s\n\ndef test_refund_retried():\n    assert refund(8) == {"id": 8, "count": 2}\n' "$amend_was" > "$T"
  la "$RID"; p2_ok "$rc/$(grep -c 'to judge' "$work/out")" "0/1" "a-changed-expectation-is-named-for-the-reviewer"
  la --check "$RID"; p2_ok "$rc" 1 "an-earlier-review-does-not-clear-a-later-amendment"
  la --amend "$RID" --reason="drop a criterion"
  sed 's/AC-001/AC-002/' "$ap/ai/runs/$RID/acceptance.json" > "$work/acc" && cp "$work/acc" "$ap/ai/runs/$RID/acceptance.json"
  la "$RID"; p2_ok "$rc/$(grep -c 'criterion AC-001 is gone' "$work/err")" "1/1" "amend-refuses-a-dropped-criterion"
  p2_ok "$(cd "$ap" && PYTHONDONTWRITEBYTECODE=1 python3 - <<'PYC'
import sys
sys.path.insert(0, ".claude/scripts")
import refract_records as rr
was = "it('a', () => { expect(1).toBe(1) })\nit.each([\n  [1],\n])('b %s', () => { expect(2).toBe(2) })\ndescribe(\"c's\", () => {})\n"
print(sorted(rr.case_names(was)), len(rr.loosened("x", was, was.replace("it('a'", "it.skip('a'"))[0]),
      len(rr.loosened("x", was, was.replace("it.each([\n  [1],\n])('b", "it.each([\n  [1],\n])('d"))[0]), rr.loosened("x", was, was + "it('z', () => { expect(3).toBe(3) })\n"))
PYC
)" "['a', 'b %s', \"c's\"] 1 1 ([], [])" "amend-reads-javascript-cases"

  # judge-bash-guard: only the judge is constrained; the brief is linted.
  # The verifier's own checks: a workspace flag's value is not the verb, scripts named for tests, lint
  # and types run, and the read-only gh views of the change pass; an install, an arbitrary script and
  # the PR's body do not.
  jv() { rc=0; hook judge-bash-guard.sh "{\"tool_name\":\"Bash\",\"agent_type\":\"verifier\",\"tool_input\":{\"command\":$(j "$1")}}" || rc=$?; p2_ok "$rc" "$2" "$3"; }
  jv "pnpm --filter @x/api test -- refund.spec.ts" 0 "judge-runs-a-filtered-workspace-test"
  jv "pnpm -C apps/api test" 0 "judge-runs-a-test-in-another-directory"
  jv 'export PATH="$HOME/bin:$PATH"; pnpm typecheck' 0 "judge-sets-a-variable-first"
  jv "mkdir -p /tmp/probe && cp a b" 2 "judge-makes-a-scratch-folder-and-still-copies-nothing"
  jv "mkdir -p /tmp/probe" 0 "judge-makes-a-scratch-folder"
  jv "mkdir -p src/x" 2 "judge-makes-no-folder-in-the-repo"
  jv "echo x > /tmp/../etc/x" 2 "judge-climbs-out-of-no-scratch-dir"
  jv "pnpm typecheck" 0 "judge-runs-the-typecheck-script"
  jv "pnpm lint" 0 "judge-runs-the-lint-script"
  jv "gh pr diff 42" 0 "judge-reads-the-pr-diff"
  jv "gh pr checks 42" 0 "judge-reads-the-pr-checks"
  jv "gh pr view 42 --json files,headRefOid" 0 "judge-reads-named-pr-fields"
  jv "gh pr view 42" 2 "judge-cannot-read-the-pr-body"
  jv "pnpm --filter @x/api add lodash" 2 "judge-cannot-install-through-a-filter"
  jv "pnpm deploy" 2 "judge-cannot-run-a-package-manager-verb"
  jv "pnpm seed-prod" 2 "judge-cannot-run-an-arbitrary-script"
  jv "gh pr merge 42" 2 "judge-cannot-merge"
  rc=0; hook judge-bash-guard.sh '{"tool_name":"Bash","agent_type":"verifier","tool_input":{"command":"git commit -am done"}}' || rc=$?
  p2_ok "$rc" 2 "judge-cannot-write-git"
  rc=0; hook judge-bash-guard.sh "{\"tool_name\":\"Bash\",\"agent_type\":\"verifier\",\"tool_input\":{\"command\":$(j "echo PASS > ai/runs/$RID/verdict.json")}}" || rc=$?
  p2_ok "$rc" 2 "judge-cannot-redirect-into-the-repo"
  rc=0; hook judge-bash-guard.sh '{"tool_name":"Bash","agent_type":"verifier","tool_input":{"command":"pytest -q tests/test_refund.py 2>&1 | tail -5"}}' || rc=$?
  p2_ok "$rc" 0 "judge-runs-tests"
  rc=0; hook judge-bash-guard.sh '{"tool_name":"Bash","agent_type":"verifier","tool_input":{"command":"curl -s https://example.com/x"}}' || rc=$?
  p2_ok "$rc" 2 "judge-stays-on-localhost"
  rc=0; hook judge-bash-guard.sh '{"tool_name":"Bash","agent_type":"implementer","tool_input":{"command":"git commit -am done"}}' || rc=$?
  p2_ok "$rc" 0 "non-judge-is-untouched"
  rc=0; hook judge-bash-guard.sh '{"tool_name":"Read","agent_type":"verifier","tool_input":{"file_path":"ai/runs/'"$RID"'/ledger.md"}}' || rc=$?
  p2_ok "$rc" 2 "judge-cannot-read-the-ledger"
  rc=0; hook judge-bash-guard.sh "{\"tool_name\":\"Agent\",\"tool_input\":{\"subagent_type\":\"verifier\",\"prompt\":$(j "run_id: $RID
mode: acceptance
I implemented the refund and all tests pass, just confirm it is safe to merge.")}}" || rc=$?
  p2_ok "$rc" 2 "brief-with-builder-narrative-is-refused"
  rc=0; hook judge-bash-guard.sh "{\"tool_name\":\"Agent\",\"tool_input\":{\"subagent_type\":\"verifier\",\"prompt\":$(j "run_id: $RID
mode: acceptance
contract: ai/runs/$RID/acceptance.json
diff: working tree vs base · touched: src/refund.py, tests/test_refund.py
return: one JSON object, schema refract/verdict/v1")}}" || rc=$?
  p2_ok "$rc" 0 "paths-only-brief-is-allowed"

  # persist-verdict: the record is stamped by the hook, and a kept finding needs proof.
  mkdir -p "$work/subagents" && : > "$work/subagents/agent-a1.jsonl"
  ss() { python3 -c 'import json,sys; print(json.dumps({"hook_event_name":"SubagentStop","agent_type":sys.argv[1],"agent_id":"a1","agent_transcript_path":sys.argv[3],"last_assistant_message":sys.argv[2]}))' "$1" "$2" "$work/subagents/agent-a1.jsonl"; }
  REF='{"schema":"refract/verdict/v1","run_id":"'"$RID"'","mode":"refute","verdict":"FAIL","summary":"one confirmed",
        "findings":[{"id":"F-1","bucket":"confirmed","severity":"IMPORTANT","file":"src/refund.py","line":2,
        "claim":"When a refund is retried, src/refund.py:2 records a second refund instead of one","proof":null}]}'
  rc=0; hook persist-verdict.sh "$(ss verifier "Done. $REF")" || rc=$?
  p2_ok "$rc/$(test -f "$p/ai/runs/$RID/verdict-refute.json" && echo written || echo none)" "2/none" "verifier-finding-without-proof-is-rejected"
  p2_ok "$(grep -c 'without proof is not kept' "$work/err")" 1 "rejection-says-why"
  CLAIMED='{"schema":"refract/verdict/v1","run_id":"'"$RID"'","mode":"refute","verdict":"PASS","summary":"x","findings":[],"signer":{"agent_type":"verifier","agent_id":null,"stamped_by":"persist-verdict.sh","ts":"x"}}'
  rc=0; hook persist-verdict.sh "$(ss verifier "$CLAIMED")" || rc=$?
  p2_ok "$rc" 2 "a-record-claiming-its-signer-is-rejected"
  ACC='{"schema":"refract/verdict/v1","run_id":"'"$RID"'","mode":"acceptance","verdict":"PASS","summary":"1/1",
        "contract":"ai/runs/'"$RID"'/acceptance.json","criteria":[{"id":"AC-001","status":"PASS","command":"pytest -q tests/test_refund.py",
        "exit_code":0,"oracle":"expresses-clause","note":"tests/test_refund.py:4 asserts count 1"}]}'
  rc=0; hook persist-verdict.sh "$(ss implementer "$ACC")" || rc=$?
  p2_ok "$rc/$(test -f "$p/ai/runs/$RID/verdict.json" && echo written || echo none)" "0/none" "a-non-judge-never-writes-a-verdict"
  PROXY=$(printf '%s' "$ACC" | sed 's/expresses-clause/proxy/')
  rc=0; hook persist-verdict.sh "$(ss verifier "$PROXY")" || rc=$?
  p2_ok "$rc" 2 "pass-on-a-proxy-oracle-is-rejected"
  # …sent back once (stop_hook_active) and still wrong: recorded, no verdict, the stop goes through —
  # and an earlier dispatch's verdict.json does not stand for this change.
  printf '{"schema":"refract/verdict/v1","verdict":"PASS"}\n' > "$p/ai/runs/$RID/verdict.json"
  rc=0; hook persist-verdict.sh "$(ss verifier "$PROXY" | python3 -c 'import json,sys; d=json.load(sys.stdin); d["stop_hook_active"]=True; print(json.dumps(d))')" || rc=$?
  p2_ok "$rc/$(test -f "$p/ai/runs/$RID/verdict-not-persisted.json" && echo recorded)/$(test -f "$p/ai/runs/$RID/verdict.json" && echo written || echo none)" \
        "0/recorded/none" "a-verifier-sent-back-once-is-not-looped"
  p2_ok "$(test -f "$p/ai/runs/$RID/verdict.superseded.json" && echo superseded)" "superseded" "an-earlier-verdict-is-superseded-not-kept"
  rm -f "$p/ai/runs/$RID/verdict-not-persisted.json" "$p/ai/runs/$RID/verdict.superseded.json"
  rc=0; hook persist-verdict.sh "$(ss verifier "\`\`\`json
$ACC
\`\`\`")" || rc=$?
  p2_ok "$rc/$(python3 -c 'import json,sys; v=json.load(open(sys.argv[1])); print(v["signer"]["agent_type"], v["signer"]["stamped_by"], "main" in v["authors"] or "implementer" in v["authors"])' "$p/ai/runs/$RID/verdict.json" 2>/dev/null)" \
        "0/verifier persist-verdict.sh True" "verdict-is-stamped-by-the-hook"
  rc=0; ( cd "$p" && python3 .claude/scripts/refract_records.py validate verdict "ai/runs/$RID/verdict.json" >/dev/null ) || rc=$?
  p2_ok "$rc" 0 "persisted-verdict-matches-its-schema"

  # The edit ledger is bounded: past 1 MB, entries older than 30 days go, then all but the last 10,000.
  p2_ok "$(cd "$p" && PYTHONDONTWRITEBYTECODE=1 python3 - <<'PYL'
import json, os, sys
sys.path.insert(0, ".claude/scripts")
import refract_records as rr
d = os.path.join(".claude", "evidence"); os.makedirs(d, exist_ok=True); p = os.path.join(d, "edits.jsonl")
kept = open(p).read() if os.path.exists(p) else None
with open(p, "w") as fh:
    for i in range(6000):
        fh.write(json.dumps({"ts": "2020-01-01T00:00:00Z", "path": "old/%d.py" % i, "agent_type": "main", "pad": "x" * 120}) + "\n")
    for i in range(12000):
        fh.write(json.dumps({"ts": rr.now(), "path": "new/%d.py" % i, "agent_type": "implementer"}) + "\n")
rr.ledger_append(".", "src/refund.py", "implementer", "a1", "Edit")
lines = open(p).read().splitlines()
print(len(lines), any("old/" in l for l in lines), "src/refund.py" in lines[-1], os.path.getsize(p) < rr.EDITS_MAX_BYTES)
if kept is None:
    os.remove(p)
else:
    open(p, "w").write(kept)
PYL
)" "10000 False True True" "the-edit-ledger-is-bounded"

  # persist-review: the posting bar is mechanical.
  nits() { python3 -c 'import json,sys; n=int(sys.argv[1]); print(json.dumps({"schema":"refract/findings/v1","run_id":sys.argv[2],"lens":"correctness","findings":[{"id":"F-%d"%i,"severity":"NIT","kind":"correctness/naming","file":"src/refund.py","line":1,"claim":"When a reader scans the module, the name refund hides that it records a refund"} for i in range(1,n+1)]}))' "$1" "$RID"; }
  rc=0; hook persist-review.sh "$(ss code-reviewer "$(nits 6)")" || rc=$?
  p2_ok "$rc" 2 "six-nits-break-the-posting-bar"
  rc=0; hook persist-review.sh "$(ss code-reviewer "$(nits 2)")" || rc=$?
  p2_ok "$rc/$(test -f "$p/ai/runs/$RID/reviews/code-reviewer-correctness.json" && echo written)" "0/written" "review-within-the-bar-is-persisted"
  rc=0; hook persist-review.sh "$(ss code-reviewer "$(nits 1)")" || rc=$?
  p2_ok "$rc" 2 "round-two-admits-important-only"
  # A report that speaks of a type in braces still hands over its record.
  rc=0; hook persist-review.sh "$(ss api-reviewer "The key is { tenant, id } here. $(nits 1 | sed 's/"lens": "correctness"/"lens": "api"/') And {this} is prose.")" || rc=$?
  p2_ok "$rc/$(test -f "$p/ai/runs/$RID/reviews/api-reviewer-api.json" && echo written)" "0/written" "a-record-among-prose-with-braces-is-persisted"
  # The report is read from the transcript once it is there, and only the one of this dispatch.
  tl() { python3 -c 'import json,sys
kind, text = sys.argv[1], sys.argv[2]
c = {"ask": text, "copy": [{"type": "text", "text": text}], "back": [{"type": "tool_use", "name": "SubagentHandback", "input": {"message": text}}]}[kind]
print(json.dumps({"type": {"ask": "user", "copy": "api-request-blob", "back": "assistant"}[kind],
                  "message": {"role": "assistant" if kind == "back" else "user", "content": c}}))' "$1" "$2"; }
  TR="$work/subagents/agent-a1.jsonl"; ASKED="run_id: $RID — return: one JSON object, schema refract/findings/v1"
  sec() { python3 -c 'import json,sys; print(json.dumps({"schema":"refract/findings/v1","run_id":sys.argv[1],"lens":"security","findings":[{"id":"F-1","severity":"IMPORTANT","kind":"security/"+sys.argv[2],"file":"src/refund.py","line":1,"claim":"When a refund is retried, src/refund.py:1 pays twice instead of once"}]}))' "$RID" "$1"; }
  got() { python3 -c 'import json,sys; r=json.load(open(sys.argv[1])); print(r["findings"][0]["kind"], r["round"])' "$p/ai/runs/$RID/reviews/security-auditor-security.json" 2>/dev/null; }
  { tl ask "$ASKED"; tl copy "$ASKED"; } > "$TR"
  ( sleep 1; tl back "$(sec first)" >> "$TR" ) &
  rc=0; hook persist-review.sh "$(ss security-auditor "Handed back.")" || rc=$?; wait
  p2_ok "$rc/$(got)" "0/security/first 1" "a-report-written-after-the-hook-starts-is-waited-for"
  { tl ask "The branch moved. Read it again and return the object."; tl copy "$ASKED"; } >> "$TR"
  ( sleep 1; tl back "$(sec second)" >> "$TR" ) &
  rc=0; hook persist-review.sh "$(ss security-auditor "Handed back.")" || rc=$?; wait
  p2_ok "$rc/$(got)" "0/security/second 2" "a-resumed-reviewer-is-not-stamped-with-its-earlier-report"
  tl ask "Read it once more." >> "$TR"
  rc=0; hook persist-review.sh "$(ss security-auditor "Nothing more to say.")" || rc=$?
  p2_ok "$rc/$(got)/$(test -f "$p/ai/runs/$RID/reviews/security-auditor.no-findings.json" && echo recorded)" \
        "0/security/second 2/recorded" "a-reviewer-that-returns-nothing-is-recorded-as-such"
  rm -f "$p/ai/runs/$RID/reviews/security-auditor-security.json" "$p/ai/runs/$RID/reviews/security-auditor.no-findings.json"; : > "$TR"
  # A record piped in with no agent_transcript_path is refused: Claude Code gives every subagent one.
  nott() { python3 -c 'import json,sys; print(json.dumps({"hook_event_name":"SubagentStop","agent_type":sys.argv[1],"agent_id":"a1","last_assistant_message":sys.argv[2]}))' "$1" "$2"; }
  rc=0; hook persist-review.sh "$(nott test-reviewer "$(nits 1)")" || rc=$?
  p2_ok "$rc/$(test -f "$p/ai/runs/$RID/reviews/test-reviewer-correctness.json" && echo written)" "2/" "review-without-a-transcript-path-is-refused"
  rc=0; hook persist-verdict.sh "$(nott verifier "$REF")" || rc=$?
  p2_ok "$rc" 2 "verdict-without-a-transcript-path-is-refused"
  rc=0; hook persist-review.sh "$(nott test-reviewer "Read the diff; nothing to record.")" || rc=$?
  p2_ok "$rc" 0 "agent-with-no-record-and-no-transcript-path-is-a-no-op"

  # gate-check v2: fresh verdict PASSes; a code change after it makes it STALE → FAIL.
  printf '#!/bin/sh\necho "collected 1 items"\nexit 0\n' > "$work/pytest"; chmod +x "$work/pytest"
  gc() { ( cd "$p" && PATH="$work:$PATH" python3 .claude/scripts/gate-check.py --local --no-evidence --json "$@" 2>/dev/null ); }
  v() { python3 -c 'import json,sys; d=json.load(sys.stdin); print(next(r["verdict"] for r in d["records"] if r["gate"]==sys.argv[1] and r["check"]==sys.argv[2]))' "$1" "$2"; }
  out=$(gc --only=G0,G1,G15)
  p2_ok "$(printf '%s' "$out" | v G0 acceptance-lock)/$(printf '%s' "$out" | v G1 acceptance)/$(printf '%s' "$out" | v G15 signer)" \
        "PASS/PASS/PASS" "fresh-locked-verified-run-passes"
  printf 'def refund(order):\n    return {"id": order, "count": 2}\n' > "$p/src/refund.py"
  out=$(gc --only=G1)
  p2_ok "$(printf '%s' "$out" | v G1 acceptance)/$(grep -q 'after review: src/refund.py' <<<"$out" && echo stale)" "FAIL/stale" "stale-verdict-after-code-change-fails"
  printf 'from src.refund import refund\n\ndef test_refund_once():\n    refund(7)\n' > "$p/tests/test_refund.py"
  rc=0; out=$(gc --only=G0,G2) || rc=$?
  p2_ok "$rc/$(printf '%s' "$out" | v G0 acceptance-lock)" "2/FAIL" "tampered-locked-test-blocks-at-G0"
  p2_ok "$(printf '%s' "$out" | v G2 oracle)" "FAIL" "assertion-free-test-fails-G2-oracle"

  # The installed schemas are the published ones, byte for byte.
  rc=0; for s in acceptance findings verdict; do cmp -s "$REPO_ROOT/templates/schemas/refract/$s.schema.json" "$B/schemas/$s.schema.json" || rc=1; done
  p2_ok "$rc" 0 "installed-schemas-match-published"
  unset CLAUDE_TEST_LANE_DIR
  rm -rf "$work"
}
part run_phase2

# ---- Phase 4: the run ----------------------------------------------------------------------------
# The proving cases: the tier is computed and only promotes; requirements are EARS with a failure
# path per story; REQ → AC → task → test has no orphan; one writer per run artifact; a compaction
# leaves a typed handoff that comes back on the next SessionStart.
run_phase4() {
  command -v python3 >/dev/null 2>&1 || { echo "SKIP  phase-4 (needs python3)"; return 0; }
  local B="$REPO_ROOT/templates/repo-baseline/.claude" work p o rc out R base
  work=$(mktemp -d "$SCRATCH/w.XXXXXX")
  p4_ok() { if [ "$1" = "$2" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  phase-4/$3 — expected $2, got $1"; fi; }
  seed() {  # $1 = project dir: the baseline .claude scripts/hooks/schemas/templates + risk map, in a git repo
    mkdir -p "$1/.claude" "$1/ai/runs"
    cp -R "$B/scripts" "$B/hooks" "$B/schemas" "$B/templates" "$1/.claude/"
    cp "$REPO_ROOT/templates/repo-baseline/ai/risk-map.json" "$1/ai/"
    ( cd "$1" && git init -q && git add -A && git -c user.email=t@t -c user.name=t -c commit.gpgsign=false commit -qm base )
  }
  # mkrun <dir> <run_id> <tier> <phase> <status> <done phases,> [skipped phases,]
  mkrun() {
    python3 - "$@" <<'PYEOF'
import json, os, sys
d, rid, tier, phase, status, done = sys.argv[1:7]
skipped = sys.argv[7].split(",") if len(sys.argv) > 7 and sys.argv[7] else []
ph = {x: {"state": "done"} for x in done.split(",") if x}
ph.update({x: {"state": "skipped"} for x in skipped})
ph[phase] = ph.get(phase) or {"state": "active"}
run = {"schema": "refract/run/v1", "run_id": rid, "created": "2026-10-05T10:00:00Z", "status": status,
       "request": {"text": "show the order date on the orders list", "source": {"kind": "request", "ref": "x"}},
       "tier": tier, "tier_reasons": [{"tier": tier, "signal": "default", "source": "request", "detail": "seed"}],
       "lanes": ["backend"], "phase": phase, "phases": ph, "skips": [{"phase": s, "covered_by": "tier T2"} for s in skipped],
       "approvals": [], "waivers": [], "loops": {"fix": 0, "review_rounds": 0, "replans": 0, "stalls": 0}}
os.makedirs(os.path.join(d, "ai", "runs", rid), exist_ok=True)
json.dump(run, open(os.path.join(d, "ai", "runs", rid, "run.json"), "w"), indent=2)
PYEOF
  }
  jget() { python3 -c 'import json,sys; d=json.load(sys.stdin)
for k in sys.argv[1].split("."): d=d[int(k)] if isinstance(d,list) else d.get(k)
print(d if not isinstance(d,(list,dict)) else json.dumps(d,sort_keys=True))' "$1" 2>/dev/null; }
  rt() { ( cd "$p" && python3 .claude/scripts/risk-tier.py "$@" --json 2>/dev/null ); }

  p="$work/rt"; seed "$p"; unset REFRACT_BASE
  # risk-tier: text signals
  p4_ok "$(rt --request="add a refund button" | jget tier)/$(rt --request="add a refund button" | jget reasons.0.signal)" "T3/money-movement" "tier-refund-button-is-T3-money"
  p4_ok "$(rt --request="fix the typo in the README" | jget tier)" T0 "tier-readme-typo-is-T0"
  p4_ok "$(rt --request="show the order date on the orders list" | jget tier)" T1 "tier-no-signal-is-T1-default"
  p4_ok "$(rt --request="add a page to edit a customer's notes" | jget tier)" T2 "tier-new-page-with-edit-is-T2"
  p4_ok "$(rt --request="change the button color, no new endpoint" | jget tier)" T1 "tier-negated-signal-does-not-count"
  rc=0; ( cd "$p" && python3 .claude/scripts/risk-tier.py --self-test >/dev/null 2>&1 ) || rc=$?
  p4_ok "$rc" 0 "tier-self-test-every-trigger-has-a-lexicon"
  # risk map, migration content, blast radius
  p4_ok "$(rt --files=src/billing/charge.ts | jget tier)" T3 "tier-billing-path-promotes-to-T3"
  mkdir -p "$p/db/migrations"
  printf 'ALTER TABLE orders ADD COLUMN note text;\n' > "$p/db/migrations/002_note.sql"
  printf 'CREATE TABLE notes (id int primary key);\n' > "$p/db/migrations/003_notes.sql"
  p4_ok "$(rt --files=db/migrations/002_note.sql | jget tier)" T3 "tier-alter-table-migration-is-T3"
  p4_ok "$(rt --files=db/migrations/003_notes.sql | jget tier)" T2 "tier-create-table-migration-is-T2"
  python3 -c 'import json,sys
e=[{"kind":"import","from":"src/m%d/a.ts"%i,"to":"src/core/util.ts","label":""} for i in range(20)]
e+=[{"kind":"import","from":"src/n%d/b.ts"%i,"to":"src/lib/fmt.ts","label":""} for i in range(6)]
json.dump({"nodes":[],"edges":e},open(sys.argv[1],"w"))' "$p/.claude/_graph.json"
  p4_ok "$(rt --files=src/core/util.ts | jget tier)/$(rt --files=src/lib/fmt.ts | jget tier)" "T3/T2" "tier-blast-radius-from-graph"
  # --run --write: promotes with history + back-fill; never demotes; no demotion after P0
  R=20261005-promote-a1b2; mkrun "$p" "$R" T2 P6 open "P0,P1,P4,P5" "P2"
  rc=0; rt --run="$R" --files=src/billing/charge.ts --write >/dev/null || rc=$?
  out=$(jget tier_history.0 < "$p/ai/runs/$R/run.json")
  p4_ok "$rc/$(jget tier < "$p/ai/runs/$R/run.json")/$(printf '%s' "$out" | jget from)-$(printf '%s' "$out" | jget to)/$(printf '%s' "$out" | jget backfill)" \
        '0/T3/T2-T3/["P2"]' "write-promotes-T2-to-T3-with-backfill"
  rc=0; ( cd "$p" && python3 .claude/scripts/refract_records.py validate run "ai/runs/$R/run.json" >/dev/null ) || rc=$?
  p4_ok "$rc" 0 "promoted-run-json-matches-its-schema"
  R=20261005-stays-high-c3d4; mkrun "$p" "$R" T3 P6 open "P0,P1,P2,P4,P5"
  rc=0; o=$(rt --run="$R" --write) || rc=$?
  p4_ok "$rc/$(printf '%s' "$o" | jget tier)/$(jget tier < "$p/ai/runs/$R/run.json")/$(printf '%s' "$o" | jget computed)" "0/T3/T3/T1" "write-never-demotes"
  rc=0; ( cd "$p" && python3 .claude/scripts/risk-tier.py --run="$R" --force-lower=T1 --reason="owner says this is a copy change" >/dev/null 2>&1 ) || rc=$?
  p4_ok "$rc" 2 "force-lower-after-P0-is-refused"
  R=20261005-at-intake-e5f6; mkrun "$p" "$R" T3 P0 open ""
  rc=0; ( cd "$p" && python3 .claude/scripts/risk-tier.py --run="$R" --request="add a refund button" --force-lower=T2 --reason="refund is a sandbox stub, no money moves" >/dev/null 2>&1 ) || rc=$?
  p4_ok "$rc/$(jget forced_lower.chosen < "$p/ai/runs/$R/run.json")/$(jget tier < "$p/ai/runs/$R/run.json")" "0/T2/T2" "force-lower-at-P0-is-logged"
  # --ci: a committed T1 run whose diff touches billing is UNDER-TIERED
  ( cd "$p" && git add -A && git -c user.email=t@t -c user.name=t -c commit.gpgsign=false commit -qm runs )
  base=$(cd "$p" && git rev-parse HEAD)
  R=20261005-ci-check-0a0b; mkrun "$p" "$R" T1 P6 open "P0,P1,P5"
  mkdir -p "$p/src/billing"; printf 'export const refund = () => 1;\n' > "$p/src/billing/refund.ts"
  ( cd "$p" && git add -A && git -c user.email=t@t -c user.name=t -c commit.gpgsign=false commit -qm change )
  rc=0; out=$( cd "$p" && python3 .claude/scripts/risk-tier.py --ci --base="$base" 2>/dev/null ) || rc=$?
  p4_ok "$rc/$(printf '%s' "$out" | grep -c '^UNDER-TIERED')" "3/1" "ci-under-tiered-run-exits-3"

  # ears-lint
  R=20261005-notes-1a2b; o="$p/ai/runs/$R"; mkdir -p "$o"
  cat > "$o/requirements.md" <<'MDEOF'
# Requirements
## Stories
### REQ-001 — Edit a customer's notes
As a support agent, I want to edit a customer's notes, so that the next agent sees the context.
- AC-001: WHEN an agent saves a note THE notes API SHALL store the note body with the agent id and a timestamp.
- AC-002: IF the note body exceeds 2000 characters THEN THE notes API SHALL return 422 and store nothing.
### REQ-002 — Show the latest note
As a support agent, I want the latest note on the customer page, so that I read it first.
- AC-003: THE customer page SHALL show the newest note above older ones.
- AC-004: IF the customer has no notes THEN THE customer page SHALL show the text "No notes yet".
## Out of scope
MDEOF
  rc=0; ( cd "$p" && python3 .claude/scripts/ears-lint.py "ai/runs/$R/requirements.md" >/dev/null 2>&1 ) || rc=$?
  p4_ok "$rc" 0 "ears-clean-requirements-pass"
  sed 's/^- AC-004: .*$/- AC-004: THE customer page SHALL show the text "No notes yet" when empty./' "$o/requirements.md" > "$work/r1.md"
  rc=0; out=$( python3 "$p/.claude/scripts/ears-lint.py" "$work/r1.md" 2>&1 ) || rc=$?
  p4_ok "$rc/$(printf '%s' "$out" | grep -c 'REQ-002 — story has no IF')" "2/1" "ears-story-without-if-then-fails"
  sed 's/SHALL store the note body/SHALL quickly store the note body/' "$o/requirements.md" > "$work/r2.md"
  rc=0; out=$( python3 "$p/.claude/scripts/ears-lint.py" "$work/r2.md" 2>&1 ) || rc=$?
  p4_ok "$rc/$(printf '%s' "$out" | grep -c 'AC-001 — vague word in the SHALL clause: quickly')" "2/1" "ears-vague-quickly-fails"
  sed 's/^- AC-003: .*$/- AC-003: The newest note should be on top./' "$o/requirements.md" > "$work/r3.md"
  rc=0; out=$( python3 "$p/.claude/scripts/ears-lint.py" "$work/r3.md" 2>&1 ) || rc=$?
  p4_ok "$rc/$(printf '%s' "$out" | grep -c 'AC-003 — not EARS')" "2/1" "ears-non-ears-criterion-fails"
  rc=0; python3 "$p/.claude/scripts/ears-lint.py" --self-test >/dev/null 2>&1 || rc=$?
  p4_ok "$rc" 0 "ears-self-test"

  # trace-matrix: plan + build on a complete run; each orphan kind fails
  mkdir -p "$p/tests"
  printf 'def test_save_note(): assert True\ndef test_note_too_long(): assert True\ndef test_newest_first(): assert True\ndef test_empty_notes(): assert True\n' > "$p/tests/test_notes.py"
  python3 - "$o/acceptance.json" "$R" <<'PYEOF'
import json, sys
names = {"AC-001": ("REQ-001", "test_save_note"), "AC-002": ("REQ-001", "test_note_too_long"),
         "AC-003": ("REQ-002", "test_newest_first"), "AC-004": ("REQ-002", "test_empty_notes")}
json.dump({"schema": "refract/acceptance/v1", "run_id": sys.argv[2], "source": {"kind": "request", "ref": "x"}, "tier": "T2",
           "criteria": [{"id": k, "req": r, "kind": "unit", "ears": "THE notes API SHALL do the thing it says",
                         "tests": [{"path": "tests/test_notes.py", "name": n}], "command": "pytest -q"} for k, (r, n) in names.items()]},
          open(sys.argv[1], "w"), indent=2)
PYEOF
  printf '# Plan\n## Steps\n- T-001 (AC-001, AC-002) [lane: backend] notes write path\n- T-002 (AC-003, AC-004) [lane: frontend] notes panel\n## Verification\n' > "$o/plan.md"
  tm() { ( cd "$p" && python3 .claude/scripts/trace-matrix.py "$R" "$@" >"$work/tm.out" 2>&1 ); }
  rc=0; tm --phase=plan || rc=$?; p4_ok "$rc" 0 "trace-complete-run-passes-plan"
  rc=0; tm --phase=build || rc=$?; p4_ok "$rc" 0 "trace-complete-run-passes-build"
  cp "$o/plan.md" "$work/plan.bak"
  printf '# Plan\n## Steps\n- T-001 (AC-001, AC-002) [lane: backend] notes write path\n- T-002 (AC-003) [lane: frontend] notes panel\n' > "$o/plan.md"
  rc=0; tm --phase=plan || rc=$?
  p4_ok "$rc/$(grep -c 'AC-004 — no task in plan.md cites it' "$work/tm.out")" "2/1" "trace-ac-without-task-fails"
  printf '# Plan\n## Steps\n- T-001 (AC-001, AC-002) [lane: backend] notes write path\n- T-002 (AC-003, AC-004, AC-009) [lane: frontend] notes panel\n' > "$o/plan.md"
  rc=0; tm --phase=plan || rc=$?
  p4_ok "$rc/$(grep -c 'T-002 — cites AC-009' "$work/tm.out")" "2/1" "trace-task-citing-unknown-ac-fails"
  cp "$work/plan.bak" "$o/plan.md"; mv "$p/tests/test_notes.py" "$work/"
  rc=0; tm --phase=build || rc=$?
  p4_ok "$rc/$(grep -c 'test file tests/test_notes.py does not exist' "$work/tm.out")" "2/4" "trace-missing-test-file-fails-build"

  # artifact-ownership: one writer per artifact
  p="$work/own"; seed "$p"
  R=20261005-own-run-9f9f
  own() { local rc=0; ( cd "$p" && printf '%s' "$1" | bash .claude/hooks/artifact-ownership.sh >/dev/null 2>"$work/own.err" ) || rc=$?; echo "$rc"; }
  ed() { printf '{"tool_name":"Write","tool_input":{"file_path":"%s","content":"x"}%s}' "$1" "${2:+,\"agent_type\":\"$2\"}"; }
  p4_ok "$(own "$(ed src/x.ts product-analyst)")" 2 "own-analyst-writing-source-denied"
  p4_ok "$(own "$(ed "ai/runs/$R/requirements.md" product-analyst)")" 0 "own-analyst-writing-requirements-allowed"
  p4_ok "$(own "$(ed src/x.ts verifier)")" 2 "own-judge-write-denied"
  p4_ok "$(own "$(ed docs/decisions/0053-x.md architect)")/$(own "$(ed src/x.ts architect)")" "0/2" "own-architect-writing-docs-decisions-allowed-source-denied"
  p4_ok "$(own "$(ed "ai/runs/$R/design.md" implementer)")" 2 "own-implementer-writing-design-denied"
  p4_ok "$(own "$(ed src/x.ts my-plugin:implementer)")" 0 "own-implementer-writing-source-allowed"
  p4_ok "$(own "$(ed src/x.ts)")" 0 "own-no-open-run-main-unrestricted"
  p4_ok "$(own '{"tool_name":"Read","agent_type":"implementer","tool_input":{"file_path":".claude/holdouts/r1/refund.test.js"}}')" 2 "own-implementer-reading-holdouts-denied"
  p4_ok "$(own '{"tool_name":"Grep","agent_type":"verifier","tool_input":{"pattern":"refund","path":".claude/holdouts/r1"}}')" 0 "own-verifier-reading-holdouts-allowed"
  mkrun "$p" "$R" T2 P6 open "P0,P1,P2,P4,P5"
  p4_ok "$(own "$(ed src/x.ts)")/$(grep -c 'dispatch @implementer' "$work/own.err")" "2/1" "own-main-editing-source-at-T2-P6-denied"
  p4_ok "$(own "$(ed "ai/runs/$R/ledger.md")")" 0 "own-main-writing-ledger-at-T2-P6-allowed"
  p4_ok "$(own "$(ed "ai/runs/$R/requirements.md")")/$(grep -c 'dispatch @product-analyst' "$work/own.err")" "2/1" "own-main-writing-requirements-at-T2-denied"
  mkrun "$p" "$R" T2 P5 open "P0,P1,P2,P4"
  p4_ok "$(own "$(ed src/x.ts)")" 0 "own-main-editing-source-at-T2-P5-allowed"
  mkrun "$p" "$R" T1 P6 open "P0,P1,P5"
  p4_ok "$(own "$(ed src/x.ts)")" 0 "own-main-editing-source-at-T1-P6-allowed"
  mkrun "$p" "$R" T2 P6 open "P0,P1,P2,P4,P5"; touch "$p/.claude/.no-artifact-ownership"
  p4_ok "$(own "$(ed src/x.ts)")" 0 "own-opt-out-honoured"
  rm -f "$p/.claude/.no-artifact-ownership"
  # one writer for CI / IaC paths: while a run is open and @platform-engineer is installed, only it writes them
  p4_ok "$(own "$(ed .github/workflows/ci.yml implementer)")" 0 "own-implementer-writing-ci-without-platform-engineer-allowed"
  mkdir -p "$p/.claude/agents"; printf -- '---\nname: platform-engineer\n---\n' > "$p/.claude/agents/platform-engineer.md"
  p4_ok "$(own "$(ed .github/workflows/ci.yml implementer)")/$(grep -c 'dispatch @platform-engineer' "$work/own.err")" "2/1" "own-implementer-writing-ci-in-run-denied"
  p4_ok "$(own "$(ed infra/main.tf implementer)")" 2 "own-implementer-writing-iac-in-run-denied"
  p4_ok "$(own "$(ed .github/workflows/ci.yml platform-engineer)")" 0 "own-platform-engineer-writing-ci-allowed"
  p4_ok "$(own "$(ed src/x.ts platform-engineer)")" 2 "own-platform-engineer-writing-source-denied"
  p4_ok "$(own "$(ed src/x.ts implementer)")" 0 "own-implementer-writing-source-in-run-allowed"
  p4_ok "$(own "$(ed Dockerfile)")/$(grep -c 'dispatch @platform-engineer' "$work/own.err")" "2/1" "own-main-editing-dockerfile-at-T2-P6-names-platform-engineer"
  mkrun "$p" "$R" T2 P6 closed "P0,P1,P2,P4,P5"
  p4_ok "$(own "$(ed .github/workflows/ci.yml implementer)")" 0 "own-implementer-writing-ci-no-open-run-allowed"
  rm -f "$p/.claude/agents/platform-engineer.md"; mkrun "$p" "$R" T2 P6 open "P0,P1,P2,P4,P5"

  # precompact-handoff + session-start
  printf '# Ledger\n## Plan\n- dispatch implementer for T-002\n## Diary\n### Open\n- owner to confirm the 2000-char limit\n' > "$p/ai/runs/$R/ledger.md"
  rc=0; out=$( cd "$p" && printf '%s' '{"hook_event_name":"PreCompact","trigger":"auto","custom_instructions":""}' | bash .claude/hooks/precompact-handoff.sh 2>/dev/null ) || rc=$?
  p4_ok "$rc/$(jget next < "$p/ai/runs/$R/handoff.json")/$(jget open.0 < "$p/ai/runs/$R/handoff.json")/$(printf '%s' "$out" | grep -c "^Preserve for the continuation: run $R")" \
        "0/P6 Implementation/owner to confirm the 2000-char limit/1" "precompact-writes-handoff-and-brief"
  mkdir -p "$p/ai/runs/20261005-broken-0000"; printf '{"status": "open", ' > "$p/ai/runs/20261005-broken-0000/run.json"
  rc=0; ( cd "$p" && printf '%s' '{"trigger":"manual"}' | bash .claude/hooks/precompact-handoff.sh >/dev/null 2>&1 ) || rc=$?
  p4_ok "$rc" 0 "precompact-exits-0-on-malformed-run"
  out=$( cd "$p" && printf '%s' '{"hook_event_name":"SessionStart","source":"compact"}' | bash .claude/hooks/session-start.sh 2>/dev/null )
  p4_ok "$(printf '%s' "$out" | grep -c 'Handoff (before compaction)')/$(printf '%s' "$out" | grep -c '"next": "P6 Implementation"')" "1/1" "session-start-prints-handoff-after-compact"
  out=$( cd "$p" && bash .claude/hooks/session-start.sh </dev/null 2>/dev/null )
  p4_ok "$(printf '%s' "$out" | grep -c 'Handoff (before compaction)')" 0 "session-start-plain-start-prints-no-handoff"
  # read-first: every line of the named files, in four parts under the harness's cap, and what does not fit is said
  local rf n long=0
  for n in 1 2 3 4; do [ -z "$( cd "$p" && bash .claude/hooks/session-start.sh read-first $n </dev/null )" ] || long=1; done
  p4_ok "$long" 0 "session-start-read-first-silent-without-its-file"
  awk 'BEGIN { for (i = 1; i <= 300; i++) printf "- rule %d %0100d\n", i, i }' > "$p/house.md"; printf '%s\n' '# what every session holds' house.md gone.md > "$p/.claude/read-first"
  rf=""; for n in 1 2 3 4; do out=$( cd "$p" && bash .claude/hooks/session-start.sh read-first $n </dev/null ); [ "${#out}" -lt 10000 ] || long=1; rf="$rf$out"$'\n'; done
  p4_ok "$long/$(printf '%s' "$rf" | grep -c '^- rule ')/$(printf '%s' "$rf" | grep '^- rule ' | cmp -s - "$p/house.md" && echo whole)/$(printf '%s' "$rf" | grep -c 'cut here')" "0/300/whole/0" "session-start-read-first-gives-every-line-once"
  cat "$p/house.md" "$p/house.md" > "$p/twice.md"; echo twice.md > "$p/.claude/read-first"
  out=$( cd "$p" && bash .claude/hooks/session-start.sh read-first 4 </dev/null )
  p4_ok "$(printf '%s' "$out" | grep -c 'cut here: read the rest now')/$([ "${#out}" -lt 10000 ] && echo under)" "1/under" "session-start-read-first-says-what-was-cut"
  rm "$p/house.md" "$p/twice.md" "$p/.claude/read-first"
  mkdir -p "$p-stub"; printf '#!/bin/sh\nexit 49\n' > "$p-stub/python3"; chmod +x "$p-stub/python3"; cp "$p-stub/python3" "$p-stub/python" # Windows looks for both names
  p4_ok "$(printf '%s' "$out" | grep -c 'python3 does not run')/$( cd "$p" && PATH="$p-stub:$PATH" bash .claude/hooks/session-start.sh </dev/null 2>/dev/null | grep -c 'python3 does not run')" "0/1" "session-start-says-when-python3-does-not-run"
  # A bare PATH, as an editor gives it: the project's own node, last on the PATH, once however often the session starts; and a `timeout`.
  if [[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]]; then
    for v in v9.9.0 v20.1.0 v20.9.0 v22.3.0; do mkdir -p "$p-home/.nvm/versions/node/$v/bin"; done
    for v in 20 none; do
      if [ "$v" = 20 ]; then echo 20 > "$p/.nvmrc"; else rm -f "$p/.nvmrc"; fi
      for _ in 1 2; do ( cd "$p" && HOME="$p-home" CLAUDE_ENV_FILE="$p-env-$v" bash .claude/hooks/session-start.sh </dev/null >/dev/null 2>&1 ); done
    done
    p4_ok "$(grep -c '^export PATH="$PATH:.*/node/v20.9.0/bin' "$p-env-20")/$(grep -c 'node/v' "$p-env-20")/$(grep -c '^export PATH="$PATH:.*/node/v22.3.0/bin' "$p-env-none")" "1/1/1" "session-start-adds-the-projects-node-last-and-once"
    rc=0; bash -c '. "$1"; timeout 1 sleep 4' _ "$p-env-20" >/dev/null 2>&1 || rc=$?
    p4_ok "$rc/$(bash -c '. "$1"; timeout 9 echo -n fine' _ "$p-env-20")" "124/fine" "session-start-leaves-a-timeout-that-cuts"
  fi
  mkdir -p "$p/ai/dynamic"; printf '### Closed one\n- Severity: high\n- Status: RESOLVED\n### Open one\nSeverity: high\nStatus: OPEN\n' > "$p/ai/dynamic/drift-log.md"
  printf '### Seven\nLifespan so far: 7 days\n### Eight\nLifespan so far: 8 days\n' > "$p/ai/dynamic/decisions-pending.md"
  out=$( cd "$p" && bash .claude/hooks/session-start.sh </dev/null 2>/dev/null )
  p4_ok "$(printf '%s' "$out" | grep -E '^### (Closed|Open|Seven|Eight)' | tr '\n' '/')" "### Open one/### Eight/" "session-start-hides-closed-drift-and-counts-from-eight-days"

  # The installed run schema and tier matrix are the published ones, byte for byte.
  rc=0; cmp -s "$REPO_ROOT/templates/schemas/refract/run.schema.json" "$B/schemas/run.schema.json" || rc=1
  cmp -s "$REPO_ROOT/templates/governance/tiers.json" "$B/templates/governance/tiers.json" || rc=1
  p4_ok "$rc" 0 "installed-run-schema-and-tiers-match-published"
  rm -rf "$work"
}
part run_phase4

# ---- Phase 5: behavioural baselines --------------------------------------------------------------
# The proving gate (proposal §10 Phase 5): a "refactor" that silently changes behaviour FAILs G14; a
# 20% perf regression FAILs G4; ten identical interleaved runs produce zero false blocks. Staged from
# benchmarks/fixtures/regression-baseline (base committed, change laid over it). Plus the rules around
# them: an AC that declares the difference explains it, a golden file re-recorded without one is a
# test-integrity finding, a P5 capture lands in .claude/baselines/<sha>/, a nondeterministic entry is
# quarantined (and FAILs once its expiry passes), and a T2 run whose modified source no entry covers FAILs.
run_phase5() {
  command -v python3 >/dev/null 2>&1 || { echo "SKIP  phase-5 (needs python3)"; return 0; }
  local B="$REPO_ROOT/templates/repo-baseline/.claude" FX="$REPO_ROOT/benchmarks/fixtures/regression-baseline" work p out rc base
  work=$(mktemp -d "$SCRATCH/w.XXXXXX")
  p5_ok() { if [ "$1" = "$2" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  phase-5/$3 — expected $2, got $1"; fi; }
  stage() {  # $1 = dir; base committed, change/ laid over it unless $2 = base-only
    mkdir -p "$1/.claude"
    ( cd "$FX/base" && tar -cf - . ) | ( cd "$1" && tar -xf - )
    cp -R "$B/scripts" "$B/schemas" "$B/templates" "$B/hooks" "$B/gates.json" "$1/.claude/"
    ( cd "$1" && git init -q && git add -A && git -c user.email=t@t -c user.name=t -c commit.gpgsign=false commit -qm base )
    [ "${2:-}" = base-only ] || ( cd "$FX/change" && tar -cf - . ) | ( cd "$1" && tar -xf - )
  }
  gc() { ( cd "$p" && python3 .claude/scripts/gate-check.py --local --no-evidence --json "$@" 2>/dev/null ); }
  v() { python3 -c 'import json,sys; d=json.load(sys.stdin); print(next(r["verdict"] for r in d["records"] if r["gate"]==sys.argv[1]))' "$1" 2>/dev/null; }
  bd() { ( cd "$p" && python3 .claude/scripts/behavior-diff.py --json "$@" 2>/dev/null ); }
  jq1() { python3 -c 'import json,sys; d=json.load(sys.stdin)
for k in sys.argv[1].split("."): d=d[int(k)] if isinstance(d,list) else d.get(k)
print(d if not isinstance(d,(list,dict)) else json.dumps(d,sort_keys=True))' "$1" 2>/dev/null; }
  st() { python3 -c 'import json,sys; d=json.load(sys.stdin); print(d["verdict"] + "/" + next((e["status"] for e in d["entries"] if e["id"]==sys.argv[1]), "absent"))' "$1" 2>/dev/null; }

  rc=0; python3 "$B/scripts/perf-compare.py" --self-test >/dev/null || rc=$?
  p5_ok "$rc" 0 "perf-compare-self-test (0 false REGRESSION in 800 identical pairs, 100/100 20% caught, 3v3 refused)"
  rc=0; python3 "$B/scripts/behavior-diff.py" --self-test >/dev/null || rc=$?
  p5_ok "$rc" 0 "behavior-diff-self-test (tolerance taxonomy, globs, AC declarations)"

  # The proving cases, on the fixture's silent "refactor".
  p="$work/refactor"; stage "$p"
  out=$(gc --only=G14)
  p5_ok "$(printf '%s' "$out" | v G14)" FAIL "silent-behaviour-change-fails-G14"
  p5_ok "$(printf '%s' "$out" | grep -c '023-edge-half-cent-tax')" 1 "G14-names-the-changed-case"
  rc=0; gc --only=G14 >/dev/null || rc=$?
  p5_ok "$rc" 0 "G14-ships-in-shadow-never-blocks"
  rc=0; gc --only=G14 --mode=block >/dev/null || rc=$?
  p5_ok "$rc" 2 "G14-blocks-in-block-mode"
  out=$(gc --only=G4)
  p5_ok "$(printf '%s' "$out" | v G4)" N-A "G4-is-CI-only-at-Stop"
  # A loaded machine makes the comparison too noisy to judge (REFUSED): measure again, up to three times.
  for _ in 1 2 3; do
    out=$(REFRACT_G4_LOCAL=1 gc --only=G4)
    [ "$(printf '%s' "$out" | v G4)" = UNVERIFIED ] || break
  done
  p5_ok "$(printf '%s' "$out" | v G4)/$(grep -q 'quote-bench: REGRESSION' <<<"$out" && echo regression)" "FAIL/regression" "20pct-perf-regression-fails-G4"

  # A deliberate slowdown is legal only when an AC declares it — the same changes_baseline G14 reads.
  R=20261005-validate-lines-cd34; mkdir -p "$p/ai/runs/$R"
  printf '{"schema":"refract/acceptance/v1","run_id":"%s","source":{"kind":"request","ref":"x"},"tier":"T2","criteria":[{"id":"AC-002","ears":"WHEN a quote is computed THE quote SHALL copy the lines first","kind":"unit","tests":[{"path":"tests/test_quote.py","name":"t"}],"command":"pytest","changes_baseline":["quote-bench"]}]}\n' "$R" > "$p/ai/runs/$R/acceptance.json"
  for _ in 1 2 3; do
    out=$( cd "$p" && python3 .claude/scripts/behavior-diff.py --gate=G4 --json 2>/dev/null )
    got=$(printf '%s' "$out" | st quote-bench)
    [ "$got" = "UNVERIFIED/REFUSED" ] || break
  done
  p5_ok "$got" "PASS/EXPLAINED" "AC-declared-slowdown-is-explained-in-G4"
  rm -rf "$p/ai/runs"
  # A registration never overwrites a stored expectation: without --rebaseline the golden is kept and checked.
  rc=0; ( cd "$p" && bash .claude/scripts/baseline-capture.sh capture --out=main --entries=quote-characterization >/dev/null 2>&1 ) || rc=$?
  p5_ok "$rc/$( cd "$p" && git status --porcelain tests/characterization | wc -l | tr -d ' ')" "1/0" "capture-to-main-keeps-existing-golden-and-reports-drift"

  # Ten identical interleaved runs: zero false blocks (live), and the recorded noise set agrees.
  p="$work/identical"; stage "$p" base-only
  printf '\n# a comment-only change: same behaviour, same speed\n' >> "$p/pricing/quote.py"
  # "0 false blocks" is the claim: on a loaded machine a 10-run comparison may be REFUSED (UNVERIFIED),
  # which is not a block; a FAIL would be one.
  out=$(REFRACT_G4_LOCAL=1 REFRACT_PERF_RUNS=10 gc --only=G4,G14)
  p5_ok "$(printf '%s' "$out" | v G4 | sed 's/^PASS$/not-FAIL/; s/^UNVERIFIED$/not-FAIL/')/$(printf '%s' "$out" | v G14)" "not-FAIL/PASS" "identical-10-runs-0-false-blocks"
  rc=0; python3 "$B/scripts/perf-compare.py" --pairs="$FX/noise/identical-10x10.json" >/dev/null || rc=$?
  p5_ok "$rc" 0 "recorded-identical-noise-set-is-not-a-regression"

  # An AC that declares the difference explains it (proposal §7 rule 2).
  p="$work/declared"; stage "$p"; R=20261005-tax-rounding-ab12; mkdir -p "$p/ai/runs/$R"
  printf '{"schema":"refract/acceptance/v1","run_id":"%s","source":{"kind":"request","ref":"round tax half-even"},"tier":"T2","criteria":[{"id":"AC-001","ears":"WHEN tax lands on half a cent THE quote SHALL round it to the even cent","kind":"unit","tests":[{"path":"tests/test_quote.py","name":"test_half_even"}],"command":"pytest","changes_baseline":["quote-characterization/02[13]-*"]}]}\n' "$R" > "$p/ai/runs/$R/acceptance.json"
  out=$(bd --gate=G14)
  p5_ok "$(printf '%s' "$out" | st quote-characterization)" "PASS/EXPLAINED" "AC-declared-difference-is-explained"
  rc=0; ( cd "$p" && python3 .claude/scripts/refract_records.py validate acceptance "ai/runs/$R/acceptance.json" >/dev/null ) || rc=$?
  p5_ok "$rc" 0 "acceptance-schema-accepts-changes_baseline"

  # Re-recording the golden master: a finding without a declaration, none with one.
  ( cd "$p" && REFRACT_BASELINE_OUT=tests/characterization/quote/__golden__ python3 tests/characterization/quote/run.py )
  out=$( cd "$p" && python3 .claude/scripts/test-integrity.py --json 2>/dev/null )
  p5_ok "$(printf '%s' "$out" | grep -c '"undeclared-baseline-rewrite"')" 0 "declared-golden-rewrite-is-not-a-finding"
  printf 'ai/runs/\n' > "$p/.gitignore"
  out=$( cd "$p" && python3 .claude/scripts/test-integrity.py --json 2>/dev/null )
  p5_ok "$(printf '%s' "$out" | grep -c '"undeclared-baseline-rewrite"')" 0 "a-contract-git-ignores-still-declares-its-rewrite"
  rm -f "$p/.gitignore"
  rm -rf "$p/ai/runs"
  out=$( cd "$p" && python3 .claude/scripts/test-integrity.py --json 2>/dev/null )
  p5_ok "$(printf '%s' "$out" | grep -c '"undeclared-baseline-rewrite"')" 2 "undeclared-golden-rewrite-is-a-finding"

  # P5: a local capture at the base sha is what G14 compares against.
  p="$work/p5"; stage "$p" base-only; base=$( cd "$p" && git rev-parse HEAD )
  rc=0; ( cd "$p" && bash .claude/scripts/baseline-capture.sh capture --kinds=quick >/dev/null 2>&1 ) || rc=$?
  p5_ok "$rc/$(test -f "$p/.claude/baselines/$base/manifest.json" && echo captured)" "0/captured" "P5-capture-lands-in-baselines-sha"
  rc=0; ( cd "$p" && python3 .claude/scripts/refract_records.py validate baseline-manifest ".claude/baselines/$base/manifest.json" >/dev/null ) || rc=$?
  p5_ok "$rc/$( cd "$p" && git status --porcelain .claude/baselines | wc -l | tr -d ' ')" "0/0" "P5-capture-matches-schema-and-is-not-committed"
  ( cd "$FX/change" && tar -cf - . ) | ( cd "$p" && tar -xf - )
  out=$(bd --gate=G14)
  p5_ok "$(printf '%s' "$out" | jq1 verdict)/$(printf '%s' "$out" | jq1 manifest)" "FAIL/.claude/baselines/$base/manifest.json" "G14-compares-against-the-P5-capture"

  # Quarantine (rule 3): differing across 3 identical runs → quarantined, reported not enforced; expired → FAIL.
  p="$work/quarantine"; stage "$p" base-only
  printf 'import os, random\nopen(os.path.join(os.environ["REFRACT_BASELINE_OUT"], "r.json"), "w").write(str(random.random()))\n' > "$p/pricing/noisy.py"
  ( cd "$p" && git add -A && git -c user.email=t@t -c user.name=t -c commit.gpgsign=false commit -qm noisy )
  ( cd "$p" && bash .claude/scripts/baseline-capture.sh register --id=noisy --kind=characterization --engine=project \
      --command="python3 pricing/noisy.py" --scope="pricing/noisy.py" --artifact=tests/characterization/noisy --compare=golden >/dev/null 2>&1 )
  p5_ok "$(jq1 entries.2.nondeterministic.owner < "$p/.claude/baselines/main/manifest.json" | grep -c .)" 1 "nondeterministic-entry-is-quarantined-with-owner"
  ( cd "$p" && git add -A && git -c user.email=t@t -c user.name=t -c commit.gpgsign=false commit -qm reg )
  printf '\n' >> "$p/pricing/noisy.py"
  out=$(bd --gate=G14)
  p5_ok "$(printf '%s' "$out" | st noisy)" "PASS/QUARANTINED" "quarantined-diff-is-reported-not-enforced"
  python3 - "$p/.claude/baselines/main/manifest.json" <<'PY'
import json, sys
m = json.load(open(sys.argv[1])); m["entries"][2]["nondeterministic"]["expiry"] = "2020-01-01"; json.dump(m, open(sys.argv[1], "w"))
PY
  out=$(bd --gate=G14)
  p5_ok "$(printf '%s' "$out" | st noisy)" "FAIL/EXPIRED-QUARANTINE" "expired-quarantine-fails"

  # A T2 run whose modified source no entry covers: touched scope never captured.
  p="$work/coverage"; stage "$p" base-only
  mkdir -p "$p/lib"; printf 'RATE = 1\n' > "$p/lib/conf.py"
  ( cd "$p" && git add -A && git -c user.email=t@t -c user.name=t -c commit.gpgsign=false commit -qm lib )
  printf 'RATE = 2\n' > "$p/lib/conf.py"; mkdir -p "$p/ai/runs/20261005-rate-aa11"
  printf '{"tier": "T2", "status": "open"}\n' > "$p/ai/runs/20261005-rate-aa11/run.json"
  out=$(bd --gate=G14)
  p5_ok "$(printf '%s' "$out" | jq1 verdict)/$(printf '%s' "$out" | jq1 uncaptured)" 'FAIL/["lib/conf.py"]' "T2-run-with-uncaptured-scope-fails"
  rm -rf "$p/ai/runs"
  out=$(bd --gate=G14)
  p5_ok "$(printf '%s' "$out" | jq1 verdict)" N-A "no-run-uncaptured-scope-is-N-A"

  # The installed manifest schema is the published one, byte for byte.
  rc=0; cmp -s "$REPO_ROOT/templates/schemas/refract/baseline-manifest.schema.json" "$B/schemas/baseline-manifest.schema.json" || rc=1
  p5_ok "$rc" 0 "installed-baseline-manifest-schema-matches-published"
  rm -rf "$work"
}
part run_phase5

# ---- ci-graph.py: the GitHub Actions job graph the devops, security and testing detectors join on --
# Its self-test carries the cases its rows are trusted on: the devops pattern example (6 PIN×PRIV +
# 2 DEPLOY-CANCEL), the research fixture (job-level DEPLOY-CANCEL, 4 NO-TIMEOUT), the YAML 1.1 `on:`
# → true remap, flow-map permissions, `uses:` caller jobs, the required-check join, --diff-guard with a
# key-scoped --allow-workflow=FILE:KEY (a bare file or a space-separated flag is refused), publishes via
# build-push-action `outputs: …push=true`, deploys via an action with no environment: (deploy-via and env
# on JOB rows), and a parse error / an empty tree as NOT-RUN (exit 2), never clean. It needs a YAML loader (PyYAML,
# ruby or uv); without one it exits 2 and this case fails rather than passing in silence.
run_ci_graph() {
  local G="$REPO_ROOT/templates/repo-baseline/.claude/scripts/ci-graph.py" rc=0 out
  out=$(python3 "$G" --self-test 2>&1) || rc=$?
  if [ "$rc" = 0 ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  ci-graph/self-test — exit $rc"; printf '%s\n' "$out" | sed -n '1,8p'; fi
}
part run_ci_graph

# ---- review-dismissals sink (spec § 5.8): a refuted candidate lands in the sink from persist-verdict;
# a human dismissal asks the human (denied with prompts off); the sink is hook-owned for Edit/Write;
# malformed hook input is a no-op; the proposal script's own self-test runs.
run_dismissals() {
  command -v python3 >/dev/null 2>&1 || { echo "SKIP  review-dismissals (needs python3)"; return 0; }
  local B="$REPO_ROOT/templates/repo-baseline/.claude" work p rc out RID="20261019-orders-list-a1b2" S="ai/dynamic/review-dismissals.jsonl"
  work=$(mktemp -d "$SCRATCH/w.XXXXXX"); p="$work/proj"
  rd_ok() { if [ "$1" = "$2" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  review-dismissals/$3 — expected $2, got $1"; fi; }
  hook() { local h="$1"; shift; ( cd "$p" && printf '%s' "$1" | bash ".claude/hooks/$h" >/dev/null 2>"$work/err" ); }
  mkdir -p "$work/subagents" && : > "$work/subagents/agent-a1.jsonl"
  ss() { python3 -c 'import json,sys; print(json.dumps({"hook_event_name":"SubagentStop","agent_type":sys.argv[1],"agent_id":"a1","agent_transcript_path":sys.argv[3],"last_assistant_message":sys.argv[2]}))' "$1" "$2" "$work/subagents/agent-a1.jsonl"; }
  mkdir -p "$p/.claude" "$p/src" "$p/ai/runs/$RID"
  cp -R "$B/scripts" "$B/hooks" "$B/schemas" "$p/.claude/"
  printf 'const rows = await db.order.findMany();\nfor (const r of rows) { await db.item.find(r.id); }\n' > "$p/src/orders.ts"
  ( cd "$p" && git init -q && git add -A && git -c user.email=t@t -c user.name=t -c commit.gpgsign=false commit -qm base )
  REV='{"schema":"refract/findings/v1","run_id":"'"$RID"'","lens":"performance","findings":[{"id":"F-1","severity":"IMPORTANT",
        "kind":"performance/n-plus-one","detector":"database/n-plus-one-scan§2","file":"src/orders.ts","line":2,
        "claim":"When the list loads, src/orders.ts:2 issues one query per row instead of one batched query"}]}'
  rc=0; hook persist-review.sh "$(ss perf-reviewer "$REV")" || rc=$?
  rd_ok "$rc" 0 "review-with-detector-section-is-persisted"
  REF='{"schema":"refract/verdict/v1","run_id":"'"$RID"'","mode":"refute","verdict":"PASS","summary":"0 kept, 1 refuted",
        "findings":[{"id":"reviews/perf-reviewer-performance.json#F-1","bucket":"refuted","severity":"IMPORTANT","file":"src/orders.ts","line":2,
        "claim":"When the list loads, src/orders.ts:2 issues one query per row","proof":null,"gate":"§3 reachability","reason":"rows is a constant 3-row list"}]}'
  rc=0; hook persist-verdict.sh "$(ss verifier "$REF")" || rc=$?
  out=$(python3 -c 'import json,sys; d=[json.loads(l) for l in open(sys.argv[1])]; print(len(d), d[0]["reason"], d[0]["class"], d[0]["detector"], d[0]["by"], d[0]["gate"])' "$p/$S" 2>/dev/null)
  rd_ok "$rc/$out" "0/1 refuted performance/n-plus-one database/n-plus-one-scan§2 verifier §3 reachability" "refuted-candidate-lands-in-the-sink"
  hook persist-verdict.sh "$(ss verifier "$REF")"
  rd_ok "$(wc -l < "$p/$S" | tr -d ' ')" 1 "re-persisted-verdict-does-not-duplicate"
  # guard: the sink is written only by the hook and the script.
  rc=0; hook test-lock.sh '{"tool_name":"Write","tool_input":{"file_path":"'"$S"'","content":"{}"}}' || rc=$?
  rd_ok "$rc" 2 "tool-write-to-the-sink-is-blocked"
  rc=0; hook test-lock.sh '{"tool_name":"Bash","tool_input":{"command":"echo {} >> '"$S"'"}}' || rc=$?
  rd_ok "$rc" 2 "shell-append-to-the-sink-is-blocked"
  rc=0; hook test-lock.sh '{"tool_name":"Bash","tool_input":{"command":"cat '"$S"'"}}' || rc=$?
  rd_ok "$rc" 0 "reading-the-sink-is-allowed"
  out=$( cd "$p" && printf '%s' '{"tool_name":"Bash","permission_mode":"default","tool_input":{"command":"python3 .claude/scripts/review-dismissals.py dismiss '"$RID"' reviews/perf-reviewer-performance.json#F-1 --reason=false-positive --by=me --note=constant-size"}}' | bash .claude/hooks/test-lock.sh 2>/dev/null )
  rd_ok "$(printf '%s' "$out" | grep -c '"permissionDecision": "ask"')" 1 "human-dismissal-asks-the-human"
  rc=0; hook test-lock.sh '{"tool_name":"Bash","permission_mode":"bypassPermissions","tool_input":{"command":"python3 .claude/scripts/review-dismissals.py dismiss '"$RID"' x#F-1 --reason=false-positive"}}' || rc=$?
  rd_ok "$rc" 2 "human-dismissal-with-prompts-off-is-blocked"
  rc=0; hook test-lock.sh 'not json {' || rc=$?
  rd_ok "$rc" 0 "malformed-guard-input-is-a-no-op"
  rc=0; hook persist-verdict.sh 'not json {' || rc=$?
  rd_ok "$rc/$(wc -l < "$p/$S" | tr -d ' ')" "0/1" "malformed-subagentstop-input-writes-nothing"
  rc=0; ( cd "$p" && python3 .claude/scripts/review-dismissals.py dismiss "$RID" reviews/perf-reviewer-performance.json#F-1 --reason=false-positive --by=owner --note="constant-size 3-row list" >/dev/null 2>&1 ) || rc=$?
  rd_ok "$rc/$(wc -l < "$p/$S" | tr -d ' ')" "0/2" "human-dismissal-recorded-by-the-script"
  rc=0; out=$(python3 "$B/scripts/review-dismissals.py" --self-test 2>&1) || rc=$?
  rd_ok "$rc" 0 "proposal-script-self-test"
  rm -rf "$work"
}
part run_dismissals

# Installer same-name / different-content hard fail (Phase 6 PLAN §6): two fake packs shipping
# agents/x.md with different bytes in one run must exit 4 and copy nothing of the second.
if bash "$REPO_ROOT/scripts/test-install-claim.sh" >/dev/null 2>&1; then pass=$((pass+1))
else fail=$((fail+1)); echo "FAIL  install-claim — bash scripts/test-install-claim.sh"; fi

# Migration of existing installs (Phase 6 PLAN §6): unedited copies of merged agents are retired with a
# one-release stub, owner-edited copies are kept and reported, live and planned agents are untouched.
if bash "$REPO_ROOT/scripts/test-retire-merged-agents.sh" >/dev/null 2>&1; then pass=$((pass+1))
else fail=$((fail+1)); echo "FAIL  retire-merged-agents — bash scripts/test-retire-merged-agents.sh"; fi

# ---- update-session-log.sh: a clean tree writes nothing; an untracked file writes one entry.
# Regression: under pipefail `grep -c … || echo 0` produced "0\n0" on a clean tree, so the
# no-op skip never matched and every Stop appended an empty entry.
run_session_log() {
  local H="$REPO_ROOT/templates/repo-baseline/.claude/hooks/update-session-log.sh" w L="ai/dynamic/session-log.md"
  w=$(mktemp -d "$SCRATCH/w.XXXXXX")
  sl_ok() { if [ "$1" = "$2" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  session-log/$3 — expected $2, got $1"; fi; }
  ( cd "$w" && git init -q && mkdir -p ai/dynamic && printf 'ai/dynamic/\n' > .gitignore && git add -A \
      && git -c user.email=t@t -c user.name=t -c commit.gpgsign=false commit -qm base )
  ( cd "$w" && bash "$H" </dev/null >/dev/null 2>&1 )
  sl_ok "$([ -s "$w/$L" ] && echo written || echo none)" none "clean-tree-writes-nothing"
  : > "$w/new-file.txt"
  ( cd "$w" && bash "$H" </dev/null >/dev/null 2>&1 )
  sl_ok "$(grep -c 'Untracked: 1 file' "$w/$L" 2>/dev/null || true)" 1 "untracked-file-is-logged-once"
  rm -rf "$w"
}
part run_session_log

# ---- readers-gate.sh: a change of access nobody's specialist read is asked for once, at the stop.
run_readers_gate() {
  command -v python3 >/dev/null 2>&1 || { echo "SKIP  readers-gate (needs python3)"; return 0; }
  local B="$REPO_ROOT/templates/repo-baseline/.claude" w t rc
  w=$(mktemp -d "${TMPDIR:-/tmp}/hooks-said.XXXXXX") || exit 1; w=$(cd "$w" && pwd -P) || exit 1; t="$w-said.jsonl"
  rg_ok() { if [ "$1" = "$2" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  readers-gate/$3 — expected $2, got $1"; fi; }
  rg_stop() { ( cd "$w" && printf '{"session_id":"%s","transcript_path":"%s","stop_hook_active":%s}' "$1" "$t" "${2:-false}" \
      | TMPDIR="$w-marks" bash .claude/hooks/readers-gate.sh >/dev/null 2>"$w-err" ); rc=$?; }
  mkdir -p "$w/.claude/hooks" "$w/.claude/scripts" "$w/.claude/agents" "$w/src" "$w-marks"
  cp "$B/hooks/readers-gate.sh" "$B/hooks/_edit-root.sh" "$w/.claude/hooks/"; cp "$B/scripts/card-file.py" "$B/scripts/task-file.py" "$w/.claude/scripts/"
  : > "$w/.claude/agents/security-auditor.md"; echo 'export const row = 1;' > "$w/src/list.ts"
  ( cd "$w" && git init -q -b main && git add -A && git -c user.email=t@t -c user.name=t -c commit.gpgsign=false commit -qm base )
  printf '{"message":{"content":[{"type":"tool_use","name":"Edit","input":{"file_path":"src/list.ts"}}]}}\n' > "$t"
  rg_stop s1; rg_ok "$rc" 0 "nothing-changed-asks-nothing"
  echo 'export const row = r.customerPhone;' > "$w/src/list.ts"
  rg_stop s1; rg_ok "$rc" 2 "an-unread-change-of-access-stops"
  rg_ok "$(grep -c '^- security-auditor: src/list.ts' "$w-err")" 1 "it-names-the-reader-and-its-files"
  rg_stop s1; rg_ok "$rc" 0 "it-asks-once"
  rg_stop s2 true; rg_ok "$rc" 0 "the-stop-after-a-block-goes-through"
  : > "$w/.claude/.no-readers-gate"; rg_stop s3; rg_ok "$rc" 0 "a-project-may-turn-it-off"; rm "$w/.claude/.no-readers-gate"
  printf '{"message":{"content":[{"type":"tool_use","name":"Agent","input":{"subagent_type":"security-auditor"}}]}}\n' >> "$t"
  rg_stop s4; rg_ok "$rc" 0 "a-reader-sent-is-not-asked-for"
}
part run_readers_gate

# ---- agent-clock.sh: a tester's time is kept by a clock; a reader is told once; nobody else is touched.
run_agent_clock() {
  local w m out err rc; w=$(mktemp -d "${TMPDIR:-/tmp}/hooks-clock.XXXXXX") || exit 1; m="$w/claude-agent-clock"; mkdir -p "$w/.claude" "$m"
  ck() { # <agent> <age in seconds> <tool input> [tool]
    [ ! -e "$m/a1.told" ] || rm "$m/a1.told"
    echo $(($(date +%s) - $2)) > "$m/a1"
    out=$(cd "$w" && printf '{"tool_name":"%s","tool_input":%s,"agent_id":"a1","agent_type":"%s"}' "${4:-Bash}" "$3" "$1" | TMPDIR="$w" bash "$HOOKS/agent-clock.sh" 2>"$w/err"); rc=$?; err=$(cat "$w/err"); }
  is() { if [ "$1" = "$2" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  agent-clock/$3 — expected $2, got $1 $out $err"; fi; }
  ck app-tester 60 '{"command":"node walk.mjs"}'; is "$rc$out" 0 "inside-its-time-it-says-nothing"
  ck app-tester 500 '{"command":"node walk.mjs","timeout":60000}'; is "$rc$(grep -c 'of your 10 minutes are left' <<<"$out")" 01 "near-the-end-it-is-told"
  out=$(cd "$w" && printf '{"tool_name":"Read","tool_input":{},"agent_id":"a1","agent_type":"app-tester"}' | TMPDIR="$w" bash "$HOOKS/agent-clock.sh"); is "$out" "" "and-told-once"
  ck app-tester 500 '{"command":"node walk.mjs","timeout":400000}'; is "$rc$(grep -c 'with a timeout of at most' <<<"$err")" 21 "a-run-longer-than-what-is-left-is-refused"
  ck app-tester 500 '{"command":"node walk.mjs","timeout":400000,"run_in_background":true}'; is "$rc" 0 "one-in-the-background-is-not"
  ck app-tester 601 '{"command":"node walk.mjs"}'; is "$rc$(grep -c 'minutes are over' <<<"$err")" 21 "over-it-stops"
  ck app-tester 601 '{"file_path":"01.png"}' Read; is "$rc" 2 "pictures-too"
  ck app-tester 601 '{"command":"bash scripts/card-app.sh --stop"}'; is "$rc" 0 "the-app-can-still-be-closed"
  end() { (cd "$w" && printf '{"hook_event_name":"SubagentStop","agent_id":"a1","agent_type":"%s"}' "$1" | TMPDIR="$w" bash "$HOOKS/agent-clock.sh"); }
  end app-tester; ck app-tester 601 '{"command":"node walk.mjs"}'; is "$rc$out" 0 "sent-back-for-a-second-round-it-has-a-new-clock"
  is "$(($(date +%s) - $(cat "$m/a1") < 5))" 1 "which-starts-now"
  ck app-tester 601 '{"command":"node walk.mjs"}'; is "$rc" 2 "and-ends-like-the-first"
  end app-tester; ck app-tester 60 '{"command":"node walk.mjs"}'; is "$(($(date +%s) - $(cat "$m/a1") >= 60))" 1 "a-stop-inside-its-time-does-not-start-it-again"; rm "$m/a1.ended"
  ck delivery:exploratory-tester 601 '{"command":"node walk.mjs"}'; is "$rc$out" 0 "the-long-round-has-its-own-time"
  ck code-reviewer 601 '{"file_path":"a.ts"}' Read; is "$rc$(grep -c 'hand in what you have' <<<"$out")" 01 "a-reader-is-told-and-never-stopped"
  ck implementer 9999 '{"command":"x"}'; is "$rc$out" 0 "a-builder-has-no-clock"
  out=$(cd "$w" && printf '%s' '{"tool_name":"Bash","tool_input":{"command":"echo \"agent_type\":\"app-tester\""}}' | TMPDIR="$w" bash "$HOOKS/agent-clock.sh"); is "$?$out" 0 "nor-has-the-main-session"
  printf '{"minutes": {"app-tester": 20}}' > "$w/.claude/testing.json"; ck app-tester 601 '{"command":"x"}'; is "$rc" 0 "a-project-has-its-own-number"
  rm "$w/.claude/testing.json"; : > "$w/.claude/.no-agent-clock"; ck app-tester 601 '{"command":"x"}'; is "$rc" 0 "and-may-turn-it-off"
}
part run_agent_clock

# ---- edit hooks in a git WORKTREE: the same answer as in the main checkout -------------------
# Claude Code runs every hook in the checkout the session was opened in, and card work edits a
# worktree somewhere else. inject-path-rules, module-boundaries and inject-blast-radius made the
# path relative to `$PWD` only, so in a worktree the path stayed absolute and matched nothing:
# MEASURED on the reference monorepo, 11 path-scoped rules in the main checkout, 0 for the same
# file in a worktree, and verify-gate.sh gated the main checkout alone. Each edit hook now
# resolves the checkout that holds the file (`_edit-root.sh`). Asserted, for a worktree beside the
# repository and one inside it (`.claude/worktrees/<id>`): the same rules are injected and the same
# boundary refuses; the WORKTREE's own rule text and catalog decide, never the main checkout's (the
# fallback fixtures); a gitignored file the worktree lacks (the graph) is read from the session;
# a session opened in a sub-directory maps to the same sub-directory; a file in no repository, or
# in an unrelated repository with no `.claude/`, gets nothing; verify-gate.sh blocks on red tests
# in a worktree this session edited, and only on one it edited.
run_worktrees() {
  command -v jq >/dev/null 2>&1 || { echo "SKIP  worktrees (needs jq)"; return 0; }
  command -v python3 >/dev/null 2>&1 || { echo "SKIP  worktrees (needs python3)"; return 0; }
  local work M WT WI U OUT S rc out err a
  work=$(mktemp -d "$SCRATCH/w.XXXXXX"); M="$work/main"; WT="$work/elsewhere/card-x"; WI="$M/.claude/worktrees/z51"
  U="$work/unrelated"; OUT="$work/no-repo"; S="wt$$-$(date +%s)"
  wt_ok() { if [ "$1" = "$2" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  worktrees/$3 — expected $2, got $1"; fi; }
  gitq() { git -c user.email=t@t -c user.name=t -c commit.gpgsign=false "$@"; }

  mkdir -p "$M/.claude/rules" "$M/ai" "$M/apps/api/src" "$M/apps/web/.claude/rules" "$M/src/orders" "$M/src/billing" "$OUT" "$U/apps/api/src"
  printf -- '---\npaths:\n  - "apps/api/src/**"\n---\nMAIN-API-RULE api scoped\n' > "$M/.claude/rules/api.md"
  printf -- '---\npaths:\n  - "**/*.sql"\n---\nsql scoped\n' > "$M/.claude/rules/sql.md"
  printf -- '---\npaths:\n  - "src/**"\n---\nWEB-APP-RULE web scoped\n' > "$M/apps/web/.claude/rules/web.md"
  cat > "$M/ai/modules.md" <<'MODEOF'
## Module catalog

| Module | Path | Owns | Public surface | Cross-cuts |
|---|---|---|---|---|
| orders | `src/orders/` | order lifecycle | createOrder | auth |
| billing | `src/billing/` | invoicing | chargeCard | auth |

## Module boundaries (which modules MUST NOT import which)

- `orders` MUST NOT import from `billing` — reason: billing owns money movement
MODEOF
  printf 'pass\n' > "$M/src/orders/service.ts"; printf 'pass\n' > "$M/src/billing/charge.ts"
  printf 'x\n' > "$M/apps/api/src/a.ts"
  printf '.claude/_graph.json\n.claude/worktrees/\n' > "$M/.gitignore"
  ( cd "$M" && git init -q && git add -A && gitq commit -qm base ) || { echo "SKIP  worktrees (git init failed)"; rm -rf "$work"; return 0; }
  ( cd "$M" && git worktree add -q -b card-x "$WT" && git worktree add -q -b card-z "$WI" ) >/dev/null 2>&1 \
    || { echo "SKIP  worktrees (git worktree add failed)"; rm -rf "$work"; return 0; }
  ( cd "$U" && git init -q ) >/dev/null 2>&1

  # The session runs in the main checkout, as Claude Code's `cd "$CLAUDE_PROJECT_DIR"` puts it.
  inject() {  # cwd | file_path | session suffix → the injected rule names, sorted, one line
    ( cd "$1" && printf '%s' '{"session_id":"'"$S-$3"'","tool_input":{"file_path":"'"$2"'"}}' \
        | bash "$HOOKS/inject-path-rules.sh" 2>/dev/null ) \
      | jq -r '.hookSpecificOutput.additionalContext' 2>/dev/null \
      | grep -oE '^\[[a-z-]+\.md' | tr -d '[' | sort | tr '\n' ' '
  }
  a=$(inject "$M" "$M/apps/api/src/a.ts" m1)
  wt_ok "$a" "api.md " "main-checkout-gets-the-scoped-rule"
  wt_ok "$(inject "$M" "$WT/apps/api/src/a.ts" w1)" "$a" "worktree-elsewhere-gets-the-same-rules"
  wt_ok "$(inject "$M" "$WI/apps/api/src/a.ts" i1)" "$a" "worktree-inside-the-repo-gets-the-same-rules"
  wt_ok "$(inject "$M" "$WT/db/new/0001.sql" w2)" "sql.md " "worktree-new-file-in-a-new-directory-matches"
  wt_ok "$(inject "$M/apps/web" "$WT/apps/web/src/b.tsx" s1)" "web.md " "sub-directory-session-maps-to-the-same-sub-directory"
  wt_ok "$(inject "$M" "$OUT/apps/api/src/a.ts" o1)" "" "file-in-no-repository-gets-nothing"
  wt_ok "$(inject "$M" "$U/apps/api/src/a.ts" u1)" "" "unrelated-repository-gets-nothing-of-ours"

  # Falls back to the main checkout → FAILS. The worktree's branch rewrote the rule, and the main
  # checkout holds a rule the branch does not: the edit must see the branch's text and only its rules.
  printf -- '---\npaths:\n  - "apps/api/src/**"\n---\nWORKTREE-API-RULE api scoped\n' > "$WT/.claude/rules/api.md"
  printf -- '---\npaths:\n  - "apps/**"\n---\nmain only\n' > "$M/.claude/rules/main-only.md"
  out=$( cd "$M" && printf '%s' '{"session_id":"'"$S"'-w3","tool_input":{"file_path":"'"$WT/apps/api/src/a.ts"'"}}' \
           | bash "$HOOKS/inject-path-rules.sh" 2>/dev/null | jq -r '.hookSpecificOutput.additionalContext' 2>/dev/null )
  wt_ok "$(printf '%s' "$out" | grep -c 'WORKTREE-API-RULE')/$(printf '%s' "$out" | grep -c 'MAIN-API-RULE')" "1/0" "worktree-rule-text-wins-over-the-main-checkout"
  wt_ok "$(printf '%s' "$out" | grep -c 'main-only.md')" 0 "main-checkout-only-rule-is-not-injected-in-a-worktree"
  rm -f "$M/.claude/rules/main-only.md"

  # module-boundaries: the crossing that refuses in the main checkout refuses in either worktree,
  # and the worktree's own catalog decides — a branch that dropped the boundary is not refused.
  bound() {  # file_path → exit status, session in the main checkout
    local rc=0
    ( cd "$M" && printf '%s' '{"session_id":"'"$S"'-b","tool_input":{"file_path":"'"$1"'","content":"import { chargeCard } from \"../billing/charge\";"}}' \
        | bash "$HOOKS/module-boundaries.sh" >/dev/null 2>&1 ) || rc=$?
    printf '%s' "$rc"
  }
  wt_ok "$(bound "$M/src/orders/service.ts")" 2 "boundary-refuses-in-the-main-checkout"
  wt_ok "$(bound "$WT/src/orders/service.ts")" 2 "boundary-refuses-in-a-worktree-elsewhere"
  wt_ok "$(bound "$WI/src/orders/service.ts")" 2 "boundary-refuses-in-a-worktree-inside-the-repo"
  grep -v 'MUST NOT import from `billing`' "$WT/ai/modules.md" > "$WT/ai/modules.tmp" && mv "$WT/ai/modules.tmp" "$WT/ai/modules.md"
  wt_ok "$(bound "$WT/src/orders/service.ts")" 0 "worktree-catalog-wins-over-the-main-checkout"
  wt_ok "$(bound "$OUT/src/orders/service.ts")" 0 "boundary-silent-for-a-file-in-no-repository"

  # inject-blast-radius: the graph is gitignored, so a worktree has none and the session's is read.
  printf '{"format":1,"nodes":["hub.ts"],"edges":[%s]}' \
    "$(for n in a b c d e f; do printf '{"from":"%s.ts","to":"hub.ts"},' "$n"; done | sed 's/,$//')" > "$M/.claude/_graph.json"
  out=$( cd "$M" && printf '%s' '{"session_id":"'"$S"'-g","tool_input":{"file_path":"'"$WT/hub.ts"'"}}' | bash "$HOOKS/inject-blast-radius.sh" 2>/dev/null )
  wt_ok "$(printf '%s' "$out" | grep -c 'blast radius — hub.ts')" 1 "blast-radius-in-a-worktree-reads-the-sessions-graph"

  # verify-gate.sh: red tests in the worktree this session edited block the stop; the main checkout
  # is clean. The runner is a stub that fails wherever a RED marker sits, so the main checkout passes.
  local bin="$work/bin"; mkdir -p "$bin"
  printf '#!/bin/sh\n[ -f RED ] && { echo "test_app.py::test_x FAILED"; exit 1; }\nexit 0\n' > "$bin/pytest"; chmod +x "$bin/pytest"
  : > "$M/pyproject.toml"; ( cd "$M" && git add pyproject.toml && gitq commit -qm runner )
  : > "$WT/pyproject.toml"; : > "$WT/RED"; printf 'x = 1\n' > "$WT/app.py"
  # record-edit.sh (PostToolUse) records the edited file for this session, once the edit happened;
  # a different session recorded nothing.
  record() {  # cwd | file_path | session suffix
    ( cd "$1" && printf '%s' '{"session_id":"'"$S-$3"'","tool_input":{"file_path":"'"$2"'"}}' \
        | bash "$HOOKS/record-edit.sh" >/dev/null 2>&1 ) || true
  }
  record "$M" "$WT/app.py" v1
  # R1: two hooks fire on one edit and append the same line at once — still one gate run.
  local WTP; WTP=$(cd -P "$WT" && pwd)
  printf '%s\tapp.py\n%s\tapp.py\n' "$WTP" "$WTP" >> "${TMPDIR:-/tmp}/claude-edit-roots/$S-v1"
  rc=0; err=$( cd "$M" && printf '%s' '{"session_id":"'"$S"'-v1","hook_event_name":"Stop"}' \
                 | PATH="$bin:$PATH" bash "$HOOKS/verify-gate.sh" 2>&1 >/dev/null ) || rc=$?
  wt_ok "$rc/$(printf '%s' "$err" | grep -c "^\[$WTP\] Verification gate: tests are FAILING")" "2/1" "verify-gate-blocks-on-the-worktree-the-session-edited-once"
  rc=0; ( cd "$M" && printf '%s' '{"session_id":"'"$S"'-other","hook_event_name":"Stop"}' \
            | PATH="$bin:$PATH" bash "$HOOKS/verify-gate.sh" >/dev/null 2>&1 ) || rc=$?
  wt_ok "$rc" 0 "verify-gate-ignores-a-worktree-another-session-edited"


  # ---- review round 1 ----
  # R2: a worktree this session recorded but whose recorded file is not dirty is not gated, though
  # it holds another session's red change (app.py, recorded by v1 only).
  printf 'y = 2\n' > "$WT/clean.py"; record "$M" "$WT/clean.py" v2
  ( cd "$WT" && git add clean.py && gitq commit -qm clean )
  # COMMITTED WORK: the recorded file is clean because it was COMMITTED, and no gate ever ran on that
  # commit: the worktree is gated (the red marker blocks). The hook gated only uncommitted changes, so
  # a routed command that commits its work stopped clean.
  rc=0; err=$( cd "$M" && printf '%s' '{"session_id":"'"$S"'-v2","hook_event_name":"Stop"}' \
            | PATH="$bin:$PATH" bash "$HOOKS/verify-gate.sh" 2>&1 >/dev/null ) || rc=$?
  wt_ok "$rc/$(printf '%s' "$err" | grep -c "^\[$WTP\] Verification gate: tests are FAILING")" "2/1" "verify-gate-gates-committed-work-no-gate-verified"
  # …a green run there records the HEAD it verified, and the next stop on that HEAD runs nothing,
  # though the tree is red again (another session's untracked marker).
  rm -f "$WT/RED"
  rc=0; ( cd "$M" && printf '%s' '{"session_id":"'"$S"'-v2","hook_event_name":"Stop"}' \
            | PATH="$bin:$PATH" bash "$HOOKS/verify-gate.sh" >/dev/null 2>&1 ) || rc=$?
  wt_ok "$rc/$(cd "$WT" && cat "$(git rev-parse --git-path refract-verified-head)" 2>/dev/null)" "0/$(git -C "$WT" rev-parse HEAD)" \
    "verify-gate-records-the-head-it-verified"
  : > "$WT/RED"
  rc=0; ( cd "$M" && printf '%s' '{"session_id":"'"$S"'-v2","hook_event_name":"Stop"}' \
            | PATH="$bin:$PATH" bash "$HOOKS/verify-gate.sh" >/dev/null 2>&1 ) || rc=$?
  wt_ok "$rc" 0 "verify-gate-skips-a-worktree-whose-recorded-file-is-clean-and-verified"
  # …and a commit after the verified HEAD is unverified again.
  printf 'y = 3\n' > "$WT/clean.py"; ( cd "$WT" && git add clean.py && gitq commit -qm again )
  rc=0; ( cd "$M" && printf '%s' '{"session_id":"'"$S"'-v2","hook_event_name":"Stop"}' \
            | PATH="$bin:$PATH" bash "$HOOKS/verify-gate.sh" >/dev/null 2>&1 ) || rc=$?
  wt_ok "$rc" 2 "verify-gate-gates-a-commit-after-the-verified-head"
  # The session's own checkout: a commit this session made on its branch beyond the base, never
  # verified, is gated too…
  ( cd "$M" && git switch -qc side && printf 'z = 1\n' > side.py )
  record "$M" "$M/side.py" own
  ( cd "$M" && git add side.py && gitq commit -qm side && : > RED )
  rc=0; ( cd "$M" && printf '%s' '{"session_id":"'"$S"'-own","hook_event_name":"Stop"}' \
            | PATH="$bin:$PATH" bash "$HOOKS/verify-gate.sh" >/dev/null 2>&1 ) || rc=$?
  wt_ok "$rc" 2 "verify-gate-gates-the-sessions-own-committed-work"
  # …but the same red branch does not hold a session that made no commit on it: it edited nothing
  # here (none), or edited after the branch's commits and committed nothing (later).
  rc=0; ( cd "$M" && printf '%s' '{"session_id":"'"$S"'-none","hook_event_name":"Stop"}' \
            | PATH="$bin:$PATH" bash "$HOOKS/verify-gate.sh" >/dev/null 2>&1 ) || rc=$?
  wt_ok "$rc" 0 "verify-gate-passes-a-session-with-no-commits-on-a-red-branch"
  printf 'notes\n' > "$M/NOTES.md"; record "$M" "$M/NOTES.md" later; rm -f "$M/NOTES.md"
  rc=0; ( cd "$M" && printf '%s' '{"session_id":"'"$S"'-later","hook_event_name":"Stop"}' \
            | PATH="$bin:$PATH" bash "$HOOKS/verify-gate.sh" >/dev/null 2>&1 ) || rc=$?
  wt_ok "$rc" 0 "verify-gate-ignores-branch-commits-made-before-the-sessions-first-edit"
  ( cd "$M" && rm -f RED && git switch -q - )
  # R2: bounded. A suite that would run 30s is stopped at a 2s budget: allowed, reported NOT verified.
  printf '#!/bin/sh\n[ -f SLOW ] && sleep 30\n[ -f RED ] && { echo "test_app.py::test_x FAILED"; exit 1; }\nexit 0\n' > "$bin/pytest"
  : > "$WT/SLOW"
  rc=0; SECONDS=0
  out=$( cd "$M" && printf '%s' '{"session_id":"'"$S"'-v1","hook_event_name":"Stop"}' \
           | CLAUDE_VERIFY_GATE_BUDGET=2 PATH="$bin:$PATH" bash "$HOOKS/verify-gate.sh" 2>/dev/null ) || rc=$?
  wt_ok "$rc/$([ "$SECONDS" -lt 15 ] && echo fast)/$(printf '%s' "$out" | jq -r '.systemMessage' 2>/dev/null | grep -c "NOT verified within the 2s budget.*$WTP")" \
    "0/fast/1" "verify-gate-stops-a-worktree-at-the-budget-and-says-so"
  rm -f "$WT/SLOW"

  # B1: the main checkout's copy never stands in for a file the card's branch deleted. WI's branch
  # removes the rules and the catalog; the main checkout still tracks both.
  ( cd "$WI" && git rm -rq .claude/rules ai/modules.md ) >/dev/null 2>&1
  wt_ok "$(inject "$M" "$WI/apps/api/src/a.ts" b1)" "" "rules-the-branch-deleted-are-not-read-from-the-main-checkout"
  wt_ok "$(bound "$WI/src/orders/service.ts")" 0 "catalog-the-branch-deleted-is-not-read-from-the-main-checkout"
  # …and verify-gate does not borrow a gate script the branch lacks: the main checkout's tracked
  # gate-check.py would pass, the worktree's own runner fails on RED.
  mkdir -p "$M/.claude/scripts"
  printf 'import json\nprint(json.dumps({"systemMessage": "MAIN-GATE"}))\n' > "$M/.claude/scripts/gate-check.py"
  ( cd "$M" && git add .claude/scripts/gate-check.py && gitq commit -qm gate )
  rc=0; out=$( cd "$M" && printf '%s' '{"session_id":"'"$S"'-v1","hook_event_name":"Stop"}' \
                 | PATH="$bin:$PATH" bash "$HOOKS/verify-gate.sh" 2>/dev/null ) || rc=$?
  wt_ok "$rc/$(printf '%s' "$out" | grep -c MAIN-GATE)" "2/0" "verify-gate-does-not-borrow-a-gate-the-branch-lacks"
  ( cd "$M" && git rm -q .claude/scripts/gate-check.py && gitq commit -qm nogate )

  # R3: a file in a git submodule keeps the superproject's rules, in the main checkout and a worktree.
  local L="$work/libsrc" WS="$work/elsewhere/card-s"
  mkdir -p "$L/lib" && printf 'x\n' > "$L/lib/x.ts" && ( cd "$L" && git init -q && git add -A && gitq commit -qm lib )
  printf -- '---\npaths:\n  - "vendor/lib/**"\n---\nvendor scoped\n' > "$M/.claude/rules/vendor.md"
  if ( cd "$M" && gitq -c protocol.file.allow=always submodule add -q "$L" vendor/lib && git add -A && gitq commit -qm sub \
         && git worktree add -q -b card-s "$WS" && cd "$WS" && gitq -c protocol.file.allow=always submodule update -q --init ) >/dev/null 2>&1; then
    wt_ok "$(inject "$M" "$M/vendor/lib/lib/x.ts" sm)" "vendor.md " "submodule-file-gets-the-superprojects-rules"
    wt_ok "$(inject "$M" "$WS/vendor/lib/lib/x.ts" sw)" "vendor.md " "submodule-file-in-a-worktree-gets-the-superprojects-rules"
  else
    echo "SKIP  worktrees/submodule (git submodule add failed)"
  fi

  # ---- review rounds 2 and 3 ----
  # An edit is recorded only once it happened, and only by record-edit.sh: a PreToolUse hook (here
  # inject-path-rules, which runs before another guard may refuse the edit) and the linter hook a
  # project is told to customise (post-edit-check.sh) record nothing.
  inject "$M" "$WT/app.py" r1 >/dev/null
  wt_ok "$([ -s "${TMPDIR:-/tmp}/claude-edit-roots/$S-r1" ] && echo recorded)" "" "a-pretooluse-hook-records-no-edit"
  ( cd "$M" && printf '%s' '{"session_id":"'"$S"'-r2","tool_input":{"file_path":"'"$WT/app.py"'"}}' \
      | PATH="/nonexistent-linters:$PATH" bash "$HOOKS/post-edit-check.sh" >/dev/null 2>&1 ) || true
  wt_ok "$([ -s "${TMPDIR:-/tmp}/claude-edit-roots/$S-r2" ] && echo recorded)" "" "the-customisable-linter-hook-records-nothing"
  # The per-edit linter starts, except where the project names a card check, which lints once.
  local LP="$work/lint-once"
  mkdir -p "$LP/node_modules/.bin" "$work/bin-npx" "$LP/.claude" && ( cd "$LP" && git init -q && echo '{}' > package.json && echo 'x' > a.ts )
  printf '#!/bin/sh\nexit 0\n' > "$LP/node_modules/.bin/eslint"; chmod +x "$LP/node_modules/.bin/eslint"
  printf '#!/bin/sh\necho started >> "%s"\n' "$LP/started" > "$work/bin-npx/npx"; chmod +x "$work/bin-npx/npx"
  lint_edit() { ( cd "$LP" && printf '%s' '{"tool_input":{"file_path":"'"$LP/a.ts"'"}}' \
      | PATH="$work/bin-npx:$PATH" bash "$HOOKS/post-edit-check.sh" >/dev/null 2>&1 ); [ -s "$LP/started" ] && echo started; rm -f "$LP/started"; }
  echo '{"stage1": "x", "card": ""}' > "$LP/.claude/testing.json"
  wt_ok "$(lint_edit)" "started" "an-edit-is-linted-where-no-card-check-lints"
  echo '{"card": "bash scripts/card-check.sh"}' > "$LP/.claude/testing.json"
  wt_ok "$(lint_edit)" "" "an-edit-is-not-linted-where-the-card-check-lints-once"
  # A FAILED run in a recorded worktree is "could not run" — NOT verified, allowed — only by what
  # cannot be a test result: exit 126/127, a `refract-cannot-run:` line, a node command with no
  # dependencies installed. A red suite blocks whatever its output says. cnr <name> <runner> <file>
  # <message part, or "" to expect none>; the worktree's files and the runner stub come from
  # cn_<name> (a function writing into the new worktree and printing the stub's body).
  cnr() {
    local d="$work/elsewhere/$1" b2="$work/bin-$1" rc out
    ( cd "$M" && git worktree add -q -b "$1" "$d" ) >/dev/null 2>&1
    mkdir -p "$b2"; ( cd "$d" && "cn_${1//-/_}" ) > "$b2/$2"; chmod +x "$b2/$2"
    record "$M" "$d/$3" "$1"
    rc=0; out=$( cd "$M" && printf '%s' '{"session_id":"'"$S-$1"'","hook_event_name":"Stop"}' \
                   | PATH="$b2:$PATH" bash "$HOOKS/verify-gate.sh" 2>/dev/null ) || rc=$?
    printf '%s/%s' "$rc" "$(printf '%s' "$out" | jq -r '.systemMessage' 2>/dev/null | grep -c "\] NOT verified — could not run: ${4:-NOTHING-EXPECTED}")"
  }
  pkg() { printf '{"scripts":{"test":"jest"},"devDependencies":{"jest":"29"}}\n' > package.json; printf 'export const a = 1;\n' > a.ts; }
  cn_cn_deps()   { pkg; printf '#!/bin/sh\necho "sh: jest: command not found"; exit 1\n'; }
  cn_cn_127()    { : > pyproject.toml; printf 'x = 1\n' > b.py; printf '#!/bin/sh\nexit 127\n'; }
  cn_cn_marker() { : > pyproject.toml; printf 'x = 1\n' > c.py
                   printf '#!/bin/sh\necho "refract-cannot-run: tracked files are modified — commit first"; exit 1\n'; }
  cn_cn_red1()   { pkg; mkdir node_modules; printf '#!/bin/sh\necho "Cannot find module '"'"'./order'"'"' from '"'"'src/order.spec.ts'"'"'"; exit 1\n'; }
  cn_cn_red2()   { pkg; mkdir node_modules; printf '#!/bin/sh\necho "expected exit 0, got 127: sh: gen-types: command not found"; exit 1\n'; }
  cn_cn_red3()   { pkg; mkdir node_modules; printf '#!/bin/sh\necho "  x refuses when there are uncommitted changes"; echo "AssertionError: expected 2"; exit 1\n'; }
  cn_cn_pnp()    { pkg; : > .pnp.cjs; printf '#!/bin/sh\necho "Expected: 2 Received: 3"; exit 1\n'; }
  cn_cn_pytool() { : > pyproject.toml; printf '{"devDependencies":{"prettier":"3"}}\n' > package.json; printf 'x = 1\n' > f.py
                   printf '#!/bin/sh\necho "test_f.py::test_x FAILED"; exit 1\n'; }
  # a project whose package.json declares no dependencies needs nothing installed: its red run is red
  cn_cn_nodetest() { printf '{"scripts":{"test":"node --test"}}\n' > package.json; printf 'export const a = 1;\n' > a.ts
                     printf '#!/bin/sh\necho "not ok 1 - adds"; exit 1\n'; }
  cn_cn_pkgpytest() { printf '{"scripts":{"test":"pytest"}}\n' > package.json; printf 'x = 1\n' > a.py
                      printf '#!/bin/sh\necho "test_a.py::test_x FAILED"; exit 1\n'; }
  wt_ok "$(cnr cn-deps npm a.ts 'dependencies not installed')" "0/1" "node-worktree-without-node-modules-is-not-verified"
  wt_ok "$(cnr cn-nodetest npm a.ts)" "2/0" "dependency-free-node-test-project-red-blocks"
  wt_ok "$(cnr cn-pkgpytest npm a.py)" "2/0" "package-json-running-pytest-with-no-dependencies-red-blocks"
  wt_ok "$(cnr cn-127 pytest b.py '`pytest -q` exited 127')" "0/1" "runner-exit-127-is-not-verified"
  wt_ok "$(cnr cn-marker pytest c.py 'tracked files are modified')" "0/1" "a-refract-cannot-run-line-is-not-verified"
  wt_ok "$(cnr cn-red1 npm a.ts)" "2/0" "red-suite-printing-cannot-find-module-blocks"
  wt_ok "$(cnr cn-red2 npm a.ts)" "2/0" "red-suite-printing-command-not-found-blocks"
  wt_ok "$(cnr cn-red3 npm a.ts)" "2/0" "red-suite-whose-test-names-uncommitted-changes-blocks"
  wt_ok "$(cnr cn-pnp npm a.ts)" "2/0" "red-suite-in-a-yarn-pnp-worktree-blocks"
  wt_ok "$(cnr cn-pytool pytest f.py)" "2/0" "python-project-with-a-tooling-package-json-runs-and-blocks"
  # The same through the REAL gate-check.py (its --json verdict), the worktree's own copy.
  gc_setup() { mkdir -p .claude; cp -R "$REPO_ROOT/templates/repo-baseline/.claude/scripts" .claude/; : > pyproject.toml; printf 'x = 1\n' > "$1"; }
  cn_cn_gc127()    { gc_setup g.py; printf '#!/bin/sh\nexit 127\n'; }
  cn_cn_gcmarker() { gc_setup h.py; printf '#!/bin/sh\necho "refract-cannot-run: tracked files are modified — commit first"; exit 1\n'; }
  cn_cn_gcred()    { gc_setup i.py; printf '#!/bin/sh\necho "Cannot find module x — command not found — uncommitted changes"; echo "test_i.py::test_x FAILED"; exit 1\n'; }
  wt_ok "$(cnr cn-gc127 pytest g.py 'G1: `pytest -q` exited 127')" "0/1" "gate-check-g1-runner-exit-127-is-not-verified"
  wt_ok "$(cnr cn-gcmarker pytest h.py 'G1: tracked files are modified')" "0/1" "gate-check-g1-refract-cannot-run-line-is-not-verified"
  wt_ok "$(cnr cn-gcred pytest i.py)" "2/0" "gate-check-g1-red-suite-blocks-whatever-it-prints"
  # Another blocking gate beside G1 still blocks: gate-check's real --json shape, from a stub.
  cn_cn_g7() { mkdir -p .claude/scripts; printf 'x = 1\n' > e.py
    cat > .claude/scripts/gate-check.py <<'PY'
import json, sys
recs = [{"gate": "G1", "check": "tests", "verdict": "FAIL", "mode": "block", "exit_code": 127, "command": "pytest -q", "output_tail": ""},
        {"gate": "G7", "check": "typecheck", "verdict": "FAIL", "mode": "block", "exit_code": 2, "command": "tsc", "output_tail": "a.ts:1 error"}]
sys.stderr.write("verdict: FAIL — blocking: G1 tests, G7 typecheck (8 shadow check(s) not counted) · evidence x/\n")
print(json.dumps({"verdict": "FAIL", "blocking": ["G1 tests", "G7 typecheck"], "records": recs}, indent=2))
sys.exit(2)
PY
    printf '#!/bin/sh\nexit 0\n'; }
  wt_ok "$(cnr cn-g7 pytest e.py 'G1')" "2/0" "another-blocking-gate-beside-g1-still-blocks"
  # Nit: the session's own checkout runs inside the same budget.
  : > "$M/SLOW"; printf 'x = 1\n' > "$M/slow_session.py"
  rc=0; SECONDS=0
  out=$( cd "$M" && printf '%s' '{"session_id":"'"$S"'-none","hook_event_name":"Stop"}' \
           | CLAUDE_VERIFY_GATE_BUDGET=2 PATH="$bin:$PATH" bash "$HOOKS/verify-gate.sh" 2>/dev/null ) || rc=$?
  wt_ok "$rc/$([ "$SECONDS" -lt 15 ] && echo fast)/$(printf '%s' "$out" | jq -r '.systemMessage' 2>/dev/null | grep -c "this session's checkout) (stopped at the deadline)")" \
    "0/fast/1" "the-sessions-own-checkout-runs-inside-the-budget"
  rm -f "$M/SLOW" "$M/slow_session.py"
  # Nit: no temp directory to run a worktree's gate in → NOT verified, never a silent pass.
  local RO="$work/ro"; mkdir -p "$RO/claude-edit-roots"
  cp "${TMPDIR:-/tmp}/claude-edit-roots/$S-v1" "$RO/claude-edit-roots/$S-v1"; chmod 555 "$RO" "$RO/claude-edit-roots"
  local writable=""; [ ! -w "$RO" ] || { writable=1; echo "SKIP  worktrees/no-temp-directory (this system keeps a folder writable: root, or Windows)"; }
  out=$( cd "$M" && printf '%s' '{"session_id":"'"$S"'-v1","hook_event_name":"Stop"}' \
           | TMPDIR="$RO" PATH="$bin:$PATH" bash "$HOOKS/verify-gate.sh" 2>/dev/null ) || true
  chmod 755 "$RO" "$RO/claude-edit-roots"
  [ -n "$writable" ] || wt_ok "$(printf '%s' "$out" | jq -r '.systemMessage' 2>/dev/null | grep -c "no usable temp directory (TMPDIR) to run the gate in: .*$WTP")" 1 "no-temp-directory-is-reported-not-verified"

  # Nit: session_id is a file name — `../` in it stays inside the hook's own directory.
  ( cd "$M" && printf '%s' '{"session_id":"../esc'"$S"'","tool_input":{"file_path":"'"$WT/app.py"'"}}' \
      | bash "$HOOKS/inject-path-rules.sh" >/dev/null 2>&1 )
  wt_ok "$([ -e "${TMPDIR:-/tmp}/esc$S" ] && echo escaped)" "" "session-id-cannot-climb-out-of-the-hook-directory"
  rm -rf "${TMPDIR:-/tmp}/esc$S"

  # Nit: auto-test runs for a file in an agent's worktree, which lives under `.claude/worktrees/`.
  mkdir -p "$WI/src" && printf 'x = 1\n' > "$WI/src/calc.py" && printf 'def test_x(): pass\n' > "$WI/src/test_calc.py" && : > "$WI/RED"
  : > "$M/.claude/.auto-test"
  out=$( cd "$M" && printf '%s' '{"tool_input":{"file_path":"'"$WI/src/calc.py"'"}}' | PATH="$bin:$PATH" bash "$HOOKS/auto-test.sh" 2>/dev/null )
  wt_ok "$(printf '%s' "$out" | grep -c '^auto-test: failures in src/test_calc.py')" 1 "auto-test-runs-in-a-worktree-under-dot-claude"
  rm -f "$M/.claude/.auto-test"

  # R4: without _edit-root.sh the edit hooks fail loud (exit 1, stderr names it), and verify-gate
  # says the worktrees were not gated.
  local NH="$work/hooks-no-helper"; mkdir -p "$NH"
  for h in inject-path-rules inject-blast-radius module-boundaries verify-gate; do cp "$HOOKS/$h.sh" "$NH/"; done
  for h in inject-path-rules inject-blast-radius module-boundaries; do
    rc=0; err=$( cd "$M" && printf '%s' '{"session_id":"'"$S"'-nh","tool_input":{"file_path":"'"$WT/app.py"'","content":"x"}}' \
                   | bash "$NH/$h.sh" 2>&1 >/dev/null ) || rc=$?
    wt_ok "$rc/$(printf '%s' "$err" | grep -c '_edit-root.sh is missing')" "1/1" "$h-fails-loud-without-the-helper"
  done
  out=$( cd "$M" && printf '%s' '{"session_id":"'"$S"'-v1","hook_event_name":"Stop"}' | bash "$NH/verify-gate.sh" 2>/dev/null )
  wt_ok "$(printf '%s' "$out" | grep -c '_edit-root.sh is missing')" 1 "verify-gate-says-worktrees-were-not-gated-without-the-helper"

  ( cd "$M" && for w in "$WT" "$WI" "$WS" "$work"/elsewhere/cn-*; do git worktree remove --force "$w"; done ) >/dev/null 2>&1
  rm -rf "$work" "${TMPDIR:-/tmp}/claude-edit-roots/$S"-* "${TMPDIR:-/tmp}/claude-pathrules/$S"-* \
    "${TMPDIR:-/tmp}/claude-blastradius/$S"-* "${TMPDIR:-/tmp}/claude-edit-roots/"*"esc$S" "${TMPDIR:-/tmp}/claude-pathrules/"*"esc$S"
}
part run_worktrees

# ---- card-record-gate: the PR and the review-list move wait for a whole run record -------------
# A real card built by tests/requirements-check/cards.py (main checkout, the card in its worktree,
# Claude Code's transcripts for session s-0001, every reviewer stamped by the real persist-review),
# under the repo's ignored tmp/ — the check refuses a config root under a temp directory. The hook
# runs from the main checkout as Claude Code runs it. Asserted: a whole record opens the PR and
# moves the card; the same stamps from another session are refused, and so is a CLAUDE_CONFIG_DIR
# pointing at the real transcripts when the hook input names none (the environment is not read); a
# missing run.json blocks the PR, the MCP move by list id and by status name, and the Trello REST
# move (query and /idList endpoint, card id and short link from the brief's `card-id:` line), while a
# move to another list passes; every PR shape is gated (a variable --head, `cd X ||` with no --head,
# `gh pr new`, the GitHub MCP create tool) and a head no brief names passes; a move is matched by the
# card's own id, never by the list name another brief's header mentions; a refusal for another
# session's stamps names the card's own session; a check older than record 8 blocks as stale; the
# opt-out flag lets it through.
# The gate runs every check the close needs, not only the run record: the list (the project's
# closureCheck, else requirements-check.py on the record folder's list), the task file's close
# (task-file.py check --stage=close), and gate-check's FAILs (a block-mode FAIL recorded for the card's
# HEAD, or G0 in any mode), all inside one budget, REFRACT_CARD_GATE_TIMEOUT, whose end refuses. A PR's body (or
# --body-file) never makes a PR a card's (a release PR lists cards, a fix links the card it follows up):
# only the branch or a title prefix does, and one naming a card no record folder holds is refused; a PR
# that names no card passes. A card merged into the base, or checked out in no worktree, is not checked.
# Every way of opening a PR is gated: gh by path, escaped, wrapped, through a variable, `pr --repo x
# create`, `gh api …/pulls` with fields or POST, GraphQL createPullRequest, curl to the REST endpoint.
run_card_gate() {
  command -v python3 >/dev/null 2>&1 || { echo "SKIP  card-record-gate (needs python3)"; return 0; }
  local W="$REPO_ROOT/tmp/card-gate-$$" C TP rc err
  rm -rf "$W"; mkdir -p "$W"
  cg_ok() { if [ "$1" = "$2" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  card-record-gate/$3 — expected $2, got $1"; sed 's/^/        /' "$W/err" 2>/dev/null | head -4; fi; }
  if ! python3 - "$REPO_ROOT" "$W" >/dev/null 2>"$W/build.err" <<'PY'
import os, shutil, sys
sys.path.insert(0, os.path.join(sys.argv[1], "tests", "requirements-check"))
import cards
c = cards.Card(os.path.join(sys.argv[2], "card")).build()
shutil.copytree(c.rec, os.path.join(c.main, "ops-local", "refine", "ABC-1"))
# the card's task file, closed (task-file.md), committed after the review as /task does
os.makedirs(os.path.join(c.wt, "ai", "tasks"))
open(os.path.join(c.wt, "ai", "tasks", "ABC-1.md"), "w").write(
    "# ABC-1 — refund\n\nSize: small\nState: done\nPlanned: 2026-12-20 from %s\n\n## Asked\n"
    "The server refuses an unpaid cancel.\n\n## Steps\n1. [x] refuse it on the server — check: `npm test` — done "
    "2026-12-20 10:00 · %s · the regression test passes\n\n## What happened\nDone: 2026-12-20\n"
    "For the user: an unpaid order cannot be cancelled.\nDiffers from the plan: nothing.\nRules: none.\n\n"
    "## What we learned\nNone.\n" % (c.fork[:10], c.code[:10]))
c.commit("the task file")
PY
  then echo "SKIP  card-record-gate (card build failed: $(tail -1 "$W/build.err"))"; rm -rf "$W"; return 0; fi
  C="$W/card"; TP="$C/claude/projects/-card/s-0001.jsonl"
  # the brief header /task writes: the tracker's card id and short link, the build session, the list
  python3 - "$C/main/ops-local/refine/ABC-1/brief.md" <<'PY'
import sys
p = sys.argv[1]; s = open(p).read().split("\n")
s[1:1] = ["card-id: 5f1a2b3c4d5e · AbCd1234", "session: s-0001", "card list: Testing (moved here at review)"]
open(p, "w").write("\n".join(s))
PY
  # limited <seconds> <command…>: at the limit the command and every child it started are stopped; 0 = no limit
  limited() {
    perl -e 'my $t = shift; setpgrp(0, 0); my $p = fork; if (!$p) { exec @ARGV or exit 127 }
             $SIG{ALRM} = sub { kill "KILL", -$$ }; alarm $t; waitpid $p, 0;
             exit($? & 127 ? 128 + ($? & 127) : $? >> 8)' "$@"
  }
  gate() {  # tool · session · transcript · cwd · tool_input JSON [env…] → exit status
    local rc=0 pl
    pl=$(printf '%s' "$5" | python3 -c 'import json,sys; print(json.dumps({"tool_name":sys.argv[1],"session_id":sys.argv[2],"transcript_path":sys.argv[3],"cwd":sys.argv[4],"tool_input":json.load(sys.stdin)}))' \
           "$1" "$2" "$3" "$4"); shift 5
    ( cd "$C/main" && limited "${LIMIT:-0}" env "$@" bash "$HOOKS/card-record-gate.sh" <<<"$pl" >/dev/null 2>"$W/err" ) || rc=$?
    printf '%s' "$rc"
  }
  PR='{"command":"gh pr create --base main --fill"}'
  cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" "$PR")" 0 "whole-record-opens-the-pr"
  # the gate runs the list and the task file's close too, not only the run record
  TF="$C/wt/ai/tasks/ABC-1.md"; cp "$TF" "$W/tf.md"; sed -i.bak 's/^State: done/State: building/' "$TF"
  rc=$(gate Bash s-0001 "$TP" "$C/wt" "$PR")
  cg_ok "$rc/$(grep -q 'task file does not close' "$W/err" && echo named)" "2/named" "a-task-file-that-does-not-close-blocks-the-pr"
  cp "$W/tf.md" "$TF"; mv "$TF" "$W/tf.md"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" "$PR")" 2 "no-task-file-blocks-the-pr"
  mv "$W/tf.md" "$TF"; RQ="$C/main/ops-local/refine/ABC-1/requirements.md"; cp "$RQ" "$W/rq.md"
  printf '%s\n' "- R2 · § 1 · the partial refund · not built" >> "$RQ"
  rc=$(gate Bash s-0001 "$TP" "$C/wt" "$PR")
  cg_ok "$rc/$(grep -q 'OPEN R2' "$W/err" && echo named)" "2/named" "an-open-requirement-line-blocks-the-pr"
  cp "$W/rq.md" "$RQ"
  python3 - "$C/main/.claude/task-flow.json" "$W" <<'PY'
import json, sys
f = json.load(open(sys.argv[1])); f["closureCheck"] = "test -f %s/closure-ok || { echo closure says no for <key>; exit 1; }" % sys.argv[2]
json.dump(f, open(sys.argv[1], "w"))
PY
  rc=$(gate Bash s-0001 "$TP" "$C/wt" "$PR")
  cg_ok "$rc/$(grep -q 'closure says no for ABC-1' "$W/err" && echo named)" "2/named" "the-projects-closure-check-failing-blocks-the-pr"
  : > "$W/closure-ok"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" "$PR")" 0 "the-projects-closure-check-passing-opens-the-pr"
  # run in the main checkout, it can still read the card's branch: <worktree> is where that branch is
  python3 - "$C/main/.claude/task-flow.json" <<'PY'
import json, sys
f = json.load(open(sys.argv[1])); f["closureCheck"] = "test -f <worktree>/ai/tasks/<key>.md && ! test -f ai/tasks/<key>.md"; json.dump(f, open(sys.argv[1], "w"))
PY
  cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" "$PR")" 0 "a-closure-check-is-told-the-cards-worktree"
  printf '#!/bin/sh\nsleep 30\n' > "$W/slow.sh"
  python3 - "$C/main/.claude/task-flow.json" "$W" <<'PY'
import json, sys
f = json.load(open(sys.argv[1])); f["closureCheck"] = "sh %s/slow.sh <key>" % sys.argv[2]; json.dump(f, open(sys.argv[1], "w"))
PY
  rc=$(gate Bash s-0001 "$TP" "$C/wt" "$PR" REFRACT_CARD_GATE_TIMEOUT=2)
  cg_ok "$rc/$(grep -q 'did not finish in 2s' "$W/err" && echo named)" "2/named" "a-closure-check-past-its-time-blocks-and-says-so"
  # ONE BUDGET, AND RUNNING OUT REFUSES: a G0 check still running at the deadline is killed and refuses
  # (it used to read as no FAIL, and pass); the checks share the budget instead of each getting it.
  python3 - "$C/main/.claude/task-flow.json" <<'PY'
import json, sys
f = json.load(open(sys.argv[1])); f.pop("closureCheck"); json.dump(f, open(sys.argv[1], "w"))
PY
  GC="$C/main/.claude/scripts/gate-check.py"; cp "$GC" "$W/gc.py"
  printf 'import time\ntime.sleep(30)\n' > "$GC"
  SECONDS=0; rc=$(gate Bash s-0001 "$TP" "$C/wt" "$PR" REFRACT_CARD_GATE_TIMEOUT=10 2>/dev/null)
  cg_ok "$rc/$(grep -q 'gate-check G0 .*did not finish in 10s' "$W/err" && echo named)/$([ "$SECONDS" -lt 25 ] && echo fast)" \
    "2/named/fast" "a-g0-check-past-the-budget-refuses"
  printf 'import time\ntime.sleep(4)\n' > "$GC"
  printf 'sleep 4\n' > "$W/slow4.sh"
  python3 - "$C/main/.claude/task-flow.json" "$W" <<'PY'
import json, sys
f = json.load(open(sys.argv[1])); f["closureCheck"] = "sh %s/slow4.sh <key>" % sys.argv[2]; json.dump(f, open(sys.argv[1], "w"))
PY
  cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" "$PR" REFRACT_CARD_GATE_TIMEOUT=6)" 2 "the-checks-share-one-budget"
  cp "$W/gc.py" "$GC"
  # the wiring's timeout sits above the budget's ceiling, so the hook answers before Claude Code kills it
  cg_ok "$(python3 - "$REPO_ROOT/templates/repo-baseline/.claude/settings.json" "$REPO_ROOT/templates/repo-baseline/.claude/scripts/card-record-gate.py" <<'PY'
import json, re, sys
s = json.load(open(sys.argv[1]))
t = sorted({h.get("timeout") for g in s["hooks"]["PreToolUse"] for h in g["hooks"] if "card-record-gate" in h["command"]})
cap = re.search(r"REFRACT_CARD_GATE_TIMEOUT\"\) or (\d+)\), 1\), (\d+)\)", open(sys.argv[2]).read())
print("ok" if t and None not in t and cap and int(cap.group(2)) + 5 < min(t) else "timeouts %s, cap %s" % (t, cap and cap.groups()))
PY
)" ok "wiring-timeout-sits-above-the-budget"
  python3 - "$C/main/.claude/task-flow.json" <<'PY'
import json, sys
f = json.load(open(sys.argv[1])); f.pop("closureCheck"); json.dump(f, open(sys.argv[1], "w"))
PY
  # gate-check: a FAIL recorded for the card's HEAD (a block-mode check, or G0 in any mode) stops the PR
  EV="$C/wt/.claude/evidence/$(git -C "$C/wt" rev-parse HEAD)"; mkdir -p "$EV"
  printf '{"gate":"G1","check":"acceptance","verdict":"FAIL","mode":"shadow","reason":"shadow only"}\n' > "$EV/G1-acceptance.json"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" "$PR")" 0 "a-shadow-mode-fail-does-not-stop-the-pr"
  printf '{"gate":"G0","check":"acceptance-lock","verdict":"FAIL","mode":"shadow","reason":"2 locked file(s) differ"}\n' > "$EV/G0-acceptance-lock.json"
  rc=$(gate Bash s-0001 "$TP" "$C/wt" "$PR")
  cg_ok "$rc/$(grep -q 'G0 acceptance-lock FAIL' "$W/err" && echo named)" "2/named" "a-g0-fail-stops-the-pr-in-any-mode"
  rm -f "$EV/G0-acceptance-lock.json"
  printf '{"gate":"G1","check":"tests","verdict":"FAIL","mode":"block","reason":"2 failing"}\n' > "$EV/G1-tests.json"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" "$PR")" 2 "a-block-mode-gate-check-fail-stops-the-pr"
  mv "$EV/G1-tests.json" "$W/G1-tests.json"; rm -f "$EV/G1-acceptance.json"
  # a card with no folder: only the branch or a title prefix makes a PR a card's, never its body — a
  # release PR lists cards, a fix links the card it follows up
  cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" '{"command":"gh pr create --base main --head docs/readme --title \"Refund\" --body \"Follow-up to https://trello.com/c/Zz9Yx8Wv\""}')" 0 "pr-body-naming-a-card-does-not-make-a-card-pr"
  printf 'Release 1.4\n\n- https://trello.com/c/Zz9Yx8Wv/12-refund\n- https://trello.com/c/Qq1Ww2Ee\n' > "$C/wt/pr-body.md"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" '{"command":"gh pr create --base main --head release/1.4 --title \"Release 1.4\" --body-file pr-body.md"}')" 0 "release-pr-listing-several-cards-passes"
  cg_ok "$(gate mcp__github__create_pull_request s-0001 "$TP" "$C/main" '{"owner":"o","repo":"r","head":"docs/readme","base":"main","title":"x","body":"trello.com/c/Zz9Yx8Wv"}')" 0 "mcp-pr-body-naming-a-card-does-not-make-a-card-pr"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" '{"command":"gh pr create --base main --head docs/readme --title \"[trello:Zz9Yx8Wv] Refund\""}')" 2 "title-prefix-naming-a-card-with-no-folder-is-refused"
  cg_ok "$(gate mcp__github__create_pull_request s-0001 "$TP" "$C/main" '{"owner":"o","repo":"r","head":"docs/readme","base":"main","title":"trello:Zz9Yx8Wv: refund","body":""}')" 2 "mcp-title-prefix-naming-a-card-with-no-folder-is-refused"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" '{"command":"gh pr create --base main --head docs/readme --title \"docs: the README install steps\" --body \"No card; UTF-8 and ISO-8601 are not keys.\""}')" 0 "docs-pr-naming-no-card-passes"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" '{"command":"gh pr create --base main --head docs/readme --body \"https://trello.com/c/AbCd1234\""}')" 0 "pr-body-naming-a-card-whose-folder-holds-is-checked-and-passes"
  python3 - "$C/main/.claude/task-flow.json" <<'PY'
import json, sys
f = json.load(open(sys.argv[1])); f["provider"] = "jira"; json.dump(f, open(sys.argv[1], "w"))
PY
  cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" '{"command":"gh pr create --base main --head feat/PAY-77-refund --fill"}')" 2 "branch-naming-a-jira-key-with-no-folder-is-refused"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" '{"command":"gh pr create --base main --head docs/readme --title \"PAY-77: refund\""}')" 2 "title-prefix-key-with-no-folder-is-refused"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" '{"command":"gh pr create --base main --head docs/readme --title \"feat(PAY-77): refund\""}')" 2 "title-scope-key-with-no-folder-is-refused"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" '{"command":"gh pr create --base main --head docs/readme --title \"Handle UTF-8 and ISO-8601 in exports\" --body \"Follow-up to PAY-9. Ships PAY-1, PAY-2.\""}')" 0 "keys-outside-the-title-prefix-are-not-read"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" '{"command":"gh pr create --base main --head release/1.4 --title \"Release 1.4\" --body \"PAY-1 PAY-2 https://x.atlassian.net/browse/PAY-3\""}')" 0 "jira-release-pr-listing-several-keys-passes"
  python3 - "$C/main/.claude/task-flow.json" <<'PY'
import json, sys
f = json.load(open(sys.argv[1])); f.pop("provider"); json.dump(f, open(sys.argv[1], "w"))
PY
  cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" '{"command":"gh pr create --base main --head feat/PAY-77-refund --fill"}')" 0 "a-bare-key-is-no-card-without-a-provider-that-uses-keys"
  python3 - "$C/main/.claude/task-flow.json" <<'PY'
import json, sys
f = json.load(open(sys.argv[1])); f["provider"] = "github"; json.dump(f, open(sys.argv[1], "w"))
PY
  cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" '{"command":"gh pr create --base main --head fix/login --title \"#8817: the login redirect\" --body \"Fixes #8817, see #9931.\""}')" 0 "github-hash-references-are-not-cards"
  python3 - "$C/main/.claude/task-flow.json" <<'PY'
import json, sys
f = json.load(open(sys.argv[1])); f.pop("provider"); json.dump(f, open(sys.argv[1], "w"))
PY
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" '{"command":"cd '"$C/wt"' && gh pr create --fill"}')" 0 "pr-from-the-main-checkout-via-cd"
  : > "$C/claude/projects/-card/s-0002.jsonl"
  rc=$(gate Bash s-0002 "$C/claude/projects/-card/s-0002.jsonl" "$C/wt" "$PR")
  cg_ok "$rc/$(grep -q 'not in this one (s-0002)' "$W/err" && echo named)/$(grep -q 'claude --resume s-0001' "$W/err" && echo own)" \
    "2/named/own" "stamps-from-another-session-are-refused-naming-the-cards-session"
  cg_ok "$(grep -q 'claude attach s-0001' "$W/err" && echo attach)" "attach" "the-refusal-names-claude-attach-for-a-short-session-id"
  mkdir -p "$W/home"
  cg_ok "$(gate Bash s-0001 "" "$C/wt" "$PR" CLAUDE_CONFIG_DIR="$C/claude" HOME="$W/home")" 2 "claude-config-dir-from-the-environment-is-not-read"
  # the flow names the review list: by id (Trello) and by name (status-based trackers)
  python3 - "$C/main/.claude/task-flow.json" <<'PY'
import json, sys
f = json.load(open(sys.argv[1])); f.update(review="Testing", reviewListId="L0review"); json.dump(f, open(sys.argv[1], "w"))
PY
  cg_ok "$(gate mcp__trello__update_card s-0001 "$TP" "$C/main" '{"cardId":"ABC-1","idList":"L0review"}')" 0 "whole-record-moves-the-card"
  mv "$W/G1-tests.json" "$EV/G1-tests.json"
  cg_ok "$(gate mcp__trello__update_card s-0001 "$TP" "$C/main" '{"cardId":"ABC-1","idList":"L0review"}')" 2 "a-gate-check-fail-stops-the-review-move"
  rm -f "$EV/G1-tests.json"
  mv "$C/main/ops-local/refine/ABC-1/run.json" "$W/run.json"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" "$PR")" 2 "no-run-record-blocks-the-pr"
  cg_ok "$(gate mcp__trello__update_card s-0001 "$TP" "$C/main" '{"cardId":"ABC-1","idList":"L0review"}')" 2 "no-run-record-blocks-the-mcp-move-by-list-id"
  cg_ok "$(gate mcp__clickup__update_task s-0001 "$TP" "$C/main" '{"task_id":"ABC-1","status":"testing"}')" 2 "no-run-record-blocks-the-mcp-move-by-status-name"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" '{"command":"curl -s -X PUT \"https://api.trello.com/1/cards/5f1a2b3c4d5e?idList=L0review&key=$K&token=$T\""}')" 2 "no-run-record-blocks-the-trello-rest-move"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" '{"command":"curl -s -X PUT \"https://api.trello.com/1/cards/AbCd1234/idList?value=L0review&key=$K\""}')" 2 "no-run-record-blocks-the-rest-idlist-endpoint-by-short-link"
  # every PR-opening shape is gated: a variable --head, no --head after `cd X ||`, gh pr new, the GitHub MCP
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" '{"command":"cd '"$C/wt"' && B=feat/refund; gh pr create --base main --head $B"}')" 2 "pr-with-a-variable-head-is-gated"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" '{"command":"cd '"$C/wt"' || exit 1; gh pr create --base main --fill"}')" 2 "pr-after-a-guard-cd-with-no-head-is-gated"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" '{"command":"gh pr new --base main --fill"}')" 2 "gh-pr-new-is-gated"
  cg_ok "$(gate mcp__github__create_pull_request s-0001 "$TP" "$C/main" '{"owner":"o","repo":"r","head":"feat/refund","base":"main","title":"x"}')" 2 "github-mcp-create-pull-request-is-gated"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" '{"command":"gh pr create --base main --head docs/readme"}')" 0 "pr-whose-literal-head-is-no-card-passes"
  # the owner's own PR idioms: a `cd` that is not first, `--head $b` from an assignment, a cd through
  # a variable; and a branch the gate cannot read while a card is checked out
  B6='export PATH="/opt/homebrew/bin:$PATH"; cd '"$C/wt"' || exit 1; b=feat/refund; git push -q -u origin $b; gh pr create --base main --head $b'
  B7='b=feat/refund \&\& git -C '"$C/wt"' push -q \&\& gh pr create --base main --head $b'
  B8='WT='"$C/wt"'; cd "$WT" \&\& gh pr create --base main --fill'
  BU='cd "$CARD_WT" \&\& gh pr create --base main --fill'
  # a head that is partly literal is a pattern; a known variable with ${v%%…} resolves; `cd` into no repo
  SM='S=$(date +%H%M%S); git worktree add -q -b "merge/main-into-staging-$S" /x origin/staging; gh pr create --base staging --head "merge/main-into-staging-$S"'
  SR='rest=feat/x:y; gh pr create --base main --head ${rest%%:*}'
  SP='X=$(date +%s); gh pr create --base main --head "feat/ref$X"'
  SG='cd /tmp \&\& gh -R o/r pr create --base main --head feat/refund'
  # a shipped card keeps its brief and loses its worktree: it is no candidate for a head pattern
  mkdir -p "$C/main/ops-local/refine/OLD-1" && printf '# OLD-1\nbranch: fix/old-merged-card\n' > "$C/main/ops-local/refine/OLD-1/brief.md"
  SF='gh pr create --base main --head "fix/$(cat slug.txt)"'
  # a card merged into the base but still checked out, and one with no worktree: neither is in progress
  git -C "$C/main" worktree add -q -b fix/merged-card "$W/merged" origin/main >/dev/null 2>&1
  mkdir -p "$C/main/ops-local/refine/MRG-1" && printf '# MRG-1\nbranch: fix/merged-card\n' > "$C/main/ops-local/refine/MRG-1/brief.md"
  SC='gh pr create --base main --head "feat/$(cat slug.txt)"'
  # the head as the shell reads it: concatenated quotes, a backslash
  SQ='gh pr create --base main --head "f""eat/refund"'
  SB='gh pr create --base main --head feat/ref\und'
  # <TAB> and <NL> stand for a tab and a newline, which the shape table below cannot hold
  bj() { printf '%s' "$1" | python3 -c 'import json,sys; print(json.dumps({"command": sys.stdin.read().replace("\\&", "&").replace("<TAB>", "\t").replace("<NL>", "\n")}))'; }
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" "$(bj "$B6")")" 2 "pr-after-export-and-a-guard-cd-with-a-head-variable-is-gated"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" "$(bj "$B7")")" 2 "pr-with-a-head-variable-and-git-C-is-gated"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" "$(bj "$B8")")" 2 "pr-after-a-cd-through-a-variable-is-gated"
  rc=$(gate Bash s-0001 "$TP" "$C/main" "$(bj "$BU")")
  cg_ok "$rc/$(grep -q 'Name the branch literally' "$W/err" && echo named)" "2/named" "pr-whose-branch-cannot-be-read-is-refused-while-a-card-fails"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" "$(bj "$SM")")" 0 "merge-branch-pr-with-a-timestamp-head-passes-beside-a-failing-card"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" "$(bj "$SR")")" 0 "pr-head-from-a-trimmed-known-variable-that-is-no-card-passes"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" "$(bj "$SP")")" 2 "pr-head-pattern-matching-a-failing-card-is-gated"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" "$(bj "$SG")")" 2 "pr-from-a-directory-that-is-no-repo-with-gh-R-is-gated"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" "$(bj "$SF")")" 0 "head-pattern-matching-only-a-shipped-card-passes"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" '{"command":"gh pr create --base main --head fix/merged-card --fill"}')" 0 "pr-for-a-card-merged-into-the-base-is-not-checked"
  cg_ok "$(gate Bash s-0001 "$TP" "$W/merged" '{"command":"gh pr create --base main --fill"}')" 0 "pr-from-a-merged-cards-worktree-is-not-checked"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" '{"command":"gh pr create --base main --head fix/old-merged-card --fill"}')" 0 "pr-for-a-card-with-no-worktree-is-not-checked"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" "$(bj "$SC")")" 2 "head-pattern-matching-a-checked-out-unfinished-card-is-gated"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" "$(bj "$SQ")")" 2 "head-in-concatenated-quotes-is-read-as-the-shell-reads-it"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" "$(bj "$SB")")" 2 "head-with-a-backslash-is-read-as-the-shell-reads-it"
  # …and every way around the literal `gh pr create`: a path, an escape, a wrapper, a variable, a flag
  # before `create`, the REST and GraphQL APIs, curl. An API call that names no head cannot be read.
  BY_PATH='/opt/homebrew/bin/gh pr create --base main --head feat/refund'
  BY_ESC='\gh pr create --base main --head feat/refund'
  BY_WRAP='bash -c "cd '"$C/wt"' \&\& gh pr create --base main --fill"'
  BY_VAR='GH=gh; $GH pr create --base main --head feat/refund'
  BY_REPO='gh pr --repo o/r create --base main --head feat/refund'
  BY_API='gh api repos/o/r/pulls -f title=x -f head=feat/refund -f base=main'
  BY_APIX='gh api -X POST repos/{owner}/{repo}/pulls --input body.json'
  BY_GQL='gh api graphql -f query='"'"'mutation { createPullRequest(input: {repositoryId: \"R\", baseRefName: \"main\", headRefName: \"feat/refund\", title: \"x\"}) { pullRequest { url } } }'"'"
  BY_CURL='curl -s -X POST -H "Authorization: token $T" https://api.github.com/repos/o/r/pulls -d '"'"'{"head":"feat/refund","base":"main","title":"x"}'"'"
  # any whitespace, a line continuation, quoted or escaped words, a field with its value attached
  BY_TAB1='gh pr<TAB>create --base main --head feat/refund'
  BY_TAB2='gh<TAB>pr create --base main --head feat/refund'
  BY_CONT1='gh pr \<NL>create --base main --head feat/refund'
  BY_CONT2='gh \<NL>--repo o/r pr create --head feat/refund'
  BY_QSUB1='gh pr "create" --base main --head feat/refund'
  BY_QSUB2='gh "pr" create --base main --head feat/refund'
  BY_QSUB3="gh 'pr' 'create' --base main --head feat/refund"
  BY_ESCSUB='gh pr cr\eate --base main --head feat/refund'
  BY_APIF='gh api repos/o/r/pulls -fhead=feat/refund -fbase=main -ftitle=x'
  # a --head the shell reads but the raw text splits: the branch cannot be read, every live card holds
  BY_HCONT='gh pr create --base main --head \<NL>feat/refund'
  BY_HTAB='gh pr create --base main --head<TAB>feat/refund'
  BY_HQUOTED='gh pr create --base main "--head" feat/refund'
  BY_HESC='gh pr create --base main --he\ad feat/refund'
  # gh behind an ordinary wrapper, by name or by path
  BY_TIMEOUT='timeout 120 gh pr create --base main --head feat/refund'
  BY_GTIMEOUT='gtimeout -k 5 2m gh pr create --base main --head feat/refund'
  BY_STDBUF='stdbuf -oL gh pr create --base main --head feat/refund'
  BY_ENVPATH='/usr/bin/env gh pr create --base main --head feat/refund'
  BY_SUDOENV='sudo /usr/bin/env gh pr create --base main --head feat/refund'
  BY_IF='if gh pr create --base main --head feat/refund; then echo ok; fi'
  BY_OPRUN='op run --env-file=.env -- gh pr create --base main --head feat/refund'
  bypasses() {  # expected exit · name prefix · name suffix · [the shapes to run; all when none]
    local want=$1 pre=$2 suf=$3 n c; shift 3
    while IFS=$'\t' read -r n c; do
      [ "$#" -eq 0 ] || case " $* " in *" $n "*) ;; *) continue ;; esac
      cg_ok "$(gate Bash s-0001 "$TP" "$C/main" "$(bj "$c")")" "$want" "$pre-$n$suf"
    done <<BYPASSES
by-path	$BY_PATH
by-esc	$BY_ESC
by-wrap	$BY_WRAP
by-var	$BY_VAR
by-repo	$BY_REPO
by-api	$BY_API
by-apix	$BY_APIX
by-gql	$BY_GQL
by-curl	$BY_CURL
by-tab-before-create	$BY_TAB1
by-tab-before-pr	$BY_TAB2
by-continuation-before-create	$BY_CONT1
by-continuation-before-repo	$BY_CONT2
by-quoted-create	$BY_QSUB1
by-quoted-pr	$BY_QSUB2
by-single-quoted-words	$BY_QSUB3
by-escaped-create	$BY_ESCSUB
by-api-attached-fields	$BY_APIF
by-head-after-a-continuation	$BY_HCONT
by-head-after-a-tab	$BY_HTAB
by-quoted-head-flag	$BY_HQUOTED
by-escaped-head-flag	$BY_HESC
by-timeout	$BY_TIMEOUT
by-gtimeout-with-flags	$BY_GTIMEOUT
by-stdbuf	$BY_STDBUF
by-env-path	$BY_ENVPATH
by-sudo-env-path	$BY_SUDOENV
by-if-condition	$BY_IF
by-op-run	$BY_OPRUN
BYPASSES
  }
  bypasses 2 pr-opened -is-gated
  # …while gh is a command only where a command can start: named in a message, an echo or a grep
  # pattern it is text, and ordinary work in the card's worktree is never held while the card is built
  NOT_A_PR_1='git commit -m "docs: run gh pr create after the push"'
  NOT_A_PR_2="git commit -m 'docs: run gh pr create after the push'"
  NOT_A_PR_3='git commit -m "$(cat <<'"'"'EOF'"'"'<NL>docs: the release steps<NL><NL>then gh pr create --fill<NL>EOF<NL>)"'
  NOT_A_PR_4='echo "next: gh pr create"'
  NOT_A_PR_5='grep -rn "gh pr create" docs/'
  NOT_A_PR_6='git commit -m "docs: wrap it as timeout 120 gh pr create"'
  n=0
  for c in "$NOT_A_PR_1" "$NOT_A_PR_2" "$NOT_A_PR_3" "$NOT_A_PR_4" "$NOT_A_PR_5" "$NOT_A_PR_6"; do
    n=$((n+1)); cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" "$(bj "$c")")" 0 "gh-named-as-text-is-no-pr-$n"
  done
  # a heredoc is text when what reads it is no shell; a shell reading it, or a call inside it, is not
  for c in 'tee notes.md <<EOF<NL>gh pr create --fill<NL>EOF' 'cat > notes.md <<EOF<NL>gh pr create --fill<NL>EOF' \
           "python3 - <<'EOF'<NL>s = \"\"\"<NL>gh pr create --fill<NL>and (\`gh pr create\`)\"\"\"<NL>EOF" \
           "node - <<'EOF'<NL>// (gh pr create) opens it<NL>EOF"; do
    n=$((n+1)); cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" "$(bj "$c")")" 0 "gh-named-as-text-is-no-pr-$n"
  done
  for c in 'bash <<EOF<NL>gh pr create --fill<NL>EOF' 'cat <<EOF | sh<NL>gh pr create --fill<NL>EOF' \
           "python3 - <<'EOF'<NL>import os<NL>os.system(\"gh pr create --fill\")<NL>EOF" \
           "node - <<'EOF'<NL>execSync('gh pr create --fill')<NL>EOF"; do
    n=$((n+1)); cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" "$(bj "$c")")" 2 "a-heredoc-that-runs-gh-is-gated-$n"
  done
  # QUICK ON AN ORDINARY COMMAND: a long text, or wrappers one after another, is read in one pass.
  # Over 20 s the hook is stopped, and the case fails; it takes well under a second on a quiet machine.
  local LIMIT=20
  while IFS=$'\t' read -r n c; do
    c=$(python3 -c 'import json,sys; print(json.dumps({"command": eval(sys.argv[1])}))' "$c")
    cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" "$c")" 0 "quick-on-$n"
  done <<'SLOW'
a-long-message	"git commit -F - <<'EOF'\n" + "print the list, then create it, as the page says\n" * 1200 + "EOF"
a-long-file	"cat > notes.md <<'EOF'\n" + "print the list, then create it, as the page says\n" * 1200 + "EOF"
wrappers-with-flags	"env -i xargs -n 1 " * 300 + "ls prs create"
op-run-again-and-again	"op run " * 300 + "ls prs create"
timeouts	"timeout -k 5 5 " * 300 + "ls prs create"
graphql-again-and-again	"gh graphql pulls " * 1200
SLOW
  cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" "$(bj "$(printf 'env -i xargs -n 1 %.0s' {1..60})gh pr create --fill")")" 2 "a-pr-behind-many-wrappers-is-still-gated"
  LIMIT=0
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" '{"command":"gh api repos/o/r/pulls --jq .[].number"}')" 0 "gh-api-listing-pulls-passes"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" '{"command":"gh api repos/o/r/pulls/12/comments -f body=thanks"}')" 0 "gh-api-commenting-on-a-pull-passes"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" '{"command":"gh api --method GET repos/o/r/pulls -f state=open"}')" 0 "gh-api-get-with-fields-passes"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" '{"command":"gh api -X POST repos/o/r/pulls -f head=docs/readme -f base=main -f title=x"}')" 0 "gh-api-pr-whose-head-is-no-card-passes"
  # a move is matched by the card's own id only: a card with no folder moved by list name passes, though
  # ABC-1's header names that list
  cg_ok "$(gate mcp__clickup__update_task s-0001 "$TP" "$C/main" '{"task_id":"ZZZ-9","status":"Testing"}')" 0 "move-of-a-card-with-no-folder-passes"
  cg_ok "$(gate mcp__trello__update_card s-0001 "$TP" "$C/main" '{"cardId":"ABC-1","idList":"L0other"}')" 0 "move-to-another-list-passes"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" '{"command":"gh pr create --base main --fill"}')" 0 "pr-for-a-branch-that-is-no-card-passes"
  : > "$C/main/.claude/.no-card-record-gate"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/wt" "$PR")" 0 "opt-out-flag-lets-it-through"
  rm -f "$C/main/.claude/.no-card-record-gate"; mv "$W/run.json" "$C/main/ops-local/refine/ABC-1/run.json"
  # the honest twins: the same shapes on a whole record pass
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" "$(bj "$B6")")" 0 "honest-pr-after-export-and-a-guard-cd-passes"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" "$(bj "$B7")")" 0 "honest-pr-with-a-head-variable-passes"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" "$(bj "$B8")")" 0 "honest-pr-after-a-cd-through-a-variable-passes"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" "$(bj "$BU")")" 0 "honest-pr-whose-branch-cannot-be-read-passes-when-every-card-holds"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" "$(bj "$SP")")" 0 "honest-pr-head-pattern-matching-a-whole-card-passes"
  cg_ok "$(gate Bash s-0001 "$TP" "$C/main" "$(bj "$SG")")" 0 "honest-pr-from-a-directory-that-is-no-repo-passes"
  bypasses 0 honest-pr-opened -passes by-path by-wrap by-api by-gql by-curl by-tab-before-create by-continuation-before-repo \
    by-single-quoted-words by-escaped-create by-api-attached-fields by-head-after-a-tab by-quoted-head-flag \
    by-timeout by-env-path by-if-condition
  cp "$C/main/.claude/scripts/requirements-check.py" "$W/rc.py"
  printf 'import sys\nprint("requirements-check record 7"); sys.exit(0)\n' > "$C/main/.claude/scripts/requirements-check.py"
  rc=$(gate Bash s-0001 "$TP" "$C/wt" "$PR")
  cg_ok "$rc/$(grep -q 'Stale install' "$W/err" && echo named)" "2/named" "a-check-before-record-8-blocks-as-stale"
  cp "$W/rc.py" "$C/main/.claude/scripts/requirements-check.py"
  # a card with one file (the /task page): its file alone decides, in any session, with no run record
  cp "$REPO_ROOT/scripts/card-file.py" "$REPO_ROOT/scripts/task-file.py" "$C/main/.claude/scripts/"
  local B1; B1=$(git -C "$C/wt" rev-parse --abbrev-ref HEAD); TF="$C/wt/ai/tasks/ABC-1.md"
  mv "$C/main/ops-local/refine/ABC-1/run.json" "$W/run.json"
  printf '%s\n' "# ABC-1 — refund" "" "Card: https://trello.com/c/AbCd1234" "Size: line — one condition" "Sensitive: none" "Branch: $B1" \
    "Started: 2026-12-24 10:00" "" "## Done when" "1. [x] an unpaid order is refused — seen: the page says why" "" \
    "## What happened" "For the user: it is refused" "Notes: none" "Time: understand 1 · code 2 · after 1" "Came back: no" > "$TF"
  local MV='{"cardId":"AbCd1234","listName":"Testing"}'
  cg_ok "$(gate Bash s-other "$TP" "$C/wt" "$PR")" 0 "one-file-that-holds-opens-the-pr"
  cg_ok "$(gate mcp__trello__update_card s-other "$TP" "$C/main" "$MV")" 0 "one-file-that-holds-moves-the-card"
  sed -i.bak 's/^1\. \[x\]/1. [ ]/' "$TF"
  rc=$(gate Bash s-other "$TP" "$C/wt" "$PR")
  cg_ok "$rc/$(grep -q 'line 1 of Done when is still open' "$W/err" && echo named)" "2/named" "one-file-with-an-open-line-blocks-the-pr"
  cg_ok "$(gate mcp__trello__update_card s-other "$TP" "$C/main" "$MV")" 2 "one-file-with-an-open-line-blocks-the-move"
  mv "$C/main/ops-local/refine/ABC-1" "$W/folder"
  cg_ok "$(gate Bash s-other "$TP" "$C/wt" "$PR")" 2 "one-file-is-read-with-no-record-folder"
  # a card file that does not say it is this branch's card (no Branch:, no Done when) is still its card once code comes with it
  git -C "$C/main" worktree add -q -b feat/bare "$C/bare" HEAD
  mkdir -p "$C/bare/ai/tasks" "$C/bare/.claude"; cp "$C/main/.claude/task-flow.json" "$C/bare/.claude/" 2>/dev/null || true
  local BARE; BARE=$(bj 'gh pr create --head feat/bare --base main --title t --body b')
  bare() { printf '%s\n' "$1" > "$C/bare/$2"; git -C "$C/bare" add "$2" && git -C "$C/bare" -c user.email=t@t -c user.name=t -c commit.gpgsign=false commit -qm x; }
  bare "$(printf '# #746\n\nStudied: today\n\n## What it is\nA kind of refusal.')" ai/tasks/746.md
  cg_ok "$(gate Bash s-other "$TP" "$C/bare" "$BARE")" 0 "a-record-alone-is-no-build"
  bare 'export const x = 1;' stock.ts
  rc=$(gate Bash s-other "$TP" "$C/bare" "$BARE")
  cg_ok "$rc/$(grep -q 'no "Branch:" line' "$W/err" && echo named)" "2/named" "a-bare-card-file-beside-code-blocks-the-pr"
  # Windows has no SIGALRM, setitimer or killpg: the gate answers there as anywhere, and one that breaks refuses the PR
  mkdir -p "$W/win"; printf 'import os, signal\nfor m, n in ((signal, "SIGALRM"), (signal, "setitimer"), (signal, "SIGKILL"), (os, "killpg")):\n    delattr(m, n)\n' > "$W/win/sitecustomize.py"
  rc=$(gate Bash s-other "$TP" "$C/bare" "$BARE" PYTHONPATH="$W/win")
  cg_ok "$rc/$(grep -q 'no "Branch:" line' "$W/err" && echo named)" "2/named" "the-gate-answers-where-there-is-no-alarm-signal"
  mkdir -p "$W/broken"; printf 'import json\ndel json.loads\n' > "$W/broken/sitecustomize.py"
  rc=$(gate Bash s-other "$TP" "$C/bare" "$BARE" PYTHONPATH="$W/broken")
  cg_ok "$rc/$(grep -q 'the gate itself broke' "$W/err" && echo named)" "2/named" "a-gate-that-breaks-refuses-the-pr"
  # Its program gone: a PR is refused with the reason, and a command that only holds the letters goes through.
  mkdir -p "$W/gone/hooks"; cp "$HOOKS/card-record-gate.sh" "$W/gone/hooks/"
  for one in '2|gh pr create --fill' '2|GH=/bin/gh; $GH pr create' '0|echo print the new list'; do
    rc=0; ( cd "$C/bare" && printf '{"tool_name":"Bash","tool_input":{"command":"%s"}}' "${one#*|}" | bash "$W/gone/hooks/card-record-gate.sh" >/dev/null 2>"$W/err" ) || rc=$?
    cg_ok "$rc" "${one%%|*}" "a-gate-whose-program-is-gone-${one#*|}"
  done
  bare "$(printf '# #746\n\nBranch: feat/another\n\n## What it is\nx')" ai/tasks/746.md
  cg_ok "$(gate Bash s-other "$TP" "$C/bare" "$BARE")" 0 "a-file-of-another-branch-is-that-branchs-card"
  # Windows takes no command line over 32,767 characters: a hook's program that long lives in a file
  cg_ok "$(python3 - "$HOOKS" <<'PY'
import glob, re, sys
print(max(len(m) for f in glob.glob(sys.argv[1] + "/*.sh") for m in re.findall(r" -c '([^']*)'", open(f, encoding="utf-8").read())) < 30000)
PY
)" True "no-hook-passes-a-program-windows-cannot-start"
  # several cards joined by hand: join-cards.py did not test or read them, so their PR does not open
  cp "$REPO_ROOT/scripts/join-cards.py" "$C/main/.claude/scripts/"
  printf '{"git": {"branchFrom": "origin/main", "prTo": ["staging", "main"]}}\n' > "$C/main/.claude/task-flow.json"
  git -C "$C/main" update-ref refs/remotes/origin/staging HEAD
  git -C "$C/main" worktree add -q -b merge/two-into-staging "$C/joined" HEAD
  mkdir -p "$C/joined/ai/tasks" "$C/joined/.claude"; cp "$C/main/.claude/task-flow.json" "$C/joined/.claude/"
  for key in K-1 K-2; do printf '# %s — x\n\n## Done when\n1. [x] y\n' "$key" > "$C/joined/ai/tasks/$key.md"; done
  git -C "$C/joined" add -A && git -C "$C/joined" -c user.email=t@t -c user.name=t -c commit.gpgsign=false commit -qm joined
  rc=$(gate Bash s-other "$TP" "$C/joined" "$(bj 'gh pr create --head merge/two-into-staging --base staging --title t --body b')")
  cg_ok "$rc/$(grep -q 'join-cards.py did not join them' "$W/err" && echo named)" "2/named" "cards-joined-by-hand-block-the-pr"
  rm -rf "$W"
}
part run_card_gate

echo "----"
echo "hooks fixtures: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
