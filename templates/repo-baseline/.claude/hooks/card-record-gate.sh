#!/usr/bin/env bash
# PreToolUse hook (Bash · mcp__.*) — a card's PR is not opened, and the card is not moved to the
# review list, while its run record does not hold.
# Exit 2 = block (Claude sees the stderr reason). Exit 0 = allow.
#
# WHY A HOOK. `/task` Phase 6 runs the closure check (requirements-check.py) itself, so the session
# whose work is judged also chooses where the check reads Claude Code's transcripts from: a session
# that writes the three files a stamp rests on into a folder of its own, and points
# CLAUDE_CONFIG_DIR there, passes. This hook runs the same check with what only Claude Code writes —
# the hook input's `session_id` and `transcript_path` — and without CLAUDE_CONFIG_DIR from the
# environment: every reviewer stamp must come from THIS session's own `subagents/` folder, under the
# config root its transcript lies in.
#
# WHEN.
#   - `gh pr create` in a Bash command;
#   - a Trello REST move (`api.trello.com/1/cards/<id>` carrying `idList=<reviewListId>`);
#   - a tracker MCP call (`mcp__…`) whose tool_input carries `idList` / `listId` equal to
#     `reviewListId`, or `status` / `state` / `transition` / `transitionName` / `listName` equal to the
#     `review` list name (case-insensitive) — both read from `.claude/task-flow.json`. No
#     `reviewListId` → a Trello list-id move is not recognised (the name → id lookup is the
#     tracker's), only the PR and the name-based moves are gated.
# WHICH CARD. The record folder in the main checkout's `ops-local/refine/<card-key>/`: for a move,
# the folder whose name — or whose brief header — carries a value of the call (the card key or id);
# otherwise the one whose brief.md says `branch: <b>`, b being `--head`/`-H`, else the branch of the
# directory a leading `cd <dir> &&` names, else of the payload `cwd`. No folder → not a card → allow.
# The check runs in the worktree that has the card's branch checked out, against the merge-base with
# `git.branchFrom` (default origin/main), using the main checkout's requirements-check.py (else the
# global one) — never the card worktree's copy, which the builder can edit. A copy older than
# record 8 (no --session) → block: stale install.
# A card built in a background session and moved from another session is refused: its stamps were
# made in the build session, so the move belongs there.
# Opt out per project: create .claude/.no-card-record-gate

set -uo pipefail

[ -f ".claude/.no-card-record-gate" ] && exit 0
payload=$(cat)
# Fast path: no python for a command that opens no PR and moves no card.
case "$payload" in
  *gh*pr*create*|*mcp__*|*api.trello.com*) ;;
  *) exit 0 ;;
esac
if ! command -v python3 >/dev/null 2>&1; then
  case "$payload" in
    *'gh pr create'*)
      echo "Blocked by card-record-gate: python3 is missing, so the card's run record cannot be checked before its PR opens." >&2
      exit 2 ;;
  esac
  exit 0
fi

printf '%s' "$payload" | python3 -c '
import json, os, re, subprocess, sys

try:
    p = json.loads(sys.stdin.read() or "{}")
except ValueError:
    sys.exit(0)
tool, ti = p.get("tool_name") or "", p.get("tool_input") or {}
cwd = p.get("cwd") or os.getcwd()
sid, transcript = str(p.get("session_id") or ""), str(p.get("transcript_path") or "")


def git(d, *a):
    r = subprocess.run(["git", "-C", d] + list(a), capture_output=True, text=True)
    return r.stdout.strip() if r.returncode == 0 else ""


def main_of(d):
    common = git(d, "rev-parse", "--git-common-dir")
    if not common:
        return ""
    if not os.path.isabs(common):
        common = os.path.join(d, common)
    return os.path.dirname(os.path.realpath(common))


def load(path):
    try:
        return json.load(open(path))
    except (OSError, ValueError):
        return {}


kind, where, branch, hints = None, cwd, "", []
if tool == "Bash":
    cmd = str(ti.get("command") or "")
    m = re.match(r"\s*cd\s+(\"[^\"]+\"|\x27[^\x27]+\x27|\S+)\s*&&", cmd)
    if m:
        d = os.path.expanduser(m.group(1).strip("\"\x27"))
        where = d if os.path.isabs(d) else os.path.join(cwd, d)
    if re.search(r"(^|[;&|(]\s*|\s)gh\s+pr\s+create\b", cmd):
        kind = "pr"
        h = re.search(r"(?:--head[ =]|-H\s+)(\S+)", cmd)
        if h:
            branch = h.group(1).strip("\"\x27").split(":")[-1]
    else:
        c = re.search(r"api\.trello\.com/1/cards/([A-Za-z0-9_-]+)", cmd)
        lst = re.search(r"idList[=\"\x27:\s]+([A-Za-z0-9]+)", cmd)
        if c and lst:
            kind, hints = "move?", [c.group(1)]
            listed = lst.group(1)
elif tool.startswith("mcp__"):
    kind = "move?"
    hints = [str(v) for v in ti.values() if isinstance(v, (str, int)) and len(str(v)) >= 3]
if not kind:
    sys.exit(0)
if not os.path.isdir(where):
    sys.exit(0)
main = main_of(where)
if not main:
    sys.exit(0)
flow = load(os.path.join(main, ".claude", "task-flow.json"))
if kind == "move?":
    review_id, review_name = str(flow.get("reviewListId") or ""), str(flow.get("review") or "").casefold()
    if tool == "Bash":
        moved = bool(review_id) and listed == review_id
    else:
        moved = bool(review_id) and str(ti.get("idList") or ti.get("listId") or "") == review_id
        moved = moved or bool(review_name) and any(
            isinstance(ti.get(k), str) and ti[k].strip().casefold() == review_name
            for k in ("status", "state", "transition", "transitionName", "listName"))
    if not moved:
        sys.exit(0)
    kind = "move"

refine = os.path.join(main, "ops-local", "refine")
briefs = []
for name in sorted(os.listdir(refine)) if os.path.isdir(refine) else []:
    path = os.path.join(refine, name, "brief.md")
    if os.path.isfile(path):
        head = open(path, encoding="utf-8", errors="replace").read().split("\n")[:15]
        m = [re.search(r"(?:^|[\s·])branch\s*:\s*`?([^\s`·]+)", l) for l in head]
        briefs.append((name, os.path.dirname(path), "\n".join(head), next((x.group(1) for x in m if x), "")))
folder = None
for name, path, head, b in briefs if kind == "move" else []:
    if any(h == name or re.search(r"(?<![\w-])%s(?![\w-])" % re.escape(h), head) for h in hints):
        folder, branch = path, b
        break
if folder is None:
    branch = branch or git(where, "rev-parse", "--abbrev-ref", "HEAD")
    folder = next((path for name, path, head, b in briefs if branch and b == branch), None)
if folder is None:
    sys.exit(0)

what = "the PR" if kind == "pr" else "the move to the review list"
card = os.path.basename(folder)


def block(lines):
    print("Blocked by card-record-gate: %s for card %s — %s" % (what, card, lines[0]), file=sys.stderr)
    for l in lines[1:]:
        print(l, file=sys.stderr)
    sys.exit(2)


# the worktree that has the card branch checked out
wt = ""
cur = None
for line in git(main, "worktree", "list", "--porcelain").split("\n"):
    if line.startswith("worktree "):
        cur = line[len("worktree "):]
    elif line == "branch refs/heads/%s" % branch and cur:
        wt = cur
if not wt:
    block(["its branch `%s` is checked out in no worktree of %s, and the check reads the card commits there." % (branch, main)])

script = os.path.join(main, ".claude", "scripts", "requirements-check.py")
if not os.path.isfile(script):
    script = os.path.expanduser("~/.claude/scripts/requirements-check.py")
ver = subprocess.run([sys.executable, script, "--version"], capture_output=True, text=True).stdout if os.path.isfile(script) else ""
m = re.match(r"requirements-check record (\d+)\s*$", ver)
if not m or int(m.group(1)) < 8:
    block(["the closure check here (%s) predates the session-bound record (record 8)." % script,
           "Stale install: run /setup-project --refresh, then try again."])
if not re.fullmatch(r"[A-Za-z0-9_-]+", sid):
    block(["the hook input carries no session id, so the stamps cannot be held to this session."])

ref = str((flow.get("git") or {}).get("branchFrom") or "origin/main")
fork = git(wt, "merge-base", "HEAD", ref) or ref
args = [sys.executable, script, folder, "--record-only", "--diff=" + fork, "--worktree=" + wt, "--session=" + sid]
if transcript and os.path.basename(transcript) == sid + ".jsonl" and os.path.isfile(transcript):
    args.append("--session-transcript=" + transcript)
env = {k: v for k, v in os.environ.items() if k != "CLAUDE_CONFIG_DIR"}
r = subprocess.run(args, capture_output=True, text=True, env=env, cwd=main)
if r.returncode == 0:
    sys.exit(0)
out = [l for l in (r.stdout + r.stderr).split("\n") if l.startswith(("RECORD", "run record:", "requirements-check:"))]
block(["its run record does not hold:"] + (out[:20] or [(r.stdout + r.stderr).strip()[-600:]])
      + ["Build the card through its routed command (/task Phase 4) in this session, close each finding, then try again."])
'
