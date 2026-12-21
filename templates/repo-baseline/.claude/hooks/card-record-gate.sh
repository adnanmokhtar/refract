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
#   - a PR opened: `gh pr create` / `gh pr new` in a Bash command (also after `gh -R <repo>`), or a
#     GitHub MCP tool whose name holds `create_pull_request`;
#   - a Trello REST move to the review list from Bash — `…/1/cards/<id>?idList=<reviewListId>` (query,
#     `-d`, JSON body) or `…/1/cards/<id>/idList?value=<reviewListId>`;
#   - a tracker MCP call (`mcp__…`) whose tool_input carries `idList` / `listId` equal to
#     `reviewListId`, or `status` / `state` / `transition` / `transitionName` / `listName` equal to the
#     `review` list name (case-insensitive) — both read from `.claude/task-flow.json`. No
#     `reviewListId` → a list-id move is not recognised (the name → id lookup is the tracker's).
# WHICH CARD. A record folder in the main checkout's `ops-local/refine/<card-key>/`.
#   - A PR: the folder whose brief.md says `branch: <b>`, b being a literal `--head`/`-H` (or the MCP
#     call's `head`), else the branch checked out where the command runs — the directory a leading
#     `cd <dir> &&` / `cd <dir> ||` / `cd <dir>;` names, else the payload `cwd`. So `--head "$B"`, no
#     `--head`, and `cd <wt> || exit 1; gh pr create` are all gated. A branch no brief names — a docs PR,
#     a merge/conflict branch — is not a card: allowed.
#   - A move: the folder named by an IDENTIFYING field of the call only — the REST URL's card id, or the
#     MCP call's cardId / idCard / card_id / id / shortLink / issueKey / issueId / key / task_id / taskId
#     / number — equal to the folder name or to a value on the brief's `card-id:` header line. Never a
#     destination field (a list name appears in many briefs' headers). No folder → allowed.
# The check runs in the worktree that has the card's branch checked out, against the merge-base with
# `git.branchFrom` (default origin/main), using the main checkout's requirements-check.py (else the
# global one) — never the card worktree's copy, which the builder can edit. A copy older than
# record 8 (no --session) → block: stale install.
# Only the CURRENT build's stamps are held to this session (an earlier build — a card back from QA —
# was reviewed in its own session). A card whose current build ran in another session is refused, and
# the message names that session (brief.md `session:`): the PR and the move belong there, or the
# reviewers run again here. Not seen: a `cd` whose directory is a shell variable (`cd "$WT" && …`)
# resolves to the payload cwd.
# Opt out per project: create .claude/.no-card-record-gate

set -uo pipefail

[ -f ".claude/.no-card-record-gate" ] && exit 0
payload=$(cat)
# Fast path: no python for a command that opens no PR and moves no card.
case "$payload" in
  *gh*pr*create*|*gh*pr*new*|*mcp__*|*api.trello.com*) ;;
  *) exit 0 ;;
esac
if ! command -v python3 >/dev/null 2>&1; then
  case "$payload" in
    *'gh pr create'*|*'gh pr new'*|*create_pull_request*)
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


ID_KEYS = ("cardId", "idCard", "card_id", "id", "shortLink", "issueKey", "issueId", "issue_id", "key",
           "task_id", "taskId", "number", "issue_number")
kind, where, heads, hints, listed = None, cwd, [], [], ""
if tool == "Bash":
    cmd = str(ti.get("command") or "")
    m = re.match(r"\s*cd\s+(\"[^\"]+\"|\x27[^\x27]+\x27|[^\s;&|]+)\s*(?:&&|\|\||;)", cmd)
    if m:
        d = os.path.expanduser(m.group(1).strip("\"\x27"))
        d = d if os.path.isabs(d) else os.path.join(cwd, d)
        where = d if os.path.isdir(d) else cwd
    if re.search(r"(^|[;&|(]\s*|\s)gh\s+(?:(?:-R|--repo)[ =]\S+\s+)?pr\s+(?:create|new)\b", cmd):
        kind = "pr"
        h = re.search(r"(?:--head[ =]|-H\s+)(\S+)", cmd)
        if h and not re.search(r"[$`]", h.group(1)):
            heads.append(h.group(1).strip("\"\x27").split(":")[-1])
    else:
        c = re.search(r"api\.trello\.com/1/cards/([A-Za-z0-9]+)(/idList\b)?", cmd)
        lst = re.search(r"\bidList[=\"\x27:\s]+([A-Za-z0-9]+)", cmd)
        if c and c.group(2):
            lst = re.search(r"\bvalue[=\"\x27:\s]+([A-Za-z0-9]+)", cmd) or lst
        if c and lst:
            kind, hints, listed = "move?", [c.group(1)], lst.group(1)
elif tool.startswith("mcp__") and "create_pull_request" in tool:
    kind = "pr"
    if str(ti.get("head") or ""):
        heads.append(str(ti["head"]).split(":")[-1])
elif tool.startswith("mcp__"):
    kind = "move?"
    hints = [str(ti[k]).strip() for k in ID_KEYS if isinstance(ti.get(k), (str, int)) and str(ti[k]).strip()]
if not kind or not os.path.isdir(where):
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


def header_value(head, key):
    m = [re.search(r"(?:^|[\s·])%s\s*:\s*`?([^`·\n]+)" % key, l) for l in head]
    return next((x.group(1).strip() for x in m if x), "")


refine = os.path.join(main, "ops-local", "refine")
briefs = []
for name in sorted(os.listdir(refine)) if os.path.isdir(refine) else []:
    path = os.path.join(refine, name, "brief.md")
    if os.path.isfile(path):
        head = open(path, encoding="utf-8", errors="replace").read().split("\n")[:15]
        ids = set(re.findall(r"[A-Za-z0-9][\w-]*", " ".join(re.findall(r"(?:^|[\s·])card-id\s*:\s*([^\n]+)", "\n".join(head)))))
        briefs.append({"name": name, "path": os.path.dirname(path), "ids": ids | {name},
                       "branch": header_value(head, "branch").split()[0] if header_value(head, "branch") else "",
                       "session": header_value(head, "session").split()[0] if header_value(head, "session") else ""})
card_brief = None
if kind == "move":
    card_brief = next((b for b in briefs if any(h in b["ids"] for h in hints)), None)
else:
    here = git(where, "rev-parse", "--abbrev-ref", "HEAD")
    for cand in heads or ([here] if here and here != "HEAD" else []):   # a literal head names the PR exactly
        card_brief = next((b for b in briefs if b["branch"] == cand), None)
        if card_brief:
            break
if card_brief is None:
    sys.exit(0)
folder, branch = card_brief["path"], card_brief["branch"]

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
lines = ["its run record does not hold:"] + (out[:20] or [(r.stdout + r.stderr).strip()[-600:]])
if any("not in this one" in l for l in out):
    own = card_brief["session"]
    lines.append("Its reviewers ran in another session%s. Open the PR or move the card from the session that built it%s, "
                 "or dispatch plan-critic and every reviewer again in this one." % (
                     " (brief.md `session: %s`)" % own if own else "",
                     " (`claude --resume %s`)" % own if own else ""))
else:
    lines.append("Build the card through its routed command (/task Phase 4) in this session, close each finding, then try again.")
block(lines)
'
