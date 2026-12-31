#!/usr/bin/env python3
"""remember.py — what a person said once speaks up by itself each time the work touches it.

Usage:  remember.py for "<the ask>" [<path> …]   what was said before about these words and files
        remember.py check                         can each entry still speak? exit 1 names those that cannot
        remember.py said [<days>]                 the messages of the last days (1) that teach a way of working
        remember.py --hook                        a UserPromptSubmit payload on stdin; prints what the session is told

A person who works with a colleague says a thing once: "what touches links breaks on a customer's own domain, mind it". Written
as one more sentence among the rules, it is read and forgotten. `.claude/remember.json` ties it to what wakes it:

    {"<short name>": {"do": "<what to do or look at, and why>", "said": "<date>",
                      "asks": "<pattern of the ask's words>", "files": "<path pattern>", "lines": "<pattern of a changed line>"}}

One of the three patterns is enough. `asks` speaks as the message or the card arrives; `files` and `lines` speak in
`card-file.py ready` and `team`, and `card-file.py check` refuses a card whose "## Review" has no "- <short name>: <what was
done, or why it does not apply>". Keep an entry narrow: one that speaks on every task is read by nobody. What a test or a lint
can refuse is a test or a lint, never an entry. A door to open beside the usual one is `alsoWalk` (card-file.py).

The hook also hears a message that teaches ("mind this", "every time", «خلي بالك») and asks the session to settle, before its turn
ends, what it was: this task's, an aim, or something to keep, and where. Standard library only.
"""
import glob
import json
import os
import re
import subprocess
import sys
import tempfile
import time

TEACHES = re.compile(
    r"\b(?:from now on|every time|each time|always|never|remember|keep in mind|mind that|make sure|don'?t forget|we agreed)\b|"
    r"(?:خد|خلي|خلى|واخد|ناخد|حط)\s+(?:بالك|بالنا|في ودنك)|(?:ما\s*|م)تنسا?ش|(?:ما|لا)\s*تنسى|كل مر[ةه]|من هنا ورايح|دايما|اتفقنا|قاعد[ةه]|"
    r"(?:ما\s*)ينفعش|مينفعش|المفروض (?:انت|إنك|انك)", re.I)
NOTE = """The person may be teaching how they want the work done, not only asking for this piece. Before the turn ends, settle which:
- for this task only: do it;
- an aim, a worry, a feeling: let it guide what you choose; write no rule;
- about this person alone (how to talk to them): your own memory of them;
- to be minded each time: put it where it acts by itself, the first that fits: a test or a check that refuses; an entry of
  .claude/remember.json (`remember.py`), which speaks when a task touches it; the business's rules or a facts page; a line of the
  team's rules. Already written somewhere, and it did not act? Mend what let it pass; never write it twice.
Then think one step ahead of them: what else of this kind would they have to tell you next? Cover it in the same go.
Tell them in one line what you understood and what will now happen by itself."""


def entries(top):
    path = os.path.join(top, ".claude", "remember.json")
    if not os.path.isfile(path):
        return {}
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def minded(top, ask="", names=(), lines=()):
    """{short name: what to do} for each entry that these words, files or changed lines wake."""
    def woken(how):
        return any(how.get(key) and any(re.search(how[key], text, re.I if key == "asks" else 0) for text in texts)
                   for key, texts in (("asks", [ask]), ("files", names), ("lines", lines)))
    return {name: how.get("do", "") for name, how in entries(top).items() if woken(how)}


def broken(top):
    """What stops an entry from speaking: no pattern, one that does not compile, a path that is gone, nothing to do."""
    files = subprocess.run(["git", "-C", top, "ls-files"], capture_output=True, text=True, encoding="utf-8").stdout.splitlines()
    wrong = []
    for name, how in entries(top).items():
        given = [key for key in ("asks", "files", "lines") if how.get(key)]
        if not given:
            wrong.append(f"{name}: no `asks`, `files` or `lines`, so nothing wakes it")
        if len(how.get("do", "").split()) < 4:
            wrong.append(f"{name}: `do` does not say what to do")
        for key in given:
            try:
                pattern = re.compile(how[key])
            except re.error as e:
                wrong.append(f"{name}: `{key}` is no pattern ({e})")
                continue
            if key == "files" and not any(pattern.search(n) for n in files):
                wrong.append(f"{name}: no file of the repository matches `files`: what it named has moved")
    return wrong


def told(payload):
    """What the session hears beside the person's message."""
    ask = payload.get("prompt") or ""
    if not ask.strip() or ask.lstrip()[:1] in "<[":  # a notice of the tool, not a person
        return ""
    seen = os.path.join(tempfile.gettempdir(), "claude-remember", re.sub(r"[^\w.-]", "_", payload.get("session_id") or "none"))
    os.makedirs(seen, exist_ok=True)
    said = []
    for name, do in minded(os.getcwd(), ask).items():
        mark = os.path.join(seen, re.sub(r"\W", "_", name))
        if not os.path.exists(mark):  # once a session
            open(mark, "w").close()
            said.append(f"- {name}: {do}")
    parts = ["Said before, about what this message touches:\n" + "\n".join(said)] if said else []
    return "\n\n".join(parts + [NOTE] * bool(TEACHES.search(ask)))


def messages(top, days):
    """[(when, text)] a person typed in this project's sessions."""
    home = os.environ.get("CLAUDE_CONFIG_DIR") or os.path.expanduser("~/.claude")
    since, found = time.time() - days * 86400, {}
    for path in glob.glob(os.path.join(home, "projects", re.sub(r"[^A-Za-z0-9]", "-", os.path.realpath(top)) + "*", "*.jsonl")):
        if os.path.getmtime(path) < since:
            continue
        with open(path, encoding="utf-8", errors="replace") as f:
            for row in (json.loads(line) for line in f if '"type":"user"' in line and line.rstrip().endswith("}")):
                if row.get("isSidechain") or row.get("isMeta") or row.get("isCompactSummary"):
                    continue
                content = (row.get("message") or {}).get("content") or ""
                text = content if isinstance(content, str) else " ".join(p.get("text", "") for p in content if p.get("type") == "text")
                text = re.sub(r"<([\w-]+)[^>]*>.*?</\1>", "", text, flags=re.S).strip()
                when = row.get("timestamp", "")
                if text and text[0] not in "<[" and when >= time.strftime("%Y-%m-%dT%H:%M", time.gmtime(since)):
                    found.setdefault(text, when[:16])
    return sorted((when, text) for text, when in found.items())


def main(argv):
    top = subprocess.run(["git", "rev-parse", "--show-toplevel"], capture_output=True, text=True).stdout.strip() or os.getcwd()
    if argv == ["--hook"]:
        print(told(json.loads(sys.stdin.buffer.read().decode("utf-8", "replace") or "{}")))
        return 0
    if argv[:1] == ["for"] and len(argv) > 1:
        for name, do in minded(top, argv[1], argv[2:]).items():
            print(f"- {name}: {do}")
        return 0
    if argv == ["check"]:
        wrong = broken(top)
        print("\n".join(wrong) if wrong else f"{len(entries(top))} entries, each can speak")
        return 1 if wrong else 0
    if argv[:1] == ["said"] and len(argv) < 3 and all(a.isdigit() for a in argv[1:]):
        for when, text in messages(top, int((argv + ["1"])[1])):
            if TEACHES.search(text):
                print(when, " ".join(text.split())[:600])
        return 0
    print(__doc__.split("\n\n")[1], file=sys.stderr)
    return 2


if __name__ == "__main__":
    for stream in (sys.stdout, sys.stderr):
        stream.reconfigure(encoding="utf-8", newline="\n")
    sys.exit(main(sys.argv[1:]))
