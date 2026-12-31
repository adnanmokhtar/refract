#!/usr/bin/env python3
"""remember.py — what a person said once speaks up by itself each time the work touches it.

Usage:  remember.py for "<the ask>" [<path> …]   what was said before about these words and files
        remember.py check                         can each entry still speak? exit 1 names those that cannot
        remember.py said [<days>]                 the messages of the last days (1) that teach a way of working
        remember.py about <path> …                what is already decided about these files
        remember.py held <path> …                 the tests that hold the rules written about these files
        remember.py unnamed                       the business's rules that name no file, or one that is gone; exit 1 when there is any
        remember.py --hook                        a hook's payload on stdin; prints what the session is told

A person who works with a colleague says a thing once: "what touches links breaks on a customer's own domain, mind it". Written
as one more sentence among the rules, it is read and forgotten. `.claude/remember.json` ties it to what wakes it:

    {"<short name>": {"do": "<what to do or look at, and why>", "said": "<date>",
                      "asks": "<pattern of the ask's words>", "files": "<path pattern>", "lines": "<pattern of a changed line>"}}

One of the three patterns is enough. `asks` speaks as the message or the card arrives; `files` and `lines` speak in
`card-file.py ready` and `team`, and `card-file.py check` refuses a card whose "## Review" has no "- <short name>: <what was
done, or why it does not apply>". Keep an entry narrow: one that speaks on every task is read by nobody. What a test or a lint
can refuse is a test or a lint, never an entry. A door to open beside the usual one is `alsoWalk` (card-file.py).

A rule that must be looked for is a rule somebody forgets to look for. So the project's rules, facts, cards and decisions that name a
file in backticks come by themselves the first time a session, or a helper, opens or changes that file, by whatever tool: they are
read before anything there is called a fault, asked, or undone. A rule names its file when it is written, and the test that holds it:
that is all it costs, and a change of the file then meets both. A rule no code decides says so: `no code`.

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


SOURCE = r"[\w@.\[\]()/-]*[\w\])-]\.[a-z]{1,6}\b"
TEST = re.compile(r"(^|/)(tests?|__tests__|e2e)/|[._-](spec|test|e2e-spec|flow)\.\w+$|(^|/)test_\w+\.py$")
NO_CODE = re.compile(r"\b(no code|not built|not enforced)\b", re.I)  # said on the rule itself: nothing in the code to name
PLAIN = re.compile(r"^(index|types|utils|constants|main|app|config|schema|model|routes)\.\w+$")


def said_of(path):
    """[(line, text)] of a page: each bullet, row or paragraph."""
    found, held = [], None
    with open(path, encoding="utf-8", errors="replace") as f:
        for n, line in enumerate(list(f) + [""], 1):
            if not line.strip() or re.match(r"\s*(?:[-*]\s|\d+[.)]\s|\||#)", line):
                found += [held] if held else []
                held = [n, line.strip()] if line.strip() else None
            elif held:
                held[1] += " " + line.strip()
    return found


def cited(text):
    """The files a text names in backticks."""
    return [c for c in re.findall(f"`({SOURCE})(?::\\d[\\d,-]*)?`", text) if not PLAIN.match(c)]


def names_one(text, names):
    return any(n == c or n.endswith("/" + c) for c in cited(text) for n in names if "/" in n)


def book_of(top):
    """The page of the business's rules."""
    flow = os.path.join(top, ".claude", "task-flow.json")
    if os.path.isfile(flow):
        with open(flow, encoding="utf-8") as f:
            return json.load(f).get("rules") or "ai/business-rules.md"
    return "ai/business-rules.md"


def rules_on(top, names, pages=None):
    """[(page, line, text)] of each rule that names one of these files; every page of rules and facts, or the ones given."""
    pages = pages or [book_of(top), *(os.path.relpath(p, top).replace(os.sep, "/")
                                      for p in sorted(glob.glob(os.path.join(top, ".claude", "skills", "*-facts", "SKILL.md"))))]
    return [(page, n, text) for page in pages if os.path.isfile(os.path.join(top, page)) for n, text in said_of(os.path.join(top, page))
            if names_one(text, names)]


def tracked(top):
    return subprocess.run(["git", "-C", top, "ls-files"], capture_output=True, text=True, encoding="utf-8").stdout.splitlines()


def held(top, names):
    """The tests that hold the rules written about these files, by their whole path; a rule may give the name alone."""
    said = {c for _, _, text in rules_on(top, names) for c in cited(text) if TEST.search(c)}
    return [f for f in tracked(top) if TEST.search(f) and f not in names and any(f == c or f.endswith("/" + c) for c in said)]


def unnamed(top):
    """[(line, text, why)] of each rule of the business a change of its code would not meet."""
    book = os.path.join(top, book_of(top))
    ends = {"/".join(f.split("/")[i:]) for f in tracked(top) for i in range(f.count("/") + 1)}
    found = []
    for n, text in said_of(book) if os.path.isfile(book) else []:
        if not re.match(r"[-*]\s", text) or NO_CODE.search(text):
            continue
        files = cited(text)
        gone = [c for c in files if c not in ends]
        if gone or not [c for c in files if not TEST.search(c)]:
            found.append((n, text, "gone: " + ", ".join(gone) if gone else "names no file"))
    return found


def decided(top, names):
    """What the project's own pages decided about these files: its rules and facts in full, its cards and decisions by title."""
    names = [n for n in dict.fromkeys(names) if "/" in n]
    if not names:
        return []
    rel = lambda path: os.path.relpath(path, top).replace(os.sep, "/")
    rules = [f"- {text.lstrip('-* ')[:500]} ({page}:{n})" for page, n, text in rules_on(top, names)]
    titles = []
    for page in sorted(glob.glob(os.path.join(top, "ai", "cards", "*.md")) + glob.glob(os.path.join(top, "docs", "decisions", "*.md"))
                       + glob.glob(os.path.join(top, "ai", "decisions", "*.md")), key=os.path.getmtime, reverse=True):
        with open(page, encoding="utf-8", errors="replace") as f:
            text = f.read()
        if names_one(text, names):
            titles.append(f"- {rel(page)}: {(re.search(r'^# +(.+)$', text, re.M) or [0, ''])[1][:140]}")
    return rules[:8] + titles[:5]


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


def once(payload, name):
    """True the first time this session, or this helper of it, is told that."""
    who = re.sub(r"[^\w.-]", "_", (payload.get("session_id") or "none") + (payload.get("agent_id") or ""))
    seen = os.path.join(tempfile.gettempdir(), "claude-remember", who)
    os.makedirs(seen, exist_ok=True)
    try:
        open(os.path.join(seen, re.sub(r"\W", "_", name)[-180:]), "x").close()
    except FileExistsError:
        return False
    return True


def opening(payload):
    """What is already decided about the file a tool is about to open or change."""
    given = payload.get("tool_input") or {}
    cwd = payload.get("cwd") or os.getcwd()
    paths = [given.get("file_path") or "", *re.findall(SOURCE, given.get("command") or "")]
    code = [p for p in paths if "/" in p and not p.endswith((".md", ".json", ".log", ".txt", ".jsonl"))]
    if not code:
        return ""
    fresh = [p for p in dict.fromkeys(code) if once(payload, p)][:12]
    said = [line for line in decided(top_of(cwd), fresh) if once(payload, line)]
    return "Already decided about what you are opening. Read it before you call anything there a fault, ask about it, or undo it:\n" + "\n".join(said) if said else ""


def top_of(folder):
    return subprocess.run(["git", "-C", folder, "rev-parse", "--show-toplevel"], capture_output=True, text=True).stdout.strip() or folder


def told(payload):
    """What the session hears beside the person's message."""
    ask = payload.get("prompt") or ""
    if not ask.strip() or ask.lstrip()[:1] in "<[":  # a notice of the tool, not a person
        return ""
    said = [f"- {name}: {do}" for name, do in minded(os.getcwd(), ask).items() if once(payload, "said " + name)]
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
    if argv == ["--hook"]:
        payload = json.loads(sys.stdin.buffer.read().decode("utf-8", "replace") or "{}")
        if payload.get("hook_event_name") == "PreToolUse":
            said = opening(payload)
            print(json.dumps({"hookSpecificOutput": {"hookEventName": "PreToolUse", "additionalContext": said}}, ensure_ascii=False) if said else "")
        else:
            print(told(payload))
        return 0
    top = top_of(os.getcwd())
    if argv[:1] == ["about"] and len(argv) > 1:
        print("\n".join(decided(top, argv[1:])) or "no page of the project names these files; search the thing itself: what-is-written.py")
        return 0
    if argv[:1] == ["held"] and len(argv) > 1:
        print("".join(f"{test}\n" for test in held(top, argv[1:])), end="")
        return 0
    if argv == ["unnamed"]:
        found = unnamed(top)
        print("\n".join(f"{book_of(top)}:{n} {why} · {text[:160]}" for n, text, why in found) or "every rule names a file that is there")
        return 1 if found else 0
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
