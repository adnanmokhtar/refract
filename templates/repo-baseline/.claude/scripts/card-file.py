#!/usr/bin/env python3
"""card-file.py: does a card's one file say what the next person needs before its PR opens?

Usage:  card-file.py check <file> [--base=<ref>]     before the PR
        card-file.py ready <file>                    before the first line of code
        card-file.py ready --staged                  the same, from a commit hook: the branch's own card
        card-file.py tried <file> | tried --branch   before the reviewers: a money card's later cases each name their test
        card-file.py team <file> [--base=<ref>]      who reads this change, each with its own files
        card-file.py team [--size=<size>] [--sensitive=<kinds>] [--base=<ref>]   the same, for a change with no card
        card-file.py unread --transcript=<file>      a stop hook asks: whose reader did this session's change never get?
        card-file.py touches <file>                  writes under "## What it touches" what the project's map prints
        card-file.py times <file> [--base=<ref>]     the hours of each stage, read from git and the lane's log
Exit:   0 it holds · 1 one line per problem · 2 usage

The shape is `/task`'s page, § 1 (commands/task.md): one file per card, from the refine to the end. It reads what is
written; it proves no step ran, on purpose: measured on nine cards, the record that proved every step cost more
than the build and found no fault in the product. With `--base` it reads the branch too: a proof names a
file that is there, and a migration makes the card sensitive whatever the file says.

The order is held too: understood, asked, planned, then built. `ready` says whether the file holds what code
is built from: it is committed by itself first, and `check --base` reads it as it stood just before the branch's first
commit of code. A card whose code did come first says so in its head: "Built before its plan: <why>".

"Goal:" and "Better:" open it: what the ask is for, and what a specialist of its area would change, add or refuse.

What a reader would ask after the code is asked before it: "## Before the code" answers it, a medium or large card in
full, case by case (CASES, and the project's own, `cases` in .claude/task-flow.json), and `plan-critic` reads the answers.

A figure of money is right at the sale and wrong at what happens to it after: measured on one card, four rounds of review
found only that. So a money card has "## Tried", one line a case (LATER, and the project's own, `tried` in
.claude/task-flow.json): "- edit, partial → `<its test>`", or "- copy → cannot happen: <why>". "Unchanged" is what a test shows,
never what a plan says. `tried` is asked before the review, `check` again before the PR.

Who reads a change is decided by what it touches, never from memory: `team` prints it from the branch's files, and `check`
asks for a "## Review" line of each. A project's own `team` in .claude/testing.json, {"<agent>": "<path pattern>"}, replaces a
row of TEAM or adds one; `app` there is the command that starts the product, for the one who tries it in a browser.
Work asked for in plain words has no card: `team` with no size reads the size and the kind from the branch (`guess`), so
every road, and every tool that can run a script, ends at the same readers.

The tester closes a card: from 2026-12-30 its line says "walked <n> of <n>", and a change of a screen is never "not needed". A
rule of the business that changed is written in the project's rules file (`rules` in .claude/task-flow.json, else
ai/business-rules.md) in the same change: "Rules:" under "## What happened" says which, or "none changed: <why>".
"None" is not taken on trust. `ready` prints the rules that name the files the plan names, so the plan says which it changes; `team`
prints those that name a file really changed, for whoever reads the code; and `check` asks that the ones left as they were be counted
at the end of the line, "3 still true", each read beside the change. A rule written here names its file, or says `no code`.

A product may answer differently at another door that nobody opens while building: a customer's own domain, an installed app.
`alsoWalk` in .claude/testing.json names each, {"<door>": {"say": "<how to open it>", "files": "<path pattern>", "lines":
"<pattern of a changed line>"}}: a change either pattern meets is walked there too, `team` says so, and `check` asks "## Review"
for "- <door>: walked <n> of <n>", or "- <door>: not needed: <why>", at every size above a line.

What a person asked to be minded each time (`.claude/remember.json`, remember.py) speaks at `ready`, from the card's words and the
files it names, and at `team`, from the change; `check` asks "## Review" for its "- <short name>: <what was done, or why not>".

A question a person answered is a rule of the business from then on: counted on 116 answers, 63 were held by the code alone, where the
next reader takes them for a fault. "None changed" on such a card names each answer and why it is no rule: "Q1 is this order alone".

A card that came back leaves its lesson as it closes again: "Came back: 1 — <what was missed> → `<what now holds it>`": a test, a
reminder, a line on the page of its field; or "→ nothing lasting: <why>". A general saying is none of these: tried on 18 past cards
and 44 answered questions, a page of how the team thinks foresaw no more than the model alone.

A small change has ONE reader, the specialist of what is sensitive in it, or none: whoever built it reads it again and its
checks run. Measured on eleven small changes, a general reader took 40% of the time and the cost, and found one fault the checks
would not have: a figure of money.

Two commands of the project in .claude/testing.json, each given names on its command line:
  rulesFor   prints the project's rules on the files the card names, and the room left in them; `ready` shows it
  touches    prints, one "- " line each, who else reaches or does what the card changes; `touches` writes them in the
             file, and `ready` refuses a medium or large card with one unanswered
  reached    given the base and the card's file once the code is committed: prints, one "- " line each, a part of the
             product the code really reaches and the file does not name. A plan answers what it thought to ask; `check`
             refuses the tail it left

A project whose .claude/testing.json has `cardPassed` is asked too whether the card's own check passed on this commit.

Before the code `ready` also reads what KIND of work the files the card names are (a read, the database's shape, access, an
outside call, a screen, money) and says what its reader will ask, so that it is designed that way and not mended after:
DESIGN below. A small card with a read answers "Cost:", one with a door "Access:".
  measure    {"files": "<regex>", "say": "<the command, and what it shows>"}: a change to these files carries one
             "- measured: <read>: <n> → <n>" line in its review, or "- measured: not needed: <why>"

The project's copy (.claude/scripts/, from templates/repo-baseline/) and scripts/card-file.py are one file.
"""
import datetime
import glob
import importlib.util
import json
import os
import re
import shutil
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))


def beside(name):
    """The script of that name in this folder, loaded; None where the project has no copy."""
    path = os.path.join(HERE, f"{name}.py")
    if not os.path.isfile(path):
        return None
    spec = importlib.util.spec_from_file_location(name.replace("-", "_"), path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


task_file, remember = beside("task-file"), beside("remember")

BASH = shutil.which("bash") or "bash"  # by PATH: Windows on its own takes its Linux one, which sees no project tool
if not shutil.which("node"):  # an editor starts the hooks without the shell's own PATH; last on it, so nothing is replaced
    versions = [folder for place in ("~/.nvm/versions/node/*/bin", "~/.local/share/fnm/node-versions/*/installation/bin")
                for folder in glob.glob(os.path.expanduser(place))]
    versions.sort(key=lambda folder: [int(n) for n in re.findall(r"\d+", re.sub(r".*(?=v\d)", "", folder))], reverse=True)
    others = ["~/.volta/bin", "~/.asdf/shims", "~/.local/share/mise/shims", "/opt/homebrew/bin", "/usr/local/bin"]
    os.environ["PATH"] = os.pathsep.join([os.environ.get("PATH", ""), *versions, *map(os.path.expanduser, others)])
SIZE = re.compile(r"^(line|small|medium|large)\s+[—–-]+\s+\S.*$", re.I)
READER = {"money": "domain-model-auditor", "permission": "security-auditor", "schema": "schema-reviewer"}
SCREEN = r"\.(tsx|jsx|vue|svelte|astro|css|scss|dart)$|/(screens?|views?|pages?)/"
TEAM = {  # beside code-reviewer, by the files a medium or large change touches
    "ui-reviewer": SCREEN,
    "ux-reviewer": SCREEN,
    "performance-reviewer": r"(quer(y|ies)|repositor(y|ies)|reports?|exports?|search|jobs?|worker|processor|cache)\b[\w.-]*\.\w+$|\.sql$",
    "resilience-reviewer": r"^(?!.*\.(tsx|jsx|vue|svelte|astro|css|scss|dart)$).*((^|/)(queues?|outbox|webhooks?|consumers?|workers?)/|"
                           r"(consumer|webhook|gateway|processor|subscriber|producer|outbox|(api|http|rest)[-_.]?client)s?\b[\w.-]*\.\w+$)",
    "security-auditor": r"(^|/)(auth|permissions?|security)/|(controller|routes?|guards?|auth|permissions?|polic(y|ies)|middleware|webhooks?|sessions?)\b[\w.-]*\.\w+$",
    "schema-reviewer": r"(^|/)migrations?/|\.(orm-)?entity\.\w+$|schema\.prisma$",
}
DESIGN = {  # the questions each reader will ask, asked while it is still a plan; the fields a small card answers for it too
    "performance-reviewer": ("A read", "Cost", (
        "It starts from the few rows it shows and finds them by an index: name the index, the rows read for the rows shown, and what "
        "makes them more. More with the days asked for is right; more with the whole past is the fault.",
        "One read for many, never one each. Every list has a page or a cap. The database does the sum; no row comes only to be counted.",
        "The same thing is read once and handed on; what does not wait for another goes side by side; no outside call in a transaction.",
        "A table of ready totals is the last way, with the numbers that show the first ones fell short.")),
    "schema-reviewer": ("The database's shape", "Cost", (
        "Each new filter, join or order has its index, and each index its reader and what every write pays for it. One that exists is used or widened first.",
        "An index pulls older reads to itself: name who else reads this table, and look at their plans too.",
        "The change runs on a full table while people work, beside the release still running; a run cut off half way can be run again; the way back is written.")),
    "security-auditor": ("A door", "Access", (
        "Who may, decided on the server; the tenant and the person come from the session, never from the request.",
        "An id of another tenant, or of a colleague's record, answers what? Which fields go out that this person should not see?")),
    "resilience-reviewer": ("An outside call or a queue", None, (
        "A limit of time; one layer that tries again, no more; the same message twice has one effect; what the person sees while the other side is down.",)),
    "domain-model-auditor": ("A figure of money", None, (
        "One place makes it and everyone reads it there; whole minor units with their currency; rounded once.",
        "What each later act does to it: an edit, a part, a return, a cancel, a second time, and the records already saved.")),
    "ux-reviewer": ("A screen", None, (
        "It asks for its data when it is opened, once, and only what it shows; loading, empty, refused and failed each have their look.",
        "A label on each field, the keyboard, each language and direction, a long name, a narrow phone. It looks as its siblings do.")),
}
KIND_FILES = {  # what a change with no card is sensitive to, as far as a file's name tells
    "money": r"(money|pric(e|ing)|wallet|ledger|payment|invoice|refund|settle(ment)?|commission|fee|tax|accounting|finance|payout|billing|deposit)s?\b",
    "permission": r"(^|/)(auth|permissions?|security)/|(guards?|permissions?|polic(y|ies)|sessions?)\b[\w.-]*\.\w+$",
    "schema": r"(^|/)migrations?/",
}
SAID = {  # and as far as its new words tell: a person's contact shown, a door opened, a figure taken from another place
    "money": r"^\w+_?(cents|minor|amount|price|discount|commission|refund|balance|payout)s?$",
    "permission": r"^(customer|buyer|patient|client|guest|member|user)_?\w*(phone|email|address)\w*$|^(require|has|check)_?(permission|role)s?$|^(unguarded|platform_scope|password|api_?key)$",
}
SELF = ("Nobody else reads this code: read your own diff again, whole, as the person who will find the fault. Each kind of record and each "
        "later act (edit, repeat, part, return, an older row); every other user of what you changed; empty, 0 and twice; what your test "
        "would not catch. Then its checks.")
TESTER, TESTERS = "app-tester", {"app-tester", "exploratory-tester"}
TEAM_SINCE = "2026-12-28"
OUTSIDE, OUTSIDE_SINCE = "resilience-reviewer", "2026-12-30 08:30"  # a card started before it was built with no such reader
WALKED_SINCE = "2026-12-30"  # the tester's line says how much was walked, and the card says what became of the business's rules
DESIGN_SINCE = "2027-01-02"  # the plan is asked what the reader of its kind will ask, and a changed read is measured
TIMED_SINCE = "2027-01-02"  # "no person's time" said nothing of the minutes the machine could count
CHOSE_SINCE = "2027-01-02"  # a choice nobody was asked about says what it costs if it was the wrong one
STANDS_SINCE = "2027-01-01"  # the rules that name a changed file are read one by one
ALSO_SINCE = "2026-12-31"  # a door beside the usual one has its own line
WALKED = re.compile(r"\bwalked\s+([1-9]\d*)\s+of\s+\d+", re.I)
KIND = r"\b(?:money|permission|schema)\b"
SENSITIVE = re.compile(rf"({KIND}(?:\W+(?:and\W+)?{KIND})*)\s*[—–-]+\s*\S", re.I)  # "money, permission — <what>" is both
REACH = ("Places", "Roles", "Design file")
GOAL, GOAL_SINCE = ("Goal", "Better"), "2026-12-29"  # what it is for, and what its specialist would change: every size but line
ANSWERS = ("Home", "Cases", "Cost", "Access", "Simplest", "Like")  # a small card: the first two
CASES = ("twice", "edit", "copy", "partial", "cancel", "return", "refused", "failed half way", "two at once",
         "old records", "each kind", "other country", "not loaded")
TOUCHES = "What it touches"
LATER = ("twice", "edit", "copy", "partial", "cancel", "return", "old records")  # what happens to a figure after it is made
TRIED = "Tried"
TRIED_SINCE = "2026-12-27"
TEST_FILE = re.compile(r"(^|/)(__)?(tests?|specs?)(__)?(/|$)|[._-](tests?|specs?)\.\w+$|(^|/)test_[^/]*$|Tests?\.\w+$")
CODE_PATH = re.compile(r"`([\w@.\[\]()/-]+/[\w@.\[\]()-]+\.[a-z]+)`")
ITEM = re.compile(r"^\s*(\d+)\.\s+\[([ xX-])\]\s+(.*)$")
MIGRATION = re.compile(r"(^|/)migrations?/", re.I)
HAPPENED = ("For the user", "Notes", "Time", "Came back")
SAYS = {"check": "it holds", "ready": "ready to build", "tried": "ready for its reviewers"}
RULED_SINCE = "2026-12-31"
ORDER_SINCE = "2026-12-26"  # a card started before it was built with no such rule


def items(lines):
    return [m.groups() for m in map(ITEM.match, lines) if m]


def done_problems(lines, top):
    rows = items(lines)
    wrong = [] if rows else ['"## Done when" has no "1. [x] <what must be true> — `<its test>`" line']
    for n, mark, text in rows:
        if mark == " ":
            wrong.append(f"line {n} of Done when is still open")
        elif mark == "-":
            if not re.search(r"[—–-]\s*not in this round:\s*\S", text, re.I):
                wrong.append(f'line {n} of Done when is left out without "— not in this round: <why, who said so>"')
        else:
            proofs = re.findall(r"`([^`]+)`", text)
            if not proofs and not re.search(r"[—–-]\s*seen:\s*\S", text, re.I):
                wrong.append(f"line {n} of Done when names no test in backticks (or `— seen: <what a person sees>`)")
            wrong += [f"line {n} of Done when is proved by `{p}`, which is not in the tree"
                      for p in proofs if task_file.held(top, p) is False]
    return wrong


def head_problems(head, title):
    size = head.get("Size", "")
    sensitive = head.get("Sensitive", "")
    wrong = [] if title else ['no "# <key> — <title>" line']
    if not SIZE.match(size):
        wrong.append('"Size:" is not "line | small | medium | large — <why>"')
    size = size.split(" ")[0].lower()
    touched = [kind.lower() for kinds in SENSITIVE.findall(sensitive) for kind in re.findall(KIND, kinds, re.I)]
    if not touched and not re.match(r"^none\b", sensitive, re.I):
        wrong.append('"Sensitive:" is neither none nor "money | permission | schema — <what changes>"')
    if not head.get("Branch"):
        wrong.append('no "Branch:" line')
    if not task_file.DATE.search(head.get("Started", "")):
        wrong.append('no "Started: <YYYY-MM-DD HH:MM>" line')
    return size, touched, wrong


def return_problems(happened, top):
    """A card that came back says what now holds what was missed: its test, its reminder, its page, or why nothing need."""
    came = re.search(r"^Came back:[ \t]*(.*(?:\n(?![A-Z][\w ]*:).*)*)", happened, re.M)
    if not came or not came.group(1).strip() or re.match(r"(no|none)\b", came.group(1), re.I):
        return []
    held_by = re.split(r"→|->", came.group(1))[1:]
    if not held_by or len(held_by[-1].split()) < 3 and "`" not in held_by[-1]:
        return ['"Came back:" does not say what now holds it: end it with "→ `<its test, the reminder or the page>`", or "→ nothing lasting: <why>"']
    return [f'"Came back:" is held by {path}, which is not in the tree' for part in held_by for path in CODE_PATH.findall(part)
            if task_file.held(top, path) is False]


def answers(sections, name):
    """A section's "- <Field>: <text>" lines, each with the lines under it."""
    found, field = {}, None
    for line in sections.get(name, []):
        named = re.match(r"\s?[-*]\s+\**([A-Z][\w ]*?)\**:\**\s*(.*)$", line)
        field = named.group(1) if named else field
        if field:
            found[field] = f"{found.get(field, '')} {named.group(2) if named else line.strip()}".strip()
    return found


def config(top, name):
    path = os.path.join(top, ".claude", name)
    return json.loads(task_file.read(path)) if os.path.isfile(path) else {}


def kinds_planned(top, touched, text):
    """The readers whose kind of work the files a plan names are, before there is any change to look at."""
    own, code = {**TEAM, **config(top, "testing.json").get("team", {})}, code_of(CODE_PATH.findall(text))
    return [agent for agent in DESIGN if any(READER[kind] == agent for kind in touched)
            or any(re.search(own.get(agent, "(?!)"), n) for n in code)]


def design_lines(top, size, touched, text):
    if size == "line":
        return []
    return [line for agent in kinds_planned(top, touched, text)
            for line in (f"{DESIGN[agent][0]}. {agent} asks this after the code; the plan answers it now:", *(f"  - {q}" for q in DESIGN[agent][2]))]


def measure_problems(top, names, review):
    how = config(top, "testing.json").get("measure", {})
    if not any(re.search(how.get("files") or "(?!)", n) for n in code_of(names)) \
            or re.search(r"^\s*[-*]\s+`?measured`?:\s*(not needed\W+\w|.*\d.*(→|->)\s*\d)", review, re.M | re.I):
        return []
    return [f'"## Review" has no "- measured: <read>: <n> → <n>" line, nor "- measured: not needed: <why>": this changes a read ({how.get("say", "")})']


def plan_problems(size, sections, head, top, text=""):
    """What is open of the part written before any code: the reach, the reviewer's questions, the plan, its critic."""
    wrong = []
    whole = size in ("medium", "large")
    reach, asked = answers(sections, "Where it reaches"), answers(sections, "Before the code")
    # The shape before these questions, for a card started with it.
    old = "Second action" in reach and head.get("Started", "")[:10] < ORDER_SINCE
    if whole:
        wrong += [f'"## Where it reaches" does not answer "{q}:"' for q in REACH if not reach.get(q)]
    if whole or size == "small":
        wrong += [] if items(sections.get("Plan", [])) else ['"## Plan" has no step']
        wrong += [] if old else [f'"## Before the code" does not answer "{q}:"' for q in ANSWERS[:None if whole else 2]
                                 if not asked.get(q)]
        if size == "small" and head.get("Started", "")[:10] >= DESIGN_SINCE:
            _, touched, _ = head_problems(head, "its title")
            fields = dict.fromkeys(DESIGN[agent][1] for agent in kinds_planned(top, touched, text))
            wrong += [f'"## Before the code" does not answer "{q}:": the files it names are of that kind' for q in fields if q and not asked.get(q)]
        wrong += [] if head.get("Started", "")[:10] < GOAL_SINCE else \
            [f'"## Before the code" does not answer "{q}:" in a sentence' for q in GOAL if len(asked.get(q, "").split()) < 4]
    if whole and not old:
        cases = CASES + tuple(config(top, "task-flow.json").get("cases", []))
        open_cases = [c for c in cases if not re.search(rf"\b{re.escape(c)}\b", asked.get("Cases", ""), re.I)]
        wrong += [f'"Cases:" does not say what happens, or why it cannot, for: {", ".join(open_cases)}'] if open_cases else []
        if config(top, "testing.json").get("touches"):
            wrong += touched_problems(sections.get(TOUCHES, []))
    wrong += [f'a question has no answer: "{line.strip()[:70]}"' for line in sections.get("Questions", [])
              if re.match(r"\s*[-*]\s+\**Q\d+", line) and not re.search(r"(→|->)\s*\S", line)]
    if (size == "large" or whole and not old) and not re.search(r"\bplan-critic\b.*\d", "\n".join(sections.get("Review", []))):
        wrong.append('"## Review" has no "- plan-critic: <n> found, <n> fixed" line: it reads the plan before the code')
    return wrong


def tried_problems(size, touched, head, sections, top):
    """A money card before its reviewers: each thing that can happen to the figure later names the test that does it."""
    if "money" not in touched or size == "line" or head.get("Started", "")[:10] < TRIED_SINCE:
        return []
    said, wrong = {}, []
    cases = LATER + tuple(config(top, "task-flow.json").get("tried", []))
    for line in sections.get(TRIED, []):
        row = re.match(r"\s*[-*]\s+(.+?)\s*(?:→|->)\s*(\S.*)$", line)
        for case in cases if row else ():
            if re.search(rf"\b{re.escape(case)}\b", row.group(1), re.I):
                said[case] = row.group(2)
    missing = [case for case in cases if case not in said]
    if missing:
        wrong.append(f'"## {TRIED}" does not name the test that does it to the figure, or why it cannot happen: {", ".join(missing)}')
    for case, answer in said.items():
        proofs = [p for p in re.findall(r"`([^`]+)`", answer) if TEST_FILE.search(p)]
        if not proofs and not re.match(r"cannot happen\W+\w", answer, re.I):
            wrong.append(f'"{case}" of {TRIED} names no path of a test file in backticks: "{answer[:50]}" is what a test shows')
        wrong += [f'"{case}" of {TRIED} names `{p}`, which is not in the tree' for p in proofs if task_file.held(top, p) is False]
    return wrong


def touched_names(lines):
    return re.findall(r"`([^`]+)`", " ".join(line for line in lines if line.startswith("Asked:")))


def touched_problems(lines):
    if not touched_names(lines):
        return [f'"## {TOUCHES}" has no "Asked: `<file, class or field it changes>`" line: then `card-file.py touches <file>`']
    return [f'"## {TOUCHES}" does not answer (changed too, not affected and why, or Q<n>): "{line[2:90]}"'
            for line in lines if line.startswith("- ") and not re.search(r"→\s*\S", line)] \
        + ([] if any(line.startswith("- ") for line in lines) else [f'"## {TOUCHES}" is empty: run `card-file.py touches <file>`'])


def run_with(top, key, names):
    """What a command of the project prints for these names."""
    command = config(top, "testing.json").get(key)
    if not command or not names:
        return ""
    done = subprocess.run([BASH, "-c", f'{command} "$@"', key, *names], cwd=top, capture_output=True, text=True)
    return done.stdout + (done.stderr if done.returncode else "")


def tail_problems(size, head, sections, top, path, base):
    """After the code: a place said to change names what proves it, and no part the code reaches is left unsaid."""
    if size == "line" or head.get("Started", "")[:10] < GOAL_SINCE:
        return []
    wrong = [f'"changed too" names no "line <n>" of Done when and no test in backticks: "{line[2:90]}"'
             for line in sections.get(TOUCHES, []) if re.search(r"→\s*changed too\b", line, re.I)
             and not re.search(r"\blines? \d", line) and not any(TEST_FILE.search(p) for p in re.findall(r"`([^`]+)`", line.split("→")[-1]))]
    printed = run_with(top, "reached", [base, os.path.realpath(path)]).splitlines()
    return wrong + [f'the code reaches a part the card does not name: say under "## {TOUCHES}" that it changed too (line <n>), '
                    f'or why it stands: {line[2:]}' if line.startswith("- ") else f"what the code reaches could not be read: {line}"
                    for line in printed if line.strip()][:20]


def write_touches(path):
    """The project's map of the names on the "Asked:" line, written under it; an answer already there stays."""
    top, text = task_file.top_of(path), task_file.read(path)
    names = touched_names(task_file.parse(text)[2].get(TOUCHES, []))
    if not names:
        return touched_problems([])
    printed = [line for line in run_with(top, "touches", names).splitlines() if line.strip()]
    new = [f"{line} → " for line in printed if line.startswith("- ") and f"\n{line} →" not in text]
    before, asked, after = re.split(r"(?m)^(Asked:.*\n?)", text, maxsplit=1)
    with open(path, "w", encoding="utf-8") as out:
        out.write(before + asked.rstrip("\n") + "\n" + "".join(f"{line}\n" for line in new) + after)
    return [line for line in printed if not line.startswith("- ")]


def ready(text, top):
    """What the file still lacks before code is written from it."""
    head, title, sections = task_file.parse(text)
    size, _, wrong = head_problems(head, title)
    if not items(sections.get("Done when", [])):
        wrong.append('"## Done when" has no "1. [ ] <what must be true>" line')
    return wrong + plan_problems(size, sections, head, top, text)


def lines_of(top, *args):
    return task_file.git(top, *args, check=False).stdout.splitlines()


def holds_code(names):
    return any(not name.endswith(".md") for name in names)


def first_code(top, base):
    """The branch's first own commit that holds more than pages, or None."""
    own = lines_of(top, "log", "--first-parent", "--no-merges", "--reverse", "--format=%H", f"{base}..HEAD")
    return next((sha for sha in own if holds_code(lines_of(top, "show", "--format=", "--name-only", sha))), None)


def excused(head):
    return bool(head.get("Built before its plan")) or head.get("Started", "")[:10] < ORDER_SINCE


def lacked_at(top, commit, rel):
    then = task_file.git(top, "show", f"{commit}:{rel}", check=False)
    return ready(then.stdout, top) if then.returncode == 0 else ["the card's file was not committed yet, by itself, before the code"]


def order_problems(path, top, head, base):
    sha = None if excused(head) else first_code(top, base)
    if not sha:
        return []
    lacked = lacked_at(top, f"{sha}^", rel_of(top, path))
    return [f"the code came before the plan: at {sha[:9]}, the first commit of code, {what}" for what in lacked[:3]] \
        + (['say why in the head: "Built before its plan: <why>"'] if lacked else [])


def own_card(top):
    """The file of this branch's card, or None."""
    branch = "".join(lines_of(top, "branch", "--show-current"))
    folder = os.path.join(top, os.path.dirname(task_file.pattern_of(top)))
    for name in sorted(os.listdir(folder)) if branch and os.path.isdir(folder) else []:
        path = os.path.join(folder, name)
        if name.endswith(".md"):
            head, _, sections = task_file.parse(task_file.read(path))
            if "Done when" in sections and head.get("Branch", "").split()[:1] == [branch]:
                return path
    return None


def staged(top):
    """The commit being made holds code: what the file of this branch's card still lacks."""
    path = own_card(top) if holds_code(lines_of(top, "diff", "--cached", "--name-only")) else None
    if not path or excused(task_file.parse(task_file.read(path))[0]):
        return []
    return [f"{os.path.basename(path)}: {what}" for what in lacked_at(top, "HEAD", rel_of(top, path))]


def tried(path):
    head, title, sections = task_file.parse(task_file.read(path))
    size, touched, _ = head_problems(head, title)
    return tried_problems(size, touched, head, sections, task_file.top_of(path))


def rel_of(top, path):
    return os.path.relpath(os.path.realpath(path), os.path.realpath(top)).replace(os.sep, "/")


def times(path, base):
    """The stages of a card, from what the work leaves by itself: its commits and the test lane's log."""
    top = task_file.top_of(path)
    said = re.search(r"\d{4}-\d{2}-\d{2} \d{2}:\d{2}", task_file.parse(task_file.read(path))[0].get("Started", ""))
    if not said:
        return 'no "Started: <YYYY-MM-DD HH:MM>" line'
    began = datetime.datetime.strptime(said.group(0), "%Y-%m-%d %H:%M")

    def at(sha):
        return max(began, datetime.datetime.fromtimestamp(int(task_file.git(top, "show", "-s", "--format=%ct", sha))))
    own = lines_of(top, "log", "--first-parent", "--reverse", "--format=%H", f"{base}..HEAD")
    code = first_code(top, base)
    marks = [("understand and plan", began)]
    if code:
        before = lines_of(top, "log", "--reverse", "--format=%H", f"{base}..{code}^", "--", rel_of(top, path))
        marks += [("build", at(before[-1]) if before else began), ("review, fixes and close", at(code))]
    end = at(own[-1]) if own else began
    spans = [f"{name} {when:%H:%M}–{(marks[i + 1][1] if i + 1 < len(marks) else end):%H:%M}"
             for i, (name, when) in enumerate(marks)]
    whole = int((end - began).total_seconds() // 60)
    waited = ran = 0
    log = os.path.join(top, ".claude", "evidence", "test-runs.jsonl")
    for line in task_file.read(log).splitlines() if os.path.isfile(log) else []:
        run = json.loads(line)
        waited, ran = waited + (run.get("waited_s") or 0), ran + (run.get("ran_s") or 0)
    return f"Time: {' · '.join(spans)} · whole {whole // 60} h {whole % 60:02d}" \
        + (f" · tests ran {ran // 60} min and waited {waited // 60} for a place" if ran or waited else "")


def team(top, size, touched, names):
    """{agent: its files} for a change of this size. On a large one each file has one reader, so nobody reads it all."""
    tests = config(top, "testing.json")
    code = code_of(names)
    own = {**TEAM, **tests.get("team", {})}
    walked = own.pop(TESTER, "")
    fits = {agent: [n for n in code if re.search(pattern, n)] for agent, pattern in own.items()}
    # A line has only its kind of sensitivity; one place, that and one reader of a screen.
    held = {} if size == "line" else {"ux-reviewer": fits["ux-reviewer"]} if size == "small" else dict(fits)
    for kind in touched:
        held[READER[kind]] = fits.get(READER[kind]) or [n for n in code if not re.search(SCREEN, n) and not MIGRATION.search(n)] or code
    if size == "small" and touched:  # its one reader has the whole of it, a second kind its own files
        held[READER[touched[0]]] = names
    if size == "line":
        return {agent: files for agent, files in held.items() if files}
    if size == "medium":  # code-reviewer reads the same files for the same faults
        held.pop("ui-reviewer", None)
    if size == "large":
        held["test-reviewer"] = [n for n in names if TEST_FILE.search(n)]
    rest = [n for n in names if size != "large" or not any(n in files for files in held.values())]
    if code and (tests.get("app") or any(re.search(SCREEN, n) for n in code)):
        held[TESTER] = [n for n in code if re.search(walked, n) and not n.startswith(".")]
    general = {} if size == "small" else {"code-reviewer": rest or names}
    return {**general, **{agent: files for agent, files in held.items() if files}}


def code_of(names):
    return [n for n in names if not n.endswith((".md", ".json", ".lock", ".yaml", ".yml")) and not TEST_FILE.search(n)]


def new_words(top, start, code):
    """The names the change brings: in a line it adds, in none it takes away, and in no comment."""
    came, went = set(), set()
    for line in lines_of(top, "diff", "-U0", "--no-renames", start, "--", *code):
        if line[:1] in "+-" and line[:3] not in ("+++", "---") and not re.match(r"[+-]\s*(//|/?\*|#)", line):
            (came if line[0] == "+" else went).update(re.findall(r"[A-Za-z_]\w+", line))
    for n in set(lines_of(top, "ls-files", "--others", "--exclude-standard")) & set(code):
        came.update(w for line in task_file.read(os.path.join(top, n)).splitlines() if not re.match(r"\s*(//|/?\*|#)", line)
                    for w in re.findall(r"[A-Za-z_]\w+", line))
    return came - went


def guess(top, base, names):
    """(size, kinds) of a change nobody sized. The bounds fit 16 of 18 sized cards of one project."""
    code = code_of(names)
    start = "".join(lines_of(top, "merge-base", base, "HEAD")) or "HEAD"
    counts = [line.split("\t") for line in lines_of(top, "diff", "--numstat", "--no-renames", start)]
    lines = sum(int(a) + int(d) for a, d, n in counts if n in code and a != "-")
    new = any(n in code for n in lines_of(top, "ls-files", "--others", "--exclude-standard"))
    size = "line" if len(code) < 3 and lines <= 10 and not new else "small" if len(code) < 10 else "medium" if len(code) <= 40 else "large"
    product = [n for n in code if not n.startswith(".")]  # a tool's own folder (.claude, .github) moves nobody's money
    words = new_words(top, start, product) if product and size != "large" else set()
    named = {k: p for k, p in KIND_FILES.items() if size != "line" or k != "money"}  # one line in a money folder is seldom a figure
    return size, [kind for kind in READER if any(re.search(SAID.get(kind, "(?!)"), w, re.I) for w in words)
                  or kind in named and any(re.search(named[kind], n, re.I) for n in product)]


def installed(top, agent):
    folder = os.path.join(top, ".claude", "agents")
    return not os.path.isdir(folder) or os.path.isfile(os.path.join(folder, f"{agent}.md"))


def changed_names(top, base, uncommitted=False):
    """Every file the branch changed; a deleted one, and a renamed one's old name, too: what it guarded is gone."""
    names = lines_of(top, "diff", "--name-only", "--no-renames", f"{base}...HEAD")
    if uncommitted:
        names += lines_of(top, "diff", "--name-only", "--no-renames", "HEAD") + lines_of(top, "ls-files", "--others", "--exclude-standard")
    return list(dict.fromkeys(names))


def changed_lines(top, base, code):
    start = "".join(lines_of(top, "merge-base", base, "HEAD")) or "HEAD"
    return [line[1:] for line in lines_of(top, "diff", "-U0", "--no-renames", start, "--", *code)
            if line[:1] in "+-" and line[:3] not in ("+++", "---")] if code else []


def minded(top, base, names):
    """{short name: what to do} of what a person asked to be minded each time the work does what this change does."""
    return remember.minded(top, names=names, lines=changed_lines(top, base, code_of(names))) if remember and remember.entries(top) else {}


def other_doors(top, base, names):
    """{door: how to open it} for each door of `alsoWalk` that a file, or a changed line of code, says this change can break."""
    doors, code = config(top, "testing.json").get("alsoWalk", {}), code_of(names)
    changed = changed_lines(top, base, code) if doors else []
    return {door: how.get("say", "") for door, how in doors.items()
            if any(re.search(how.get("files") or "(?!)", n) for n in code) or any(re.search(how.get("lines") or "(?!)", line) for line in changed)}


def book_before(top, base):
    """The business's rules as they stood before this branch, on one line."""
    start = "".join(lines_of(top, "merge-base", base, "HEAD")) or "HEAD"
    return " ".join(" ".join(lines_of(top, "show", f"{start}:{remember.book_of(top)}")).split())


def standing(top, base, names):
    """[(line, text)] of the business's rules that name a file of this change, or a test it changed, and that it left as they were."""
    if not remember:
        return []
    old = book_before(top, base)
    return [(n, text) for _, n, text in remember.rules_on(top, names, [remember.book_of(top)]) if " ".join(text.split()) in old]


def told_rules(rules, most=12):
    return [f"- line {n}: {text.lstrip('-* ')[:220]}" for n, text in rules[:most]] + [f"- and {len(rules) - most} more: `remember.py about <file>`"] * (len(rules) > most)


def door_problems(top, base, names, review):
    walked = r"^\s*[-*]\s+`?{}`?:\s*(walked\s+[1-9]\d*\s+of\s+\d+|not needed\W+\w)"
    return [f'"## Review" has no "- {door}: walked <n> of <n>" line, nor "- {door}: not needed: <why>": this change can break there ({say})'
            for door, say in other_doors(top, base, names).items() if not re.search(walked.format(re.escape(door)), review, re.M | re.I)] \
        + [f'"## Review" has no "- {name}: <what was done, or why it does not apply>" line: {do}' for name, do in minded(top, base, names).items()
           if not re.search(rf"^\s*[-*]\s+`?{re.escape(name)}`?:\s*\S+\s+\S+", review, re.M | re.I)]


def show_team(top, size, touched, names, base):
    said = who_reads(top, size, touched, names, base)
    doors = [f"- {door}: {say}" for door, say in other_doors(top, base, names).items()]
    kept = [f"- {name}: {do}" for name, do in minded(top, base, names).items()]
    rules = told_rules(standing(top, base, names))
    return "\n".join([said] + ["Rules of the business that name a file this changes, and were left as they are. Whoever reads the code says of each: still "
                               "true, or not; the untrue is mended here, with its test:"] * bool(rules) + rules
                     + ["Walked at this door too, by whoever walks the product; the change can break there alone:"] * bool(doors) + doors
                     + ["Said before, about what this change touches; answer each:"] * bool(kept) + kept)


DIFFS = os.path.join(".claude", "evidence", "diffs")
ONE_LOOK = 90_000   # what one Read shows; over it the change is given with less round it


def diff_file(top, base, agent, files):
    """The change of this reader's files in one file, whole functions round it, so that nobody gathers it again with git."""
    start = "".join(lines_of(top, "merge-base", base, "HEAD")) or "HEAD"
    new = set(lines_of(top, "ls-files", "--others", "--exclude-standard")) & set(files)
    parts, named = [], [f"{n}: not committed yet, open it" for n in sorted(new)]
    known = [n for n in files if n not in new]
    for around in ("-W", "-U10"):
        parts = [(n, "\n".join(lines_of(top, "diff", around, "--no-renames", start, "--", n))) for n in known]
        if sum(len(text) for _, text in parts) <= ONE_LOOK:
            break
    made = {n for n, text in parts if len(text) > 20_000 and not code_of([n]) and not TEST_FILE.search(n)}
    named += [f"{n}: long and no code, open what you need" for n, _ in parts if n in made]
    body = "\n".join(text for n, text in parts if n not in made and text)
    if not body:
        return ""
    head = ["The whole change of your files since " + base + ". Read it first and do not gather it again with git.",
            "Open another file only for a question this leaves, and ask for all of those in one message.", ""]
    log = lines_of(top, "log", "--oneline", "--no-merges", f"{start}..HEAD", "--", *files)
    path = os.path.join(DIFFS, agent + ".diff")
    try:
        os.makedirs(os.path.join(top, DIFFS), exist_ok=True)
        for name, text in ((os.path.join(DIFFS, ".gitignore"), "*\n"), (path, "\n".join(head + log[:30] + named + ["", body]) + "\n")):
            with open(os.path.join(top, name), "w", encoding="utf-8", newline="\n") as out:
                out.write(text)
    except OSError:
        return ""
    return f"{path.replace(os.sep, '/')} ({len(body) // 1000 + 1} KB)"


def who_reads(top, size, touched, names, base):
    readers = team(top, size, touched, names)
    if not readers:
        return "line: nobody reads it, you try it" if size == "line" else SELF
    changes = {agent: diff_file(top, base, agent, files) for agent, files in readers.items() if agent != TESTER}
    names = {n: n if os.path.exists(os.path.join(top, n)) else f"{n} (deleted)" for n in names}
    said = [SELF] if size == "small" and not touched else []
    said.append(f"Send {'this one' if len(readers) == 1 else f'these {len(readers)}'} in one message, each with the ask, the card's file, its own files and the file that holds their change:")
    for agent, files in readers.items():
        what = "the product, as its user" if agent == TESTER else f"{len(files)} files: {' '.join(names[n] for n in files)}"
        if size == "small" and touched and agent == READER[touched[0]]:
            what += "\n  It is the only reader of this code: beside its own questions it asks whether the ask is met in every place, a wrong result, a write lost or done twice."
        if changes.get(agent):
            what += f"\n  Their change: {changes[agent]}"
        said.append(f"- {agent}: {what}" + ("" if installed(top, agent) else f"  NOT INSTALLED: UNREVIEWED({agent})"))
    said.append("A tool that starts no agents: open `.claude/agents/<name>.md` of each and do its page yourself, the code first, what you built last.")
    return "\n".join(said)


def unread(top, transcript, base):
    """What a stop hook says: this session wrote the code, and its specialist was never sent, or nobody used it. Else ""."""
    names = changed_names(top, base, uncommitted=True)
    if not code_of(names):
        return ""
    wrote, sent = "", set()
    for line in task_file.read(transcript).splitlines() if os.path.isfile(transcript or "") else []:
        if '"tool_use"' not in line:
            continue
        try:
            blocks = (json.loads(line).get("message") or {}).get("content") or []
        except (ValueError, AttributeError):
            continue
        for b in blocks if isinstance(blocks, list) else []:
            given = b.get("input") if isinstance(b, dict) and b.get("type") == "tool_use" else None
            if not isinstance(given, dict):
                continue
            sent.add(str(given.get("subagent_type", "")).split(":")[-1])
            if b.get("name") in ("Edit", "Write", "MultiEdit") or b.get("name") == "Bash" and re.search(r"write\(|<<|sed -i|tee |> ", str(given)):
                wrote += str(given.get("file_path", "") or given.get("command", "")) + "\n"
    mine = [n for n in names if os.path.basename(n) in wrote]
    if not code_of(mine):
        return ""  # another session's work in the same folder
    card = own_card(top) or next((n for n in mine if re.search(r"(^|/)cards/[^/]+\.md$", n)), "")
    size, touched = guess(top, base, mine)
    if card and os.path.isfile(os.path.join(top, card)):
        head, title, _ = task_file.parse(task_file.read(os.path.join(top, card)))
        said_size, said_kinds, _ = head_problems(head, title)
        size, touched = said_size or size, sorted({*touched, *said_kinds}, key=list(READER).index)
    asked = {READER[k] for k in touched} - sent | ({TESTER} if not TESTERS & sent else set())
    missing = {a: f for a, f in team(top, size, touched, mine).items() if a in asked and installed(top, a)}
    if not missing:
        return ""
    kinds = " and ".join(k for k in touched if READER[k] in missing)
    said = [f"it touches {kinds} and its specialist has not read it"] * bool(kinds) + ["nobody has used it in the running product"] * (TESTER in missing)
    book = config(top, "task-flow.json").get("rules") or "ai/business-rules.md"
    open_still = set(code_of(mine)) & {*lines_of(top, "diff", "--name-only", "HEAD"), *lines_of(top, "ls-files", "--others", "--exclude-standard")}
    return "\n".join(
        [f"This change is not closed: {', and '.join(said)}. Send now, in one message, each with the ask in the person's words and its files, then fix what holds:"]
        + [f"- {a}: " + ("the product, as its user" if a == TESTER else " ".join(f)) for a, f in missing.items()]
        + [f"A rule of the business it changed is written in `{book}`, in this change."] * (os.path.isfile(os.path.join(top, book)) and book not in mine)
        + [("Not finished building, or n" if open_still else "N") + "othing of that kind in it: say which in one line and stop."])


def untested(top):
    """What the project's own answer says: did the card's check pass on the commit that goes up?"""
    tests = config(top, "testing.json")
    if not tests.get("cardPassed") or subprocess.run([BASH, "-c", tests["cardPassed"]], cwd=top, capture_output=True).returncode == 0:
        return []
    return [f"the card's own check has not passed on this commit: run `{tests.get('card')}`"]


def walk_problems(head, review, changed):
    """The tester closes a card: its line says how much of the walk was done, and a screen is never "not needed"."""
    if head.get("Started", "")[:10] < WALKED_SINCE:
        return []
    line = next((row for row in review.splitlines() if re.match(rf"\s*[-*]\s+`?{TESTER}\b", row)), "")
    if "not needed" in line:
        screens = [n for n in changed if re.search(SCREEN, n) and not TEST_FILE.search(n)]
        return [f'"{TESTER}: not needed", and it changes a screen ({screens[0]}): somebody uses it before it closes'] if screens else []
    return [] if WALKED.search(line) else [f'the "- {TESTER}:" line does not say "walked <n> of <n>": how much of the walk was done']


def ruled(head, sections):
    """The questions of a card a person answered: "→ <the answer> (the <role> <YYYY-MM-DD>)"."""
    return [] if head.get("Started", "")[:10] < RULED_SINCE else \
        [m.group(1) for m in (re.match(r"\s*[-*]\s+\**(Q\d+)\b.*(?:→|->).*\(the [a-z][a-z ]* \d{4}-\d\d-\d\d", line) for line in sections.get("Questions", [])) if m]


def rules_problems(top, head, happened, changed, base=None, answered=()):
    """A rule of the business that changed is written where every session reads it, in the same change; those left were read."""
    return rules_said(top, head, happened, changed, answered) or (rules_left(top, happened, changed, base) if base and head.get("Started", "")[:10] >= STANDS_SINCE else [])


def rules_left(top, happened, changed, base):
    left = standing(top, base, changed)
    line = re.search(r"^Rules:[ \t]*(\S.*)$", happened, re.M)
    said = re.search(r"\b(\d+) still true\b", line.group(1)) if line else None
    wrong = [f'{len(left)} rules of the business name a file this changes and were left as they are. Read each beside the change, mend the untrue, and '
             f'end "Rules:" with "{len(left)} still true":\n' + "\n".join("  " + r for r in told_rules(left))] if left and (not said or int(said.group(1)) != len(left)) else []
    if remember:
        old = book_before(top, base)
        wrong += [f"{remember.book_of(top)}:{n} {why}: a rule names the file that decides it, and its test, or says `no code`: {text[:120]}"
                  for n, text, why in remember.unnamed(top)
                  if " ".join(text.split()) not in old or why.startswith("gone") and remember.names_one(text, changed)]
    return wrong


def rules_said(top, head, happened, changed, answered=()):
    book = config(top, "task-flow.json").get("rules") or "ai/business-rules.md"
    if head.get("Started", "")[:10] < WALKED_SINCE or not os.path.isfile(os.path.join(top, book)):
        return []
    said = re.search(r"^Rules:[ \t]*(\S.*)$", happened, re.M)
    if not said:
        return [f'"## What happened" has no "Rules:" line: the rule that changed, written in `{book}` in this change, or "none changed: <why>"']
    if re.match(r"none\b", said.group(1), re.I):
        if not re.match(r"none\b[^:—–-]*[:—–-]\s*\w+\s+\w", said.group(1), re.I):
            return ['"Rules: none changed" does not say why']
        silent = [q for q in answered if not re.search(rf"\b{q}\b", said.group(1))]
        return [f'"Rules: none changed", and the card was answered by a person ({", ".join(silent)}): an answer is a rule, written in `{book}`; '
                'one that is none is named there with why'] if silent else []
    return [] if changed is None or book in changed else [f'"Rules:" says a rule changed and `{book}` did not change on this branch']


def check(path, base=None):
    text = task_file.read(path)
    top = task_file.top_of(path)
    head, title, sections = task_file.parse(text)
    size, touched, wrong = head_problems(head, title)
    wrong += done_problems(sections.get("Done when", []), top) + plan_problems(size, sections, head, top, text)
    wrong += tried_problems(size, touched, head, sections, top)
    if size in ("small", "medium", "large"):
        wrong += [f"step {n} of the plan is still open" for n, mark, _ in items(sections.get("Plan", [])) if mark == " "]
    if base:
        wrong += order_problems(path, top, head, base) + tail_problems(size, head, sections, top, path, base) + untested(top)
        changed = changed_names(top, base)
        if "schema" not in touched and any(MIGRATION.search(name) for name in changed):
            wrong.append('the branch adds a migration: "Sensitive: schema — <what changes>"')
            touched.append("schema")
    review = "\n".join(sections.get("Review", []))
    readers = (["code-reviewer"] if size in ("medium", "large") else []) + [READER[t] for t in READER if t in touched]
    by_team = head.get("Started", "")[:10] >= TEAM_SINCE
    found = r"^\s*[-*]\s+`?{}`?(\s*\([^)]*\))?:\s*{}"
    wrong += [f'"## Review" has no "- {r}: <n> found, <n> fixed" line' for r in readers
              if not re.search(found.format(r, r"\d+ found") if by_team else rf"\b{r}\b.*\d", review, re.M)]
    if base and by_team:
        for r in team(top, size, touched, changed):
            if r == OUTSIDE and head.get("Started", "")[:16] < OUTSIDE_SINCE:
                continue
            if r in readers or re.search(found.format(r, r"(\d+ found|not needed\W+\w)"), review, re.M):
                wrong += walk_problems(head, review, changed) if r == TESTER else []
                continue
            if installed(top, r):
                wrong.append(f'"## Review" has no "- {r}: <n> found, <n> fixed" line, nor "- {r}: not needed: <why>": this change touches its files')
            elif f"UNREVIEWED({r})" not in review:
                wrong.append(f'"## Review" has no "UNREVIEWED({r})" line: this change touches its files and it is not installed')

        if size != "line" and head.get("Started", "")[:10] >= ALSO_SINCE:
            wrong += door_problems(top, base, changed, review)
        if size != "line" and head.get("Started", "")[:10] >= DESIGN_SINCE:
            wrong += measure_problems(top, changed, review)
    if size != "line" or task_file.NOTES in sections:
        lines = sections.get(task_file.NOTES)
        wrong += [f'no "## {task_file.NOTES}" section: "None: <why>", or its table'] if lines is None \
            else task_file.note_problems(head, sections, top)
    happened = "\n".join(sections.get("What happened", []))
    wrong += [f'"## What happened" has no "{field}:" line' for field in HAPPENED
              if not re.search(rf"^{field}:[ \t]*\S", happened, re.M)]
    timed = re.search(r"^Time:[ \t]*(\S.*)", happened, re.M)
    if size != "line" and timed and head.get("Started", "")[:10] >= TIMED_SINCE and not re.search(r"\d|not recorded", timed.group(1)):
        wrong.append('"Time:" holds no minutes: `card-file.py times <file> --base=<base>` prints the line, or say "not recorded: <why>"')
    chose = re.search(r"^Notes:[ \t]*((?:.|\n)*?)(?=^[A-Z][\w ]*:|\Z)", happened, re.M)
    if size != "line" and chose and head.get("Started", "")[:10] >= CHOSE_SINCE and not re.match(r"none\b", chose.group(1), re.I) \
            and not re.search(r"\bif wrong\b", chose.group(1), re.I):
        wrong.append('"Notes:" names a choice made alone and not its price: "<the choice> → if wrong: <what it costs to undo>", or "none"')
    wrong += return_problems(happened, top) + rules_problems(top, head, happened, changed if base else None, base, ruled(head, sections))
    for at, line in enumerate(text.split("\n"), 1):
        left = task_file.PLACEHOLDER.search(re.sub(r"`[^`]*`", "", line))
        if left:
            wrong.append(f"line {at} still holds the template's {left.group(0)}")
    return wrong + task_file.private_problems(text, task_file.names_of(top))


def main(argv):
    base = next((a.split("=", 1)[1] for a in argv if a.startswith("--base=")), None)
    given = {a[2:].split("=", 1)[0]: a.split("=", 1)[1] for a in argv if re.match(r"--(size|sensitive)=", a)}
    args = [a for a in argv if not re.match(r"--(base|size|sensitive)=", a)]
    if args[:1] == ["team"] and (len(args) == 2 and os.path.isfile(args[1]) or len(args) == 1):
        if len(args) == 2:
            head, title, _ = task_file.parse(task_file.read(args[1]))
            size, touched, _ = head_problems(head, title)
        elif not given.get("size"):
            top = task_file.top_of(os.getcwd())
            names = changed_names(top, base or "origin/main", uncommitted=True)
            size, touched = guess(top, base or "origin/main", names)
            touched = sorted({*touched, *(k for k in re.split(r"\W+", given.get("sensitive", "").lower()) if k not in ("", "none"))})
            print(f"Read as {size}, {', '.join(touched) or 'nothing sensitive'}, from its files. Money, access or data moved in a file "
                  "whose name does not say so: add --sensitive=<money|permission|schema>.")
            if size == "line" and "money" not in touched and any(re.search(KIND_FILES["money"], n, re.I) for n in code_of(names)):
                print("These lines are in a money file: if a figure can come out different, run this again with --sensitive=money.")
        else:
            size, touched = given["size"].lower(), [k for k in re.split(r"\W+", given.get("sensitive", "").lower()) if k not in ("", "none")]
        unknown = [size] * (size not in ("line", "small", "medium", "large")) + [k for k in touched if k not in READER]
        if unknown:
            print(f"not a size or a kind: {' '.join(unknown)}", file=sys.stderr)
            return 2
        top = task_file.top_of(args[1] if len(args) == 2 else os.getcwd())
        names = changed_names(top, base or "origin/main", uncommitted=len(args) == 1)
        if not names:
            print(f"no file changed since {base or 'origin/main'}: name the right --base, or commit first", file=sys.stderr)
            return 1
        print(show_team(top, size, touched, names, base or "origin/main"))
        return 0
    if args[:1] == ["unread"]:
        path = next((a.split("=", 1)[1] for a in args if a.startswith("--transcript=")), "")
        said = unread(task_file.top_of(os.getcwd()), path, base or "origin/main")
        print(said, end="\n" if said else "")
        return 1 if said else 0
    if args == ["ready", "--staged"]:
        wrong = staged(task_file.top_of(os.getcwd()))
        print("".join(f"OPEN {w}\n" for w in wrong), end="")
        return 1 if wrong else 0
    if args == ["tried", "--branch"]:
        args = ["tried", own_card(task_file.top_of(os.getcwd()))]
        if not args[1]:
            return 0
    if len(args) != 2 or args[0] not in ("check", "ready", "times", "touches", "tried") or not os.path.isfile(args[1]):
        print(__doc__.split("\n\n")[1], file=sys.stderr)
        return 2
    if args[0] == "times":
        print(times(args[1], base or "origin/main"))
        return 0
    if args[0] == "touches":
        wrong = write_touches(args[1])
        print("\n".join(wrong) if wrong else f"{args[1]}: answer each line of \"## {TOUCHES}\" after its arrow")
        return 1 if wrong else 0
    text, top = task_file.read(args[1]), task_file.top_of(args[1])
    wrong = check(args[1], base) if args[0] == "check" else tried(args[1]) if args[0] == "tried" else ready(text, top)
    if args[0] == "ready":
        head, title, _ = task_file.parse(text)
        size, touched, _ = head_problems(head, title)
        print("".join(f"{line}\n" for line in design_lines(top, size, touched, text)), end="")
        named = sorted(set(CODE_PATH.findall(text)))
        print(run_with(top, "rulesFor", named), end="")
        rules = told_rules([(n, rule) for _, n, rule in remember.rules_on(top, named, [remember.book_of(top)])]) if remember else []
        print("".join(["Rules of the business on the files this names. The plan says which it changes; each is mended with its test in the commit that changes it:\n"]
                      * bool(rules) + [f"{r}\n" for r in rules]), end="")
        kept = remember.minded(top, text, named) if remember else {}
        print("".join(["Said before, about what this touches:\n"] * bool(kept) + [f"- {name}: {do}\n" for name, do in kept.items()]), end="")
    print("\n".join(f"OPEN {w}" for w in wrong) if wrong
          else f"{args[1]}: {SAYS[args[0]]}")
    return 1 if wrong else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
