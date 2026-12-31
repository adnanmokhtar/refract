#!/usr/bin/env python3
"""questions-check.py — a question reaches the person only after two readers, one after the other, failed to answer it.

Usage:  questions-check.py <record-folder | questions.md> [--required] [--json]
        questions-check.py --sending <file>…      a file about to be sent: does each question in it have its record?
        questions-check.py --hook                 the same, from the payload of .claude/hooks/questions-gate.sh
Exit:   0  every question carries its search and its readers' verdicts, or the folder has no
           questions.md and --required was not given (a brief with no question)
        1  a question lacks a line, a reader is missing or read it before, `answered` has no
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
    - second reader: answered | leans | smaller | open — <quote and place, or why> (<who>)
    - third reader: the same, only when the second said `smaller` or `open`; what this one says holds

A `smaller` verdict names what is left: `smaller — ask: <the uncovered part> · "<quote>" — <place>
(<who>)`. A value may continue on indented lines. Quotes are "…", “…” or «…».

A question that goes out is answered by someone who does not know the code, so one with no `today`,
no `example` holding a number, or fewer than two lettered or numbered `options` with one marked
recommended is refused. So is "as today" («زي النهارده») in any part of it: it tells the reader that
nothing changes and not what happens. Options are lettered `a)` / `أ)` or numbered `1)`; the mark is
`recommended`, `المقترح` or `اقتراحنا`. A question the second reader answered is not sent, so it
needs none of the three.

`leans`: a sentence written for a sibling case whose reason holds here, and none against it. It is built that way and told in
one line with the quote, never asked. What cannot be undone, or moves money on a live record, is asked all the same.

"The file does not mention it" is no reason to ask: most questions sent back as already answered had a general rule that
covered the case and did not name it. `not enough because` says which two results the rule leaves.

`--sending`: a file asks when a heading such as "Questions", "Needed from you", «أسئلة» or «مطلوب منكم» has numbered lines under
it. Its record is `<its name>.questions.md` beside it, else `questions.md` there, passing, with as many questions to send.

On a pass it prints the questions that may be sent, then "Answered from the files" with one line
for each that was dropped. `/task` runs it before it posts a question; a project's own gate may read
the same file. Standard library only.
"""
import json
import os
import re
import subprocess
import sys
import time

QUESTION = re.compile(r"^\s{0,3}#{2,6}\s+(?:\*\*)?(Q\d+)(?:\*\*)?\s*[·:.—-]\s*(.*)$")
HEADING = re.compile(r"^\s{0,3}#{1,6}\s+")
WRITER = re.compile(r"^\s*(?:[-*]\s+)?writer\s*:\s*(.+)$", re.I)
FIELD = re.compile(r"^\s*[-*+]\s+(?:\*\*)?(today|example|options|searched|nearest|not enough because|second reader|third reader)(?:\*\*)?\s*:\s*(.*)$", re.I)
QUOTED = re.compile(r"\"([^\"]{3,})\"|“([^”]{3,})”|«([^»]{3,})»")
PLACE = re.compile(r"^\s*(?:—|–|--|-)\s*(\S.*)$", re.S)
WHO = re.compile(r"\(([^()]+)\)\s*$")
VERDICT = re.compile(r"^(answered|leans|smaller|open)\b\s*(?:(?:—|–|--|-|:)\s*)?(.*)$", re.I | re.S)
ASK = re.compile(r"\bask\s*:\s*(.+?)(?=\s+·\s|$)", re.I | re.S)
PLACEHOLDER = re.compile(r"<[^<>\n]+>")
FIELDS = ("searched", "nearest", "not enough because", "second reader")
EXPLAINS = ("today", "example", "options")
OPTION = re.compile(r"(?:^|\s)\(?(?:[a-hA-H]|[أإابجدهـ]{1,2}|\d)\s?[).]\s+\S")
RECOMMENDED = re.compile(r"\brecommended\b|المقترح|اقتراحنا", re.I)
AS_TODAY = re.compile(r"\b(?:as|like|same as|as it is|as they are)\s+(?:today|now)\b|"
                      r"(?:زي|زى|مثل|كما هو)\s+(?:ما هو\s+)?(?:النهارده|النهاردة|انهارده|انهاردة|دلوقتي|دلوقتى|اليوم|الآن)", re.I)


UNNAMED = re.compile(r"\b(?:not|never|n't|no\w*)\s+(?:\w+\s+){0,2}(?:mention|named?\b)|(?:ما|لم|مش|غير|لا)\s*(?:هو\s+)?(?:ي?ذكر|مذكور|اتذكر|ي?تذكر)", re.I)
TWO_RESULTS = re.compile(r"\b(?:or|either|both)\b|\s(?:أو|او|ولا|أم)\s", re.I)
ASKS = re.compile(r"questions?\b|needed from you|your (?:answer|decision)|[أا]سئل|سؤال|مطلوب منك", re.I)
ANSWERS = re.compile(r"\banswer(?:s|ed)\b|\breply\b|[إا]جاب|جاوب|ردود", re.I)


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


def reading(q, name, before):
    """Fills q's verdict, ask and source from one reader's line. -> (who read it, what is wrong with the line)"""
    q.pop("verdict", None)
    m, wrong = VERDICT.match(q["fields"][name].strip("`* ")), []
    if not m:
        return "", ["`%s:` gives no verdict (answered | leans | smaller | open)" % name]
    verdict, rest = m.group(1).lower(), m.group(2).strip()
    who = WHO.search(rest)
    if not who:
        wrong.append("`%s:` does not say who read it (`(<who>)` at its end)" % name)
    wrong += ["the %s is %s (%s)" % (name, role, one) for role, one in before.items() if who and one and same(who.group(1), one)]
    reason, source = WHO.sub("", rest).strip(), quote_and_place(rest)
    q["verdict"], q["ask"] = verdict, q["question"]
    if verdict in ("answered", "leans") and not source:
        wrong.append("`%s` with no quote and place" % verdict)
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
    q["leans to"] = re.split(r"\s·\s|[\"“«]", reason)[0].strip(" .·—-")
    if verdict == "leans" and not re.search(r"\w", q["leans to"]):
        wrong.append("`leans` does not say what is done (`leans — <the one result> · …`)")
    return who.group(1) if who else "", wrong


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
    q["nearest"] = " — ".join(nearest) if nearest else None
    if UNNAMED.search(f["not enough because"]) and not TWO_RESULTS.search(f["not enough because"]):
        wrong.append("`not enough because:` says only that the case is not mentioned: put the case through the general rule, "
                     "and write the two results it leaves (`<one> or <the other>`), or drop the question")
    who, found = reading(q, "second reader", {"the writer": writer})
    wrong += found
    if q.get("verdict") in ("smaller", "open"):
        if not re.search(r"\w", f.get("third reader", "")):
            return wrong + ["no `third reader:` line: what the second reader could not answer is read once more, by someone who saw neither, before it is asked"]
        wrong += reading(q, "third reader", {"the writer": writer, "the second reader": who})[1]
    if q.get("verdict") in ("smaller", "open"):
        wrong += unexplained(q)
    return wrong


def asked_in(path):
    """How many questions a text file puts to its reader: the numbered lines under a heading that asks."""
    if not re.search(r"\.(md|txt|html?)$", path, re.I) or not os.path.isfile(path):
        return 0
    with open(path, encoding="utf-8", errors="replace") as f:
        text = f.read()
    if re.search(r"\.html?$", path, re.I):
        text = re.sub(r"<h([1-6])[^>]*>", lambda m: "\n" + "#" * int(m.group(1)) + " ", text)
        text = re.sub(r"<[^>]+>", "", re.sub(r"<li[^>]*>\s*", "\n1. ", text))
    count, level = 0, 0
    for line in text.split("\n"):
        heading = re.match(r"(#{1,6})\s+(.*)", line)
        if heading:
            depth = len(heading.group(1))
            if ASKS.search(heading.group(2)) and not ANSWERS.search(heading.group(2)):
                level = level or depth
                count += bool(re.match(r"\W*(?:Q|س|سؤال\s*)\d+", heading.group(2)))
            elif level and depth <= level:
                level = 0
        elif level and re.match(r"(?:\*\*)?(?:Q|س)?[\d٠-٩]+\s*[.)·-]", line):
            count += 1
    return count


def unread(path):
    """Why this file may not be sent yet, or None."""
    asked = asked_in(path)
    if not asked:
        return None
    folder, name = os.path.split(os.path.abspath(path))
    own = os.path.join(folder, os.path.splitext(name)[0] + ".questions.md")
    record = own if os.path.isfile(own) else os.path.join(folder, "questions.md")
    if not os.path.isfile(record):
        return "%s asks %d question(s) and nobody else has read them: %s does not exist" % (name, asked, own)
    writer, questions, _ = read(record)
    if any(judge(q, writer) for q in questions) or not writer:
        return "%s: its record does not pass, run questions-check.py %s" % (name, record)
    send = sum(q.get("verdict") in ("smaller", "open") for q in questions)
    if send < asked:
        return "%s asks %d question(s) and %s lets %d out" % (name, asked, record, send)
    return None


def sending(paths):
    wrong = [w for w in map(unread, paths) if w]
    for w in wrong:
        print("questions-gate: " + w, file=sys.stderr)
    if wrong:
        print("Before a question leaves: put each through every file the person sent, earlier answers and the project's rules. A "
              "general rule that covers the case answers it, named or not. Then a reader who did not write them, with the prompt of "
              ".claude/templates/snippets/question-second-reader.md; the record's form: study-before-build.md § 6. Send what is left.",
              file=sys.stderr)
    return 2 if wrong else 0


# The person's word is asked to change what the product does: "shall I fix it?", «أصلّحهم؟».
MENDS = re.compile(r"\b(?:shall|should|do you want|want me|may|can) (?:me |us |i |we )*(?:to )?(?:\w+ ){0,3}(?:fix|mend|repair|correct)\b|"
                   r"(?<!\w)(?:و|ف)?(?:ا|ن)(?:صلح|عدل)(?:ه|ها|هم|لك)?(?!\w)", re.I)
# A question of the business typed in the chat: it is named as one, or it gives lettered choices and a pick.
CHOICES = re.compile(r"(?m)^\W*\(?(?:[a-dA-D]|[أابجد]|[1-4١-٤])\s?[).]\s+\S")
FRESH = 24 * 3600


def told(message):
    """What a message about to end the turn puts to the person: {"fault"} and {"question"}, either, both or neither."""
    text = re.sub(r"```.*?```", "", message, flags=re.S)
    text = re.sub("[\u064b-\u0652\u0670]", "", text).translate(str.maketrans("أإآ", "ااا"))
    asks = re.findall(r"[^.!?؟\n]*[?؟]", text)
    out = set()
    if any(MENDS.search(a) for a in asks):
        out.add("fault")
    named = re.search(r"سؤال\w*\s+(?:ال)?بيزنس|business questions?", text, re.I)
    if asks and (named or len(CHOICES.findall(text)) > 1 and RECOMMENDED.search(text)):
        out.add("question")
    return out


def fresh_record(root, name, check):
    """A record of this name, written in the last day, that its own check passes."""
    for top in ("ops-local", "ai"):
        base = os.path.join(root, top)
        for folder, dirs, files in os.walk(base):
            depth = os.path.relpath(folder, base).count(os.sep)
            dirs[:] = [] if depth >= 2 else [d for d in dirs if d not in ("node_modules", "secrets") and not d.startswith(".")]
            path = os.path.join(folder, name)
            if name in files and time.time() - os.path.getmtime(path) < FRESH and \
                    subprocess.run([sys.executable, "-B", check, path, "--required"], cwd=root, capture_output=True).returncode == 0:
                return True
    return False


def stop(call):
    """Stop: a fault offered for mending, or a question of the business, typed in the chat with nobody having looked it up."""
    if call.get("stop_hook_active"):
        return 0
    root, here = native(call.get("cwd") or "."), os.path.dirname(os.path.realpath(__file__))
    asks = told(call.get("last_assistant_message") or "")
    lacks = []
    if "fault" in asks and not fresh_record(root, "findings.md", os.path.join(here, "findings-check.py")):
        lacks.append("offers to mend something the product does, and no findings.md of the last day passes: is it a fault, or was it chosen? "
                     "refute-before-report.md § 0")
    if "question" in asks and not fresh_record(root, "questions.md", os.path.realpath(__file__)):
        lacks.append("puts a question of the business, and no questions.md of the last day passes: what already answers it? "
                     "study-before-build.md § 6")
    if not lacks:
        return 0
    print("questions-gate: your last message " + "; it also ".join(lacks) + ".\n"
          "Now: search with what-is-written.py (every word for the thing, the person's language too; --at=<path:line> for a line of code), "
          "write the record under ops-local/, let a reader who did not find it judge it, run its check. Then tell the person in their "
          "language, in a few lines, what changed: what was chosen and is left alone, what a file already answers, what is still theirs. "
          "Not a fault of the product and not a question of the business (a fault of our own tools, a word for a merge or a release): "
          "say nothing more and stop.", file=sys.stderr)
    return 2


def native(path):
    """A path as this system's Python reads it: on Windows, Git Bash writes C:/work as /c/work."""
    if os.name != "nt" or not path.startswith("/"):
        return path
    try:
        return subprocess.run(["cygpath", "-m", path], capture_output=True, text=True).stdout.strip() or path
    except OSError:
        return path


def hook():
    """PreToolUse: the files a call hands to the person, or posts on a card. Stop: what the last message asks of them."""
    try:
        call = json.load(sys.stdin)
        if call.get("hook_event_name") == "Stop":
            return stop(call)
        given, cwd = call.get("tool_input") or {}, call.get("cwd") or "."
        files = given.get("files") or [given.get("file_path") or given.get("path") or ""]
        command = given.get("command")
    except (ValueError, AttributeError):
        return 0
    if command is not None:
        posts = re.search(r"/actions/comments|/comments\b|gh\s+(?:issue|pr)\s+comment", command)
        files = re.findall(r"(?:@|--body-file[= ]|-F )[\"']?([^\s\"']+\.(?:md|txt|html?))", command) if posts else []
    return sending([os.path.join(native(cwd), native(os.path.expanduser(f))) for f in files if isinstance(f, str) and f])


def main(argv):
    if "--hook" in argv:
        return hook()
    if "--sending" in argv:
        return sending([a for a in argv if not a.startswith("--")])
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
    leans = [q for q in questions if q.get("verdict") == "leans"]
    if "--json" in argv:
        print(json.dumps({"file": path, "writer": writer, "problems": problems,
                          "send": [{**{k: q.get(k) for k in ("id", "ask", "verdict", "nearest")},
                                    **{k: q["fields"].get(k) for k in EXPLAINS}} for q in send],
                          "leans": [{k: q.get(k) for k in ("id", "question", "source")} for q in leans],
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
    if leans:
        print("Done from their words, told and not asked:")
        for q in leans:
            print("  %s — %s → %s: %s" % (q["id"], q["question"], q["leans to"], q["source"]))
    print("questions: PASS — %d written, %d dropped, %d to send" % (len(questions), len(dropped) + len(leans), len(send)))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
