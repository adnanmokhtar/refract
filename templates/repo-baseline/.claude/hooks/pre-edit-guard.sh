#!/usr/bin/env bash
# PreToolUse hook (Edit|Write|MultiEdit|NotebookEdit) — blocks writes to sensitive, generated,
# or non-hand-editable files. Exit 2 = block. Exit 0 = allow.
#
# Opt out per project: create .claude/.no-pre-edit-guard

set -uo pipefail
# Windows: jq ends its lines with CRLF there, unless told not to.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || ! type -P jq >/dev/null || if command jq -bn 1 >/dev/null 2>&1; then jq() { command jq -b "$@"; }; else jq() { command jq "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"; }; fi # -b came in 1.7

[ -f ".claude/.no-pre-edit-guard" ] && exit 0

payload=$(cat)
if command -v jq >/dev/null 2>&1; then
  file_path=$(printf '%s' "$payload" | jq -r '.tool_input.file_path // .tool_input.notebook_path // empty' 2>/dev/null || true)
else
  file_path=$(printf '%s' "$payload" | sed -nE 's/.*"(file|notebook)_path"[[:space:]]*:[[:space:]]*"([^"]*)".*/\2/p' | head -n1)
fi
[ -z "$file_path" ] && exit 0
# A Windows path, `C:\proj\.env`, read the way Git Bash names it: /c/proj/.env.
unix_path() {  # $1 → UNIX
  UNIX=$1
  case "$UNIX" in [A-Za-z]:[\\/]*) ;; *) return ;; esac
  UNIX=${UNIX//\\//}
  UNIX="/$(printf '%s' "${UNIX%%:*}" | tr 'A-Z' 'a-z')/${UNIX#*:/}"
}
unix_path "$file_path"; file_path=$UNIX

base=${file_path##*/}

block() {
  echo "Blocked by pre-edit-guard: $1" >&2
  exit 2
}

# ── Secrets, credentials, certificates, keys ────────────────────────────
case "$base" in
  .env|.env.*|*.pem|*.key|*.crt|*.p12|*.pfx|id_rsa|id_ed25519|credentials.json|.npmrc|.pypirc)
    block "editing a secret/credential/key file ($file_path) — ask the user first" ;;
esac
case "$file_path" in
  # `*.env` already matches `foo/.env`, so a separate `*/.env` arm was unreachable. `*/.env.*`
  # is NOT redundant — `*.env` does not match `foo/.env.local`.
  *.env|*/.env.*|*/secrets/*|secrets/*)
    block "editing a secret file ($file_path) — ask the user first" ;;
  */.git/*|.git/*)
    block "editing files inside .git/ ($file_path)" ;;
esac

# ── Self-protection: hooks + settings that enforce boundaries ───────────
# Only the hooks that run: this project's ($CLAUDE_PROJECT_DIR, else the directory the hook runs in)
# and the user's ($HOME). A leading `~/` is $HOME, a relative path is from here. The target is taken
# two ways — LEXICAL, `.` and `..` dropped as strings (what the editing tool writes: Node resolves
# `out/../x` without reading the `out` symlink) and PHYSICAL (what the kernel opens: the nearest
# existing ancestor through its symlinks, the rest appended) — and each existing ancestor of either
# is compared with the two hook folders BY INODE (`-ef`), so `.Claude/Hooks/x` on a case-insensitive
# volume, a symlink into them and `a/../.claude/hooks/x` are caught; a folder not created yet is
# compared by its path. A `.claude/hooks/` in another repository or a template folder
# (templates/repo-baseline/.claude/hooks/) is an ordinary file. Builtins only: no fork per edit.
lexical() {  # $1 absolute → LEX
  local IFS=/ p
  LEX=""
  set -f
  for p in $1; do case "$p" in ''|.) ;; ..) LEX=${LEX%/*} ;; *) LEX="$LEX/$p" ;; esac; done
  set +f
  LEX=${LEX:-/}
}
physical() {  # $1 absolute → PHYS
  local d=$1 tail="" here=$PWD
  while [ ! -d "$d" ]; do tail="${d##*/}${tail:+/$tail}"; d=${d%/*}; d=${d:-/}; done
  PHYS=$d
  cd -P -- "$d" 2>/dev/null && PHYS=$PWD
  cd -- "$here" 2>/dev/null || return 0
  [ -n "$tail" ] && { lexical "$PHYS/$tail"; PHYS=$LEX; }
}
hook_dir() {  # $1 a path → 0 when it or an existing ancestor is one of the hook folders
  local a=$1 r
  while :; do
    for r in "${roots[@]}"; do
      case "$a/" in "$r"/*) return 0 ;; esac
      [ -e "$a" ] && [ "$a" -ef "$r" ] && return 0
    done
    [ "$a" = / ] || [ -z "$a" ] && return 1
    a=${a%/*}; a=${a:-/}
  done
}
case "$file_path" in \~/*) file_path="$HOME/${file_path#\~/}" ;; esac   # the tool passes `~/` as written: read it as $HOME
case "$file_path" in /*) abs=$file_path ;; *) abs="$PWD/$file_path" ;; esac
roots=()
for root in "${CLAUDE_PROJECT_DIR:-$PWD}" "${HOME:-}"; do
  [ -n "$root" ] || continue
  unix_path "$root"; root=$UNIX
  lexical "$root/.claude/hooks"; roots+=("$LEX")
  physical "$root/.claude/hooks"; [ "$PHYS" = "${roots[${#roots[@]}-1]}" ] || roots+=("$PHYS")
done
lexical "$abs"; target_lex=$LEX; physical "$abs"
if hook_dir "$target_lex" || hook_dir "$PHYS"; then
  block "editing hook scripts ($file_path) — these enforce safety boundaries; edit them in the source repo"
fi

# ── Generated / minified code (regenerate from source, don't hand-edit) ─
case "$base" in
  *.gen.ts|*.g.dart|*.freezed.dart|*.generated.*|*.min.js|*.min.css)
    block "editing generated/minified output ($file_path) — change the source instead" ;;
esac

# ── Build output & dependency directories ───────────────────────────────
case "$file_path" in
  */node_modules/*|*/vendor/*|*/dist/*|*/build/*|*/.next/*|*/.nuxt/*|*/target/*|*/__pycache__/*|*/.venv/*|venv/*|*/venv/*)
    block "editing build output or dependencies ($file_path)" ;;
esac

# ── Lock files (mutate via the package manager) ─────────────────────────
case "$base" in
  package-lock.json|bun.lockb|bun.lock|yarn.lock|pnpm-lock.yaml|Cargo.lock|poetry.lock|uv.lock|Pipfile.lock|pdm.lock|pubspec.lock|Podfile.lock|Gemfile.lock|composer.lock|go.sum)
    block "editing a lock file directly ($file_path) — use the package manager" ;;
esac

# ── Binary / archive / media (should be compiled or added outside the agent)
case "$base" in
  *.wasm|*.so|*.dylib|*.dll|*.exe|*.o|*.a|*.pyc|*.pyo|*.class)
    block "writing a binary/compiled file ($file_path) — these are built, not hand-written" ;;
  *.zip|*.tar|*.tar.gz|*.tar.bz2|*.tgz|*.rar|*.7z)
    block "writing an archive file ($file_path)" ;;
  *.mp4|*.mov|*.avi|*.mkv|*.mp3|*.wav|*.flac)
    block "writing a media file ($file_path) — add these outside the agent" ;;
esac

exit 0
