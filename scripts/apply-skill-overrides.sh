#!/usr/bin/env bash
# apply-skill-overrides.sh — write the level-B "name-only" listing into a project's settings.
#
# WHY. Claude Code lists every installed command and skill, with its description, in one listing
# capped at a share of the context window, and cuts the descriptions that do not fit. Measured on a
# project with 238 of ours beside its plugins: 85,648 characters asked for, 30,000 allowed, so two
# in three were bare names and a person's plain words could not reach them.
#
# WHAT IT WRITES, in `.claude/settings.json`:
#   skillOverrides              { "<name>": "name-only" } for each helper: what a command or an agent
#                               calls by name. A way in keeps its description. A command whose
#                               frontmatter says `disable-model-invocation: true` is in neither.
#   skillListingBudgetFraction  the share the ways in need, when the project sets none.
# Which is which: templates/governance/visibility-levels.json. --small-window (people work at 200K):
# only the front door keeps its description, and the share is left alone.
# Installed = the target's .claude/commands/*.md, .claude/skills/<name>/SKILL.md, and the global
# commands (this repo's commands/, which sync-to-global.sh links into ~/.claude/commands).
#
# MERGE — the owner wins, always. An entry already present in settings.json OR
# settings.local.json is left exactly as it is, whatever its value ("on" included). Entries are
# only ever ADDED, never removed or rewritten, and nothing else in the file is touched. A
# `skillOverrides` that is not an object, or a settings.json that is not valid JSON, is refused:
# nothing is written. A run with nothing to add does not write (a no-op write would still move
# the mtime). A real write is atomic and backs the old file up under
# .claude/backups/skill-overrides-<ts>/.
#
# PLATFORM LIMIT. Claude Code 2.1.236 ignores skillOverrides for plugin-sourced skills; a Refract
# command installed through a plugin is always listed in full. This script governs project and
# user commands and skills only.
#
# Usage:   apply-skill-overrides.sh <target-repo> [--apply] [--small-window] [--globals-dir=<dir>] [--quiet]
# Exit:    0 written, no-op, or dry run · 1 refused (bad JSON / wrong shape / missing target) ·
#          2 usage error

set -uo pipefail
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ${OSTYPE:-} != msys ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
export LC_ALL=C

# Symlink-resolved: ~/.claude/scripts/<name> links into this repo (see CONTRIBUTING
# § "Scripts run from two places"). Gate: lint-setup-contracts.sh Rule 10.
_ss="${BASH_SOURCE[0]}"
while [ -L "$_ss" ]; do _sd="$(cd -P "$(dirname "$_ss")" && pwd)"; _ss="$(readlink "$_ss")"; case "$_ss" in /*) ;; *) _ss="$_sd/$_ss" ;; esac; done
REPO_ROOT="$(cd -P "$(dirname "$_ss")/.." && pwd)"; unset _ss _sd

if [ $# -lt 1 ]; then
  echo "Usage: $0 <target-repo> [--apply] [--globals-dir=<dir>] [--quiet]" >&2; exit 2
fi
TARGET="$1"; shift
APPLY=0; QUIET=0; SMALL=0; GLOBALS_DIR="$REPO_ROOT/commands"
while [ $# -gt 0 ]; do
  case "$1" in
    --apply) APPLY=1; shift ;;
    --quiet) QUIET=1; shift ;;
    --small-window) SMALL=1; shift ;;
    --globals-dir=*) GLOBALS_DIR="${1#*=}"; shift ;;
    *) echo "unknown arg: $1" >&2; exit 2 ;;
  esac
done
[ -d "$TARGET" ] || { echo "ERR: target not found: $TARGET" >&2; exit 1; }
LEVELS_FILE="$REPO_ROOT/templates/governance/visibility-levels.json"
[ -f "$LEVELS_FILE" ] || { echo "ERR: levels registry missing: $LEVELS_FILE" >&2; exit 1; }

TARGET="$TARGET" SMALL="$SMALL" APPLY="$APPLY" QUIET="$QUIET" GLOBALS_DIR="$GLOBALS_DIR" LEVELS_FILE="$LEVELS_FILE" \
python3 - <<'PY'
import os, re, sys, glob, json, time, shutil, tempfile, fnmatch

T, APPLY, QUIET = os.environ["TARGET"], os.environ["APPLY"] == "1", os.environ["QUIET"] == "1"
def say(m):
    if not QUIET: print(m)

levels = json.load(open(os.environ["LEVELS_FILE"], encoding="utf-8"))
FRONT, VALUE = set(levels.get("front_door", [])), levels.get("level_b_override", "name-only")
SMALL = os.environ["SMALL"] == "1"
FRACTION = levels.get("listing_fraction")
def way_in(n, files):   # listed with its description: a person's own words must be able to reach it
    if n in FRONT: return True
    if SMALL: return False
    if any(f.endswith("/SKILL.md") for f in files): return n in levels.get("way_in_skills", []) or n.endswith("-facts")
    return n in levels.get("helper_commands_but", []) or not any(fnmatch.fnmatch(n, p) for p in levels.get("helper_commands", []))

def fm(f):
    try: lines = open(f, encoding="utf-8").read().split("\n")
    except OSError: return {}
    if not lines or lines[0].strip() != "---": return {}
    d = {}
    for l in lines[1:]:
        if l.strip() == "---": break
        m = re.match(r"^([A-Za-z][A-Za-z0-9_-]*):[ \t]*(.*)$", l)
        if m: d[m.group(1)] = m.group(2).strip().strip("\"'")
    return d

def is_d(f): return fm(f).get("disable-model-invocation", "").lower() in ("true", "yes", "on")

# name → [files] ; a name is D if ANY file that provides it is D (the cautious reading)
src = {}
def add(n, f): src.setdefault(n, []).append(f)
for f in sorted(glob.glob(os.path.join(os.environ["GLOBALS_DIR"], "*.md"))): add(os.path.basename(f)[:-3], f)
for f in sorted(glob.glob(os.path.join(T, ".claude", "commands", "*.md"))): add(os.path.basename(f)[:-3], f)
for f in sorted(glob.glob(os.path.join(T, ".claude", "skills", "*", "SKILL.md"))):
    add(fm(f).get("name") or os.path.basename(os.path.dirname(f)), f)

D = sorted(n for n in src if any(is_d(f) for f in src[n]))
A = sorted(n for n in src if n not in D and way_in(n, src[n]))
B = sorted(n for n in src if n not in D and n not in A)

sp, lp = os.path.join(T, ".claude", "settings.json"), os.path.join(T, ".claude", "settings.local.json")
raw, data = None, {}
if os.path.exists(sp):
    raw = open(sp, encoding="utf-8").read()
    try: data = json.loads(raw)
    except ValueError as e:
        print("REFUSED — .claude/settings.json is not valid JSON (%s); nothing written." % e); sys.exit(1)
    if not isinstance(data, dict):
        print("REFUSED — .claude/settings.json is not a JSON object; nothing written."); sys.exit(1)
cur = data.get("skillOverrides")
if cur is not None and not isinstance(cur, dict):
    print("REFUSED — skillOverrides in .claude/settings.json is %s, not a {name: value} map. Claude "
          "Code reads only the map form; it is the owner's to fix, so nothing was written."
          % type(cur).__name__); sys.exit(1)
owner = dict(cur or {})
if os.path.exists(lp):
    try:
        lo = json.load(open(lp, encoding="utf-8")).get("skillOverrides")
        if isinstance(lo, dict): owner.update(lo)
    except (ValueError, AttributeError): pass

add_names = [n for n in B if n not in owner]
kept = [n for n in B if n in owner and owner[n] != VALUE]
say("skill overrides — %s" % T)
say("  installed names %d: %d ways in (full description), %d helpers (B, name-only), %d D "
    "(disable-model-invocation — never listed)" % (len(src), len(A), len(B), len(D)))
say("  B already in the settings: %d %s, %d with another value (the owner's, kept%s)"
    % (len(B) - len(add_names) - len(kept), VALUE, len(kept), (": " + ", ".join(kept[:8])) if kept else ""))
set_fraction = FRACTION if not SMALL and "skillListingBudgetFraction" not in data else None
if not add_names and set_fraction is None:
    say("  NO-OP — every B name already has an entry; settings.json not touched."); sys.exit(0)
if not APPLY:
    say("  would ADD %d entries (dry run — re-run with --apply): %s%s"
        % (len(add_names), ", ".join(add_names[:12]), " …" if len(add_names) > 12 else "")); sys.exit(0)

new = dict(cur or {})
for n in add_names: new[n] = VALUE
if new: data["skillOverrides"] = new
if set_fraction is not None: data["skillListingBudgetFraction"] = set_fraction
indent = 2
if raw:
    m = re.search(r"\n([ \t]+)\"", raw)
    if m: indent = m.group(1) if "\t" in m.group(1) else len(m.group(1))
text = json.dumps(data, indent=indent, ensure_ascii=False) + "\n"
os.makedirs(os.path.dirname(sp), exist_ok=True)
if raw is not None:
    bdir = os.path.join(T, ".claude", "backups", "skill-overrides-" + time.strftime("%Y%m%d-%H%M%S"))
    os.makedirs(bdir, exist_ok=True); shutil.copy2(sp, os.path.join(bdir, "settings.json"))
fd, tmp = tempfile.mkstemp(dir=os.path.dirname(sp), prefix=".settings.", suffix=".tmp")
with os.fdopen(fd, "w", encoding="utf-8") as h: h.write(text)
os.replace(tmp, sp)
say("  ADDED %d name-only entries to .claude/settings.json%s"
    % (len(add_names), (" (backup: %s)" % os.path.relpath(bdir, T).replace(os.sep, "/")) if raw is not None else " (new file)"))
PY
rc=$?
[ $rc -eq 0 ] || exit $rc
# What Claude Code would actually list now — one formula, owned by the budget lint.
if [ "$QUIET" -eq 0 ] && [ -f "$REPO_ROOT/scripts/lint-description-budget.sh" ]; then
  bash "$REPO_ROOT/scripts/lint-description-budget.sh" --target="$TARGET" --globals-dir="$GLOBALS_DIR" || true
fi
exit 0
