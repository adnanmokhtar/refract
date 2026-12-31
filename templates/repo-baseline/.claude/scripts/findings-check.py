#!/usr/bin/env python3
"""findings-check.py — a fault is told, listed or counted only with its proof and its readers.

Usage:  findings-check.py <folder | findings.md> [--repo=<dir>] [--json]
Exit:   0  every row carries its proof, the search for a sign it was chosen, the kinds it covers and a
           reader's verdict, two on what costs most; prints the only counts that may be told
        1  a row lacks one of them, a quoted line is not in the file it names, or there is no row
        2  usage: the path does not exist

`refute-before-report.md` § 0 defines the file:

    writer: <who found them>
    kinds: <kind>, <kind> — <where the product defines them>     (or: one — <where>)

    ## F1 · When <condition>, <what the code does> instead of <what is asked>
    - code: <path:line>
    - proof: written — "<quote>" — <path:line, or card and date>
             sibling — "<quote that both must follow>" — <place> · <path:line that holds it>
             technical — <path:line or command> : <what it showed>
    - chosen?: <places> · <words> → none | "<sign>" — <place>
    - covers: <kind> yes | no — <why> | unread; <kind> …
    - touches: none | money | rights | stock | saved data (each that a mend would change)
    - second reader: fault | chosen | ask — <why, or the question> (<who>)
    - third reader: the same, for a `fault` that touches any of them; what this one says holds

Mending what somebody meant costs most where money, a right, the stock or saved records change, so there two people who did
not find it, and did not read each other, must both call it a fault. When they differ nothing is mended.

A value may continue on indented lines. A quote whose place is a file of the repository must be in
that file, and every cited `path:line` there must exist. Standard library only; the quote, place and
reader patterns are questions-check.py's, which ships beside this file.
"""
import importlib.machinery
import importlib.util
import json
import os
import re
import sys

sys.dont_write_bytecode = True
_path = os.path.join(os.path.dirname(os.path.realpath(__file__)), "questions-check.py")
_loader = importlib.machinery.SourceFileLoader("questions_check", _path)
q = importlib.util.module_from_spec(importlib.util.spec_from_loader("questions_check", _loader))
_loader.exec_module(q)

ROW = re.compile(r"^\s{0,3}#{2,6}\s+(F\d+)\s*[·:.—-]\s*(.*)$")
TOP = re.compile(r"^\s*(?:[-*]\s+)?(writer|kinds)\s*:\s*(.+)$", re.I)
FIELD = re.compile(r"^\s*[-*+]\s+(code|proof|chosen\?|covers|touches|second reader|third reader)\s*:\s*(.*)$", re.I)
FIELDS = ("code", "proof", "chosen?", "covers", "touches", "second reader")
TOUCHES = ("none", "money", "rights", "stock", "saved data")
SITE = re.compile(r"([\w@./\[\]()-]*[\w\])]\.[A-Za-z]\w*):(\d+)")
PROOF = re.compile(r"^(written|sibling|technical)\b\s*(?:—|–|--|-|:)\s*(.+)$", re.I | re.S)
VERDICT = re.compile(r"^(fault|chosen|ask)\b\s*(?:(?:—|–|--|-|:)\s*)?(.*)$", re.I | re.S)
COVER = re.compile(r"^(.+?)\s+(yes|no|unread)\b\s*(.*)$", re.I | re.S)


def read(path):
    top, rows, row, field, fence = {}, [], None, None, False
    with open(path, encoding="utf-8") as f:
        for n, raw in enumerate(f.read().split("\n"), 1):
            if raw.lstrip().startswith("```"):
                fence = not fence
            elif fence:
                continue
            elif ROW.match(raw):
                m = ROW.match(raw)
                row, field = {"id": m.group(1), "line": n, "claim": m.group(2).strip(), "f": {}}, None
                rows.append(row)
            elif row is None:
                m = TOP.match(raw)
                if m:
                    top.setdefault(m.group(1).lower(), m.group(2).strip())
            elif FIELD.match(raw):
                field = FIELD.match(raw).group(1).lower()
                row["f"][field] = FIELD.match(raw).group(2).strip()
            elif field and raw.strip() and raw[:1] in " \t":
                row["f"][field] += " " + raw.strip()
            elif raw.strip():
                field = None
    return top, rows, fence


def in_repo(text, repo):
    """What is untrue about the repository lines `text` cites."""
    def content(full):
        with open(full, encoding="utf-8", errors="replace") as f:
            return f.read()

    def squash(s):
        return re.sub(r"\s+", " ", s)

    wrong = []
    for path, line in SITE.findall(text):
        full = os.path.join(repo, path)
        if not os.path.isfile(full):
            wrong.append("%s does not exist" % path)
        elif not 0 < int(line) <= len(content(full).splitlines()):
            wrong.append("%s has no line %s" % (path, line))
    for m in q.QUOTED.finditer(text):
        place = q.PLACE.match(text[m.end():])
        site = re.match(r"[`(]*([\w@./\[\]()-]+\.[A-Za-z]\w*)", place.group(1)) if place else None
        if site and os.path.isfile(os.path.join(repo, site.group(1))):
            quote = next(g for g in m.groups() if g)
            if squash(quote) not in squash(content(os.path.join(repo, site.group(1)))):
                wrong.append("\"%s\" is not in %s" % (quote, site.group(1)))
    return wrong


def judge_fault(row, covers):
    """What a row told as a fault still lacks."""
    wrong = []
    if not any(state == "yes" for state, _ in covers.values()):
        wrong.append("told as a fault, and it covers no kind")
    p = PROOF.match(row["f"]["proof"])
    if not p:
        return wrong + ["`proof:` is none of written | sibling | technical — the outcome is `ask`"]
    kind, text = p.group(1).lower(), p.group(2)
    if kind != "technical" and not q.quote_and_place(text):
        wrong.append("`%s` with no quote and its place" % kind)
    if kind == "sibling" and not SITE.search(text.split(" · ")[-1]):
        wrong.append("`sibling` names no path:line that holds the rule")
    if kind == "technical" and not re.search(r"\S\s+:\s+\S", text):
        wrong.append("`technical` does not say what the run or the trace showed")
    return wrong


def reading(row, name, before):
    """Fills the row's verdict from one reader's line. -> (who read it, what is wrong with the line)"""
    row.pop("verdict", None)
    v, who, wrong = VERDICT.match(row["f"][name]), q.WHO.search(row["f"][name]), []
    if not v:
        return "", ["`%s:` gives no verdict (fault | chosen | ask)" % name]
    row["verdict"], row["why"] = v.group(1).lower(), q.WHO.sub("", v.group(2)).strip()
    if not who:
        wrong.append("`%s:` does not say who read it" % name)
    wrong += ["the %s is %s (%s)" % (name, role, one) for role, one in before.items() if who and one and q.same(who.group(1), one)]
    if not re.search(r"\w", row["why"]):
        wrong.append("`%s` with no reason or question" % row["verdict"])
    return who.group(1) if who else "", wrong


def judge(row, writer, kinds, repo):
    f, wrong = row["f"], []
    for name in FIELDS:
        value = f.get(name, "")
        if not re.search(r"\w", value):
            wrong.append("no `%s:` line" % name)
        elif q.PLACEHOLDER.search(value):
            wrong.append("`%s:` still holds a placeholder" % name)
    if not re.search(r"\w", row["claim"]) or q.PLACEHOLDER.search(row["claim"]):
        wrong.append("the claim is not written")
    if wrong:
        return wrong
    touches = [t.strip().lower() for t in re.split(r"[,;·]", f["touches"])]
    if any(t not in TOUCHES for t in touches) or "none" in touches and len(touches) > 1:
        wrong.append("`touches:` is none, or some of: %s" % ", ".join(TOUCHES[1:]))
    last = "second reader"
    who, found = reading(row, last, {"the writer": writer})
    wrong += found
    if row.get("verdict") == "fault" and touches != ["none"]:
        last = "third reader"
        if not re.search(r"\w", f.get(last, "")):
            return wrong + ["no `third reader:` line: a mend here changes %s, so someone who saw neither reads it too" % f["touches"]]
        wrong += reading(row, last, {"the writer": writer, "the second reader": who})[1]
    verdict = row.get("verdict")
    if not verdict:
        return wrong
    if not SITE.search(f["code"]):
        wrong.append("`code:` names no path:line")
    if not re.search(r"\w.*\s·\s.*\w.*→\s*\S", f["chosen?"]):
        wrong.append("`chosen?:` must say `<places> · <words> → none` or the sign found")
    covers = {}
    for part in f["covers"].split(";"):
        m = COVER.match(part.strip())
        if m:
            covers[m.group(1).strip().lower()] = (m.group(2).lower(), m.group(3))
    for kind in kinds:
        state, reason = covers.get(kind.lower(), ("", ""))
        if not state:
            wrong.append("`covers:` says nothing about %s" % kind)
        elif state == "no" and not re.search(r"\w", reason):
            wrong.append("`covers:` gives no reason for `%s no`" % kind)
        elif state == "unread" and verdict == "fault":
            wrong.append("told as a fault while %s is unread — read it, or the outcome is `ask`" % kind)
    if verdict == "fault":
        wrong += judge_fault(row, covers)
    if verdict == "chosen" and not (q.quote_and_place(f[last]) or q.quote_and_place(f["chosen?"])):
        wrong.append("`chosen` with no quote that says so")
    for value in f.values():
        wrong += in_repo(value, repo)
    return list(dict.fromkeys(wrong))


def main(argv):
    args = [a for a in argv if not a.startswith("--")]
    repo = next((a[len("--repo="):] for a in argv if a.startswith("--repo=")), ".")
    if len(args) != 1:
        print(__doc__.split("\n\n")[1], file=sys.stderr)
        return 2
    path = os.path.join(args[0], "findings.md") if os.path.isdir(args[0]) else args[0]
    if not os.path.isfile(path):
        print("findings-check: %s does not exist" % path, file=sys.stderr)
        return 2
    top, rows, fence = read(path)
    writer, problems = top.get("writer", ""), []
    kinds = re.split(r"\s(?:—|–|--)\s", top.get("kinds", ""), maxsplit=1)
    if not writer or q.PLACEHOLDER.search(writer):
        problems.append("no `writer:` line")
    if len(kinds) != 2 or q.PLACEHOLDER.search(top["kinds"]):
        problems.append("no `kinds:` line naming the kinds and where the product defines them")
    if fence:
        problems.append("a code fence is never closed")
    if not rows:
        problems.append("%s has no row (`## F1 · …`)" % path)
    names = [k.strip() for k in kinds[0].split(",") if k.strip()]
    ids = [r["id"] for r in rows]
    for r in rows:
        why = judge(r, writer, names, repo) + (["the number is used twice"] if ids.count(r["id"]) > 1 else [])
        problems += ["%s (%s:%d): %s" % (r["id"], path, r["line"], w) for w in why]
    told = {v: [r for r in rows if r.get("verdict") == v] for v in ("fault", "ask", "chosen")}
    if "--json" in argv:
        out = {v: [{"id": r["id"], "claim": r["claim"], "why": r["why"]} for r in rs] for v, rs in told.items()}
        print(json.dumps({"problems": problems, **out}, ensure_ascii=False, indent=2))
        return 1 if problems else 0
    if problems:
        print("\n".join("UNREADY " + p for p in problems))
        print("findings: FAIL — %d problem(s); no list and no count is told" % len(problems))
        return 1
    for v, title in (("fault", "Faults"), ("ask", "To ask"), ("chosen", "Chosen on purpose")):
        if told[v]:
            print("%s (%d):" % (title, len(told[v])))
            for r in told[v]:
                print("  %s %s — %s" % (r["id"], r["f"]["code"], r["claim"] if v == "fault" else r["why"]))
    print("findings: PASS — %d candidates → %d faults, %d to ask, %d chosen on purpose"
          % (len(rows), len(told["fault"]), len(told["ask"]), len(told["chosen"])))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
