#!/usr/bin/env python3
"""review-cycle.py: a review that comes back every day goes round its parts, and never looks at one twice in a round.

Usage:  review-cycle.py <file> start "<part>; <part>; …"      the parts, in their order; again with more parts: they are added
        review-cycle.py <file> next [<n>]                      the parts to look at now (default 1)
        review-cycle.py <file> mark "<part>" holds|open "<what it rests on, or what is missing>"
Exit:   0 done · 1 it cannot, and says why · 2 usage

A copy ships to every project as .claude/scripts/review-cycle.py; the two files stay byte-identical.

WHY. A review with no memory of where it stopped begins with the same first pages every time, and its last parts are never
read. A part that holds is left alone until the round ends; one left `open` comes first, before a part nobody looked at.
When every part holds the round is closed in one line, and the next `next` opens a new one from the first part: another
day finds what this one passed over.

The table lives in the file between two marks, for people to read; everything else in the file is left as it is.
"""
import datetime
import os
import re
import sys

TOP, END = "<!-- cycle:start (review-cycle.py writes this part) -->", "<!-- cycle:end -->"
ROW = re.compile(r"^\| (.+?) \| (.*?) \| (.*?) \| (.*?) \|$", re.M)
HEAD = "| Part | Looked at | State | Rests on, or what is missing |\n|---|---|---|---|\n"


class Cannot(Exception):
    """What was asked cannot be done; the text says why."""


def read(path):
    text = open(path, encoding="utf-8").read() if os.path.isfile(path) else ""
    if TOP not in text:
        return text, None
    part = text.split(TOP, 1)[1].split(END, 1)[0]
    said = re.search(r"^Round (\d+), since (\S+)$", part, re.M)
    rows = [list(m.groups()) for m in ROW.finditer(part) if m.group(1) not in ("Part", "---")]
    done = re.findall(r"^- Round \d+: .*$", part, re.M)
    return text, {"round": int(said.group(1)), "since": said.group(2), "rows": rows, "done": done}


def write(path, text, c):
    table = f"{TOP}\n\nRound {c['round']}, since {c['since']}\n\n{HEAD}" + "".join(f"| {' | '.join(r)} |\n" for r in c["rows"]) \
        + ("\n" + "\n".join(c["done"]) + "\n" if c["done"] else "") + f"\n{END}"
    if TOP in text:
        text = text.split(TOP, 1)[0] + table + text.split(END, 1)[1]
    else:
        text = (text.rstrip() + "\n\n" if text.strip() else "# Rounds\n\n") + table + "\n"
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)


def plain(text):
    return re.sub(r"\s+", " ", text.replace("|", "/")).strip()


def main(argv):
    if len(argv) < 2 or argv[1] not in ("start", "next", "mark"):
        print(__doc__, file=sys.stderr)
        return 2
    path, verb, args = argv[0], argv[1], argv[2:]
    today = datetime.date.today().isoformat()
    text, c = read(path)
    if verb == "start":
        parts = [plain(p) for p in " ".join(args).split(";") if p.strip()]
        if not parts:
            raise Cannot("no part named")
        c = c or {"round": 1, "since": today, "rows": [], "done": []}
        have = {r[0].lower() for r in c["rows"]}
        c["rows"] += [[p, "", "", ""] for p in parts if p.lower() not in have]
        write(path, text, c)
        print(f"{len(c['rows'])} parts, round {c['round']}")
        return 0
    if c is None:
        raise Cannot(f"{path} has no round yet: `start` it with its parts")
    if verb == "mark":
        if len(args) != 3 or args[1] not in ("holds", "open") or not plain(args[2]):
            print('mark "<part>" holds|open "<what it rests on, or what is missing>"', file=sys.stderr)
            return 2
        row = [r for r in c["rows"] if r[0].lower() == plain(args[0]).lower()]
        if not row:
            raise Cannot(f"no part called {args[0]!r}: {'; '.join(r[0] for r in c['rows'])}")
        row[0][1:] = [today, args[1], plain(args[2])]
        write(path, text, c)
        left = [r[0] for r in c["rows"] if r[2] != "holds"]
        print(f"{len(c['rows']) - len(left)} of {len(c['rows'])} hold in round {c['round']}" + ("" if left else ": the round is closed, the next one starts from the first part"))
        return 0
    if all(r[2] == "holds" for r in c["rows"]):
        c["done"].append(f"- Round {c['round']}: {c['since']} to {today}, every part held")
        c.update(round=c["round"] + 1, since=today, rows=[[r[0], "", "", ""] for r in c["rows"]])
        write(path, text, c)
    most = int(args[0]) if args and args[0].isdigit() else 1
    waiting = [r for r in c["rows"] if r[2] == "open"] + [r for r in c["rows"] if not r[2]]
    for r in waiting[:most]:
        print(f"{r[0]}" + (f": left open {r[1]}: {r[3]}" if r[2] else ""))
    print(f"round {c['round']}: {sum(r[2] == 'holds' for r in c['rows'])} of {len(c['rows'])} hold")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main(sys.argv[1:]))
    except Cannot as error:
        print(f"review-cycle: {error}", file=sys.stderr)
        sys.exit(1)
