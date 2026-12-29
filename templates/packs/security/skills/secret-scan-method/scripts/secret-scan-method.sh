#!/usr/bin/env bash
# secret-scan-method: committed secrets in the working tree, staged changes and git history. Output is redacted.
# Usage: bash secret-scan-method.sh [root] [--staged | --history | --history-days=N | --no-write]
#   (none)       working tree, secret-bearing files, image arguments, files an agent loads
#   --staged     staged changes only
#   --history    the whole history too; --history-days=90 for a shorter window
#   --no-write   history through a patch stream (read-only git folder); also unreachable commits
# Reports go to a scratch folder outside the repo ($SCAN). NOT-RUN = that lane was not searched.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
T=.; MODE=tree; DAYS=
for a in "$@"; do case "$a" in
  --staged) MODE=staged ;; --history) MODE=history ;; --history-days=*) MODE=history; DAYS="${a#*=}" ;;
  --no-write) MODE=nowrite ;; -*) echo "unknown flag: $a" >&2; exit 2 ;; *) T="$a" ;; esac; done
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; cd "$T" || exit 2
SCAN="${SCAN:-$(mktemp -d "${TMPDIR:-/tmp}/secret-scan.XXXXXX")}"; echo "reports: $SCAN"
GL=1; command -v gitleaks >/dev/null 2>&1 || { GL=0; echo "NOT-RUN: gitleaks is not installed (to enable: brew install gitleaks)"; }
RG=1; command -v rg >/dev/null 2>&1 || { RG=0; echo "NOT-RUN: file lists, ripgrep (rg) is not installed"; }
# gitleaks exits 1 for leaks AND for errors: only the report tells which.
show() { local f="$1" n="$2" rc="$3"
  [ -s "$f" ] || { echo "NOT-RUN: $n (gitleaks exit $rc, no report)"; return; }
  python3 -I -c 'import json, sys
h = json.load(open(sys.argv[1])) or []
print("%s: %d hits" % (sys.argv[2], len(h)))
for x in h: print("  %s %s:%s %s entropy=%.2f" % (x.get("Commit", "")[:12] or "no commit", x.get("File", ""), x.get("StartLine"), x.get("RuleID"), x.get("Entropy", 0)))' "$f" "$n"
}
if [ "$MODE" = staged ]; then
  [ $GL = 1 ] && { gitleaks git --staged --redact --no-banner --report-format json --report-path "$SCAN/leaks-staged.json" >/dev/null 2>"$SCAN/staged.err"; show "$SCAN/leaks-staged.json" "staged changes" $?; }
  exit 0
fi
[ $GL = 1 ] && { gitleaks dir . --redact --no-banner --report-format json --report-path "$SCAN/leaks-tree.json" >/dev/null 2>"$SCAN/tree.err"; show "$SCAN/leaks-tree.json" "working tree (a tree hit never has a commit)" $?; }
if [ "$MODE" = history ] && [ $GL = 1 ]; then
  if [ -n "$DAYS" ]; then gitleaks git . --log-opts="--since=$DAYS.days.ago" --redact --no-banner --report-format json --report-path "$SCAN/leaks-history.json" >/dev/null 2>"$SCAN/history.err"
  else gitleaks git . --redact --no-banner --report-format json --report-path "$SCAN/leaks-history.json" >/dev/null 2>"$SCAN/history.err"; fi; show "$SCAN/leaks-history.json" "history" $?
elif [ "$MODE" = nowrite ] && [ $GL = 1 ]; then
  G=(env GIT_OPTIONAL_LOCKS=0 git)
  "${G[@]}" fsck --unreachable --no-reflogs --connectivity-only 2>/dev/null | awk '$2 == "commit" { print $3 }' > "$SCAN/unreachable-commits.txt"
  "${G[@]}" log --all --reflog --stdin -p --no-color --no-ext-diff --format='commit %H' < "$SCAN/unreachable-commits.txt" > "$SCAN/history.patch"
  gitleaks stdin --redact --no-banner --report-format json --report-path "$SCAN/leaks-history.json" < "$SCAN/history.patch" >/dev/null 2>"$SCAN/history.err"
  [ -s "$SCAN/leaks-history.json" ] && { echo "history, patch stream:"; python3 -I "$HERE/map-history-hits.py" "$SCAN/history.patch" "$SCAN/leaks-history.json" "$SCAN/unreachable-commits.txt"; } || echo "NOT-RUN: history (no report)"
else echo "NOT-RUN: history (add --history)"; fi
[ $RG = 1 ] || exit 0
N='(^|/)(\.env(\.[\w-]+)*|\.npmrc|\.pypirc|\.netrc|\.htpasswd|\.git-credentials|credentials(\.\w+)?|kubeconfig|id_(rsa|dsa|ecdsa|ed25519)|[\w.-]*\.(pem|key|p12|pfx|jks|keystore|ppk|tfstate|tfvars))$'
EX='\.(example|sample|template|dist|defaults?)$'
echo; echo "== files that hold secrets, in the tree (read each: a value is a finding)"
rg --files --hidden -g '!**/.git/**' -g '!**/node_modules/**' . | rg -i "$N" | rg -v "$EX"
echo; echo "== the same names, ever added in history"
git log --all --diff-filter=A --name-only --format= 2>/dev/null | sort -u | rg -i "$N" | rg -v "$EX"
echo; echo "== secrets passed into an image by ARG or ENV"
rg -n --pcre2 '^\s*(ARG|ENV)\s+\w*(TOKEN|SECRET|PASSWORD|PASSWD|API_?KEY|PRIVATE_?KEY|ACCESS_?KEY|CREDENTIALS?|AUTH)\w*' -g '*Dockerfile*' -g '*.dockerfile' -g '*Containerfile*' -g '!**/node_modules/**' .
[ $GL = 1 ] || exit 0
echo; echo "== files an agent loads every session (ignored ones too)"
# One scan of a copy, not one gitleaks per file: 1,484 files took 80 seconds one by one. The copy keeps the paths and is removed.
C="$(mktemp -d "$SCAN/ctx.XXXXXX")"; ROOT="$PWD"
rg --files --hidden --no-ignore -g '**/{CLAUDE,CLAUDE.local,AGENTS,GEMINI}.md' -g '**/.cursor/rules/**' -g '**/.cursorrules' \
  -g '**/.github/copilot-instructions.md' -g '**/.github/instructions/**' -g '**/ai/**/*.md' -g '**/.claude/**/*.md' -g '!**/node_modules/**' . > "$SCAN/ctx-files.txt"
if [ -s "$SCAN/ctx-files.txt" ]; then
  tar -cf - -T "$SCAN/ctx-files.txt" | tar -xf - -C "$C"
  (cd "$C" && gitleaks dir . -i "$ROOT" --redact --no-banner --report-format json --report-path "$SCAN/ctx.json" >/dev/null 2>"$SCAN/ctx.err"); show "$SCAN/ctx.json" "$(wc -l < "$SCAN/ctx-files.txt" | tr -d ' ') files" $?
else echo "none"; fi
rm -r "$C"
exit 0
