#!/usr/bin/env bash
# test-discipline-block-sync.sh — pin the AGENTS.md block writer in apply-adapter-sync.sh.
#
# WHY. `_discipline-enforcement.md` says "`/setup-project --refresh` re-syncs it" and for the
# life of that sentence nothing did: no script in the repo mentioned the block. Nine adapters
# share it, so every improvement reached NEW projects only and existing ones kept whatever they
# were installed with. The sync is deterministic now, and this is what stops it rotting back.
#
# The properties that matter are not "it ran". They are: a block the template wrote and the
# project left alone becomes the current block; a block the project EDITED keeps its edits (it is
# merged three-way against the template version it was copied from, never overwritten: an
# overwrite brought back three commands and two lines a project had deleted); a block the project
# wrote with no template version behind it is listed and left alone; every byte OUTSIDE the
# markers survives (it is the user's file); and a second run changes nothing. Last, the refusal:
# an AGENTS.md with no markers is REPORTED, never guessed at, because the contract places the
# block "after Project overview, before Architecture" and a script cannot see where that is.
#
# Usage: test-discipline-block-sync.sh [--quiet]
# Exit:  0 all assertions hold / 1 one did not

set -uo pipefail
command -v shasum >/dev/null 2>&1 || shasum() { sha1sum "$@"; }  # Git Bash may have no shasum
export LC_ALL=C

_ss="${BASH_SOURCE[0]}"
while [ -L "$_ss" ]; do _sd="$(cd -P "$(dirname "$_ss")" && pwd)"; _ss="$(readlink "$_ss")"; case "$_ss" in /*) ;; *) _ss="$_sd/$_ss" ;; esac; done
REPO_ROOT="$(cd -P "$(dirname "$_ss")/.." && pwd)"; unset _ss _sd
SYNC="$REPO_ROOT/scripts/apply-adapter-sync.sh"
SRC="$REPO_ROOT/templates/tool-adapters/_discipline-enforcement.md"

QUIET=0
[ "${1:-}" = "--quiet" ] && QUIET=1
pass=0; fail=0
ok()  { pass=$((pass+1)); [ $QUIET -eq 0 ] && echo "  ok    $1"; return 0; }
bad() { fail=$((fail+1)); echo "  FAIL  $1"; return 0; }
assert_eq() { [ "$2" = "$3" ] && ok "$1" || bad "$1 — expected '$3', got '$2'"; }

[ -f "$SYNC" ] || { echo "SKIP  discipline-block-sync (no apply-adapter-sync.sh)"; exit 0; }
[ -f "$SRC" ]  || { echo "SKIP  discipline-block-sync (no _discipline-enforcement.md)"; exit 0; }

echo "=== test-discipline-block-sync ==="

T=$(mktemp -d "${TMPDIR:-/tmp}/disc-block.XXXXXX")
mkdir -p "$T/.claude/commands" "$T/.claude/rules" "$T/.opencode"
echo '# c' > "$T/.claude/commands/x.md"
_g() { local d="$1" when="$2"; shift 2
  GIT_AUTHOR_DATE="$when" GIT_COMMITTER_DATE="$when" git -C "$d" -c user.name=t -c user.email=t@t \
    -c core.hooksPath=/dev/null -c commit.gpgsign=false "$@" >/dev/null 2>&1; }
canon_block() { awk '/^<!-- discipline-enforcement:start -->$/{f=1} f{print} /^<!-- discipline-enforcement:end -->$/{f=0}' "$1"; }
expect=$(sed -n '/^<!-- discipline-enforcement:start -->$/,/^<!-- discipline-enforcement:end -->$/p' "$SRC")

# An OLDER version of the template's block, from history: the block an install months ago got.
old_sha=$(git -C "$REPO_ROOT" log --follow --format=%H -- templates/tool-adapters/_discipline-enforcement.md \
  | while read -r c; do
      b=$(git -C "$REPO_ROOT" show "$c:templates/tool-adapters/_discipline-enforcement.md" 2>/dev/null \
          | sed -n '/^<!-- discipline-enforcement:start -->$/,/^<!-- discipline-enforcement:end -->$/p')
      [ -n "$b" ] && [ "$b" != "$expect" ] && { echo "$c"; break; }
    done)
if [ -z "$old_sha" ]; then
  echo "  SKIP  the template has no older block in this checkout's history (shallow clone?)"
else
  old_block=$(git -C "$REPO_ROOT" show "$old_sha:templates/tool-adapters/_discipline-enforcement.md" \
    | sed -n '/^<!-- discipline-enforcement:start -->$/,/^<!-- discipline-enforcement:end -->$/p')
  old_when=$(git -C "$REPO_ROOT" log -1 --format=%cI "$old_sha")

  # A: the old template block, untouched, with user content on both sides of it.
  { printf '# Project overview\n\nWritten by a human. Must survive verbatim.\n\n'
    printf '%s\n' "$old_block"
    printf '\n## Architecture\n\nAlso written by a human. Also must survive verbatim.\n'; } > "$T/AGENTS.md"
  before_outside=$(sed '/discipline-enforcement:start/,/discipline-enforcement:end/d' "$T/AGENTS.md")
  # Committed, dated after the template version: a block with no history has no exact base.
  git -C "$T" init -q; _g "$T" "$old_when" add -A; _g "$T" "$old_when" commit -m install
  out=$(bash "$SYNC" "$T" --adapters=opencode --apply 2>&1)
  got=$(printf '%s\n' "$out" | grep -c 'REFRESH  AGENTS.md discipline-enforcement block')
  assert_eq "an old block the project left alone is refreshed" "$got" "1"
  [ "$expect" = "$(canon_block "$T/AGENTS.md")" ] && ok "the untouched old block becomes the canonical block" \
                                                  || bad "the marked region does not match the canonical block"
  after_outside=$(sed '/discipline-enforcement:start/,/discipline-enforcement:end/d' "$T/AGENTS.md")
  [ "$before_outside" = "$after_outside" ] && ok "every byte outside the markers survived" \
                                           || bad "content outside the markers was modified"
  grep -q 'Also written by a human' <<<"$after_outside" \
    && ok "user content AFTER the block is still there" \
    || bad "user content after the block was dropped"
  _g "$T" "$(date -u +%Y-%m-%dT%H:%M:%S)" commit -qam refreshed
  out2=$(bash "$SYNC" "$T" --adapters=opencode --apply 2>&1)
  got2=$(printf '%s\n' "$out2" | grep -c 'NO-OP    AGENTS.md discipline-enforcement block')
  assert_eq "a second run is a NO-OP" "$got2" "1"

  # B (the months-old install): installed from the old block, then the project deleted a line of
  # it the template still has, in its own commit. The deletion must hold; the template's other
  # changes must arrive.
  H="$T/h"; mkdir -p "$H/.claude/commands" "$H/.opencode"; echo '# c' > "$H/.claude/commands/x.md"
  git -C "$H" init -q
  { printf '# Project overview\n\n'; printf '%s\n' "$old_block"; printf '\n## Architecture\n'; } > "$H/AGENTS.md"
  _g "$H" "$old_when" add -A; _g "$H" "$old_when" commit -m install
  # A list line of the old block the current template still has (no here-doc: a sandbox that
  # cannot write bash's here-doc temp file turned this case red for a reason not its own).
  gone=$(grep -E '^(- |[0-9]\. )' "$H/AGENTS.md" | grep -xF -f "$SRC" | awk 'length > 30' | head -1)
  grep -vxF -- "$gone" "$H/AGENTS.md" > "$H/AGENTS.md.new" && mv "$H/AGENTS.md.new" "$H/AGENTS.md"
  _g "$H" "$(date -u +%Y-%m-%dT%H:%M:%S)" commit -am "our own list"
  bash "$SYNC" "$H" --adapters=opencode --apply >/dev/null 2>&1
  [ -n "$gone" ] && ! grep -qxF -- "$gone" "$H/AGENTS.md" \
    && ok "a line the project deleted from the block stays deleted" \
    || bad "the project's deleted line came back: $gone"
  new_line=$(printf '%s\n' "$expect" | grep -vxF -f <(printf '%s\n' "$old_block") | grep -m1 '[a-z]' || true)
  { [ -z "$new_line" ] || grep -qxF -- "$new_line" "$H/AGENTS.md"; } \
    && ok "a template change the project did not touch arrives" \
    || bad "the template's new line did not arrive: $new_line"
  _g "$H" "$(date -u +%Y-%m-%dT%H:%M:%S)" commit -qam refreshed
  out3b=$(bash "$SYNC" "$H" --adapters=opencode --apply 2>&1)
  grep -q 'NO-OP    AGENTS.md discipline-enforcement block' <<<"$out3b" \
    && ok "the merged block is a NO-OP on the next run" || bad "the merged block churns on the next run"
fi

# C: a block no template version wrote, and no history: listed, never written.
printf '%s\n' '# Project overview' '' '<!-- discipline-enforcement:start -->' '## Discipline enforcement' '' \
  '1. A rule this project wrote itself.' '<!-- discipline-enforcement:end -->' > "$T/AGENTS.md"
sum_c=$(shasum "$T/AGENTS.md" | cut -d' ' -f1)
outc=$(bash "$SYNC" "$T" --adapters=opencode --apply 2>&1)
assert_eq "a block with no exact base is left byte-identical" "$(shasum "$T/AGENTS.md" | cut -d' ' -f1)" "$sum_c"
grep -q 'DEFER    AGENTS.md discipline-enforcement block' <<<"$outc" \
  && ok "it is listed (DEFER), not overwritten" || bad "no DEFER for a block with no exact base"

# 4.8 on an unchanged tree writes nothing: no backup directory on a run with nothing to change.
mv "$T/.claude/backups" "$T/backups-before" 2>/dev/null || true
bash "$SYNC" "$T" --adapters=opencode --apply >/dev/null 2>&1
[ -d "$T/.claude/backups" ] && bad "a run with nothing to change wrote a backup" \
                            || ok "a run with nothing to change writes no backup"

# THE REFUSAL. No markers is not an invitation to pick a spot.
printf '# Project overview\n\nNo markers here.\n' > "$T/AGENTS.md"
sum_before=$(shasum "$T/AGENTS.md" | cut -d' ' -f1)
out3=$(bash "$SYNC" "$T" --adapters=opencode --apply 2>&1)
sum_after=$(shasum "$T/AGENTS.md" | cut -d' ' -f1)
assert_eq "an AGENTS.md with no markers is left byte-identical" "$sum_after" "$sum_before"
# Match the printed DETAIL, not the row kind: report_missing_author prints path + detail and
# never the kind, so grepping for 'discipline-block' passed on nothing being reported at all.
grep -q 'no <!-- discipline-enforcement:start --> markers' <<<"$out3" \
  && ok "the missing block is REPORTED rather than guessed at" \
  || bad "no report for an AGENTS.md with no markers"

# No AGENTS.md at all is the per-adapter sync's row to report, not this one's — it must not create one.
rm -f "$T/AGENTS.md"
bash "$SYNC" "$T" --adapters=opencode --apply >/dev/null 2>&1
[ -f "$T/AGENTS.md" ] && bad "AGENTS.md was created out of nothing" \
                      || ok "a missing AGENTS.md is not conjured by the block syncer"

rm -rf "$T"
echo "----"
echo "discipline-block-sync: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
