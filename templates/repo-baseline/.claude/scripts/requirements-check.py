#!/usr/bin/env python3
"""requirements-check.py — a card closes against its run record and its requirement list, not the
build's own account.

Usage:  requirements-check.py <record-folder> [--required] [--record-only] [--json]
        requirements-check.py <requirements.md> [--json]        (the list alone: a direct run)
Exit:   0  the run record holds and every numbered line is closed, or the folder has no
           requirements.md and --required was not given (a small card: its brief's Steps are its list)
        1  the run record fails (RUN RECORD below), a line or an Actions cell is open, the file has
           no numbered line, a list started from 2026-12-19 on has no Actions, a code fence is never
           closed, or --required was given and the folder has no requirements.md
        2  usage: the path does not exist

RUN RECORD. A record folder is a card's. The command `/task` routed the card to writes `run.json`,
`design.md` and `review.md` into it (`templates/snippets/card-run-record.md`), so a folder given
here is always checked for them: a card built by hand, outside a routed command, cannot close.
`--record-only` checks the record and not the list, for a project whose own closure check reads
the list. A path to a `requirements.md` file checks the list alone (a direct run, not a card). The
record holds when:
  - run.json parses and names its `command`, its `tier` and a `tier_reason`;
  - every stage its tier requires is in `stages` with an `at` time — `build`, `tests`, `review` and
    `second-reader` at every tier, `design` and `design-review` above trivial (trivial = `T0` or a
    command's own `trivial` row) — and `design-review` is timed before `build`;
  - `review.md`, and above trivial `design.md`, exist and are not empty;
  - every reviewer the tier requires is in `agents` with a verdict file that exists (relative to
    the folder, or absolute): `plan-critic` above trivial, `code-reviewer` and `test-reviewer`
    always, and above trivial the reviewer of each area in `touches` (REVIEWERS). A verdict of
    `UNREVIEWED` is a reviewer that did not run, and fails like a missing one;
  - review.md has a `## <agent>` section for each required reviewer and for `second-reader`, and
    every finding in it (`- F<n> · … · <outcome>`, or a `| F<n> |` row whose last cell is the
    outcome) ends in `fixed <sha>`, `decided — <reason>` or `asked — <where>`. A section with no
    finding says `none`.

`study-before-build.md` § 6 *The requirement list* defines the file. Only its `Requirements`
section is read when it has one (a heading containing "Requirements" or «المتطلبات»); otherwise
the whole file. A requirement line starts with `R<n>`, as a list item (`- R3 …`, `1. R3 …`) or a
table row (`| R3 | … |`). Its status is the last ` · ` field, or the table's `Status` / «الحالة»
column (the last cell when the table has no header naming one):

    R3 · § 3 · the image door asks the currency step · built apps/web/import.ts:88 + "asks currency"
    R4 · § 3 · the AI-text door asks the header steps · question 2 — answered: next round (Sara 2026-12-09)
    R5 · § 4 · the old CSV export · skipped — approved by Sara 2026-12-09

Closed:
  built <path:line> + <test>     — a path with a file extension, a line, and the test that holds it;
                                   never with "not built", "partly", "partial", "missing" or "todo"
  question <n> — answered …      — posted and answered; an unanswered question keeps the card open
  skipped — approved by <name>   — never "not yet approved", "awaiting", "pending"
Everything else is open: empty, `open`, `not built`, `not done`, an unknown word.

The `Actions` section («الحركات») is read when the file has one, and must be there when the list
says `started: <YYYY-MM-DD>` with a date from 2026-12-19 on: a table of every action on the record
(first column) against every kind of record it meets, or `none — <why>`. Each cell closes as a
requirement line does, as `R<n>` (that line holds it, and is closed), or as `not affected — <why>`;
empty, `gap` and anything else is open.

    | Action | own order | partner's order |
    |---|---|---|
    | change the count | R3 | built apps/api/edit.ts:40 + "keeps the price" |
    | copy it | R4 | not affected — a partner cannot copy |

The `skipped` and answered `question` lines are printed as "Not in this round" — the block that
opens the tester comment. `/task` Phase 6 runs this on every card's record folder: the whole check
when the project ships no closure check of its own (`.claude/scripts/card-closure-check.*`), and
`--record-only` beside the project's own when it does. The standards gate runs it on a direct
run's `requirements.md`. Standard library only.
"""
import json
import os
import re
import sys

ITEM = re.compile(r"^\s*(?:[-*+]\s+|\d+[.)]\s+)?(?:\*\*)?(R\d+)(?:\*\*)?(?=[\s:·.|—-]|$)(.*)$")
ROW = re.compile(r"^\s*\|\s*(?:\*\*)?(R\d+)(?:\*\*)?\s*\|")
HEADING = re.compile(r"^\s{0,3}(#{1,6})\s+(.*)$")
FILE_LINE = re.compile(r"[\w./@-]*\.[A-Za-z][\w]*:\d+")
NEGATIVE = re.compile(r"\b(not built|not done|partly|partial(ly)?|missing|todo|tbd|not yet)\b", re.I)
SKIP_OK = re.compile(r"approved by\s+(?!the\b|owner\b|pending\b)[^\s,;)]+", re.I)
STARTED = re.compile(r"^\s*(?:[-*]\s+)?started\s*:\s*(\d{4}-\d{2}-\d{2})\b", re.I | re.M)
ACTIONS_FROM = "2026-12-19"
NONE = re.compile(r"^\s*(?:[-*]\s+)?none\s*[—–:-]+\s*\S", re.I)
UNAFFECTED = re.compile(r"^not affected\s*[—–:-]+\s*\w", re.I)
SKIP_BAD = re.compile(r"\b(not|awaiting|pending|yet|waiting)\b[^.;]*\bapproved\b|\bapproved by\s+\S+\s+(pending|later)\b", re.I)

TRIVIAL = ("t0", "trivial")
STAGES_ALWAYS = ("build", "tests", "review", "second-reader")
STAGES_ABOVE_TRIVIAL = ("design", "design-review")
REVIEWERS = {"api": "api-reviewer", "ui": "ui-reviewer", "i18n": "i18n-auditor",
             "a11y": "accessibility-auditor", "tenant": "tenant-isolation-reviewer",
             "schema": "schema-reviewer", "security": "security-auditor"}
FINDING = re.compile(r"^\s*(?:[-*+]\s+|\|\s*)(?:\*\*)?(F\d+)(?:\*\*)?(?=[\s:·.|—-]|$)")
OUTCOME = re.compile(r"^(fixed\s+`?[0-9a-f]{7,40}`?(\W|$)|(decided|asked)\s*[—–:-]+\s*\S)", re.I)


def cells(line):
    parts = re.split(r"(?<!\\)\|", line.strip())
    if parts and parts[0].strip() == "":
        parts = parts[1:]
    if parts and parts[-1].strip() == "":
        parts = parts[:-1]
    return [p.strip().replace("\\|", "|") for p in parts]


def judge(status):
    s = status.strip().strip("`*").strip()
    low = s.lower()
    if low in ("", "-", "—", "open", "todo", "tbd"):
        return "OPEN", "no status yet"
    if low.startswith(("not built", "not done", "missing", "not in it", "partly", "partial")):
        return "OPEN", "not built"
    if low.startswith("built"):
        if NEGATIVE.search(s):
            return "OPEN", "`built` that also says it is not (\"%s\")" % NEGATIVE.search(s).group(0)
        if not FILE_LINE.search(s):
            return "OPEN", "`built` with no path:line"
        if not re.search(r"\+\s*\S", s):
            return "OPEN", "`built` with no `+ <test>` that holds it"
        return "BUILT", None
    if low.startswith("question"):
        if re.search(r"\banswered\b", low) or "أجاب" in s or "الإجابة" in s or "الاجابة" in s:
            return "QUESTION", None
        return "OPEN", "a question with no answer recorded — the card waits for it"
    if low.startswith("skipped"):
        if SKIP_OK.search(s) and not SKIP_BAD.search(s):
            return "SKIPPED", None
        return "OPEN", "`skipped` with no \"approved by <name>\""
    return "OPEN", "unknown status `%s`" % s[:60]


def find_section(lines, names):
    """-> (start, end) of the first section whose heading holds one of the names, or None."""
    for i, raw in enumerate(lines):
        m = HEADING.match(raw)
        if m and re.search(names, m.group(2), re.I):
            level = len(m.group(1))
            for j in range(i + 1, len(lines)):
                n = HEADING.match(lines[j])
                if n and len(n.group(1)) <= level:
                    return i + 1, j
            return i + 1, len(lines)
    return None


def section(lines):
    """-> (start, end) of the Requirements section, or the whole file."""
    return find_section(lines, r"requirements|المتطلبات") or (0, len(lines))


def read_actions(path, rows):
    """-> (open cells, how many cells, what is wrong with the section), each cell as read_rows gives one."""
    with open(path, encoding="utf-8") as f:
        text = f.read()
    lines = text.split("\n")
    started = STARTED.search(text)
    found = find_section(lines, r"^actions\b|^الحركات")
    if not found:
        late = started and started.group(1) >= ACTIONS_FROM
        return [], 0, "this list started %s and has no Actions section" % started.group(1) if late else None
    verdicts = {r["id"]: r["verdict"] for r in rows}
    kinds, cells_read, open_cells, none = None, 0, [], False
    for idx in range(*found):
        raw = lines[idx]
        if not raw.lstrip().startswith("|"):
            none = none or bool(NONE.match(raw))
            continue
        cs = cells(raw)
        if all(re.fullmatch(r":?-{2,}:?", c) for c in cs if c):
            continue
        if kinds is None:
            kinds = cs[1:]
            continue
        for at, kind in enumerate(kinds, 1):
            cells_read += 1
            value = (cs[at] if at < len(cs) else "").strip("`* ")
            if UNAFFECTED.match(value):
                continue
            if re.fullmatch(r"R\d+", value):
                why = {None: "%s is not on the list" % value, "OPEN": "%s is open" % value}.get(verdicts.get(value))
            else:
                why = "a gap" if value.lower().startswith("gap") else judge(value)[1]
            if why:
                open_cells.append({"action": cs[0], "kind": kind, "line": idx + 1, "why": why})
    if not cells_read and not none:
        return [], 0, "the Actions section has no table and no `none — <why>`"
    return open_cells, cells_read, None


def read_rows(path):
    with open(path, encoding="utf-8") as f:
        lines = f.read().split("\n")
    start, end = section(lines)
    rows, in_fence, fence_at, status_col = [], False, None, None
    for idx in range(start, end):
        raw = lines[idx]
        n = idx + 1
        if raw.lstrip().startswith("```"):
            in_fence = not in_fence
            fence_at = n if in_fence else None
            continue
        if in_fence:
            continue
        if raw.lstrip().startswith("|"):
            cs = cells(raw)
            if not ROW.match(raw):
                names = [c.lower().strip("*") for c in cs]
                if any(x in ("status", "الحالة") for x in names):
                    status_col = next(i for i, x in enumerate(names) if x in ("status", "الحالة"))
                elif not all(re.fullmatch(r":?-{2,}:?", c) for c in cs if c):
                    status_col = None
                continue
            col = status_col if status_col is not None and status_col < len(cs) else len(cs) - 1
            status = cs[col] if len(cs) >= 2 else ""
            rows.append({"id": ROW.match(raw).group(1), "line": n, "status": status, "text": raw.strip()})
            continue
        status_col = None
        m = ITEM.match(raw)
        if not m:
            continue
        parts = [p.strip() for p in re.split(r"\s+·(?:\s+|$)", m.group(2).strip())]
        status = parts[-1] if len(parts) >= 2 else ""
        rows.append({"id": m.group(1), "line": n, "status": status, "text": raw.strip()})
    return rows, fence_at


def when(value):
    """-> a comparable datetime for an ISO-8601 time, or None."""
    from datetime import datetime, timezone
    if not isinstance(value, str) or not value.strip():
        return None
    v = value.strip().replace("Z", "+00:00")
    try:
        t = datetime.fromisoformat(v)
    except ValueError:
        return None
    return t if t.tzinfo else t.replace(tzinfo=timezone.utc)


def nonempty(path):
    return os.path.isfile(path) and os.path.getsize(path) > 0


def review_sections(path):
    """-> {agent: [(line no, finding id or None, outcome or None)]} from review.md's `## <agent>` sections."""
    sections, current = {}, None
    with open(path, encoding="utf-8") as f:
        lines = f.read().split("\n")
    in_fence = False
    for n, raw in enumerate(lines, 1):
        if raw.lstrip().startswith("```"):
            in_fence = not in_fence
            continue
        if in_fence:
            continue
        m = HEADING.match(raw)
        if m and len(m.group(1)) == 2:
            name = re.split(r"\s+[—–(·]", m.group(2).strip(), maxsplit=1)[0]
            current = name.strip("`@* ").lower()
            sections.setdefault(current, [])
            continue
        if current is None:
            continue
        if re.match(r"^\s*(?:[-*]\s+)?none\b", raw, re.I):
            sections[current].append((n, None, "none"))
            continue
        f_m = FINDING.match(raw)
        if not f_m:
            continue
        if raw.lstrip().startswith("|"):
            cs = cells(raw)
            status = cs[-1] if len(cs) >= 2 else ""
        else:
            parts = [p.strip() for p in re.split(r"\s+·(?:\s+|$)", raw.strip())]
            status = parts[-1] if len(parts) >= 2 else ""
        status = status.strip("`* ")
        sections[current].append((n, f_m.group(1), status if OUTCOME.match(status) else None))
    return sections


def check_record(folder):
    """-> (what is wrong, a summary). An empty list means the run record holds."""
    wrong = []
    run_path = os.path.join(folder, "run.json")
    if not os.path.isfile(run_path):
        return ["no run.json — no routed command recorded building this card; a card built by hand "
                "cannot close (card-run-record.md)"], {}
    try:
        with open(run_path, encoding="utf-8") as f:
            run = json.load(f)
    except (ValueError, OSError) as e:
        return ["run.json does not parse: %s" % e], {}
    if not isinstance(run, dict):
        return ["run.json is not an object"], {}
    for key in ("command", "tier", "tier_reason"):
        if not str(run.get(key) or "").strip():
            wrong.append("run.json has no `%s`" % key)
    tier = str(run.get("tier") or "").strip().lower()
    trivial = tier in TRIVIAL
    stages = {}
    for st in run.get("stages") or []:
        if isinstance(st, dict) and st.get("stage"):
            stages[str(st["stage"]).lower()] = st
    for name in STAGES_ALWAYS + (() if trivial else STAGES_ABOVE_TRIVIAL):
        st = stages.get(name)
        if st is None:
            wrong.append("stage `%s` is missing (tier %s requires it)" % (name, run.get("tier") or "?"))
        elif when(st.get("at")) is None:
            wrong.append("stage `%s` has no `at` time" % name)
    if not trivial and "design-review" in stages and "build" in stages:
        read, built = when(stages["design-review"].get("at")), when(stages["build"].get("at"))
        if read and built and read > built:
            wrong.append("design-review (%s) is after build started (%s): the design is read before code"
                         % (stages["design-review"].get("at"), stages["build"].get("at")))
    for name in ("review.md",) if trivial else ("design.md", "review.md"):
        if not nonempty(os.path.join(folder, name)):
            wrong.append("%s is missing or empty" % name)
    agents = {}
    for ag in run.get("agents") or []:
        if isinstance(ag, dict) and ag.get("agent"):
            agents[str(ag["agent"]).strip("@ ").lower()] = ag
    need = ["code-reviewer", "test-reviewer"]
    if not trivial:
        need.insert(0, "plan-critic")
        for t in (str(t).lower() for t in (run.get("touches") or [])):
            if t not in REVIEWERS:
                wrong.append("`touches` names `%s`, not one of %s" % (t, ", ".join(sorted(REVIEWERS))))
            elif REVIEWERS[t] not in need:
                need.append(REVIEWERS[t])
    for name in need:
        ag = agents.get(name)
        if ag is None:
            wrong.append("reviewer `%s` did not run (no entry in `agents`)" % name)
            continue
        verdict = str(ag.get("verdict") or "").strip()
        if not verdict or verdict.upper().startswith("UNREVIEWED"):
            wrong.append("reviewer `%s` is UNREVIEWED: install its pack (/setup-project --include=<pack>)" % name)
            continue
        if not os.path.isfile(verdict if os.path.isabs(verdict) else os.path.join(folder, verdict)):
            wrong.append("reviewer `%s`: its verdict file %s does not exist" % (name, verdict))
    findings, open_findings = 0, 0
    review_path = os.path.join(folder, "review.md")
    if nonempty(review_path):
        sections = review_sections(review_path)
        for name in need + ["second-reader"]:
            if name not in sections:
                wrong.append("review.md has no `## %s` section" % name)
            elif not sections[name]:
                wrong.append("review.md `## %s` lists no finding and does not say `none`" % name)
        for name, rows in sections.items():
            for n, fid, outcome in rows:
                if fid is None:
                    continue
                findings += 1
                if outcome is None:
                    open_findings += 1
                    wrong.append("review.md:%d %s (%s) has no outcome: `fixed <sha>`, `decided — <reason>` "
                                 "or `asked — <where>`" % (n, fid, name))
    return wrong, {"command": run.get("command"), "tier": run.get("tier"), "trivial": trivial,
                   "reviewers": need, "findings": findings, "open_findings": open_findings}


def main(argv):
    args = [a for a in argv if not a.startswith("--")]
    as_json, required, record_only = "--json" in argv, "--required" in argv, "--record-only" in argv
    if len(args) != 1:
        print(__doc__.split("\n\n")[1], file=sys.stderr)
        return 2
    path = args[0]
    if not os.path.exists(path):
        print("requirements-check: %s does not exist" % path, file=sys.stderr)
        return 2
    if not os.path.isdir(path):
        if record_only:
            print("requirements-check: --record-only reads a record folder, not a file", file=sys.stderr)
            return 2
        return check_list(path, required, as_json)
    wrong, record = check_record(path)
    for w in wrong:
        print("RECORD %s" % w)
    if as_json:
        print(json.dumps({"folder": path, "record": record, "record_wrong": wrong}, ensure_ascii=False, indent=2))
    if wrong:
        print("run record: FAIL — %s: %d problem(s)" % (path, len(wrong)))
    else:
        print("run record: PASS — /%s, tier %s, %d reviewer(s), %d finding(s), every one closed"
              % (str(record.get("command") or "").lstrip("/"), record.get("tier"),
                 len(record.get("reviewers", [])), record.get("findings", 0)))
    if record_only:
        return 1 if wrong else 0
    rc = check_list(os.path.join(path, "requirements.md"), required, as_json)
    return 1 if wrong else rc


def check_list(path, required, as_json):
    if not os.path.exists(path):
        if required:
            print("requirements: FAIL — this card needs a requirement list and %s has none" % path)
            return 1
        print("requirements: none (a small card: the brief's Steps are its list)")
        return 0
    rows, fence_at = read_rows(path)
    for r in rows:
        r["verdict"], r["why"] = judge(r.pop("status"))
    open_rows = [r for r in rows if r["verdict"] == "OPEN"]
    open_cells, cell_count, actions_wrong = read_actions(path, rows)
    later = [r for r in rows if r["verdict"] in ("QUESTION", "SKIPPED")]
    if as_json:
        print(json.dumps({"file": path, "rows": rows, "open": len(open_rows) + len(open_cells),
                          "open_actions": open_cells, "not_in_this_round":
                          [r["id"] for r in later]}, ensure_ascii=False, indent=2))
    else:
        for r in open_rows:
            print("OPEN %s (%s:%d): %s" % (r["id"], path, r["line"], r["why"]))
        for c in open_cells:
            print("OPEN %s × %s (%s:%d): %s" % (c["action"], c["kind"], path, c["line"], c["why"]))
        if later:
            print("Not in this round:")
            for r in later:
                print("  %s — %s" % (r["id"], r["text"][:160]))
    if fence_at:
        print("requirements: FAIL — the code fence opened at %s:%d is never closed" % (path, fence_at))
        return 1
    if not rows:
        print("requirements: FAIL — %s has no numbered line (R1, R2, …)" % path)
        return 1
    if actions_wrong:
        print("requirements: FAIL — %s: %s" % (path, actions_wrong))
        return 1
    counts = {}
    for r in rows:
        counts[r["verdict"]] = counts.get(r["verdict"], 0) + 1
    summary = " · ".join("%d %s" % (counts[k], k.lower()) for k in ("BUILT", "QUESTION", "SKIPPED", "OPEN")
                         if k in counts)
    if cell_count:
        summary += " · actions: %d cell(s), %d open" % (cell_count, len(open_cells))
    failed = bool(open_rows or open_cells)
    print("requirements: %s — %d line(s): %s" % ("FAIL" if failed else "PASS", len(rows), summary))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
