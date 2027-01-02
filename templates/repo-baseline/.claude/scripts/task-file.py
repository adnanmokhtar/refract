#!/usr/bin/env python3
"""task-file.py — the one file a task keeps in the project: its plan, its steps ticked as they are
done, what happened, and what we learned (templates/snippets/task-file.md).

Usage:  task-file.py path <key> [--repo=<dir>]
        task-file.py new <key> --title=<t> [--card=<link>] [--size=small|full] [--branch=<b>]
                         [--approved="<role> <date> (<what>)"] [--repo=<dir>]
        task-file.py check <file> [--stage=plan|build|close|release] [--record=<folder>]
        task-file.py brief <record-folder>
        task-file.py report <file> [--record=<folder>]
        task-file.py decisions <run-folder>
        task-file.py policy [--ask] [--words=<the request>] [--repo=<dir>]
        task-file.py policy --init [--apply] [--repo=<dir>]
        task-file.py plan-commit <file>
        task-file.py tick <file> <n> (--proof=<what the check showed> [--commit=<sha>] | --skipped=<why>)
        task-file.py redo <file> <n> --why=<text>
        task-file.py where <file>
        task-file.py record <file> --from=<requirements.md>
        task-file.py index [--repo=<dir>] [--print]
Exit:   0 holds, or done · 1 refused, one problem per line · 2 usage or git error

A copy ships to every project as .claude/scripts/task-file.py (templates/repo-baseline/);
scripts/task-file.py is the global copy. The two files must stay byte-identical;
tests/task-file/run.sh fails when they differ.

WHY. /task's plan, its answers and what was built lived in a gitignored folder and on a side
branch, so the person never saw them in the project, and a session that stopped left no trace of
where it was. This file is tracked on the card's branch from the plan on: a closed session or a
power cut loses at most the step in hand, and `/task <card>` in any session reads where it stopped.

path         the file for a key: "taskFile" in .claude/task-flow.json, with <key> for the key;
             default ai/tasks/<key>.md.
new          writes the skeleton (never over an existing file), `Planned: <today> from <HEAD>`.
check        the shape: the sections its size needs, a role (never a name) in every `By`, a search
             behind every change, a check on every step, a commit, time and proof on every tick; no
             person's name, email, phone number or key-shaped string. --stage=close also wants
             every step ticked or skipped, What happened filled, every `Rules:` file in the tree,
             and What we learned; no step still parked on an unanswered question; and, under
             askPolicy `report: end`, the Decisions list whole (below) and, with --record, its
             copy in that folder's decisions.md. With --record it also refuses a file that lacks a
             section `record` copies and that folder's requirements.md holds, and a card its brief
             says came back (`returned: <date>`, the last one) whose `pr:` names a pull request with no
             `(… merged)`, `(… closed)` or `(… opened <date since>)` after it, and no
             `pr text: <YYYY-MM-DD>` as new as the return: the title and body are read against what
             is built now. A `fixLists` card with no `returned:` line is refused here too.
             A file planned from 2026-12-23 on also carries `## Before production`: what the person
             settles before a release, a table of notes or `None: <why>`. A note with no number, no
             count, no proposal or no known answer is refused at the close; an open one is not.
             --stage=release reads those notes alone, and refuses while one is `open` or `hold:`.
brief        a card's brief before it is shown or pushed (study-before-build.md § 6): its status is
             one the project's askPolicy allows (`awaiting approval` is refused under `plan: no`), a
             `requirements: list` has its file, a `second read: <YYYY-MM-DD> · <n> findings, every one
             closed` line says a reader who did not write it read it, and no `.md` of the folder
             holds a person's name, an email, a phone number or a key. A card whose `origin:` is one
             of task-flow.json's `fixLists` also says what the record it came back for shows
             (`returned: <YYYY-MM-DD> · <what>`, or `returned: no — <why>`). A brief `replaced by <key>` is
             read for the last of these only. More names to refuse (a customer, a shop, a teammate
             with no commit) go one per line in .git/info/task-file-names, which never travels.
report       the end of a run, done or parked (templates/snippets/ask-policy.md § 5): checks the
             Decisions list and the parked questions, prints the one report the person reads (with
             the notes that wait before production), and with --record writes it to
             <folder>/decisions.md. Under `report: end` it refuses a
             decision left unlisted: a `## Questions` row the run answered itself (`By` the run),
             or, with --record, a reviewer finding closed `decided —` in <folder>/review.md.
decisions    a direct run's end list (no /task, no task file): under askPolicy `report: end`, checks
             <run-folder>/decisions.md (ai/runs/<run_id>/) with the same rules as the task file's
             `## Decisions` at close (ask-policy.md § 5, § 7): the file is there, every row is whole,
             and every `decided by the run` line in the folder names a key a row lists. Prints `n-a: …`
             and exits 0 when the policy asks for no end list. gate-check.py G1 decisions calls it on
             every closed run of a change that has no task file.
policy       the askPolicy in force, as one JSON line: .claude/task-flow.json `askPolicy`, the
             older `planApproval`, the defaults for what is absent, and `--ask` or a request ending
             in "ask me" for this run only (it asks more, never less). --init writes the
             recommended askPolicy into the tracked file when it has none (a new file when there
             is none), and keeps a project's own value; without --apply it only says what it would do.
plan-commit  the plan stage only reads: commits the file, and refuses when anything else in the
             worktree changed, or a commit since `from` touched another path.
tick         marks step <n> done with the time, the commit the check ran on (HEAD) and the proof,
             and commits the file at once. Refuses while other changes are uncommitted (the step is
             not committed yet) or an earlier step is still open.
redo         reopens a ticked step and writes its `redone` lesson.
record       copies the requirement list's Actions, Gaps and What already exists into the file, before
             Steps (a section already there is replaced), with the list's `started:` as `Started:`,
             and commits it; a list with none of them records nothing (exit 0): what the change does beyond
             its own words is then in the project with its code, not only in the working folder.
             `requirements-check.py <file> --change-record` checks the copy.
where        one line: how many steps are done and which is next; checks every ticked commit is in
             this branch (exit 1 when one is not) and names the work after the last tick.
index        writes _index.md (a line per task) and _lessons.md (the lessons by kind, repeated
             ones marked) beside the task files, from the working tree and every branch, the
             newest version of each winning. Both stay out of git (the local exclude file): every
             card would edit them, and any two cards would conflict.
"""
import argparse
import datetime
import json
import os
import re
import subprocess
import sys

DEFAULT_PATTERN = "ai/tasks/<key>.md"
STATES = ("planned", "building", "parked", "done", "returned")
SMALL = ("Asked", "Steps")
FULL = ("Asked", "What it is", "Questions", "Changes", "Not changing", "Risks", "Steps")
KINDS = {"asked-though-written": "Asked though the answer was written",
         "redone": "Steps done twice",
         "found-after-done": "Found after done"}
GENERATED = ("_index.md", "_lessons.md")
STEP = re.compile(r"^(\d+)\.\s+\[( |x|-)\]\s+(.+)$")
DONE = re.compile(r"\s+—\s+done\s+(\d{4}-\d{2}-\d{2} \d{2}:\d{2})\s+·\s+([0-9a-f]{7,40})\s+·\s+(\S.*)$")
SKIPPED = re.compile(r"\s+—\s+skipped\s+(\d{4}-\d{2}-\d{2} \d{2}:\d{2})\s+·\s+(\S.*)$")
DATE = re.compile(r"\b\d{4}-\d{2}-\d{2}\b")
PLACEHOLDER = re.compile(r"<[a-z][^<>|]*>")
ROLE = re.compile(r"^(the|a|an)\s+\w", re.I)
EMAIL = re.compile(r"[\w.+-]+@[\w-]+(\.[\w-]+)+")
PHONE = re.compile(r"(?<![\w.])(?:\+|0)\d(?:[ -]?\d){8,13}(?![\w.])")
SECRETS = [re.compile(p) for p in (
    r"gh[pousr]_[A-Za-z0-9]{20,}", r"github_pat_\w{20,}", r"\bsk-[A-Za-z0-9_-]{20,}",
    r"\bxox[abprs]-[A-Za-z0-9-]{10,}", r"\bAKIA[0-9A-Z]{16}\b", r"-----BEGIN [A-Z ]*PRIVATE KEY-----",
    r"\beyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.", r"\bATTA[0-9a-fA-F]{20,}",
    r"(?i)\b(token|secret|password|passwd|api[_-]?key)\s*[:=]\s*['\"]?[A-Za-z0-9_\-/+]{12,}")]
NOT_A_PERSON = re.compile(r"bot\b|\[bot\]|github|noreply|copilot|claude|dependabot", re.I)

# askPolicy (templates/snippets/ask-policy.md): each field's values, the first being what a project
# with no setting gets — today's behaviour, so a pull never changes how an installed project runs.
POLICY = {"technical": ("ask", "decide"), "business": ("ask", "decide-and-report"),
          "plan": ("approve", "no"), "midRun": ("ask", "park"), "report": ("none", "end"),
          "tierGates": ("human", "brief"), "design": ("ask", "judges")}
RECOMMENDED = {"technical": "decide", "business": "ask", "plan": "approve", "midRun": "park", "report": "end"}
ASK_WORDS = (("ask", "me"), ("ask", "first"), ("اسأل",), ("اسألني",), ("تسأل",), ("تسألني",), ("يسألني",))
# A negation counts only where it touches the phrase: "not ask" / "don't ask", "never ask",
# «بلاش اسألني», or the explicit "no need to ask" / "don't need to ask". A negator further back ("if
# not sure, ask me", «لو مش فاهم اسألني») does not turn it around: unclear reads as ask, the safe
# side. The person's own negative forms («ما تسألنيش», «متسألنيش») are not the phrase at all.
NOT_ASK_TOUCHING = {"not", "never", "بلاش", "ما"}
NOT_ASK_NEED = (("no", "need", "to"), ("not", "need", "to"))
STORES = ("ai/optimize/decisions.md", "ai/audit/decisions.md", "ai/dynamic/decisions-pending.md")
BY_THE_RUN = re.compile(r"decided by the run", re.I)
RUN_MARK = re.compile(r"\brun\s+`([^`]+)`")  # `· run \`<run_id>\`` on a store line (ask-policy.md § 3)
DECISION_KINDS = ("technical", "business", "finding", "gate")
# askPolicy tierGates: brief — at /add-feature T3 the approved brief and plan-critic's PASS stand in for
# H1 and H2, and the run lists that as one `gate` row naming both, the tier and the reason (ask-policy § 8).
GATE_ROW = re.compile(r"\bH1\b.*\bH2\b|\bH2\b.*\bH1\b")
PARKED_STEP = re.compile(r"^parked on (Q\d+)\b")
VERDICT = re.compile(r"^(awaiting|approved\s+(the|a|an)\s+\w.*\d{4}-\d{2}-\d{2}.*|sent back\s*[—–:-]+\s*\S.*)$", re.I)
# What the person settles before a release. NOTES_SINCE: a file planned before it owes no section.
NOTES, NOTES_SINCE = "Before production", "2026-12-23"
BY_A_ROLE = r":\s*\S.*\((?:(?:the|an?)\s+[^()]*\w|owner)\s+\d{4}-\d{2}-\d{2}\)\s*$"
SETTLED = re.compile(rf"^(?:go{BY_A_ROLE}|fixed:\s*\S)", re.I)
NOTE_ANSWER = re.compile(rf"^(?:open$|(?:go|hold){BY_A_ROLE}|fixed:\s*\S)", re.I)
RESOLVED = re.compile(r"·\s*resolved\s+([0-9a-f]{7,40})\b", re.I)
DECIDED = re.compile(r"\b(F\d+(?:\.\d+)?)\b.*\bdecided\s*[—–:-]", re.I)


class Refused(Exception):
    pass


def git(cwd, *args, check=True):
    run = subprocess.run(["git", "-C", cwd, *args], capture_output=True, text=True, encoding="utf-8")
    if check and run.returncode != 0:
        raise RuntimeError(f"git {' '.join(args)}: {run.stderr.strip()}")
    return run.stdout if check else run


def top_of(path):
    where = path if os.path.isdir(path) else (os.path.dirname(os.path.abspath(path)) or ".")
    return git(where, "rev-parse", "--show-toplevel").strip()


def rel_of(top, file):
    return os.path.relpath(os.path.abspath(file), top).replace(os.sep, "/")


def pattern_of(top):
    flow = os.path.join(top, ".claude", "task-flow.json")
    if os.path.exists(flow):
        with open(flow, encoding="utf-8") as f:
            pattern = json.load(f).get("taskFile")
        if pattern:
            return pattern
    return DEFAULT_PATTERN


def now():
    return datetime.datetime.now().strftime("%Y-%m-%d %H:%M")


# ---------- reading the file ----------

def parse(text):
    """Header lines, title, and sections (name → lines) of a task file."""
    head, sections, current, title = {}, {}, None, ""
    for line in text.split("\n"):
        heading = re.match(r"^##\s+(.+?)\s*$", line)
        if heading:
            current = heading.group(1)
            sections.setdefault(current, [])
        elif current is not None:
            sections[current].append(line)
        elif line.startswith("# ") and not title:
            title = line[2:].strip()
        else:
            pair = re.match(r"^([A-Z][\w ]*?):\s*(.*?)\s*$", line)
            if pair:
                head[pair.group(1)] = pair.group(2)
    return head, title, sections


def meaningful(lines):
    return [line for line in lines if line.strip() and not line.strip().startswith("<!--")]


def cells_of(row):
    """A table row's cells: a pipe inside backticks, or written `\\|`, stays in its cell."""
    cells, current, code, at = [], "", False, 0
    row = row.strip()
    row = row[1:] if row.startswith("|") else row
    while at < len(row):
        char = row[at]
        if char == "\\" and row[at + 1:at + 2] == "|":
            current, at = current + "|", at + 2
            continue
        if char == "`":
            code = not code
        if char == "|" and not code:
            cells.append(current.strip())
            current = ""
        else:
            current += char
        at += 1
    if current.strip():
        cells.append(current.strip())
    return cells


def table(lines):
    rows = [line.strip() for line in lines if line.strip().startswith("|")]
    ruled = len(rows) > 1 and re.fullmatch(r"\|[\s:|-]*-[\s:|-]*", rows[1])
    return (cells_of(rows[0]) if rows else []), [cells_of(r) for r in rows[2 if ruled else 1:]]


def none_of(lines):
    found = re.search(r"^None[.:]\s*(.*)$", "\n".join(lines), re.M)
    return None if found is None else found.group(1).strip()


def steps_of(sections):
    steps = []
    for line in sections.get("Steps", []):
        found = STEP.match(line.strip())
        if not found:
            continue
        number, mark, body = int(found.group(1)), found.group(2), found.group(3)
        done, skipped = DONE.search(body), SKIPPED.search(body)
        action = body[:(done or skipped).start()] if (done or skipped) else body
        steps.append({"n": number, "mark": mark, "body": body, "action": action.split(" — check:")[0].strip(),
                      "check": " — check:" in action, "done": done, "skipped": skipped, "line": line})
    return steps


# ---------- what it may not hold ----------

def names_of(top):
    names = set()
    for name in git(top, "log", "--format=%an%n%cn", check=False).stdout.splitlines():
        if name.strip() and not NOT_A_PERSON.search(name):
            names.add(name.strip())
    local = os.path.join(git(top, "rev-parse", "--git-common-dir").strip(), "info", "task-file-names")
    local = local if os.path.isabs(local) else os.path.join(top, local)
    if os.path.exists(local):
        with open(local, encoding="utf-8") as f:
            names |= {line.strip() for line in f if line.strip() and not line.startswith("#")}
    tokens = set()
    for name in names:
        tokens.add(name)
        tokens |= {t for t in re.split(r"[\s._-]+", name) if len(t) >= 3 and t.isalpha()}
    return sorted({t[:1].upper() + t[1:] for t in tokens}, key=len, reverse=True)


def private_problems(text, names):
    problems = []
    name_re = re.compile(r"\b(" + "|".join(re.escape(n) for n in names) + r")\b") if names else None
    for at, line in enumerate(text.split("\n"), 1):
        for email in EMAIL.finditer(line):
            if not re.search(r"noreply|example\.(com|org|net)|^git@", email.group(0), re.I):
                problems.append(f"line {at}: an email address ({email.group(0)}) — name the role instead")
        if PHONE.search(line):
            problems.append(f"line {at}: a phone number — customer data stays out of the repository")
        if any(p.search(line) for p in SECRETS):
            problems.append(f"line {at}: a key-shaped string — secrets stay out of the repository")
        if name_re:
            for name in name_re.finditer(line):
                problems.append(f"line {at}: a person's name ({name.group(1)}) — say the role")
    return problems


# ---------- check ----------

def check_text(text, top, stage="build", record=None, rel=None):
    head, title, sections = parse(text)
    problems = []
    if not title:
        problems.append('no "# <key> — <title>" line')
    size = head.get("Size", "full")
    if size not in ("small", "full"):
        problems.append(f'"Size: {size}" is neither small nor full')
    state = head.get("State", "")
    if state not in STATES:
        problems.append(f'"State: {state}" is not one of {", ".join(STATES)}')
    if not re.match(r"^\d{4}-\d{2}-\d{2} from [0-9a-f]{7,40}$", head.get("Planned", "")):
        problems.append('"Planned: <YYYY-MM-DD> from <sha>" is missing or malformed')
    if "Approved" in head and not (ROLE.match(head["Approved"]) and DATE.search(head["Approved"])):
        problems.append('"Approved:" is not "<role> <YYYY-MM-DD> (<what it covered>)"')
    for name in (SMALL if size == "small" else FULL):
        if name not in sections:
            problems.append(f'no "## {name}" section')
        elif not meaningful(sections[name]):
            problems.append(f'"## {name}" is empty (write "None: <why>" when it has nothing)')
    if size == "full" and "What it is" in sections and none_of(sections["What it is"]) is None \
            and "kind of" not in " ".join(sections["What it is"]):
        problems.append('"## What it is" does not say what the thing is a kind of')
    if "Questions" in sections and none_of(sections["Questions"]) is None:
        _, rows = table(sections["Questions"])
        if not rows:
            problems.append('"## Questions" has no row (write "None: <why>" when nothing was asked)')
        for row in rows:
            row += [""] * (5 - len(row))
            number, _, answer, by, on = row[:5]
            if not answer:
                problems.append(f"{number} has no answer")
            if not ROLE.match(by):
                problems.append(f'{number}: "By" says "{by}" — a role (the owner, the product owner, …), never a name')
            if not DATE.search(on):
                problems.append(f"{number} has no date")
    if "Changes" in sections and none_of(sections["Changes"]) is None:
        _, rows = table(sections["Changes"])
        if not rows:
            problems.append('"## Changes" has no row')
        for row in rows:
            if len(row) < 3 or not row[1] or not row[2]:
                problems.append(f'change "{row[0]}" does not say the search that found it and what changes')
    steps = steps_of(sections)
    if "Steps" in sections and not steps:
        problems.append('"## Steps" has no "1. [ ] <action> — check: <proof>" line')
    for at, step in enumerate(steps, 1):
        if step["n"] != at:
            problems.append(f"step {step['n']} is numbered out of order (expected {at})")
        if not step["check"]:
            problems.append(f"step {step['n']} has no check")
        if step["mark"] == "x" and not step["done"]:
            problems.append(f"step {step['n']} is ticked without '— done <date time> · <sha> · <proof>'")
        if step["mark"] == "-" and not step["skipped"]:
            problems.append(f"step {step['n']} is skipped without '— skipped <date time> · <why>'")
    for at, line in enumerate(text.split("\n"), 1):
        left = PLACEHOLDER.search(re.sub(r"`[^`]*`", "", line))
        if left:
            problems.append(f"line {at} still holds the template's {left.group(0)}")
    if stage == "close":
        problems += close_problems(head, sections, steps, top)
        problems += note_problems(head, sections, top)
        problems += record_problems(sections, record, top) if record else []
        problems += end_problems(sections, steps, top, record, closing=True, head=head, rel=rel,
                                 key=key_of(rel, title) if rel else None)
    return problems + private_problems(text, names_of(top))


def close_problems(head, sections, steps, top):
    problems = []
    open_steps = [str(s["n"]) for s in steps if s["mark"] == " "]
    if open_steps:
        problems.append(f"step(s) {', '.join(open_steps)} still open")
    if head.get("State") != "done":
        problems.append('"State:" is not done')
    happened = "\n".join(sections.get("What happened", []))
    for field in ("Done", "For the user", "Differs from the plan", "Rules"):
        if not re.search(rf"^{field}:\s*\S", happened, re.M):
            problems.append(f'"## What happened" has no "{field}:" line')
    if re.search(r"^Done:", happened, re.M) and not DATE.search(re.search(r"^Done:.*$", happened, re.M).group(0)):
        problems.append('"Done:" has no date')
    rules = re.search(r"^Rules:(.*)$", happened, re.M)
    for path in re.findall(r"`([^`]+)`", rules.group(1) if rules else ""):
        if not os.path.exists(os.path.join(top, path)):
            problems.append(f"a rule went to `{path}`, which is not in the tree")
    learned = meaningful(sections.get("What we learned", []))
    if not learned:
        problems.append('"## What we learned" is empty (a lesson per line, or "None.")')
    for line in learned:
        if re.match(r"^(None|Nothing)\b", line.strip()):
            continue
        kind = re.match(r"^-\s+([\w-]+):\s*\S", line.strip())
        if not kind or kind.group(1) not in KINDS:
            problems.append(f'lesson "{line.strip()[:60]}" is not "- <{"|".join(KINDS)}>: <text>"')
        elif kind.group(1) == "asked-though-written" and "`" not in line:
            problems.append("an asked-though-written lesson does not name, in backticks, the file that held the answer")
    return problems


# ---------- what the person settles before production ----------

def notes_of(sections):
    """Every note, one written where the table's head should be included: none is passed over."""
    head, rows = table(sections.get(NOTES, []))
    rows = [head] + rows if head and re.match(r"B\d", head[0]) else rows
    return [r + [""] * (6 - len(r)) for r in rows]


def held(top, name):
    """Whether the tree holds what a cell names in backticks: a path, a file by its bare name, a symbol by
    its last part, in any file but a document. None for what is none of these (a phrase, a route)."""
    file = re.sub(r":\d+(-\d+)?$", "", name)
    if re.fullmatch(r"[\w.@-]+(/[\w.@-]+)+", file):
        return os.path.exists(os.path.join(top, file))
    if re.fullmatch(r"[\w.@-]+\.([cm]?[jt]sx?|json|md|py|sql|sh|txt|ya?ml|php|rb|go|rs|java|kt|swift|dart|vue|css|html)", file):
        files = git(top, "ls-files", "-co", "--exclude-standard").splitlines()
        return any(os.path.basename(f) == file and os.path.exists(os.path.join(top, f)) for f in files)
    if not re.fullmatch(r"[A-Za-z_$][\w$]*(\.[A-Za-z_$][\w$]*)*(\(\))?", file):
        return None
    symbol = re.sub(r"\(\)$", "", file).split(".")[-1]
    return git(top, "grep", "-qwF", "--untracked", "-e", symbol, "--", ":!*.md", check=False).returncode == 0


def waiting_notes(sections):
    return [row for row in notes_of(sections) if not SETTLED.match(row[5])]


def note_text(row):
    what, example, reaches, proposal, answer = row[1:6]
    return f"{what} · example: {example} · reaches: {reaches} · proposal: {proposal} · answer: {answer}"


def note_problems(head, sections, top):
    """What is wrong with the notes themselves. An open one is whole: it stops a release, not the close."""
    section, lines = f'"## {NOTES}"', sections.get(NOTES)
    other = next((name for name in sections if name != NOTES and name.lower().startswith(NOTES.lower())), None)
    if other:
        return [f'"## {other}" is read as {section} only: write the heading so']
    if lines is None:
        due = head.get("Planned", "")[:10] >= NOTES_SINCE
        return [f"no {section} section: a table of what the person settles before a release, or \"None: <why>\""] if due else []
    none, rows = re.search(r"^none[.:]\s*(.*)$", "\n".join(lines), re.I | re.M), notes_of(sections)
    loose = [f'{section} has a note outside its table: "{line.strip()}"' for line in lines if re.match(r"\s*[-*+>]?\s*\**B\d+\b", line)]
    if none:
        if rows:
            return [f'{section} holds a table and a "None:" line: one or the other']
        return loose if re.search(r"\w{2,}.*\w{2,}", none.group(1)) else loose + [f"{section} says none without saying why"]
    problems = loose + ([] if rows else [f'{section} has no row (write "None: <why>" when nothing waits)'])
    numbers = [row[0] for row in rows]
    problems += [f"{n} is the number of two notes" for n in sorted(set(numbers)) if n and numbers.count(n) > 1]
    for number, what, example, reaches, proposal, answer in (row[:6] for row in rows):
        if not re.match(r"^B\d+$", number) or not what:
            problems.append(f'a note has no B<n>, or does not say what happens: "{number}"')
        if not re.search(r"\d", example):
            problems.append(f"{number} has no example with numbers")
        if not re.search(r"\d", re.sub(r"\d{4}-\d{2}-\d{2}", "", reaches)):
            problems.append(f"{number} does not count what it reaches")
        if not proposal:
            problems.append(f"{number} has no proposal")
        if not NOTE_ANSWER.match(answer):
            problems.append(f"{number}'s answer is not `open`, `go: <their words> (the <role> <date>)`, "
                            f'`hold: <what is fixed first> (the <role> <date>)` or `fixed: <where, in backticks>`: "{answer}"')
        elif answer.lower().startswith("fixed:"):
            named = re.findall(r"`([^`]+)`", answer)
            problems += [] if named else [f"{number} is fixed but names no `symbol`, `path` or test"]
            problems += [f"{number} is fixed by `{path}`, which is not in the tree" for path in named if held(top, path) is False]
    return problems


def release_problems(text, top):
    """The notes alone: whatever else the file lacks was the close's to say."""
    head, _, sections = parse(text)
    return note_problems(head, sections, top) + [f"{row[0]} waits for its answer: {note_text(row)}" for row in waiting_notes(sections)]


# ---------- the ask policy and the end of a run (templates/snippets/ask-policy.md) ----------

def flow_of(top):
    path = os.path.join(top, ".claude", "task-flow.json")
    if not os.path.exists(path):
        return None
    try:
        with open(path, encoding="utf-8") as f:
            flow = json.load(f)
    except ValueError as error:
        raise RuntimeError(f".claude/task-flow.json does not parse: {error}")
    if not isinstance(flow, dict):
        raise RuntimeError(".claude/task-flow.json is not a JSON object")
    return flow


def asks_in(words):
    """True when the request asks to be asked anywhere in it ("ask me if unsure", «اسألني لو في حاجة»).
    An occurrence is negated only by a word touching it; one occurrence not negated reads as ask."""
    text = re.sub(r"n['’]t\b", " not", (words or "").lower())
    tokens = re.findall(r"\w+", text)
    for at in range(len(tokens)):
        for phrase in ASK_WORDS:
            if tuple(tokens[at:at + len(phrase)]) != phrase:
                continue
            before = tokens[:at]
            negated = bool(before) and before[-1] in NOT_ASK_TOUCHING or tuple(before[-3:]) in NOT_ASK_NEED
            if not negated:
                return True
    return False


def resolve_policy(top, ask=False, words=None):
    """-> (policy, where it came from, the run's override or None). A bad value is a config error."""
    flow = flow_of(top) or {}
    policy, source = {field: values[0] for field, values in POLICY.items()}, "default: no askPolicy"
    legacy = flow.get("planApproval")
    if legacy is not None:
        if legacy not in ("person", "none"):
            raise RuntimeError(f'planApproval is "{legacy}" — person or none')
        policy["plan"], source = ("approve" if legacy == "person" else "no"), "planApproval"
    given = flow.get("askPolicy")
    if given is not None:
        if not isinstance(given, dict):
            raise RuntimeError("askPolicy is not an object of fields")
        for field, value in given.items():
            if field not in POLICY:
                raise RuntimeError(f"askPolicy.{field} is not a field ({', '.join(POLICY)})")
            if value not in POLICY[field]:
                raise RuntimeError(f'askPolicy.{field} is "{value}" — one of {", ".join(POLICY[field])}')
            policy[field] = value
        source = "askPolicy"
    override = None
    if ask or asks_in(words):  # one run may ask more, never less
        policy.update(technical="ask", business="ask", plan="approve", midRun="ask", tierGates="human", design="ask")
        override = "ask"
    return policy, source, override


def questions_of(sections):
    lines = sections.get("Questions", [])
    if none_of(lines) is not None:
        return {}
    return {row[0]: row for row in (r + [""] * (5 - len(r)) for r in table(lines)[1])}


def decided_findings(record):
    """(agent, F-id) of every reviewer finding closed `decided — <reason>` in <record>/review.md."""
    path = os.path.join(record, "review.md")
    found, agent = [], None
    for line in (read(path).split("\n") if os.path.exists(path) else []):
        heading = re.match(r"^##\s+(.+?)\s*$", line)
        if heading:
            agent = heading.group(1)
            continue
        hit = DECIDED.search(line)
        if hit and agent:
            found.append((agent, hit.group(1)))
    return found


def parked_problems(steps, questions, closing):
    problems, named = [], set()
    parked = {q for q, row in questions.items() if row[2].lower().startswith("parked")}
    for step in steps:
        found = PARKED_STEP.match(step["skipped"].group(2)) if step["skipped"] else None
        if not found:
            continue
        named.add(found.group(1))
        if found.group(1) not in questions:
            problems.append(f'step {step["n"]} is parked on {found.group(1)}, which is not a row of "## Questions"')
        elif found.group(1) not in parked and closing:
            problems.append(f"step {step['n']} waited on {found.group(1)}, answered since: redo it and build it")
    for q in sorted(parked - named):
        problems.append(f'{q} is parked and no step says what waits on it (tick it --skipped "parked on {q} — <what waits>")')
    if closing:
        problems += [f"{q} is still parked: the card is parked, not done" for q in sorted(parked)]
    return problems


def decision_rows(sections):
    return [r + [""] * (6 - len(r)) for r in table(sections.get("Decisions", []))[1]]


def run_id_of(record):
    """This task's run: `run_id` in the record folder's run.json, else brief.md's `run:` line."""
    try:
        with open(os.path.join(record, "run.json"), encoding="utf-8") as f:
            run_id = json.load(f).get("run_id")
        if run_id:
            return str(run_id)
    except (OSError, ValueError, AttributeError):
        pass
    brief = os.path.join(record, "brief.md")
    found = re.search(r"^\s*run:\s*([\w.-]+)", read(brief), re.M) if os.path.exists(brief) else None
    return found.group(1) if found else None


def branch_lines(top, planned, path):
    """Lines this branch's own commits added to <path> since <planned>: the first-parent commits that
    are not merges (a merge brings another branch's lines), plus what is uncommitted."""
    added = []
    commits = git(top, "rev-list", "--first-parent", "--no-merges", f"{planned}..HEAD", check=False).stdout.split()
    for sha in commits + [None]:
        diff = git(top, "show", "--format=", sha, "--", path, check=False) if sha else git(top, "diff", "HEAD", "--", path, check=False)
        added += [l[1:] for l in diff.stdout.split("\n") if l.startswith("+") and not l.startswith("+++")]
    return added


def by_the_run(top, record, planned, key=None):
    """(where, line) of every line saying `decided by the run` that this task wrote: every file of its
    record folder, its own run folder (ai/runs/<run_id>/), and the lines this branch's own commits
    added to the decision stores (decide-before-change.md § 9) since the plan's commit — a store is
    shared by every run, so another run's entries, and those a merge brought in, are not this task's."""
    found = []
    if record and os.path.isdir(record):
        for name in sorted(os.listdir(record)):
            path = os.path.join(record, name)
            if name.endswith(".md") and name != "decisions.md" and os.path.isfile(path):
                found += [(f"{record}/{name}", line) for line in read(path).split("\n") if BY_THE_RUN.search(line)]
    run_id = run_id_of(record) if record and os.path.isdir(record) else None
    if run_id:
        own = os.path.join(top, "ai", "runs", run_id)
        for name in ("decision.md", "decisions.md"):
            path = os.path.join(own, name)
            if os.path.isfile(path):
                found += [(rel_of(top, path), line) for line in read(path).split("\n") if BY_THE_RUN.search(line)]
    for store in STORES:
        if not os.path.exists(os.path.join(top, store)) or not planned:
            continue
        tracked = git(top, "ls-files", "--error-unmatch", "--", store, check=False).returncode == 0
        if tracked:
            found += [(store, line) for line in branch_lines(top, planned, store) if BY_THE_RUN.search(line)]
            continue
        # Untracked or ignored: git cannot say which lines are this task's, so only the lines that name
        # this run or this card count; a store with no such marker is skipped, and said so.
        markers = [m for m in (run_id, key) if m]
        lines = [l for l in read(os.path.join(top, store)).split("\n") if BY_THE_RUN.search(l)]
        mine = [l for l in lines if run_id and run_id in RUN_MARK.findall(l)
                or any(re.search(rf"(?<![\w-]){re.escape(m)}(?![\w-])", RUN_MARK.sub("", l)) for m in markers)]
        if lines and not mine:
            print(f"skipped {store}: not tracked by git, and none of its decided-by-the-run lines names this "
                  f"run ({run_id or 'no run_id'}) or card ({key or 'no key'})", file=sys.stderr)
        found += [(store, line) for line in mine]
    return found


def sent_back_problems(top, did, verdict, rel):
    """A send-back clears only with a commit made after the verdict was written that changes more than
    the task file — never the plan's own commit, never one that only edits the verdict."""
    resolved = RESOLVED.search(verdict)
    if not resolved:
        return [f'{did} was sent back: build what it asks, then write "· resolved <sha>" on its verdict']
    sha = resolved.group(1)
    if git(top, "merge-base", "--is-ancestor", sha, "HEAD", check=False).returncode != 0:
        return [f"{did} is resolved by {sha}, which is not in this branch"]
    needle = re.split(r"\s*·\s*resolved\b", verdict.strip())[0]
    writers = git(top, "log", "--format=%H", "-S" + needle, "--", rel, check=False).stdout.split() if rel else []
    if not writers:
        return [f"{did}: commit the sent-back verdict first, then the fix that resolves it"]
    writer, full = writers[-1], git(top, "rev-parse", sha, check=False).stdout.strip()
    if full == writer or git(top, "merge-base", "--is-ancestor", writer, full, check=False).returncode != 0:
        return [f"{did} is resolved by {sha}, which is not a commit made after the send-back ({writer[:7]})"]
    changed = [f for f in git(top, "show", "--format=", "--name-only", full, check=False).stdout.split("\n") if f]
    if not [f for f in changed if f != rel]:
        return [f"{did} is resolved by {sha}, which changes nothing but the task file"]
    return []


def decision_problems(sections, questions, top, record, closing, planned=None, rel=None, key=None):
    lines = sections.get("Decisions")
    if lines is None:
        return ['no "## Decisions" section (askPolicy report: end — every decision the run made on its own, '
                'or "None: <why>")']
    if not meaningful(lines):
        return ['"## Decisions" is empty (write "None: <why>" when the run decided nothing on its own)']
    problems, rows, none = [], decision_rows(sections), none_of(lines)
    if none is None and not rows:
        problems.append('"## Decisions" has no "| D1 | <decision> | <kind> | <why> | <where> | <verdict> |" row')
    if none is not None and rows:
        problems.append('"## Decisions" says "None" and lists rows: one or the other')
    if none == "":
        problems.append('"## Decisions" says "None" with no reason (write "None: <why>")')
    for at, (did, what, kind, why, where, verdict) in enumerate((r[:6] for r in rows), 1):
        if did != f"D{at}":
            problems.append(f'decision "{did}" is numbered out of order (expected D{at})')
        if not what:
            problems.append(f"{did} says no decision")
        if kind not in DECISION_KINDS:
            problems.append(f'{did}: "Kind" says "{kind}" — one of {", ".join(DECISION_KINDS)}')
        if not why:
            problems.append(f"{did} does not say why: the rule, the sibling or the practice that settled it")
        paths = re.findall(r"`([^`]+)`", where)
        if not paths and not re.match(r"^none\s*[—–:-]+\s*\S", where, re.I):
            problems.append(f'{did} does not say where it is: a `path:line`, or "none — <why>"')
        for path in paths:
            file = re.sub(r":\d+(-\d+)?$", "", path)
            if re.fullmatch(r"[\w./@-]*(/|\.[A-Za-z]\w*)[\w./@-]*", file) and not os.path.exists(os.path.join(top, file)):
                problems.append(f"{did} points at `{path}`, which is not in the tree")
        if not VERDICT.match(verdict.strip()):
            problems.append(f'{did}: "Verdict" says "{verdict}" — awaiting, approved <role> <date>, or sent back — <what>')
        elif closing and verdict.strip().lower().startswith("sent back"):
            problems += sent_back_problems(top, did, verdict, rel)
    listed = [" ".join(r) for r in rows]
    if record and os.path.isdir(record) and not run_id_of(record):
        problems.append(f"{record}: no run_id (run.json `run_id`, or brief.md `run:`) — the run's own decisions cannot be read")
    for where, line in by_the_run(top, record, planned, key):
        keys = re.findall(r"`([^`]+)`", RUN_MARK.sub("", line))
        if not keys:
            problems.append(f'{where}: a "decided by the run" line names no key in backticks: {line.strip()[:80]}')
        elif not any(any(f"`{k}`" in r for r in listed) for k in keys):
            bare = next((k for k in keys if any(re.search(rf"(?<![\w`]){re.escape(k)}(?![\w`])", r) for r in listed)), None)
            problems.append(f'{where}: "## Decisions" names `{bare}` without backticks — name it as `{bare}`' if bare
                            else f'{where}: `{keys[0]}` was decided by the run and is not in "## Decisions"')
    for q, row in questions.items():
        if row[3].strip().lower().startswith("the run") and not row[2].lower().startswith("parked") \
                and not any(re.search(rf"\b{re.escape(q)}\b", r) for r in listed):
            problems.append(f'{q} was answered by the run and is not in "## Decisions"')
    for agent, fid in decided_findings(record) if record else []:
        if not any(agent in r and re.search(rf"(?<![\w.]){re.escape(fid)}(?![\w.])", r) for r in listed):
            problems.append(f'review.md: {agent} {fid} was closed as decided and is not in "## Decisions" (kind finding)')
    copy = os.path.join(record, "decisions.md") if record else None
    if closing and copy:
        if not os.path.exists(copy):
            problems.append(f"{copy} is missing: `task-file.py report <file> --record={record}` writes it")
        else:
            stale = [r[0] for r in rows if not re.search(rf"\|\s*{re.escape(r[0])}\s*\|", read(copy))]
            if stale:
                problems.append(f"{copy} does not list {', '.join(stale)}: run `task-file.py report` again")
    return problems


def record_problems(sections, record, top):
    """What the close reads in the card's own folder, each written by nobody but the run: the list's
    record is in the task file, and a pull request older than the card's return was read again."""
    problems = []
    listed = os.path.join(record, "requirements.md")
    wanted = {part_of(name): name for name in parse(read(listed))[2] if part_of(name)} if os.path.exists(listed) else {}
    held = {part_of(name) for name in sections}
    missing = [name for part, name in wanted.items() if part not in held]
    if missing:
        problems.append(f"the file does not hold the requirement list's {', '.join(missing)}: record them "
                        "(`task-file.py record <file> --from=<record folder>/requirements.md`, or the project's own writer)")
    brief = os.path.join(record, "brief.md")
    text = read(brief) if os.path.exists(brief) else ""
    if unsaid_return(text, top):
        problems.append(f"brief.md has {UNSAID}")
    back = max((day for day in RETURNED.findall(text) if day), default="")
    if back and old_pull(text, back) and max(PR_TEXT.findall(text), default="") < back:
        problems.append("the card came back and its pull request is older, and brief.md has no `pr text: <YYYY-MM-DD> · …` "
                        f"from {back} on: read its title and body against what is built now, and rewrite what is old (one "
                        "that is finished, or opened since, says so in `pr:`: `(main, merged)`, `(main, opened <date>)`)")
    return problems


def end_problems(sections, steps, top, record, closing=False, head=None, rel=None, key=None):
    """The end of a run, done or parked: parked steps name their question; under `report: end`,
    every decision the run made on its own is listed (ask-policy.md § 5)."""
    questions = questions_of(sections)
    problems = parked_problems(steps, questions, closing)
    policy = resolve_policy(top)[0]
    if closing and policy["tierGates"] == "brief" and record and t3_record(record):
        rows = decision_rows(sections) if "Decisions" in sections else []
        if not any(r[2] == "gate" and GATE_ROW.search(r[1]) and "T3" in " ".join(r[1:4]) and r[3].strip()
                   for r in (row + [""] * (6 - len(row)) for row in rows)):
            problems.append('askPolicy tierGates: brief let the approved brief and plan-critic stand in for H1 and H2 '
                            'at T3: "## Decisions" needs that `gate` row — "| D<n> | H1, H2 at T3 taken by the approved '
                            'brief and plan-critic PASS | gate | <the tier reason> | <where> | awaiting |"')
    if policy["report"] == "end":
        planned = re.search(r"from ([0-9a-f]{7,40})", (head or {}).get("Planned", ""))
        problems += decision_problems(sections, questions, top, record, closing, planned and planned.group(1), rel, key)
    return problems


def t3_record(record):
    """True when the record folder's run.json is an /add-feature run at tier T3."""
    try:
        with open(os.path.join(record, "run.json"), encoding="utf-8") as f:
            run = json.load(f)
    except (OSError, ValueError):
        return False
    return isinstance(run, dict) and str(run.get("command") or "").lstrip("/") == "add-feature" \
        and str(run.get("tier") or "").upper() == "T3"


def end_report(text, top):
    _, title, sections = parse(text)
    policy, source, _ = resolve_policy(top)
    steps, questions = steps_of(sections), questions_of(sections)
    out = [f"# Decisions — {title}", "",
           "askPolicy: " + " · ".join(f"{k} {v}" for k, v in policy.items()) + f" ({source})", ""]
    if policy["report"] == "end":
        out += ["## Decided by the run — approve each, or send it back by its number", ""]
        out += meaningful(sections.get("Decisions", [])) + [""]
    waits = {}
    for step in steps:
        found = PARKED_STEP.match(step["skipped"].group(2)) if step["skipped"] else None
        if found:
            waits.setdefault(found.group(1), []).append(f"step {step['n']} ({step['action']})")
    parked = [(q, row) for q, row in questions.items() if row[2].lower().startswith("parked")]
    out += ["## Parked — the questions that wait, and what waits on each", ""]
    out += [f"- {q} · {row[1]} — waits: {', '.join(waits.get(q, ['nothing named']))}" for q, row in parked] or ["None."]
    notes = waiting_notes(sections)
    if notes:
        out += ["", "## Before production — each waits for your answer before a release", ""]
        out += [f"- {row[0]} · {note_text(row)}" for row in notes]
    return "\n".join(out) + "\n"


def cmd_report(args):
    top, text = top_of(args.file), read(args.file)
    head, title, sections = parse(text)
    rel = rel_of(top, args.file)
    problems = end_problems(sections, steps_of(sections), top, args.record, head=head, rel=rel, key=key_of(rel, title))
    if problems:
        raise Refused(f"{rel_of(top, args.file)}: the end report is not whole:\n" + "\n".join(f"  - {p}" for p in problems))
    report = end_report(text, top)
    if args.record:
        write(os.path.join(args.record, "decisions.md"), report)
    print(report, end="")


def cmd_decisions(args):
    """A direct run keeps its end list in its own folder; the task file's rules hold it there."""
    folder = os.path.abspath(args.file)
    top = top_of(folder)
    report = resolve_policy(top)[0]["report"]
    if report != "end":
        print(f"n-a: askPolicy report is {report} — no end list is asked for")
        return
    path = os.path.join(folder, "decisions.md")
    rel = rel_of(top, path)
    if not os.path.isfile(path):
        raise Refused(f"{rel} is missing: a run with no task file lists every decision it made on its own "
                      "there, under askPolicy report: end (ask-policy.md § 5)")
    _, _, sections = parse(read(path))
    problems = decision_problems(sections, questions_of(sections), top, folder, True, rel=rel)
    if problems:
        raise Refused(f"{rel}: the end list is not whole:\n" + "\n".join(f"  - {p}" for p in problems))
    rows = decision_rows(sections)
    print(f"holds: {rel} — {len(rows)} decision(s)" if rows else f"holds: {rel} — none, with its reason")


def init_policy(top, apply):
    path = os.path.join(top, ".claude", "task-flow.json")
    block = json.dumps(RECOMMENDED, indent=2).replace("\n", "\n  ")
    flow = flow_of(top)
    if flow is None:
        text, action = '{\n  "askPolicy": ' + block + "\n}\n", "write .claude/task-flow.json with"
    elif "askPolicy" in flow:
        print(f"askPolicy: kept — the project's own: {json.dumps(flow['askPolicy'], ensure_ascii=False)}")
        return
    else:
        raw = read(path)
        end = raw.rstrip().rfind("}")
        body = raw[:end].rstrip()
        text = body + ("" if body.endswith("{") else ",") + '\n  "askPolicy": ' + block + "\n}" + raw[end + 1:]
        action = "add to .claude/task-flow.json"
        try:
            merged = json.loads(text)
        except ValueError:
            merged = None
        if merged is None or merged.get("askPolicy") != RECOMMENDED or \
                {k: v for k, v in merged.items() if k != "askPolicy"} != flow:
            raise Refused('askPolicy could not be added to .claude/task-flow.json safely: add "askPolicy": '
                          + json.dumps(RECOMMENDED) + " by hand")
    if not apply:
        print(f"askPolicy: would {action} the recommended {json.dumps(RECOMMENDED)} (dry run; --apply writes it)")
        return
    write(path, text)
    print(f"askPolicy: {action} the recommended {json.dumps(RECOMMENDED)} — the project's own value from now on")


def cmd_policy(args):
    try:
        top = top_of(args.repo)
    except RuntimeError:  # a JSON file needs no git: a CREATE on a folder not yet a repository still gets its policy
        if not os.path.isdir(args.repo):
            raise
        top = os.path.abspath(args.repo)
    if args.init:
        init_policy(top, args.apply)
        return
    policy, source, override = resolve_policy(top, args.ask, args.words)
    print(json.dumps(dict(policy, source=source, override=override), ensure_ascii=False))


# ---------- the brief ----------

BRIEF_STATUS = re.compile(r"\bstatus:\s*(.+?)\s*$", re.M)
SECOND_READ = re.compile(r"^second read:\s*\d{4}-\d{2}-\d{2}\b.*\bclosed\b", re.M)
ORIGIN = re.compile(r"\borigin(?: list)?[`*]*:([^·\n]*)", re.I)
RETURNED = re.compile(r"^returned:\s*(?:(\d{4}-\d{2}-\d{2})\s*·\s*\S.{8,}|no\s*[—–-]\s*\S.*)$", re.M)
UNSAID = ("no `returned: <YYYY-MM-DD> · <what the record it came back for shows>` line (or `returned: no — <why>`): read "
          "what happened to the tester's own record before the cause is written (study-before-build.md § 2)")
PR_LINE = re.compile(r"\bpr[`*]*:(?![ \t]*(?:none|not?)\b)(.*)", re.I)
_REF = r"(?:https?://[^\s,;()·]*/(?:pull|pull-requests|merge_requests)/\d+[^\s,;()·]*|(?<![\w/])[#!]\d+)"
# One pull request, or several joined by + that share the note after them: `#11 + #12 (staging, merged)`.
PULLS = re.compile(rf"{_REF}(?:\s*(?:\+|&|and)\s*{_REF})*(?:[ \t]*\(([^)\n]*))?")
FINISHED = re.compile(r"(?:^|[,;])\s*(?:merged|closed)\b", re.I)
OPENED = re.compile(r"\bopened (\d{4}-\d{2}-\d{2})\b", re.I)
PR_TEXT = re.compile(r"^pr text:\s*(\d{4}-\d{2}-\d{2})\b", re.M)


def unsaid_return(text, top):
    """True for a card from one of the project's fix lists whose brief never says what it came back for."""
    lists = (flow_of(top) or {}).get("fixLists") or []
    if not isinstance(lists, list) or not all(isinstance(name, str) and name.strip() for name in lists):
        raise RuntimeError('.claude/task-flow.json: `fixLists` is a list of list names, as ["Fixing"]')
    origin = ORIGIN.search(text)
    named = origin and any(re.search(rf"(?<!\w){re.escape(name.strip())}(?!\w)", origin.group(1), re.I) for name in lists)
    return bool(named) and not RETURNED.search(text)


def old_pull(text, back):
    """True when `pr:` names a pull request neither finished nor opened since the card came back."""
    notes = [found.group(1) or "" for line in PR_LINE.findall(text) for found in PULLS.finditer(line)]
    return any(not FINISHED.search(note) and max(OPENED.findall(note), default="") < back for note in notes)


def brief_problems(folder, top):
    problems = []
    path = os.path.join(folder, "brief.md")
    text = read(path) if os.path.exists(path) else ""
    status = BRIEF_STATUS.search(text)
    if not text:
        problems.append("no brief.md")
    elif not status:
        problems.append("brief.md has no `status:` in its header")
    elif not status.group(1).lower().startswith("replaced by"):
        policy, _, _ = resolve_policy(top, False, None)
        if policy["plan"] == "no" and status.group(1).lower().startswith("awaiting approval"):
            problems.append("status `awaiting approval` under askPolicy `plan: no`: a brief with no open question is "
                            "`approved`, by the run (ask-policy.md § 3)")
        if not SECOND_READ.search(text):
            problems.append("no `second read: <YYYY-MM-DD> · <n> findings, every one closed` line: a reader who did "
                            "not write the brief reads it first (study-before-build.md § 6)")
        if unsaid_return(text, top):
            problems.append(UNSAID)
        if re.search(r"^requirements:\s*list\b", text, re.M) and not os.path.exists(os.path.join(folder, "requirements.md")):
            problems.append("`requirements: list`, and the folder has no requirements.md")
    names = names_of(top)
    for name in sorted(os.listdir(folder)):
        if name.endswith(".md") and os.path.isfile(os.path.join(folder, name)):
            problems += [f"{name} {p}" for p in private_problems(read(os.path.join(folder, name)), names)]
    return problems


def cmd_brief(args):
    if not os.path.isdir(args.file):
        raise RuntimeError(f"{args.file} is not a card's folder")
    problems = brief_problems(args.file, top_of(args.file))
    if problems:
        raise Refused(f"{args.file}: the brief is not ready\n" + "\n".join(f"  - {p}" for p in problems))
    print(f"{args.file}: the brief holds")


# ---------- writing ----------

def read(file):
    with open(file, encoding="utf-8") as f:
        return f.read()


def write(file, text):
    os.makedirs(os.path.dirname(os.path.abspath(file)), exist_ok=True)
    with open(file, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)


def set_header(text, name, value):
    first = text.find("\n## ")
    head, rest = (text, "") if first < 0 else (text[:first], text[first:])
    if re.search(rf"^{name}:.*$", head, re.M):
        head = re.sub(rf"^{name}:.*$", f"{name}: {value}", head, count=1, flags=re.M)
    else:
        head = head.rstrip("\n") + f"\n{name}: {value}\n"
    return head + rest


# Written by the hooks and by lock-acceptance.sh beside a step, never the step's own work.
RECORDS = (".claude/locks/", ".claude/evidence/", "ai/runs/")


def outside_changes(top, rel):
    status = git(top, "status", "--porcelain", "--untracked-files=all")
    paths = [line[3:].split(" -> ")[-1].strip('"') for line in status.splitlines() if line.strip()]
    return [p for p in paths if p != rel and not p.startswith(RECORDS)]


def commit(top, rel, message):
    git(top, "add", "--", rel)
    git(top, "commit", "-q", "-m", message, "--", rel)
    return git(top, "rev-parse", "--short", "HEAD").strip()


def key_of(rel, title):
    return title.split(" — ")[0].lstrip("#").strip() if " — " in title else os.path.splitext(os.path.basename(rel))[0]


def cmd_new(args):
    top = top_of(args.repo)
    file = os.path.join(top, pattern_of(top).replace("<key>", args.key))
    if os.path.exists(file):
        raise Refused(f"{rel_of(top, file)} exists: the plan joins it, never replaces it (edit it by hand)")
    sha = git(top, "rev-parse", "--short", "HEAD").strip()
    lines = [f"# {args.key} — {args.title}", "", f"Card: {args.card or 'none'}", f"Size: {args.size}",
             "State: planned", f"Branch: {args.branch or git(top, 'branch', '--show-current').strip()}",
             f"Planned: {datetime.date.today().isoformat()} from {sha}"]
    lines += [f"Approved: {args.approved}"] if args.approved else []
    lines += ["", "## Asked", ""]
    if args.size == "full":
        lines += ["## What it is", "", "## Questions", "| # | Question | Answer | By | On |", "|---|---|---|---|---|",
                  "", "## Changes", "| Where | Found by | What changes |", "|---|---|---|", "",
                  "## Not changing", "", "## Risks", ""]
    lines += ["## Steps", "1. [ ] <action> — check: <proof>", "", f"## {NOTES}", ""]
    write(file, "\n".join(lines))
    print(rel_of(top, file))


def cmd_check(args):
    top = top_of(args.file)
    text = read(args.file)
    problems = release_problems(text, top) if args.stage == "release" else \
        check_text(text, top, args.stage, args.record, rel_of(top, args.file))
    if problems:
        raise Refused(f"{rel_of(top, args.file)} does not hold:\n" + "\n".join(f"  - {p}" for p in problems))
    print(f"{rel_of(top, args.file)} holds ({args.stage})")


def cmd_plan_commit(args):
    top, text = top_of(args.file), read(args.file)
    rel = rel_of(top, args.file)
    problems = check_text(text, top, "plan")
    others = outside_changes(top, rel)
    if others:
        problems.append("the plan stage writes only this file; also changed: " + ", ".join(others))
    since = re.search(r"from ([0-9a-f]{7,40})", parse(text)[0].get("Planned", ""))
    if since:
        touched = [p for p in git(top, "diff", "--name-only", since.group(1), "HEAD").splitlines() if p != rel]
        if touched:
            problems.append(f"commits since {since.group(1)} touched other paths before the plan: " + ", ".join(touched))
    if problems:
        raise Refused(f"{rel} is not committed:\n" + "\n".join(f"  - {p}" for p in problems))
    sha = commit(top, rel, f"docs(task): plan {key_of(rel, parse(text)[1])}")
    print(f"{rel}: plan committed at {sha}")


def cmd_tick(args):
    top, text = top_of(args.file), read(args.file)
    rel = rel_of(top, args.file)
    steps = steps_of(parse(text)[2])
    step = next((s for s in steps if s["n"] == args.n), None)
    if step is None:
        raise Refused(f"{rel} has no step {args.n}")
    if step["mark"] != " ":
        raise Refused(f"step {args.n} is already {'done' if step['mark'] == 'x' else 'skipped'}: redo it first")
    earlier = [str(s["n"]) for s in steps if s["n"] < args.n and s["mark"] == " "]
    if earlier:
        raise Refused(f"step(s) {', '.join(earlier)} before step {args.n} are still open")
    if bool(args.proof) == bool(args.skipped):
        raise Refused("give --proof=<what the check showed> or --skipped=<why>, one of them")
    others = outside_changes(top, rel)
    if others and args.proof:
        raise Refused(f"commit step {args.n}'s work first; uncommitted: " + ", ".join(others))
    if args.proof:
        sha = git(top, "rev-parse", "--short", args.commit or "HEAD").strip()
        if git(top, "merge-base", "--is-ancestor", sha, "HEAD", check=False).returncode != 0:
            raise Refused(f"{sha} is not in this branch")
        suffix = f" — done {now()} · {sha} · {args.proof.strip()}"
        mark = "x"
    else:
        suffix, mark = f" — skipped {now()} · {args.skipped.strip()}", "-"
    line = f"{args.n}. [{mark}] {step['body']}{suffix}"
    text = text.replace(step["line"], line, 1)
    if parse(text)[0].get("State") in ("planned", "parked", "returned"):
        text = set_header(text, "State", "building")
    write(args.file, text)
    commit(top, rel, f"docs(task): {key_of(rel, parse(text)[1])} step {args.n} {'done' if mark == 'x' else 'skipped'}")
    print(where_line(top, rel, text)[0])


def cmd_redo(args):
    top, text = top_of(args.file), read(args.file)
    rel = rel_of(top, args.file)
    step = next((s for s in steps_of(parse(text)[2]) if s["n"] == args.n), None)
    if step is None or step["mark"] == " ":
        raise Refused(f"step {args.n} is not ticked")
    found = step["done"] or step["skipped"]
    text = text.replace(step["line"], f"{args.n}. [ ] {step['body'][:found.start()]}", 1)
    lesson = f"- redone: step {args.n} — {args.why.strip()}"
    if "\n## What we learned\n" in text:
        text = text.replace("\n## What we learned\n", f"\n## What we learned\n{lesson}\n", 1)
        text = re.sub(r"(\n## What we learned\n(?:- .*\n)*)(?:None|Nothing)\b[^\n]*\n?", r"\1", text)
    else:
        text = text.rstrip("\n") + f"\n\n## What we learned\n{lesson}\n"
    write(args.file, text)
    commit(top, rel, f"docs(task): {key_of(rel, parse(text)[1])} step {args.n} reopened")
    print(where_line(top, rel, text)[0])


# The headings requirements-check.py reads these sections under (its Actions alias included).
RECORD = re.compile(r"^(?:(?P<actions>actions\b.*|الحركات.*)|(?P<gaps>gaps\b.*)"
                    r"|(?P<existing>(?:what (?:is )?already (?:exists|there)|existing records)\b.*))$", re.I)


def part_of(name):
    """Which of the record's three sections a heading is, whatever its wording, or None."""
    found = RECORD.match(name)
    return found.lastgroup if found else None


def blocks_of(text):
    """What stands before the first section, then each section with its heading: the headings `parse` reads."""
    return re.split(r"^(?=##[^\S\n]+\S)", text, flags=re.M)


def cmd_record(args):
    top, text = top_of(args.file), read(args.file)
    rel = rel_of(top, args.file)
    source = read(getattr(args, "from"))
    fresh = [b.rstrip("\n") for b in blocks_of(source) if any(part_of(name) for name in parse(b)[2])]
    if not fresh:
        # A list written before these sections existed has nothing to record, and is not a failure.
        print(f"{rel}: nothing to record — {getattr(args, 'from')} has no Actions, Gaps or What already exists "
              "section; skip --change-record")
        return
    started = re.search(r"^\s*(?:[-*]\s+)?started\s*:\s*(\d{4}-\d{2}-\d{2}\S*)", source, re.I | re.M)
    head, *rest = blocks_of(text)
    kept = [b.rstrip("\n") for b in rest if not any(part_of(name) for name in parse(b)[2])]
    at = next((i for i, b in enumerate(kept) if re.match(r"##\s+Steps", b)), len(kept))
    # The copy is judged by the rules of the day its list started; a list with no date is an old one.
    head = set_header(head.rstrip("\n") + "\n", "Started", started.group(1) if started else "undated")
    text = head.rstrip("\n") + "\n\n" + "\n\n".join(kept[:at] + fresh + kept[at:]) + "\n"
    others = outside_changes(top, rel)
    if others:
        raise Refused("commit the card's work first; uncommitted: " + ", ".join(others))
    if text == read(args.file):
        print(f"{rel}: the list's {len(fresh)} section(s) are recorded already")
        return
    write(args.file, text)
    sha = commit(top, rel, f"docs(task): {key_of(rel, parse(text)[1])} record")
    print(f"{rel}: {len(fresh)} section(s) of the list recorded at {sha}")


# ---------- where ----------

def where_line(top, rel, text):
    head, title, sections = parse(text)
    steps, problems, notes = steps_of(sections), [], []
    key = key_of(rel, title)
    for step in steps:
        if step["done"] and git(top, "merge-base", "--is-ancestor", step["done"].group(2), "HEAD",
                                check=False).returncode != 0:
            problems.append(f"step {step['n']}'s commit {step['done'].group(2)} is not in this branch")
    last = git(top, "log", "-1", "--format=%H", "--", rel).strip()
    if last:
        for sha in git(top, "log", "--format=%h", f"{last}..HEAD").split():
            files = [f for f in git(top, "show", "--format=", "--name-only", sha).splitlines() if f and f != rel]
            if files:
                notes.append(f"in hand: commit {sha} after the last tick ({', '.join(files[:5])})")
    others = outside_changes(top, rel)
    if others:
        notes.append("in hand: uncommitted " + ", ".join(others[:8]))
    closed = [s for s in steps if s["mark"] != " "]
    upcoming = next((s for s in steps if s["mark"] == " "), None)
    if head.get("State") == "done":
        line = f"{key}: done ({len(closed)} of {len(steps)} steps)"
    else:
        last_closed = closed[-1] if closed else None
        tail = ""
        if last_closed and last_closed["done"]:
            tail = f" (step {last_closed['n']}: {last_closed['done'].group(2)}, {last_closed['done'].group(1)})"
        nxt = f"next: step {upcoming['n']} — {upcoming['action']}" if upcoming else "next: What happened, then the close"
        line = f"{key}: {len(closed)} of {len(steps)} steps done{tail}; {nxt}"
    return line, problems, notes


def cmd_where(args):
    top = top_of(args.file)
    line, problems, notes = where_line(top, rel_of(top, args.file), read(args.file))
    print(line)
    for note in notes:
        print(f"  {note}")
    if problems:
        raise Refused("\n".join(f"  - {p}" for p in problems))


# ---------- index ----------

def task_files(top, folder, matcher):
    """key → (sort stamp, text): the newest version of every task file, on any branch or on disk."""
    # One walk of every branch's history: the newest commit that wrote each file holds its newest version.
    newest, stamp = {}, 0
    log = git(top, "log", "--branches", "--remotes", "--format=@%H %ct", "--name-status", "--no-renames",
              "--", folder + "/", check=False).stdout
    for line in log.splitlines():
        if line.startswith("@"):
            sha, stamp = line[1:].split()
            stamp = int(stamp)
        elif "\t" in line:
            status, path = line.split("\t", 1)
            key = matcher(os.path.basename(path)) if os.path.dirname(path) == folder else None
            if key and (key not in newest or stamp > newest[key][0]):
                newest[key] = (stamp, sha, path, status)
    wanted = [(key, stamp, f"{sha}:{path}") for key, (stamp, sha, path, status) in newest.items() if status != "D"]
    batch = subprocess.run(["git", "-C", top, "cat-file", "--batch"], capture_output=True,
                           input="".join(f"{w[2]}\n" for w in wanted).encode("utf-8")).stdout
    result, at = {}, 0
    for key, stamp, _ in wanted:
        header_end = batch.index(b"\n", at)
        size = int(batch[at:header_end].split()[2])
        result[key] = (stamp, batch[header_end + 1:header_end + 1 + size].decode("utf-8"))
        at = header_end + 1 + size + 1
    on_disk = os.path.join(top, folder)
    if os.path.isdir(on_disk):
        for name in os.listdir(on_disk):
            key = matcher(name)
            if key:
                path = os.path.join(on_disk, name)
                stamp = int(os.path.getmtime(path))
                text = read(path)
                if key not in result or (stamp > result[key][0] and text != result[key][1]):
                    result[key] = (stamp, text)
    return result


def cell(text):
    return text.replace("|", "\\|").replace("\n", " ").strip() or "—"


def lessons_of(sections):
    lessons = []
    for line in sections.get("What we learned", []):
        kind = re.match(r"^-\s+([\w-]+):\s*(.+)$", line.strip())
        if kind and kind.group(1) in KINDS:
            lessons.append((kind.group(1), kind.group(2).strip()))
    return lessons


def cmd_index(args):
    top = top_of(args.repo)
    pattern = pattern_of(top)
    folder, base = os.path.dirname(pattern), os.path.basename(pattern)
    before, after = base.split("<key>")
    matcher = lambda name: (name[len(before):len(name) - len(after)] if name.startswith(before)
                            and name.endswith(after) and name not in GENERATED and not name.startswith("_")
                            and name.upper() != "README.MD" and len(name) > len(before) + len(after) else None)
    rows, lessons = [], []
    for key, (_, text) in task_files(top, folder, matcher).items():
        head, title, sections = parse(text)
        happened = re.search(r"^For the user:\s*(.+)$", "\n".join(sections.get("What happened", [])), re.M)
        asked = meaningful(sections.get("Asked", []))
        changed = happened.group(1) if happened else (asked[0] if asked else "")
        mine = lessons_of(sections)
        lessons += [(kind, key, line) for kind, line in mine]
        planned = (head.get("Planned") or head.get("Studied") or "").split(" ")[0]
        rows.append((planned or "—", key, title.split(" — ", 1)[-1] if " — " in title else title,
                     head.get("State", "record"), changed, "; ".join(f"{k}: {l}" for k, l in mine) or "none"))
    rows.sort(key=lambda r: (r[0], r[1]), reverse=True)
    index = ["# Task index", "",
             f"Generated by `task-file.py index` from every `{pattern}` on every branch; never edited by hand.", "",
             "| Key | Title | Planned | State | What changed | Lessons |", "|---|---|---|---|---|---|"]
    index += [f"| {cell(k)} | {cell(t)} | {p} | {s} | {cell(c)} | {cell(l)} |" for p, k, t, s, c, l in rows]
    by_file = {}
    for kind, key, line in lessons:
        for path in re.findall(r"`([^`]+)`", line):
            by_file.setdefault(path, set()).add(key)
    page = ["# Lessons", "", "Generated by `task-file.py index`; `/task refine` reads it before it writes a question,",
            "and reads first every file named under the first heading.", ""]
    for kind, heading in KINDS.items():
        mine = [(key, line) for k, key, line in lessons if k == kind]
        page += [f"## {heading}", ""]
        repeated = sorted({p for _, line in mine for p in re.findall(r"`([^`]+)`", line) if len(by_file[p]) > 1})
        page += [f"- repeated: `{p}` — {len(by_file[p])} tasks ({', '.join(sorted(by_file[p]))})" for p in repeated]
        page += [f"- {key}: {line}" for key, line in sorted(mine)] or ["None yet."]
        page.append("")
    out = os.path.join(top, folder)
    os.makedirs(out, exist_ok=True)
    write(os.path.join(out, "_index.md"), "\n".join(index) + "\n")
    write(os.path.join(out, "_lessons.md"), "\n".join(page))
    exclude_generated(top, folder)
    if args.print:
        print("\n".join(index))
    print(f"{folder}/_index.md: {len(rows)} task(s) · {folder}/_lessons.md: {len(lessons)} lesson(s)")


def exclude_generated(top, folder):
    common = git(top, "rev-parse", "--git-common-dir").strip()
    common = common if os.path.isabs(common) else os.path.join(top, common)
    exclude = os.path.join(common, "info", "exclude")
    present = read(exclude) if os.path.exists(exclude) else ""
    missing = [f"/{folder}/{name}" for name in GENERATED if f"/{folder}/{name}" not in present.split("\n")]
    if missing:
        os.makedirs(os.path.dirname(exclude), exist_ok=True)
        with open(exclude, "a", encoding="utf-8", newline="\n") as f:
            f.write(("" if present.endswith("\n") or not present else "\n") + "\n".join(missing) + "\n")


def main(argv):
    parser = argparse.ArgumentParser(prog="task-file.py", description=__doc__.split("\n")[0])
    sub = parser.add_subparsers(dest="command", required=True)
    p = sub.add_parser("path"); p.add_argument("key"); p.add_argument("--repo", default=".")
    p = sub.add_parser("new"); p.add_argument("key"); p.add_argument("--title", required=True)
    p.add_argument("--card"); p.add_argument("--size", choices=("small", "full"), default="full")
    p.add_argument("--branch"); p.add_argument("--approved"); p.add_argument("--repo", default=".")
    p = sub.add_parser("check"); p.add_argument("file")
    p.add_argument("--stage", choices=("plan", "build", "close", "release"), default="build"); p.add_argument("--record")
    p = sub.add_parser("brief"); p.add_argument("file")
    p = sub.add_parser("report"); p.add_argument("file"); p.add_argument("--record")
    p = sub.add_parser("decisions"); p.add_argument("file")
    p = sub.add_parser("policy"); p.add_argument("--ask", action="store_true"); p.add_argument("--words")
    p.add_argument("--init", action="store_true"); p.add_argument("--apply", action="store_true")
    p.add_argument("--repo", default=".")
    p = sub.add_parser("plan-commit"); p.add_argument("file")
    p = sub.add_parser("tick"); p.add_argument("file"); p.add_argument("n", type=int)
    p.add_argument("--proof"); p.add_argument("--skipped"); p.add_argument("--commit")
    p = sub.add_parser("redo"); p.add_argument("file"); p.add_argument("n", type=int)
    p.add_argument("--why", required=True)
    p = sub.add_parser("where"); p.add_argument("file")
    p = sub.add_parser("record"); p.add_argument("file"); p.add_argument("--from", required=True)
    p = sub.add_parser("index"); p.add_argument("--repo", default="."); p.add_argument("--print", action="store_true")
    args = parser.parse_args(argv)
    if args.command not in ("path", "new", "index", "policy") and not os.path.exists(args.file):
        print(f"no {args.file}", file=sys.stderr)
        return 2
    if getattr(args, "record", None) and not os.path.isdir(args.record):
        print(f"no record folder {args.record}", file=sys.stderr)
        return 2
    try:
        if args.command == "path":
            top = top_of(args.repo)
            print(pattern_of(top).replace("<key>", args.key))
        else:
            {"new": cmd_new, "check": cmd_check, "plan-commit": cmd_plan_commit, "tick": cmd_tick,
             "redo": cmd_redo, "where": cmd_where, "index": cmd_index, "record": cmd_record,
             "report": cmd_report, "policy": cmd_policy, "decisions": cmd_decisions,
             "brief": cmd_brief}[args.command](args)
    except Refused as refused:
        print(str(refused), file=sys.stderr)
        return 1
    except RuntimeError as error:
        print(str(error), file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
