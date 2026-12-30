#!/usr/bin/env python3
"""check-file-words.py: an instruction file stays short enough to be read whole.

Each kind of file has a word ceiling. A file above it when the gate was written is in
scripts/_file-words-baseline.json with its size, and may only get shorter.

Usage: check-file-words.py [--repo-root=<dir>] [--update]
       --update lowers the listed sizes and drops the files now under their ceiling; it never
       raises one and never adds one.
Exit:  0 within the ceilings; 1 a file is over; 2 usage.
"""
import glob
import json
import os
import sys

CEILINGS = [
    ("command", 1600, ["commands/*.md", "commands/*/phases/*.md", "templates/packs/*/commands/*.md"]),
    ("agent", 1510, ["templates/packs/*/agents/*.md"]),
    ("skill", 1300, ["templates/packs/*/skills/*/SKILL.md", "templates/repo-baseline/.claude/skills/*/SKILL.md"]),
    ("skill reference", 1100, ["templates/packs/*/skills/*/references/*.md"]),
    ("rule", 500, ["templates/packs/*/rules/*.md", "templates/repo-baseline/.claude/rules/*.md"]),
    ("pattern", 1150, ["templates/packs/*/ai-patterns/*.md"]),
    ("lens", 750, ["templates/packs/*/lenses/*.md", "templates/repo-baseline/.claude/lenses/*.md"]),
]


def main(argv):
    root = os.path.dirname(os.path.dirname(os.path.realpath(__file__)))
    update = False
    for arg in argv:
        if arg.startswith("--repo-root="):
            root = arg.split("=", 1)[1]
        elif arg == "--update":
            update = True
        else:
            print(f"unknown arg: {arg}", file=sys.stderr)
            return 2
    ledger_path = os.path.join(root, "scripts", "_file-words-baseline.json")
    ledger = {}
    if os.path.exists(ledger_path):
        with open(ledger_path, encoding="utf-8") as fh:
            ledger = json.load(fh)
    over, kept, read = [], {}, 0
    for kind, ceiling, patterns in CEILINGS:
        for path in sorted({p for pat in patterns for p in glob.glob(os.path.join(root, pat))}):
            rel = os.path.relpath(path, root).replace(os.sep, "/")
            with open(path, encoding="utf-8") as fh:
                words = len(fh.read().split())
            read += 1
            if words <= ceiling:
                continue
            allowed = max(ceiling, ledger.get(rel, 0))
            if words > allowed:
                over.append(f"{rel}: {words} words, {kind} ceiling {allowed}")
            else:
                kept[rel] = words
    if not read:
        print("no instruction file found: wrong --repo-root", file=sys.stderr)
        return 1
    if update and not over:
        with open(ledger_path, "w", encoding="utf-8") as fh:
            json.dump(dict(sorted(kept.items())), fh, indent=2)
            fh.write("\n")
    for line in over:
        print("OVER  " + line)
    if over:
        print("Say it in fewer words, or move what only some runs need to a file opened for it.")
    print(f"{read} files read · {len(kept)} above their ceiling and listed · {len(over)} over")
    return 1 if over else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
