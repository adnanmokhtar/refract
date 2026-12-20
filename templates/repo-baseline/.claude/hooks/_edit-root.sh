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
#     Given a session_id, a worktree of the same repository is recorded once in
#     $TMPDIR/claude-edit-roots/<session_id>; verify-gate.sh reads that list to gate every
#     checkout this session changed, not only the one it was opened in.
#
#   refract_session_checkouts [session_id]
#     prints the session project, then each recorded worktree still on disk — verify-gate.sh's list.
#
#   refract_edit_path <relpath>
#     prints HOOK_PROJECT/<relpath> when it exists; else, for a worktree of the same repository
#     only, HOOK_SESSION/<relpath> — a gitignored file (`.claude/_graph.json`, a rule kept out of
#     git) exists in the main checkout alone; else returns 1. The worktree's own copy always wins:
#     it is the branch being built, and its rules are the ones that branch is written against.
#
# Paths are compared physically (`cd -P`): the payload may carry `/var/…` where git prints
# `/private/var/…`, or a symlinked home. A file that does not exist yet (a Write creating it) is
# resolved from its nearest existing ancestor. Without git every file resolves to the session
# project when it lies under it — the behaviour these hooks had before this file existed.

refract_edit_root() {
  local f="$1" sid="${2:-}" d tail out top_s top_f common_s common_f prefix rel_dir rec
  HOOK_SESSION=""; HOOK_PROJECT=""; HOOK_REL=""; HOOK_SAME_REPO=0
  [ -n "$f" ] || return 1
  HOOK_SESSION=$(pwd -P 2>/dev/null) || return 1

  case "$f" in /*) ;; *) f="$HOOK_SESSION/$f" ;; esac
  d=$(dirname -- "$f"); tail=$(basename -- "$f")
  while [ ! -d "$d" ]; do
    tail="$(basename -- "$d")/$tail"; d=$(dirname -- "$d")
  done
  d=$(cd -P -- "$d" 2>/dev/null && pwd) || return 1

  # One git call per side: the checkout's top level and the repository's common git dir.
  out=$(cd -- "$d" 2>/dev/null && git rev-parse --show-toplevel --git-common-dir 2>/dev/null) || out=""
  top_f=$(printf '%s\n' "$out" | sed -n 1p); common_f=$(printf '%s\n' "$out" | sed -n 2p)
  out=$(git rev-parse --show-toplevel --git-common-dir 2>/dev/null) || out=""
  top_s=$(printf '%s\n' "$out" | sed -n 1p); common_s=$(printf '%s\n' "$out" | sed -n 2p)
  [ -n "$top_f" ] && top_f=$(cd -P -- "$top_f" 2>/dev/null && pwd)
  [ -n "$top_s" ] && top_s=$(cd -P -- "$top_s" 2>/dev/null && pwd)
  # --git-common-dir may be printed relative to the directory git ran in.
  [ -n "$common_f" ] && common_f=$(cd -- "$d" 2>/dev/null && cd -P -- "$common_f" 2>/dev/null && pwd)
  [ -n "$common_s" ] && common_s=$(cd -P -- "$common_s" 2>/dev/null && pwd)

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

  if [ -n "$sid" ] && [ "$HOOK_SAME_REPO" = 1 ] && [ "$HOOK_PROJECT" != "$HOOK_SESSION" ]; then
    rec="${TMPDIR:-/tmp}/claude-edit-roots/$sid"
    mkdir -p "${rec%/*}" 2>/dev/null || true
    grep -qxF -- "$HOOK_PROJECT" "$rec" 2>/dev/null \
      || printf '%s\n' "$HOOK_PROJECT" >> "$rec" 2>/dev/null || true
  fi
  return 0
}

refract_edit_path() {
  [ -n "$HOOK_PROJECT" ] || return 1
  if [ -e "$HOOK_PROJECT/$1" ]; then printf '%s' "$HOOK_PROJECT/$1"; return 0; fi
  if [ "$HOOK_SAME_REPO" = 1 ] && [ -e "$HOOK_SESSION/$1" ]; then
    printf '%s' "$HOOK_SESSION/$1"; return 0
  fi
  return 1
}

# refract_session_checkouts [session_id] — the checkouts a Stop gate must check: the session
# project first, then every worktree of this repository that refract_edit_root recorded for the
# session and that is still on disk. One per line, physical paths, no duplicates.
refract_session_checkouts() {
  local here rec r
  here=$(pwd -P 2>/dev/null) || return 1
  printf '%s\n' "$here"
  [ -n "${1:-}" ] || return 0
  rec="${TMPDIR:-/tmp}/claude-edit-roots/$1"
  [ -f "$rec" ] || return 0
  while IFS= read -r r; do
    [ -n "$r" ] && [ "$r" != "$here" ] && [ -d "$r" ] && printf '%s\n' "$r"
  done < "$rec"
  return 0
}
