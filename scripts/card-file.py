#!/usr/bin/env python3
"""card-file.py: does a card's one file say what the next person needs before its PR opens?

Usage:  card-file.py check <file> [--base=<ref>]     before the PR
        card-file.py ready <file>                    before the first line of code
        card-file.py ready --staged                  the same, from a commit hook: the branch's own card
        card-file.py tried <file> | tried --branch   before the reviewers: a money card's later cases each name their test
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

What a reader would ask after the code is asked before it: "## Before the code" answers it, a medium or large card in
full, case by case (CASES, and the project's own, `cases` in .claude/task-flow.json), and `plan-critic` reads the answers.

A figure of money is right at the sale and wrong at what happens to it after: measured on one card, four rounds of review
found only that. So a money card has "## Tried", one line a case (LATER, and the project's own, `tried` in
.claude/task-flow.json): "- edit, partial → `<its test>`", or "- copy → cannot happen: <why>". "Unchanged" is what a test shows,
never what a plan says. `tried` is asked before the review, `check` again before the PR.

Two commands of the project in .claude/testing.json, each given names on its command line:
  rulesFor   prints the project's rules on the files the card names, and the room left in them; `ready` shows it
  touches    prints, one "- " line each, who else reaches or does what the card changes; `touches` writes them in the
             file, and `ready` refuses a medium or large card with one unanswered

A project whose .claude/testing.json has `cardPassed` is asked too whether the card's own check passed on this commit.

The project's copy (.claude/scripts/, from templates/repo-baseline/) and scripts/card-file.py are one file.
"""
import datetime
import importlib.util
import json
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("task_file", os.path.join(HERE, "task-file.py"))
task_file = importlib.util.module_from_spec(spec)
spec.loader.exec_module(task_file)

SIZE = re.compile(r"^(line|small|medium|large)\s+[—–-]+\s+\S.*$", re.I)
READER = {"money": "domain-model-auditor", "permission": "security-auditor", "schema": "schema-reviewer"}
SENSITIVE = re.compile(r"\b(money|permission|schema)\b\s*[—–-]+\s*\S", re.I)
REACH = ("Places", "Roles", "Design file")
ANSWERS = ("Home", "Cases", "Cost", "Access", "Simplest", "Like")  # a small card: the first two
CASES = ("twice", "edit", "copy", "partial", "cancel", "return", "refused", "failed half way", "two at once",
         "old records", "each kind", "other country", "not loaded")
TOUCHES = "What it touches"
LATER = ("twice", "edit", "copy", "partial", "cancel", "return", "old records")  # what happens to a figure after it is made
TRIED = "Tried"
TRIED_SINCE = "2026-12-27"
TEST_FILE = re.compile(r"(^|[./_-])(tests?|specs?)([./_-]|$)|Tests?\.\w+$")
CODE_PATH = re.compile(r"`([\w@.\[\]()/-]+/[\w@.\[\]()-]+\.[a-z]+)`")
ITEM = re.compile(r"^\s*(\d+)\.\s+\[([ xX-])\]\s+(.*)$")
MIGRATION = re.compile(r"(^|/)migrations?/", re.I)
HAPPENED = ("For the user", "Notes", "Time", "Came back")
SAYS = {"check": "it holds", "ready": "ready to build", "tried": "ready for its reviewers"}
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
    touched = [t.lower() for t in SENSITIVE.findall(sensitive)]
    if not touched and not re.match(r"^none\b", sensitive, re.I):
        wrong.append('"Sensitive:" is neither none nor "money | permission | schema — <what changes>"')
    if not head.get("Branch"):
        wrong.append('no "Branch:" line')
    if not task_file.DATE.search(head.get("Started", "")):
        wrong.append('no "Started: <YYYY-MM-DD HH:MM>" line')
    return size, touched, wrong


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


def plan_problems(size, sections, head, top):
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
            wrong.append(f'"{case}" of {TRIED} names no test in backticks: "{answer[:50]}" is what a test shows')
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
    done = subprocess.run(["bash", "-c", f'{command} "$@"', key, *names], cwd=top, capture_output=True, text=True)
    return done.stdout + (done.stderr if done.returncode else "")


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
    return wrong + plan_problems(size, sections, head, top)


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
    return os.path.relpath(os.path.realpath(path), os.path.realpath(top))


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


def untested(top):
    """What the project's own answer says: did the card's check pass on the commit that goes up?"""
    tests = config(top, "testing.json")
    if not tests.get("cardPassed") or subprocess.run(["bash", "-c", tests["cardPassed"]], cwd=top, capture_output=True).returncode == 0:
        return []
    return [f"the card's own check has not passed on this commit: run `{tests.get('card')}`"]


def check(path, base=None):
    text = task_file.read(path)
    top = task_file.top_of(path)
    head, title, sections = task_file.parse(text)
    size, touched, wrong = head_problems(head, title)
    wrong += done_problems(sections.get("Done when", []), top) + plan_problems(size, sections, head, top)
    wrong += tried_problems(size, touched, head, sections, top)
    if size in ("small", "medium", "large"):
        wrong += [f"step {n} of the plan is still open" for n, mark, _ in items(sections.get("Plan", [])) if mark == " "]
    if base:
        wrong += order_problems(path, top, head, base) + untested(top)
        changed = task_file.git(top, "diff", "--name-only", f"{base}...HEAD", check=False).stdout.splitlines()
        if "schema" not in touched and any(MIGRATION.search(name) for name in changed):
            wrong.append('the branch adds a migration: "Sensitive: schema — <what changes>"')
            touched.append("schema")
    review = "\n".join(sections.get("Review", []))
    readers = ([] if size == "line" else ["code-reviewer"]) + [READER[t] for t in READER if t in touched]
    wrong += [f'"## Review" has no "- {r}: <n> found, <n> fixed" line' for r in readers
              if not re.search(rf"\b{r}\b.*\d", review)]

    if size != "line" or task_file.NOTES in sections:
        lines = sections.get(task_file.NOTES)
        wrong += [f'no "## {task_file.NOTES}" section: "None: <why>", or its table'] if lines is None \
            else task_file.note_problems(head, sections, top)
    happened = "\n".join(sections.get("What happened", []))
    wrong += [f'"## What happened" has no "{field}:" line' for field in HAPPENED
              if not re.search(rf"^{field}:[ \t]*\S", happened, re.M)]
    for at, line in enumerate(text.split("\n"), 1):
        left = task_file.PLACEHOLDER.search(re.sub(r"`[^`]*`", "", line))
        if left:
            wrong.append(f"line {at} still holds the template's {left.group(0)}")
    return wrong + task_file.private_problems(text, task_file.names_of(top))


def main(argv):
    base = next((a.split("=", 1)[1] for a in argv if a.startswith("--base=")), None)
    args = [a for a in argv if not a.startswith("--base=")]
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
        print(run_with(top, "rulesFor", sorted(set(CODE_PATH.findall(text)))), end="")
    print("\n".join(f"OPEN {w}" for w in wrong) if wrong
          else f"{args[1]}: {SAYS[args[0]]}")
    return 1 if wrong else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
