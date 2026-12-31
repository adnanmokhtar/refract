#!/usr/bin/env python3
"""what-is-written.py — everything the project already wrote about a subject, from every place at once.

Usage:  what-is-written.py "<word>|<same in another word or language> <word> …" [--at=<path>[:<line>]] [--limit=20] [--json]
Exit:   0  something is written · 1  nothing holds even half of the words · 2  usage

Before a question is asked, a fault is told or a line is changed: was it decided already? The answer may stand in a rule, a
card, a person's own file, a decision, a comment or only in the name of a test, and a search of one of them is how it gets missed.
Give the thing in every word people call it, the person's language beside the code's: "supplier|مورد currency|عملة receipt|استلام".

It reads `ai/`, `docs/`, the facts pages, the names of the tests, the comments of the code and the texts on the screen, and the
folders of `.claude/written.json` ({"also": ["<folder>"], "skip": ["<folder>"]}), those git ignores included: a person's files,
earlier answers. One answer is one bullet, table row, paragraph, comment or test name. Rare words weigh more; every word found
comes before some.

`--at` adds what stands at one place of the code: the comments round the line, the commit that wrote it, the tests that name its file.

Nothing found is no proof that nobody decided: say the words that were tried. Standard library only.
"""
import json
import math
import os
import re
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor

TEXT = (".md", ".txt")
CODE = (".ts", ".tsx", ".js", ".jsx", ".mjs", ".py", ".go", ".rb", ".php", ".java", ".kt", ".cs", ".rs", ".swift", ".dart", ".vue", ".sql")
TEST = re.compile(r"(\.|_|-)(spec|test|e2e-spec)\.\w+$|(^|/)(tests?|__tests__|spec)/|(^|/)test_\w+\.py$")
NAMED = re.compile(r"""^\s*(?:(?:it|test|describe)(?:\.\w+)*(?:\([^'"`]*\))?\(\s*(['"`])(?P<a>.+?)\1\s*,|def (?P<b>test_\w+)|func (?P<c>Test\w+))""")
COMMENT = re.compile(r"^\s*(?://+|/\*+|\*(?!/)|#(?!!)|--)\s?(.*?)(?:\*/)?\s*$")
TEXTS = re.compile(r"(^|/)(i18n|locales?|lang|messages|translations)(/|$).*\.json$")
START = re.compile(r"^\s*(?:[-*+]\s|\d+[.)]\s|\||#{1,6}\s|>\s?)")
KIND = {"rule": 1.5, "card": 1.25, "decision": 1.3, "person": 1.25, "test": 1.15, "comment": 0.9, "text": 0.9, "note": 1.0}
FOLD = str.maketrans({"أ": "ا", "إ": "ا", "آ": "ا", "ى": "ي", "ة": "ه", "ؤ": "و", "ئ": "ي", "ـ": None})
MARKS = re.compile(r"[\u064b-\u0652\u0670]")
BIG = 1_500_000


def fold(text):
    text = re.sub(r"([a-z0-9])([A-Z])", r"\1 \2", MARKS.sub("", text).translate(FOLD)).lower()
    return re.sub(r"[_\-/`*«»“”\"'’]+", " ", text)


def stem(word):
    """The part that every form of the word begins with."""
    word = fold(word).strip()
    if re.search(r"[\u0600-\u06ff]", word):
        return re.sub(r"^(?:وال|بال|لل|ال)(?=\w{3})", "", word)
    return re.sub(r"(?:ies|ing|ed|es|s|y|e)$", "", word) if len(word) > 4 else word


def matcher(term):
    """One word of the search, with the other words for the same thing. A phrase is written with + between its words."""
    forms = []
    for form in term.split("|"):
        parts = [stem(p) for p in form.split("+") if p.strip()]
        if parts:
            forms.append(r"\w*\W+(?:\w+\W+){0,2}?(?:ال|وال|بال|لل)?".join(map(re.escape, parts)))
    return re.compile(r"(?<!\w)(?:و?(?:ال|بال|لل|ل|ب))?(?:%s)" % "|".join(forms)) if forms else None


def tracked(root):
    out = subprocess.run(["git", "-c", "core.quotePath=false", "-C", root, "ls-files", "-z"], capture_output=True)
    return [p for p in out.stdout.decode("utf-8", "replace").split("\0") if p]


def settings(root):
    try:
        with open(os.path.join(root, ".claude", "written.json"), encoding="utf-8") as f:
            given = json.load(f)
    except (OSError, ValueError):
        given = {}
    return [s.rstrip("/") for s in given.get("also", [])], [s.rstrip("/") for s in given.get("skip", [])]


def kind_of(path, also):
    if any(path.startswith(a + "/") for a in also):
        return "person"
    if path.endswith(TEXT):
        if re.search(r"(^|/)(decisions?|adrs?)/", path):
            return "decision"
        if re.search(r"(^|/)(cards|tasks|features)/", path):
            return "card"
        if re.search(r"rules|-facts/|domain", path):
            return "rule"
        return "note"
    return "test" if TEST.search(path) else "text" if TEXTS.search(path) else "comment"


def files(root):
    also, skip = settings(root)
    paths = []
    for path in tracked(root):
        known = path.endswith(TEXT) and re.match(r"(?:ai|docs?)/|\.claude/skills/[^/]+-facts/|[^/]+\.md$", path)
        if known or path.endswith(CODE) or TEXTS.search(path):
            paths.append(path)
    seen = set(paths)
    for folder in also:
        for base, dirs, names in os.walk(os.path.join(root, folder)):
            dirs[:] = [d for d in dirs if not d.startswith(".") and d not in ("node_modules", "secrets")]
            for name in names:
                path = os.path.relpath(os.path.join(base, name), root).replace(os.sep, "/")
                if name.endswith(TEXT) and path not in seen:
                    paths.append(path)
    out = [p for p in paths if not any(p == s or p.startswith(s + "/") for s in skip)
           and not re.search(r"(^|/)(node_modules|vendor|dist|\.git|migrations/snapshot)/|\.claude/(?:templates|agents|commands)/", p)]
    return [(p, kind_of(p, also)) for p in out]


def pieces(path, kind, lines):
    """-> (line, text) for each thing the file says."""
    if kind == "test":
        for n, line in enumerate(lines, 1):
            m = NAMED.match(line) if len(line) < 600 else None
            if m:
                yield n, m.group("a") or m.group("b") or m.group("c")
            elif n < len(lines) and re.match(r"\s*(?:it|test|describe)(?:\.\w+)*\(\s*$", line):
                yield n + 1, lines[n].strip()
    if kind == "text":
        for n, line in enumerate(lines, 1):
            m = re.match(r'\s*"([^"]+)"\s*:\s*"(.+)"\s*,?\s*$', line)
            if m:
                yield n, m.group(1) + ": " + m.group(2)
        return
    prose = path.endswith(TEXT)
    start, held = 0, []
    for n, line in enumerate(lines + [""], 1):
        if prose:
            said, fresh = line.strip(), bool(START.match(line))
        else:
            m = COMMENT.match(line) if len(line) < 600 else None
            said, fresh = (m.group(1).strip() if m else ""), False
        if held and (not said or fresh or len(held) > 24):
            yield start, " ".join(held)
            held = []
        if said:
            if not held:
                start = n
            held.append(said)


def read_share(job):
    """One share of the files: what each says that holds a word, how often each word was met, how much was read."""
    root, words, share = job
    terms = [m for m in map(matcher, words) if m]
    found, seen, total = [], [0] * len(terms), 0
    for path, kind in share:
        whole = os.path.join(root, path)
        try:
            if os.path.getsize(whole) > BIG:
                continue
            with open(whole, encoding="utf-8", errors="replace") as f:
                raw = f.read()
        except OSError:
            continue
        said = list(pieces(path, kind, raw.split("\n")))
        total += len(said)
        folded = fold("\n".join(text for _, text in said))
        if sum(bool(m.search(folded)) for m in terms) * 2 < len(terms):
            continue
        for line, text in said:
            plain = fold(text)
            hit = [bool(m.search(plain)) for m in terms]
            for i, h in enumerate(hit):
                seen[i] += h
            if sum(hit) * 2 >= len(terms):
                found.append((path, line, kind, text, hit))
    return found, seen, total


def search(root, words, limit):
    terms = [(w, m) for w, m in ((w, matcher(w)) for w in words) if m]
    every = files(root)
    hands = max(1, min(6, (os.cpu_count() or 2) - 2, len(every) // 200 + 1))
    jobs = [(root, words, every[i::hands]) for i in range(hands)]
    if hands == 1:
        shares = [read_share(jobs[0])]
    else:
        try:
            with ProcessPoolExecutor(hands) as pool:
                shares = list(pool.map(read_share, jobs))
        except (OSError, NotImplementedError):  # a sandbox may refuse the semaphores a pool needs: slower, never without an answer
            shares = [read_share(job) for job in jobs]
    found = [row for share in shares for row in share[0]]
    seen = [sum(s[1][i] for s in shares) for i in range(len(terms))]
    total = sum(s[2] for s in shares)
    weight = [math.log(1 + (total + 1) / (s + 0.5)) for s in seen]
    rows = []
    for path, line, kind, text, hit in found:
        got = sum(w for w, h in zip(weight, hit) if h) / (sum(weight) or 1)
        # A short line that holds the words says more than a page that holds them somewhere.
        size = 1 / (1 + max(0, len(text) - 400) / 1600)
        rows.append((got * got * KIND[kind] * (0.6 + 0.4 * size), path, line, kind, text, [t for (t, _), h in zip(terms, hit) if not h]))
    rows.sort(key=lambda r: (-r[0], r[1], r[2]))
    kept, per = [], {}
    for row in rows:
        per[row[1]] = per.get(row[1], 0) + 1
        if per[row[1]] <= 4:
            kept.append(row)
    return kept[:limit], len(rows)


def around(text, words, size=420):
    if len(text) <= size:
        return text
    spots = [m.start() for w in words if (p := matcher(w)) for m in [p.search(fold(text))] if m]
    at = max(0, (min(spots) if spots else 0) - size // 4)
    return ("…" if at else "") + text[at:at + size] + ("…" if at + size < len(text) else "")


def place(root, spot):
    path, _, line = spot.partition(":")
    whole, out = os.path.join(root, path), []
    if not os.path.isfile(whole):
        return ["%s does not exist" % path]
    run = lambda *a: subprocess.run(["git", "-C", root, *a], capture_output=True, text=True, errors="replace").stdout.strip()
    if line.isdigit():
        n = int(line)
        with open(whole, encoding="utf-8", errors="replace") as f:
            lines = f.read().split("\n")
        near = [(i, t) for i, t in pieces(path, "comment", lines) if n - 40 <= i <= n + 6]
        out += ["comment %s:%d  %s" % (path, i, t) for i, t in near[-4:]]
        wrote = run("log", "-s", "-L%d,%d:%s" % (n, n, path), "--format=%h %ad %s%n%b", "--date=short", "-n3")
        out += ["wrote it  " + w for w in wrote.split("\n") if w.strip()][:9]
    stem_ = os.path.basename(path).split(".")[0]
    names = [n for n in run("grep", "-lF", stem_).split("\n") if n and TEST.search(n)]
    out += ["test names it  " + n for n in names[:12]]
    return out or ["nothing stands at %s" % spot]


def main(argv):
    options = dict(a[2:].partition("=")[::2] for a in argv if a.startswith("--"))
    words = " ".join(a for a in argv if not a.startswith("--")).split()
    if not words and not options.get("at"):
        print("\n\n".join(__doc__.split("\n\n")[1:2]), file=sys.stderr)
        return 2
    root = subprocess.run(["git", "rev-parse", "--show-toplevel"], capture_output=True, text=True).stdout.strip() or "."
    limit = int(options["limit"]) if options.get("limit", "").isdigit() else 20
    rows, many = search(root, words, limit) if words else ([], 0)
    here = place(root, options["at"]) if options.get("at") else []
    if "json" in options:
        print(json.dumps({"words": words, "found": many, "at": here, "rows": [
            {"path": p, "line": n, "kind": k, "text": t, "without": w} for _, p, n, k, t, w in rows]}, ensure_ascii=False, indent=1))
        return 0 if rows or here else 1
    for line in here:
        print(line[:600])
    for _, path, line, kind, text, without in rows:
        print("%s %s:%d%s\n    %s" % (kind, path, line, "  (without: %s)" % " ".join(without) if without else "", around(text, words)))
    if words:
        print("%d places hold at least half of: %s%s" % (many, " ".join(words), "; the first %d are above" % len(rows) if many > len(rows) else ""))
        if not many:
            print("Nothing found is no proof: try the words of the screen, of the person, and the other language.")
    return 0 if rows or here else 1


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    sys.exit(main(sys.argv[1:]))
