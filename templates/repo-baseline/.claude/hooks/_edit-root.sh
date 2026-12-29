# shellcheck shell=bash
# shellcheck disable=SC2034  # HOOK_* are set here for the hooks that source this file.
# _edit-root.sh — SOURCED by the edit hooks and verify-gate.sh; never run, never wired in
# settings.json.
#
# WHY. Claude Code starts every hook with `cd "$CLAUDE_PROJECT_DIR"`: the checkout the session was
# opened in. Card work does not happen there. `git worktree add <anywhere>/<slug>` and an agent's
# isolated worktree (`.claude/worktrees/<id>/`) both put the edited file in ANOTHER checkout of the
# same repository, and every hook that made the path relative with `${file_path#"$PWD"/}` left it
# absolute — no glob matched, no catalog row matched, no graph node matched. MEASURED on the
# reference monorepo: an API file in the main checkout drew 11 path-scoped rules (145,609 bytes);
# the same file in a worktree drew 0, in a sibling directory and inside the repo alike. Every rule
# with `paths:` was invisible to all card work, and nothing said so: a context hook that injects
# nothing exits 0 exactly like one that works.
#
# WHAT IT DOES. Given the edited path, find the checkout that holds it (`git rev-parse
# --show-toplevel` run from the file's own directory) and, in that checkout, the directory that
# plays the session project's part — the same sub-path, so a session opened in `<repo>/apps/web`
# maps to `<worktree>/apps/web`. The hook reads its rules, catalog, graph and gates from THAT
# directory and matches its globs against the path relative to it.
#
#   refract_edit_root <file_path> [session_id]
#     sets  HOOK_SESSION    the session project (physical $PWD)
#           HOOK_PROJECT    the directory to resolve against (physical)
#           HOOK_REL        the edited path relative to HOOK_PROJECT
#           HOOK_SAME_REPO  1 when HOOK_PROJECT is the session project or a worktree of the same
#                           repository (the same git common dir), else 0
#     returns 1 — the hook then does nothing — for a file in no repository and not under the
#     session project, or in this checkout but outside the session project's sub-path.
#     A file in an UNRELATED repository resolves against that repository's root with
#     HOOK_SAME_REPO=0: its own `.claude/` decides, the session's never does.
#     A file in a git SUBMODULE resolves against the superproject that holds it (nested ones
#     climb to the top): the superproject's rules and catalog name paths inside the submodule,
#     and treating the submodule as an unrelated repository dropped them all. A session opened
#     inside that very submodule keeps the submodule as its project, as before.
#     Given a session_id, an edit in a worktree of the same repository is recorded as
#     `<HOOK_PROJECT><TAB><HOOK_REL>` in $TMPDIR/claude-edit-roots/<session_id>; verify-gate.sh
#     reads that list to gate the worktrees THIS session changed, not only the one it was opened in.
#     Only record-edit.sh (PostToolUse, its own file so no customised linter hook can drop it) passes
#     it: an edit is recorded once it happened, never one another PreToolUse guard refused.
#
#   refract_session_edits [session_id]
#     prints the recorded `<checkout><TAB><file>` lines of the session, newest first, each once
#     (two hooks fire on one edit and may append the same line at once), for checkouts still on disk.
#
#     It also records, once per checkout, the HEAD that checkout was on at the session's first edit
#     there (`<session_id>.heads`, the session's own checkout included) — what
#     refract_session_start_head prints, so the Stop gate gates only the commits made after it.
#
#   refract_session_start_head <session_id> <checkout>
#     prints that recorded HEAD, or nothing when this session never edited the checkout.
#
#   refract_edit_path <relpath>
#     prints HOOK_PROJECT/<relpath> when it exists; else, for a worktree of the same repository,
#     HOOK_SESSION/<relpath> when the main checkout does NOT track it — a gitignored file
#     (`.claude/_graph.json`, a rule kept out of git) exists in the main checkout alone; else
#     returns 1. A file the main checkout tracks and the worktree lacks was deleted on the card's
#     branch, or never existed there: the session's copy must not stand in, or a rule the branch
#     removed still fires. The worktree's own copy always wins: it is the branch being built.
#
#   refract_may_borrow <session_dir> <relpath>
#     returns 0 when <session_dir>/<relpath> may stand in for a file a worktree lacks — it exists
#     and git does not track it there. verify-gate.sh uses it for the gate scripts.
#
#   refract_safe_id <id>
#     prints <id> with every character outside [A-Za-z0-9_-] replaced by `_`. A session_id is
#     used as a file name under $TMPDIR; `../` in it must not reach another directory.
#
# Paths are compared physically (`cd -P`): the payload may carry `/var/…` where git prints
# `/private/var/…`, or a symlinked home. A file that does not exist yet (a Write creating it) is
# resolved from its nearest existing ancestor. Without git every file resolves to the session
# project when it lies under it — the behaviour these hooks had before this file existed.
#
# BLIND SPOT, stated rather than guessed around: an edit made through the Bash tool (`sed -i`,
# a generator, `git apply`) reaches no Edit|Write hook, so it is neither resolved nor recorded —
# no path rule is injected for it (true in the main checkout too) and the Stop gate does not gate
# a worktree this session changed ONLY through Bash. A command's payload names no files, and
# guessing them from the command text would record the wrong ones.
#
# A hook that sources this file and finds it missing says so on stderr and exits 1 (Claude Code
# shows a non-blocking hook error) — it never turns itself off in silence.

refract_safe_id() {
  printf '%s' "$1" | LC_ALL=C tr -c 'A-Za-z0-9_-' '_'
}

refract_may_borrow() {
  [ -e "$1/$2" ] || return 1
  ! git -C "$1" ls-files --error-unmatch -- "$2" >/dev/null 2>&1
}

refract_edit_root() {
  local f="$1" sid="${2:-}" d tail out top_s top_f common_s common_f sup_f prefix rel_dir rec
  HOOK_SESSION=""; HOOK_PROJECT=""; HOOK_REL=""; HOOK_SAME_REPO=0
  [ -n "$f" ] || return 1
  HOOK_SESSION=$(pwd -P 2>/dev/null) || return 1

  # A Windows path, `C:\proj\a.ts`, read the way Git Bash names it: /c/proj/a.ts.
  case "$f" in [A-Za-z]:[\\/]*)
    f=$(printf '%s' "$f" | tr -s '\\' '/')
    f="/$(printf '%s' "${f%%:*}" | tr 'A-Z' 'a-z')/${f#*:/}" ;;
  esac
  case "$f" in /*) ;; *) f="$HOOK_SESSION/$f" ;; esac
  d=$(dirname -- "$f"); tail=$(basename -- "$f")
  while [ ! -d "$d" ]; do
    tail="$(basename -- "$d")/$tail"; d=$(dirname -- "$d")
  done
  d=$(cd -P -- "$d" 2>/dev/null && pwd) || return 1

  # One git call per side: the checkout's top level, the repository's common git dir and, for a
  # submodule, the superproject's working tree.
  out=$(cd -- "$d" 2>/dev/null && git rev-parse --show-toplevel --git-common-dir --show-superproject-working-tree 2>/dev/null) || out=""
  top_f=$(printf '%s\n' "$out" | sed -n 1p); common_f=$(printf '%s\n' "$out" | sed -n 2p); sup_f=$(printf '%s\n' "$out" | sed -n 3p)
  out=$(git rev-parse --show-toplevel --git-common-dir 2>/dev/null) || out=""
  top_s=$(printf '%s\n' "$out" | sed -n 1p); common_s=$(printf '%s\n' "$out" | sed -n 2p)
  [ -n "$top_f" ] && top_f=$(cd -P -- "$top_f" 2>/dev/null && pwd)
  [ -n "$top_s" ] && top_s=$(cd -P -- "$top_s" 2>/dev/null && pwd)
  # --git-common-dir may be printed relative to the directory git ran in.
  [ -n "$common_f" ] && common_f=$(cd -- "$d" 2>/dev/null && cd -P -- "$common_f" 2>/dev/null && pwd)
  [ -n "$common_s" ] && common_s=$(cd -P -- "$common_s" 2>/dev/null && pwd)
  # A submodule: climb to the superproject that holds it, unless the session is the submodule.
  while [ -n "$sup_f" ] && [ "$top_f" != "$top_s" ]; do
    out=$(cd -- "$sup_f" 2>/dev/null && git rev-parse --show-toplevel --git-common-dir --show-superproject-working-tree 2>/dev/null) || break
    top_f=$(cd -P -- "$(printf '%s\n' "$out" | sed -n 1p)" 2>/dev/null && pwd) || break
    common_f=$(printf '%s\n' "$out" | sed -n 2p)
    common_f=$(cd -- "$sup_f" 2>/dev/null && cd -P -- "$common_f" 2>/dev/null && pwd)
    sup_f=$(printf '%s\n' "$out" | sed -n 3p)
  done

  if [ -z "$top_f" ] || [ "$top_f" = "$top_s" ]; then
    HOOK_PROJECT="$HOOK_SESSION"; HOOK_SAME_REPO=1
  elif [ -n "$top_s" ] && [ -n "$common_f" ] && [ "$common_f" = "$common_s" ]; then
    prefix=${HOOK_SESSION#"$top_s"}
    HOOK_PROJECT="$top_f$prefix"; HOOK_SAME_REPO=1
  else
    HOOK_PROJECT="$top_f"
  fi

  case "$d/" in
    "$HOOK_PROJECT"/*) rel_dir=${d#"$HOOK_PROJECT"}; rel_dir=${rel_dir#/} ;;
    *) HOOK_PROJECT=""; HOOK_SAME_REPO=0; return 1 ;;
  esac
  HOOK_REL="${rel_dir:+$rel_dir/}$tail"

  if [ -n "$sid" ] && [ "$HOOK_SAME_REPO" = 1 ]; then
    rec="${TMPDIR:-/tmp}/claude-edit-roots/$(refract_safe_id "$sid")"
    mkdir -p "${rec%/*}" 2>/dev/null || true
    [ "$HOOK_PROJECT" != "$HOOK_SESSION" ] && { printf '%s\t%s\n' "$HOOK_PROJECT" "$HOOK_REL" >> "$rec" 2>/dev/null || true; }
    # The HEAD this session first edited this checkout on: the commits after it are the session's.
    if [ -z "$(refract_session_start_head "$sid" "$HOOK_PROJECT")" ]; then
      out=$(git -C "$HOOK_PROJECT" rev-parse -q --verify HEAD 2>/dev/null) \
        && printf '%s\t%s\n' "$HOOK_PROJECT" "$out" >> "$rec.heads" 2>/dev/null
    fi
  fi
  return 0
}

refract_edit_path() {
  [ -n "$HOOK_PROJECT" ] || return 1
  if [ -e "$HOOK_PROJECT/$1" ]; then printf '%s' "$HOOK_PROJECT/$1"; return 0; fi
  if [ "$HOOK_SAME_REPO" = 1 ] && [ "$HOOK_PROJECT" != "$HOOK_SESSION" ] && refract_may_borrow "$HOOK_SESSION" "$1"; then
    printf '%s' "$HOOK_SESSION/$1"; return 0
  fi
  return 1
}

# refract_session_edits [session_id] — what a Stop gate must check beyond the session's checkout:
# each `<checkout><TAB><file>` this session recorded, newest first, once, checkout still on disk.
refract_session_edits() {
  local rec
  [ -n "${1:-}" ] || return 0
  rec="${TMPDIR:-/tmp}/claude-edit-roots/$(refract_safe_id "$1")"
  [ -f "$rec" ] || return 0
  awk -F '\t' 'NF >= 2 { n[$0] = NR } END { for (l in n) print n[l] "\t" l }' "$rec" \
    | sort -rn | cut -f2- \
    | while IFS= read -r line; do [ -d "${line%%$'\t'*}" ] && printf '%s\n' "$line"; done
  return 0
}

# refract_session_start_head <session_id> <checkout> — the HEAD the checkout was on when this session
# first edited it; nothing when the session never edited it. verify-gate.sh gates only the commits
# after it: a branch's earlier commits are not this session's work.
refract_session_start_head() {
  local rec
  [ -n "${1:-}" ] && [ -n "${2:-}" ] || return 0
  rec="${TMPDIR:-/tmp}/claude-edit-roots/$(refract_safe_id "$1").heads"
  [ -f "$rec" ] || return 0
  C="$2" awk -F '\t' '$1 == ENVIRON["C"] { print $2; exit }' "$rec" 2>/dev/null
  return 0
}
