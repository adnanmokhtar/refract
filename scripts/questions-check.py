#!/usr/bin/env python3
"""questions-check.py — a question reaches the person only after a second reader failed to answer it.

Usage:  questions-check.py <record-folder | questions.md> [--required] [--json]
Exit:   0  every question carries its search and a second reader's verdict, or the folder has no
           questions.md and --required was not given (a brief with no question)
        1  a question lacks a line, its second reader is missing or is the writer, `answered` has no
           quote and place, `smaller` does not say what is left to ask, a question to send does not
           explain itself (below), a code fence is never closed, or --required was given and there
           is no questions.md
        2  usage: the path does not exist

`study-before-build.md` § 6 *Questions, in two stages* defines the file:

    writer: <who wrote the questions>

    ## Q1 · <the question>
    - today: <what the product does now, written out>
    - example: <a case with numbers>
    - options: a) <choice and what it changes> (recommended) b) <choice and what it changes>
    - searched: <sources> · <words>
    - nearest: "<quote>" — <file § or comment date>
    - not enough because: <one line>
    - second reader: answered | smaller | open — <quote and place, or why> (<who>)

A `smaller` verdict names what is left: `smaller — ask: <the uncovered part> · "<quote>" — <place>
(<who>)`. A value may continue on indented lines. Quotes are "…", “…” or «…».

A question that goes out is answered by someone who does not know the code, so one with no `today`,
no `example` holding a number, or fewer than two lettered or numbered `options` with one marked
recommended is refused. So is "as today" («زي النهارده») in any part of it: it tells the reader that
nothing changes and not what happens. Options are lettered `a)` / `أ)` or numbered `1)`; the mark is
`recommended`, `المقترح` or `اقتراحنا`. A question the second reader answered is not sent, so it
needs none of the three.

On a pass it prints the questions that may be sent, then "Answered from the files" with one line
for each that was dropped. `/task` runs it before it posts a question; a project's own gate may read
the same file. Standard library only.
"""
import json
import os
import re
import sys

QUESTION = re.compile(r"^\s{0,3}#{2,6}\s+(?:\*\*)?(Q\d+)(?:\*\*)?\s*[·:.—-]\s*(.*)$")
HEADING = re.compile(r"^\s{0,3}#{1,6}\s+")
WRITER = re.compile(r"^\s*(?:[-*]\s+)?writer\s*:\s*(.+)$", re.I)
FIELD = re.compile(r"^\s*[-*+]\s+(?:\*\*)?(today|example|options|searched|nearest|not enough because|second reader)(?:\*\*)?\s*:\s*(.*)$", re.I)
QUOTED = re.compile(r"\"([^\"]{3,})\"|“([^”]{3,})”|«([^»]{3,})»")
PLACE = re.compile(r"^\s*(?:—|–|--|-)\s*(\S.*)$", re.S)
WHO = re.compile(r"\(([^()]+)\)\s*$")
VERDICT = re.compile(r"^(answered|smaller|open)\b\s*(?:(?:—|–|--|-|:)\s*)?(.*)$", re.I | re.S)
ASK = re.compile(r"\bask\s*:\s*(.+?)(?=\s+·\s|$)", re.I | re.S)
PLACEHOLDER = re.compile(r"<[^<>\n]+>")
FIELDS = ("searched", "nearest", "not enough because", "second reader")
EXPLAINS = ("today", "example", "options")
OPTION = re.compile(r"(?:^|\s)\(?(?:[a-hA-H]|[أإابجدهـ]{1,2}|\d)\s?[).]\s+\S")
RECOMMENDED = re.compile(r"\brecommended\b|المقترح|اقتراحنا", re.I)
AS_TODAY = re.compile(r"\b(?:as|like|same as|as it is|as they are)\s+(?:today|now)\b|"
                      r"(?:زي|زى|مثل|كما هو)\s+(?:ما هو\s+)?(?:النهارده|النهاردة|انهارده|انهاردة|دلوقتي|دلوقتى|اليوم|الآن)", re.I)


def quote_and_place(text):
    """-> (quote, place) when the text holds a quote followed by where it stands."""
    for m in QUOTED.finditer(text):
        after = PLACE.match(text[m.end():])
        if after and re.search(r"\w", WHO.sub("", after.group(1))):
            return next(g for g in m.groups() if g), WHO.sub("", after.group(1)).strip(" .·")
    return None


def same(a, b):
    norm = lambda s: re.sub(r"[\W_]+", " ", s).strip().lower()
    return norm(a) == norm(b)


def read(path):
    with open(path, encoding="utf-8") as f:
        lines = f.read().split("\n")
    writer, questions, current, field, fence_at = None, [], None, None, None
    for n, raw in enumerate(lines, 1):
        if raw.lstrip().startswith("```"):
            fence_at = None if fence_at else n
            continue
        if fence_at:
            continue
        m = QUESTION.match(raw)
        if m:
            current = {"id": m.group(1), "line": n, "question": m.group(2).strip(), "fields": {}}
            questions.append(current)
            field = None
            continue
        if HEADING.match(raw):
            current, field = None, None
            continue
        if current is None:
            w = WRITER.match(raw)
            if w and writer is None:
                writer = w.group(1).strip()
            continue
        m = FIELD.match(raw)
        if m:
            field = m.group(1).lower()
            current["fields"][field] = m.group(2).strip()
        elif field and raw.strip() and raw[:1] in " \t":
            current["fields"][field] = (current["fields"][field] + " " + raw.strip()).strip()
        elif raw.strip():
            field = None
    return writer, questions, fence_at


def unexplained(q):
    """What the person who answers would still have to ask about this question."""
    f, wrong = q["fields"], []
    for name in EXPLAINS:
        value = f.get(name, "")
        if not re.search(r"\w", value):
            wrong.append("no `%s:` line, so the reader cannot answer it" % name)
        elif PLACEHOLDER.search(value):
            wrong.append("`%s:` still holds the placeholder %s" % (name, PLACEHOLDER.search(value).group(0)))
    if f.get("example") and not re.search(r"\d", f["example"]):
        wrong.append("`example:` has no number")
    if f.get("options"):
        if len(OPTION.findall(f["options"])) < 2:
            wrong.append("`options:` holds fewer than two choices (`a) …` `b) …`)")
        if not RECOMMENDED.search(f["options"]):
            wrong.append("`options:` marks none as recommended")
    for name, value in [("the question", q["question"]), ("ask", q["ask"])] + [(n, f.get(n, "")) for n in EXPLAINS]:
        vague = AS_TODAY.search(value)
        if vague:
            wrong.append("`%s` says «%s»: write what happens" % (name, vague.group(0)))
            break
    return wrong


def judge(q, writer):
    """Fills q's verdict, ask and source, and returns what is wrong with it."""
    f, wrong = q["fields"], []
    for name in FIELDS:
        value = f.get(name, "")
        if not re.search(r"\w", value):
            wrong.append("no `%s:` line" % name)
        elif PLACEHOLDER.search(value):
            wrong.append("`%s:` still holds the placeholder %s" % (name, PLACEHOLDER.search(value).group(0)))
    if not re.search(r"\w", q["question"]) or PLACEHOLDER.search(q["question"]):
        wrong.append("the question itself is not written")
    if wrong:
        return wrong
    if not re.search(r"\w.*\s·\s.*\w", f["searched"]):
        wrong.append("`searched:` names no words (`<sources> · <words>`)")
    nearest = quote_and_place(f["nearest"])
    if not nearest:
        wrong.append("`nearest:` has no quote with its place (`\"<quote>\" — <file § or comment date>`)")
    m = VERDICT.match(f["second reader"].strip("`* "))
    if not m:
        return wrong + ["`second reader:` gives no verdict (answered | smaller | open)"]
    verdict, rest = m.group(1).lower(), m.group(2).strip()
    who = WHO.search(rest)
    if not who:
        wrong.append("`second reader:` does not say who read it (`(<who>)` at its end)")
    elif writer and same(who.group(1), writer):
        wrong.append("the second reader is the writer (%s)" % writer)
    reason = WHO.sub("", rest).strip()
    source = quote_and_place(rest)
    q["verdict"], q["ask"] = verdict, q["question"]
    q["nearest"] = " — ".join(nearest) if nearest else None
    if verdict == "answered" and not source:
        wrong.append("`answered` with no quote and place")
    elif verdict == "open" and not re.search(r"\w", reason):
        wrong.append("`open` with no reason")
    elif verdict == "smaller":
        ask = ASK.search(reason)
        if not ask:
            wrong.append("`smaller` does not say what is left to ask (`ask: …`)")
        else:
            q["ask"] = ask.group(1).strip()
        if not source:
            wrong.append("`smaller` with no quote and place for the part that is answered")
    q["source"] = "\"%s\" — %s" % source if source else None
    if verdict != "answered":
        wrong += unexplained(q)
    return wrong


def main(argv):
    args = [a for a in argv if not a.startswith("--")]
    if len(args) != 1:
        print(__doc__.split("\n\n")[1], file=sys.stderr)
        return 2
    path = args[0]
    if os.path.isdir(path):
        path = os.path.join(path, "questions.md")
    elif not os.path.exists(path):
        print("questions-check: %s does not exist" % path, file=sys.stderr)
        return 2
    if not os.path.exists(path):
        if "--required" in argv:
            print("questions: FAIL — this brief has questions and %s does not exist" % path)
            return 1
        print("questions: none")
        return 0
    writer, questions, fence_at = read(path)
    problems = []
    if fence_at:
        problems.append("the code fence opened at %s:%d is never closed" % (path, fence_at))
    if questions and not (writer and re.search(r"\w", writer) and not PLACEHOLDER.search(writer)):
        problems.append("no `writer:` line at the top, so nobody can tell the second reader is not the writer")
    if not questions:
        problems.append("%s has no question (`## Q1 · …`)" % path)
    ids = [q["id"] for q in questions]
    for q in questions:
        why = judge(q, writer)
        if ids.count(q["id"]) > 1:
            why.append("the number %s is used twice" % q["id"])
        problems += ["%s (%s:%d): %s" % (q["id"], path, q["line"], w) for w in why]
    send = [q for q in questions if q.get("verdict") in ("smaller", "open")]
    dropped = [q for q in questions if q.get("verdict") == "answered"]
    if "--json" in argv:
        print(json.dumps({"file": path, "writer": writer, "problems": problems,
                          "send": [{**{k: q.get(k) for k in ("id", "ask", "verdict", "nearest")},
                                    **{k: q["fields"].get(k) for k in EXPLAINS}} for q in send],
                          "answered": [{k: q.get(k) for k in ("id", "question", "source")} for q in dropped]},
                         ensure_ascii=False, indent=2))
        return 1 if problems else 0
    if problems:
        for p in problems:
            print("UNREADY " + p)
        print("questions: FAIL — %d problem(s); nothing is sent" % len(problems))
        return 1
    if send:
        print("May be sent:")
        for q in send:
            print("  %s (%s) — %s" % (q["id"], q["verdict"], q["ask"]))
            for name in EXPLAINS:
                print("      %s: %s" % (name, q["fields"][name]))
            print("      nearest: %s" % q["nearest"])
            print("      not enough because: %s" % q["fields"]["not enough because"])
    if dropped:
        print("Answered from the files:")
        for q in dropped:
            print("  %s — %s → %s" % (q["id"], q["question"], q["source"]))
    print("questions: PASS — %d written, %d dropped, %d to send" % (len(questions), len(dropped), len(send)))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
