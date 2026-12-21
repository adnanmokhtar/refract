#!/usr/bin/env bash
# verify-sync.sh — confirm ~/.claude entries are symlinks pointing back to this repo.
#
# Exit codes: 0 ok / 1 drift detected
#
# Drift = any expected entry under ~/.claude that is missing, is a real file
# instead of a symlink, or points somewhere other than this repo. Catches
# accidental edits made directly in ~/.claude that would otherwise be lost.

set -euo pipefail

# Symlink-resolved: ~/.claude/scripts/<name> links into this repo (see CONTRIBUTING
# § "Scripts run from two places"). Gate: lint-setup-contracts.sh Rule 10.
_ss="${BASH_SOURCE[0]}"
while [ -L "$_ss" ]; do _sd="$(cd -P "$(dirname "$_ss")" && pwd)"; _ss="$(readlink "$_ss")"; case "$_ss" in /*) ;; *) _ss="$_sd/$_ss" ;; esac; done
REPO_ROOT="$(cd -P "$(dirname "$_ss")/.." && pwd)"; unset _ss _sd
TARGET_ROOT="${CLAUDE_HOME:-$HOME/.claude}"

SYNC_MAP=(
  "commands:commands"
  "templates:templates"
  "scripts:scripts"
)

drift=0
ok=0

check_child() {
  local src_path="$1"
  local dst_path="$2"

  if [[ ! -e "$dst_path" && ! -L "$dst_path" ]]; then
    echo "MISS  $dst_path (expected symlink to $src_path)"
    drift=1
    return
  fi

  if [[ ! -L "$dst_path" ]]; then
    echo "REAL  $dst_path is a real file/dir, not a symlink"
    drift=1
    return
  fi

  local current; current="$(readlink "$dst_path")"
  if [[ "$current" != "$src_path" ]]; then
    echo "WRONG $dst_path -> $current (expected $src_path)"
    drift=1
    return
  fi

  ok=$((ok + 1))
}

for entry in "${SYNC_MAP[@]}"; do
  src_rel="${entry%%:*}"
  dst_rel="${entry##*:}"
  src_dir="$REPO_ROOT/$src_rel"
  dst_dir="$TARGET_ROOT/$dst_rel"

  while IFS= read -r child; do
    [[ -z "$child" ]] && continue
    name="$(basename "$child")"
    [[ "$name" == ".gitkeep" ]] && continue
    [[ "$name" == ".DS_Store" ]] && continue
    check_child "$child" "$dst_dir/$name"
  done < <(find "$src_dir" -mindepth 1 -maxdepth 1 \( -type f -o -type d \) | sort)

  # The other direction: a link into this repo whose source is gone. Walking the repo's files
  # cannot see it, and it is drift all the same (sync-to-global.sh --apply prunes it).
  while IFS= read -r link; do
    [[ -z "$link" ]] && continue
    case "$(readlink "$link")" in "$REPO_ROOT"/*) ;; *) continue ;; esac
    [[ -e "$link" ]] && continue
    echo "DANGLING $link -> $(readlink "$link") (source removed; sync-to-global.sh --apply prunes it)"
    drift=1
  done < <(find "$dst_dir" -mindepth 1 -maxdepth 1 -type l 2>/dev/null | sort)
done

echo ""
echo "verified: $ok ok, $drift drift"
exit "$drift"
