#!/usr/bin/env python3
"""card-sessions.py — open, wait on, read and answer the background session that builds one card.

Usage:  card-sessions.py open <card-key> <ref> --title=<words> --mode=<permission mode> --model=<model>
                              [--effort=<level>] [--words="--test=once …"] [--beside="<keys, what they touch>"]
                              [--no-worktree] [--repo=<dir>]        → prints the session's id
        card-sessions.py wait <id>… [--quiet=1200] [--every=60]     → ends when one of them stops
        card-sessions.py last <id>                                  → its last words
        card-sessions.py resume <id> "<what to do>" [--repo=<dir>]  → stops it first, then wakes the same one

A copy ships to every project as .claude/scripts/card-sessions.py; the two files stay byte-identical.

WHY A SCRIPT. `/task`'s dispatcher used to write each of these by hand from a recipe, and each one failed
once, silently (2026-12-23):
  * the wait read `state` alone. A session whose turn is over still says `working` while a server it left
    running holds it: a card that ended at 03:18 was seen at 06:00. So the transcript is read as well.
  * a session resumed while its process was still going down became a COPY under a new id. So the resume
    waits until the process is gone.
  * a session was listed as working with no process and no transcript: it had never begun, and nothing ended the
    wait (2026-12-25). So one that has neither two minutes after it was opened is told.
  * a finished session may stay listed as working with nothing left to run, and was told only after --quiet
    (2026-12-25: 20 minutes). So an idle one whose process has no child is over as soon as its turn is.
  * what the session is told (nobody answers, repair your own locked test, one round and one reader) was retyped
    each time, and differed. So the opening line is here.

A session is over when `claude agents` says so (blocked, done, stopped, failed, missing) or when its last
turn ended, no agent of it still works, and nothing was written for --quiet seconds: a session waiting for
its own long test is silent too, and is not over.
Exit codes: 0 done · 1 refused, with why · 2 usage.
"""
import argparse
import datetime
import glob
import json
import os
import re
import shutil
import subprocess
import sys
import time

TAIL = 400_000                                                      # bytes of a transcript that hold its last turn
UNBORN = 120                                                        # seconds a session has to begin
OPENING = ("/task {ref}{words} This session is the card's own: build this one card here and open no session. "
           "Nobody is watching to answer: settle every technical point yourself, and hold back only the piece a business "
           "question changes. Open the PR into the branch you were cut from only; the session that opened you joins the "
           "batch onto the integration branch once. Stop every server you started before you end, and leave the card's "
           "worktree: the session that opened you reads the card there, then removes it.{beside}")


class Refused(Exception):
    pass


def claude(*args, cwd=None):
    try:
        return subprocess.run([shutil.which("claude") or "claude", *args], capture_output=True, text=True, cwd=cwd, timeout=120)
    except FileNotFoundError:
        raise Refused("`claude` is not on the PATH: build the cards in this session, one after another")
    except subprocess.TimeoutExpired:
        raise Refused("`claude %s` did not answer in two minutes" % args[0])


def sessions():
    """-> {id: the session's row}, or None when the list could not be read this time."""
    try:
        rows = json.loads(claude("agents", "--json", "--all").stdout)
    except (ValueError, Refused):
        return None
    return {r["id"]: r for r in rows if isinstance(r, dict) and r.get("id")}


def row_of(known, ident):
    """The session by its short id or by its full one: a brief may hold either."""
    return known.get(ident) or next((r for r in known.values() if r.get("sessionId") == ident), None)


def transcript(row_or_id):
    full = row_or_id.get("sessionId") if isinstance(row_or_id, dict) else row_or_id
    root = os.environ.get("CLAUDE_CONFIG_DIR") or os.path.expanduser("~/.claude")
    found = glob.glob(os.path.join(root, "projects", "*", (full or "?") + "*.jsonl"))
    return max(found, key=os.path.getmtime) if found else None


def rows_of(path):
    with open(path, "rb") as f:
        size = os.path.getsize(path)
        f.seek(max(0, size - TAIL))
        lines = f.read().decode("utf-8", "replace").split("\n")
    for line in lines[1:] if size > TAIL else lines:
        try:
            row = json.loads(line)
        except ValueError:
            continue
        if isinstance(row, dict) and not row.get("isSidechain"):
            yield row


def turn_over(path, quiet):
    if time.time() - os.path.getmtime(path) < quiet:
        return False
    over = False
    for row in rows_of(path):
        if row.get("subtype") == "turn_duration":
            over = not row.get("pendingBackgroundAgentCount")
        elif row.get("type") in ("user", "assistant"):
            over = False
    return over


def runs_nothing(pid):
    """Whether the session's process is seen and has no child: a test it waits for would be one."""
    try:
        seen = subprocess.run(["ps", "-A", "-o", "pid=,ppid="], capture_output=True, text=True, timeout=30).stdout
    except (OSError, subprocess.TimeoutExpired):
        return False
    rows = [line.split() for line in seen.splitlines()]
    return any(r[0] == str(pid) for r in rows) and not any(r[1] == str(pid) for r in rows)


def why_over(known, ident, quiet):
    """-> why this session is over, or None while it works."""
    row = row_of(known, ident)
    state = row.get("state") if row else "missing"
    if state != "working":
        return state or "ended"
    path = transcript(row)
    if not path and not row.get("pid") and time.time() - row.get("startedAt", 0) / 1000 > UNBORN:
        return "never started (no process, no transcript): stop it and open the card again"
    if row.get("status") == "idle" and row.get("pid") and runs_nothing(row["pid"]):
        quiet = min(quiet, 30)
    return "its last turn is over (still listed as working)" if path and turn_over(path, quiet) else None


def last_words(ident):
    known = sessions() or {}
    path = transcript(row_of(known, ident) or ident)
    if not path:
        raise Refused("no transcript of session %s on this machine" % ident)
    said = None
    for row in rows_of(path):
        content = (row.get("message") or {}).get("content")
        if row.get("type") == "assistant" and isinstance(content, list):
            texts = [c.get("text") for c in content if isinstance(c, dict) and c.get("type") == "text" and c.get("text")]
            said = (row.get("timestamp"), "\n".join(texts)) if texts else said
    if not said:
        raise Refused("session %s has said nothing in its last %d KB" % (ident, TAIL // 1000))
    return "%s\n%s" % said


def started(run):
    found = re.search(r"backgrounded\D*?([0-9a-f]{8})\b", re.sub(r"\x1b\[[0-9;]*m", "", run.stdout + run.stderr))
    if not found:
        raise Refused("no session was started: " + (run.stderr or run.stdout).strip()[:400])
    return found.group(1)


def main_checkout(repo):
    run = subprocess.run(["git", "-C", repo, "worktree", "list", "--porcelain"], capture_output=True, text=True)
    first = run.stdout.split("\n", 1)[0]
    if run.returncode or not first.startswith("worktree "):
        raise Refused("%s is not in a git repository" % repo)
    return first[len("worktree "):]


def note_session(repo, key, ident):
    """The session's id in the card's brief, above its first blank line: the newest replaces the last."""
    brief = os.path.join(repo, "ops-local", "refine", key, "brief.md")
    if not os.path.isfile(brief):
        return "no brief.md for %s: write `session: %s` where the card's record is" % (key, ident)
    text = open(brief, encoding="utf-8").read()
    head, sep, rest = text.partition("\n\n")
    line = "session: %s (opened %s)" % (ident, datetime.date.today().isoformat())
    head = re.sub(r"^session:.*$", line, head, count=1, flags=re.M) if re.search(r"^session:", head, re.M) \
        else head.rstrip("\n") + "\n" + line
    with open(brief, "w", encoding="utf-8", newline="\n") as f:
        f.write(head + sep + rest)
    return None


def cmd_open(a):
    repo = main_checkout(a.repo)
    prompt = OPENING.format(ref=a.ref, words=" " + with_test_word(a.words),
                            beside=" Cards in flight beside you, not yours to build: %s." % a.beside.rstrip(".") if a.beside else "")
    args = ["--bg", "--name", ("%s %s" % (a.key, a.title)).strip(), "--permission-mode", a.mode, "--model", a.model]
    args += ["--effort", a.effort] if a.effort else []
    args += [] if a.no_worktree else ["--settings", '{"worktree":{"bgIsolation":"none"}}']
    ident = started(claude(*args, prompt, cwd=repo))
    print(ident)
    missing = note_session(repo, a.key, ident)
    if missing:
        print(missing, file=sys.stderr)


def with_test_word(words):
    """A card opened here is one of a batch, tested whole once it is joined: with no test word it would take the
    project's own default, and each card would run the branch's whole selection by itself."""
    words = words.strip()
    return words if "--test=" in words else (words + " --test=once").strip()


def cmd_wait(a):
    seen = {}
    while True:
        known = sessions()
        if known is not None:                                       # a list that could not be read says nothing
            for ident in a.id:
                why = why_over(known, ident, a.quiet)
                seen[ident] = seen.get(ident, 0) + 1 if why else 0
                if seen[ident] >= 2:                                # twice: a state flickers between two turns
                    print("%s: %s" % (ident, why))
                    return
        time.sleep(a.every)


def cmd_resume(a):
    known = sessions()
    if known is None:
        raise Refused("`claude agents` could not be read; nothing was stopped or resumed")
    row = row_of(known, a.id)
    if not row or not row.get("sessionId"):
        raise Refused("no session %s on this machine" % a.id)
    short = row["id"]
    if row.get("pid") or row.get("state") in ("working", "blocked"):
        claude("stop", short)
        for _ in range(60):
            now = (sessions() or {short: row}).get(short) or {}
            if not now.get("pid") and now.get("state") not in ("working", "blocked"):
                break
            time.sleep(1)
        else:
            raise Refused("session %s did not stop in a minute: resuming it now would open a copy" % short)
    ident = started(claude("--bg", "--resume", row["sessionId"], a.text, cwd=row.get("cwd") or a.repo))
    print(ident)
    if ident != short:
        # Claude Code may open the conversation again under a new id: the brief follows it
        repo = main_checkout(row.get("cwd") or a.repo)
        for brief in glob.glob(os.path.join(repo, "ops-local", "refine", "*", "brief.md")):
            if re.search(r"^session: *%s" % re.escape(short), open(brief, encoding="utf-8").read(), re.M):
                note_session(repo, os.path.basename(os.path.dirname(brief)), ident)
        print("the same conversation goes on as %s (was %s)" % (ident, short), file=sys.stderr)


def main(argv):
    p = argparse.ArgumentParser(prog="card-sessions.py", description="The background session that builds one card.")
    sub = p.add_subparsers(dest="cmd", required=True)
    o = sub.add_parser("open")
    o.add_argument("key"), o.add_argument("ref")
    for name in ("title", "mode", "model"):
        o.add_argument("--" + name, required=True)
    for name in ("effort", "words", "beside"):
        o.add_argument("--" + name, default="")
    o.add_argument("--no-worktree", action="store_true")
    w = sub.add_parser("wait")
    w.add_argument("id", nargs="+")
    w.add_argument("--quiet", type=float, default=1200), w.add_argument("--every", type=float, default=60)
    sub.add_parser("last").add_argument("id")
    r = sub.add_parser("resume")
    r.add_argument("id"), r.add_argument("text")
    for s in (o, r):
        s.add_argument("--repo", default=".")
    a = p.parse_args(argv)
    try:
        {"open": cmd_open, "wait": cmd_wait, "last": lambda x: print(last_words(x.id)), "resume": cmd_resume}[a.cmd](a)
    except Refused as why:
        print("card-sessions: %s" % why, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
