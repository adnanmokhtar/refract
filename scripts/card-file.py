#!/usr/bin/env python3
"""card-file.py: does a card's one file say what the next person needs before its PR opens?

Usage:  card-file.py check <file> [--base=<ref>]
Exit:   0 it holds · 1 one line per problem · 2 usage

The shape is `/task`'s page, § 1 (commands/task.md): one file per card, from the refine to the end. It reads what is
written; it proves no step ran, on purpose: measured on nine cards, the record that proved every step cost more
than the build and found no fault in the product. With `--base` it reads the branch too: a proof names a
file that is there, and a migration makes the card sensitive whatever the file says.

The project's copy (.claude/scripts/, from templates/repo-baseline/) and scripts/card-file.py are one file.
"""
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("task_file", os.path.join(HERE, "task-file.py"))
task_file = importlib.util.module_from_spec(spec)
spec.loader.exec_module(task_file)

SIZE = re.compile(r"^(line|small|medium|large)\s+[—–-]+\s+\S.*$", re.I)
READER = {"money": "domain-model-auditor", "permission": "security-auditor", "schema": "schema-reviewer"}
SENSITIVE = re.compile(r"\b(money|permission|schema)\b\s*[—–-]+\s*\S", re.I)
REACH = ("Places", "Roles", "Design file", "Second action")
ITEM = re.compile(r"^\s*(\d+)\.\s+\[([ xX-])\]\s+(.*)$")
MIGRATION = re.compile(r"(^|/)migrations?/", re.I)
HAPPENED = ("For the user", "Notes", "Time", "Came back")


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


def check(path, base=None):
    text = task_file.read(path)
    top = task_file.top_of(path)
    head, title, sections = task_file.parse(text)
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
    wrong += done_problems(sections.get("Done when", []), top)

    if size in ("medium", "large"):
        reach = "\n".join(sections.get("Where it reaches", []))
        wrong += [f'"## Where it reaches" does not answer "{q}:"' for q in REACH
                  if not re.search(rf"^\s*[-*]\s+\**{q}\**:\**[ \t]*\S", reach, re.M | re.I)]
    if size in ("small", "medium", "large"):
        steps = items(sections.get("Plan", []))
        wrong += [] if steps else ['"## Plan" has no step']
        wrong += [f"step {n} of the plan is still open" for n, mark, _ in steps if mark == " "]
    wrong += [f'a question has no answer: "{line.strip()[:70]}"' for line in sections.get("Questions", [])
              if re.match(r"\s*[-*]\s+\**Q\d+", line) and not re.search(r"(→|->)\s*\S", line)]

    if base:
        changed = task_file.git(top, "diff", "--name-only", f"{base}...HEAD", check=False).stdout.splitlines()
        if "schema" not in touched and any(MIGRATION.search(name) for name in changed):
            wrong.append('the branch adds a migration: "Sensitive: schema — <what changes>"')
            touched.append("schema")
    review = "\n".join(sections.get("Review", []))
    readers = ([] if size == "line" else ["code-reviewer"]) + (["plan-critic"] if size == "large" else []) \
        + [READER[t] for t in READER if t in touched]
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
    if len(args) != 2 or args[0] != "check" or not os.path.isfile(args[1]):
        print(__doc__.split("\n\n")[1], file=sys.stderr)
        return 2
    wrong = check(args[1], base)
    print("\n".join(f"OPEN {w}" for w in wrong) if wrong else f"{args[1]}: it holds")
    return 1 if wrong else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
