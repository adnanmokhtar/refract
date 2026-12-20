#!/usr/bin/env python3
"""requirements-check.py — a card closes against its run record and its requirement list, not the
build's own account.

Usage:  requirements-check.py <record-folder> [--required] [--record-only] [--diff=<base>] [--json]
        requirements-check.py <requirements.md> [--json]        (the list alone: a direct run)
Exit:   0  the run record holds and every numbered line is closed, or the folder has no
           requirements.md and --required was not given (a small card: its brief's Steps are its list)
        1  the run record fails (RUN RECORD below), a line or an Actions cell is open, the file has
           no numbered line, a list started from 2026-12-19 on has no Actions, a code fence is never
           closed, or --required was given and the folder has no requirements.md
        2  usage: an unknown flag, or the path does not exist
--json prints one object (record, list, exit) and nothing else.

RUN RECORD. A record folder is a card's. The command `/task` routed the card to writes `run.json`,
`design.md` and `review.md` into it, and `/task` adds the second reader
(`templates/snippets/card-run-record.md`), so a folder is always checked for them: a card built
outside its routed command cannot close. `--record-only` checks the record and not the list, beside
a project's own closure check. `--diff=<base>` reads `git diff --name-only <base>...HEAD` from the
current directory and derives the areas it reaches (AREA_PATHS, plus `areaPaths` globs in
.claude/task-flow.json). A path to a `requirements.md` file checks the list alone. The record holds when:
  - run.json names a routed `command` and one of that command's own tiers (TIERS), a `tier_reason`,
    a `touches` list, and the `dispatch` (time and head sha) that brief.md's last `dispatched:` line
    names — a record from an earlier build of the card is refused;
  - every stage is there with an `at` time no earlier than that dispatch and no earlier than the
    stage before it: design → design-review → build → tests → review → second-reader. A trivial
    tier skips only the design read (`design`, `design-review`, `design.md`, plan-critic);
  - `review.md`, `second-reader.md` and (above trivial) `design.md` exist and are not empty;
  - every reviewer required is in `agents` with its verdict at `review-<agent>.json` in the folder,
    not empty, naming the agent: plan-critic above trivial, code-reviewer and test-reviewer always,
    and at EVERY tier the reviewer of each area in `touches` (REVIEWERS); with --diff, a derived area
    `touches` leaves out fails. `UNREVIEWED` fails like a missing reviewer. The second reader is
    `second-reader` with verdict `second-reader.md`, which carries its `checked:` line;
  - review.md has a `## <agent>` section for each of them and for `second-reader`; each list item or
    table row in a section is a finding (`- F<n> · … · <outcome>`, `1. F<n> …`, `| F<n> | … |`) or
    `- none`; every finding ends in `fixed <sha>`, `decided — <reason>` or `asked — <where>`; no
    finding sits outside a section; and every F<n> of second-reader.md is in `## second-reader`.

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

TIERS = {  # the routed command → its own tier words → is that tier trivial (the design read may be skipped)
    "add-feature": {"t0": True, "t1": False, "t2": False, "t3": False},
    "fix-bug": {"trivial": True, "standard": False, "heavy": False},
    "enhance-ui": {"leaf-local": True, "token": False, "wrapper-variant": False, "wrapper-extract": False},
    "refactor": {"trivial": True, "standard": False},
    "optimize": {"standard": False, "heavy": False},
}
STAGES = ("design", "design-review", "build", "tests", "review", "second-reader")  # in the order they run
DESIGN_READ = ("design", "design-review")
REVIEWERS = {"api": "api-reviewer", "ui": "ui-reviewer", "i18n": "i18n-auditor",
             "a11y": "accessibility-auditor", "tenant": "tenant-isolation-reviewer",
             "schema": "schema-reviewer", "security": "security-auditor"}
# The areas a changed path reaches, read from the path alone (--diff). Generic on purpose: a project
# adds its own (tenant-scoped tables, money files) as globs under `areaPaths` in .claude/task-flow.json.
AREA_PATHS = {
    "api": r"(^|/)(controllers?|routes?|handlers?|endpoints?|resolvers?)/|\.(controller|route|routes|handler|dto|resolver)\.[a-z]+$",
    "schema": r"(^|/)(migrations?|entities|schema)/|\.(entity|orm-entity)\.[a-z]+$|\.sql$|schema\.prisma$",
    "ui": r"(^|/)(components?|pages?|screens?|views?|layouts?)/|\.(tsx|jsx|vue|svelte)$",
    "a11y": r"\.(tsx|jsx|vue|svelte|html)$",
    "i18n": r"(^|/)(i18n|locales?|lang|translations?)/|\.(po|xlf|arb)$",
    "security": r"(^|/)(auth|authn|authz|permissions?|guards?|security|crypto|policies)/|(^|/)[\w.-]*(auth|permission|guard|policy|crypto|secret)[\w.-]*\.[a-z]+$",
}
TEST_PATH = re.compile(r"(^|/)(tests?|__tests__|spec|e2e)/|\.(test|spec|e2e-spec)\.[a-z]+$", re.I)
FINDING = re.compile(r"^\s*(?:[-*+]\s+|\d+[.)]\s+|\|\s*)(?:\*\*)?(F\d+)(?:\*\*)?(?=[\s:·.|—-]|$)")
LIST_ITEM = re.compile(r"^\s*(?:[-*+]|\d+[.)])\s+\S")
NONE_LINE = re.compile(r"^\s*[-*+]\s+none\s*$|^\s*(?:[-*+]\s+)?none\s+[—–-]+\s*\S", re.I)
OUTCOME = re.compile(r"^(fixed\s+`?[0-9a-f]{7,40}`?(\W|$)|(decided|asked)\s*[—–:-]+\s*\S)", re.I)
DISPATCHED = re.compile(r"^\s*(?:[-*]\s+)?dispatched\s*:\s*(\S+)\s+([0-9a-f]{7,40})\b", re.I | re.M)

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
    try:
        t = datetime.fromisoformat(value.strip().replace("Z", "+00:00"))
    except ValueError:
        return None
    return t if t.tzinfo else t.replace(tzinfo=timezone.utc)


def nonempty(path):
    return os.path.isfile(path) and os.path.getsize(path) > 0


def read_text(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


def derived_areas(base):
    """-> (areas the diff base...HEAD reaches, None) or (None, why it could not be read)."""
    import fnmatch
    import subprocess
    try:
        top = subprocess.run(["git", "rev-parse", "--show-toplevel"], capture_output=True, text=True, check=True).stdout.strip()
        names = subprocess.run(["git", "diff", "--name-only", "%s...HEAD" % base], capture_output=True,
                               text=True, check=True).stdout.split()
    except (OSError, subprocess.CalledProcessError) as e:
        return None, "git diff %s...HEAD failed: %s" % (base, getattr(e, "stderr", "") or e)
    extra = {}
    flow = os.path.join(top, ".claude", "task-flow.json")
    if os.path.isfile(flow):
        try:
            extra = json.loads(read_text(flow)).get("areaPaths") or {}
        except ValueError:
            return None, "%s does not parse" % flow
    areas = set()
    for name in names:
        if TEST_PATH.search(name):
            continue
        for area, pattern in AREA_PATHS.items():
            if re.search(pattern, name.lower()):
                areas.add(area)
        for area, globs in extra.items():
            if area in REVIEWERS and any(fnmatch.fnmatch(name, g) for g in globs):
                areas.add(area)
    return areas, None


def review_sections(path, wrong):
    """-> {agent: {finding id: outcome or None}, …} from review.md; what breaks the shape goes to wrong."""
    sections, current, in_fence = {}, None, False
    lines = read_text(path).split("\n")
    for n, raw in enumerate(lines, 1):
        if raw.lstrip().startswith("```"):
            in_fence = not in_fence
            continue
        if in_fence:
            continue
        m = HEADING.match(raw)
        if m:
            if len(m.group(1)) == 1:
                current = None
            elif len(m.group(1)) == 2:
                current = re.split(r"\s+[—–(·]", m.group(2).strip(), maxsplit=1)[0].strip("`@* ").lower()
                sections.setdefault(current, {})
            continue
        f_m = FINDING.match(raw)
        if current is None:
            if f_m:
                wrong.append("review.md:%d %s is outside a `## <agent>` section" % (n, f_m.group(1)))
            continue
        if raw.lstrip().startswith("|"):
            cs = cells(raw)
            if f_m:
                status = cs[-1] if len(cs) >= 2 else ""
            elif all(re.fullmatch(r":?-{2,}:?", c) for c in cs if c):
                continue
            elif n < len(lines) and lines[n].lstrip().startswith("|") and \
                    all(re.fullmatch(r":?-{2,}:?", c) for c in cells(lines[n]) if c):
                continue
            else:
                wrong.append("review.md:%d a table row in `## %s` that is not a finding (F<n>)" % (n, current))
                continue
        elif NONE_LINE.match(raw):
            sections[current].setdefault("none", "none")
            continue
        elif f_m:
            parts = [p.strip() for p in re.split(r"\s+·(?:\s+|$)", raw.strip())]
            status = parts[-1] if len(parts) >= 2 else ""
        elif LIST_ITEM.match(raw):
            wrong.append("review.md:%d a list item in `## %s` that is neither a finding (F<n>) nor `- none`"
                         % (n, current))
            continue
        else:
            continue
        status = status.strip("`* ")
        sections[current][f_m.group(1)] = (n, status if OUTCOME.match(status) else None)
    return sections


def check_record(folder, diff_base=None):
    """-> (what is wrong, a summary). An empty list means the run record holds."""
    wrong = []
    if not os.path.isfile(os.path.join(folder, "run.json")):
        return ["no run.json — the routed command wrote no run record: the card was built outside it, or "
                "the installed command predates the record (/setup-project --refresh)"], {}
    try:
        run = json.loads(read_text(os.path.join(folder, "run.json")))
    except (ValueError, OSError) as e:
        return ["run.json does not parse: %s" % e], {}
    if not isinstance(run, dict):
        return ["run.json is not an object"], {}
    command = str(run.get("command") or "").strip().lstrip("/").lower()
    tier = str(run.get("tier") or "").strip().lower()
    if command not in TIERS:
        return ["run.json `command` is `%s`, not a routed build command (%s)" % (command, ", ".join(sorted(TIERS)))], {}
    if tier not in TIERS[command]:
        return ["run.json `tier` `%s` is not a tier of /%s (%s)" % (tier, command, ", ".join(TIERS[command]))], {}
    trivial = TIERS[command][tier]
    if not str(run.get("tier_reason") or "").strip():
        wrong.append("run.json has no `tier_reason`")
    # the latest dispatch: /task writes it to brief.md before each one, and the record must be that run's
    brief = os.path.join(folder, "brief.md")
    dispatches = DISPATCHED.findall(read_text(brief)) if os.path.isfile(brief) else []
    dispatched = None
    if not dispatches:
        wrong.append("brief.md has no `dispatched: <time> <head sha>` line — /task writes one before every dispatch")
    else:
        at, head = dispatches[-1]
        dispatched = when(at)
        got = run.get("dispatch") if isinstance(run.get("dispatch"), dict) else {}
        if got.get("at") != at or str(got.get("head") or "") != head:
            wrong.append("run.json `dispatch` (%s %s) is not the latest dispatch in brief.md (%s %s): this record "
                         "is an earlier build's" % (got.get("at"), got.get("head"), at, head))
    stages = {}
    for st in run.get("stages") or []:
        if isinstance(st, dict) and st.get("stage"):
            stages[str(st["stage"]).lower()] = st
    required = [s for s in STAGES if not (trivial and s in DESIGN_READ)]
    times = []
    for name in required:
        st = stages.get(name)
        if st is None:
            wrong.append("stage `%s` is missing (/%s %s requires it)" % (name, command, run.get("tier")))
            continue
        t = when(st.get("at"))
        if t is None:
            wrong.append("stage `%s` has no `at` time" % name)
            continue
        if dispatched and t < dispatched:
            wrong.append("stage `%s` (%s) is before the latest dispatch (%s): an earlier build's record"
                         % (name, st.get("at"), dispatches[-1][0]))
        if times and t < times[-1][1]:
            wrong.append("stage `%s` (%s) is before `%s` (%s): the stages run %s"
                         % (name, st.get("at"), times[-1][0], stages[times[-1][0]].get("at"), " → ".join(STAGES)))
        times.append((name, t))
    for name in ("review.md", "second-reader.md") + (() if trivial else ("design.md",)):
        if not nonempty(os.path.join(folder, name)):
            wrong.append("%s is missing or empty" % name)
    touches = run.get("touches")
    if not isinstance(touches, list):
        wrong.append("run.json has no `touches` list (the areas the diff reaches; [] when none)")
        touches = []
    touches = [str(t).lower() for t in touches]
    need = ([] if trivial else ["plan-critic"]) + ["code-reviewer", "test-reviewer"]
    for t in touches:
        if t not in REVIEWERS:
            wrong.append("`touches` names `%s`, not one of %s" % (t, ", ".join(sorted(REVIEWERS))))
        elif REVIEWERS[t] not in need:
            need.append(REVIEWERS[t])
    derived = None
    if diff_base:
        derived, why = derived_areas(diff_base)
        if why:
            wrong.append(why)
        for area in sorted((derived or set()) - set(touches)):
            wrong.append("the diff reaches `%s` (--diff=%s) and `touches` leaves it out, so %s never ran"
                         % (area, diff_base, REVIEWERS[area]))
    agents = {}
    for ag in run.get("agents") or []:
        if isinstance(ag, dict) and ag.get("agent"):
            agents[str(ag["agent"]).strip("@ ").lower()] = ag
    for name in need:
        ag = agents.get(name)
        if ag is None:
            wrong.append("reviewer `%s` did not run (no entry in `agents`)" % name)
            continue
        verdict = str(ag.get("verdict") or "").strip()
        if not verdict or verdict.upper().startswith("UNREVIEWED"):
            wrong.append("reviewer `%s` is UNREVIEWED: install its pack (/setup-project --include=<pack>)" % name)
        elif verdict != "review-%s.json" % name:
            wrong.append("reviewer `%s`: its verdict is `%s`, not `review-%s.json` in the record folder"
                         % (name, verdict, name))
        elif not nonempty(os.path.join(folder, verdict)):
            wrong.append("reviewer `%s`: %s is missing or empty" % (name, verdict))
        elif name not in read_text(os.path.join(folder, verdict)).lower():
            wrong.append("reviewer `%s`: %s does not name its agent" % (name, verdict))
    reader = agents.get("second-reader")
    if reader is None or str(reader.get("verdict") or "") != "second-reader.md":
        wrong.append("`agents` has no `second-reader` entry with verdict `second-reader.md`")
    findings, open_findings = 0, 0
    if nonempty(os.path.join(folder, "review.md")):
        sections = review_sections(os.path.join(folder, "review.md"), wrong)
        for name in need + ["second-reader"]:
            if name not in sections:
                wrong.append("review.md has no `## %s` section" % name)
            elif not sections[name]:
                wrong.append("review.md `## %s` lists no finding and does not say `- none`" % name)
        for name, rows in sections.items():
            for fid, value in rows.items():
                if fid == "none":
                    continue
                findings += 1
                if value[1] is None:
                    open_findings += 1
                    wrong.append("review.md:%d %s (%s) has no outcome: `fixed <sha>`, `decided — <reason>` "
                                 "or `asked — <where>`" % (value[0], fid, name))
        reader_path = os.path.join(folder, "second-reader.md")
        if nonempty(reader_path):
            text = read_text(reader_path)
            if not re.search(r"^\s*(?:[-*]\s+)?checked\s*:", text, re.M | re.I):
                wrong.append("second-reader.md has no `checked:` line — the reader did not finish")
            recorded = sections.get("second-reader", {})
            for line in text.split("\n"):
                f_m = FINDING.match(line)
                if f_m and f_m.group(1) not in recorded:
                    wrong.append("second-reader.md %s is not in review.md `## second-reader`" % f_m.group(1))
    return wrong, {"command": command, "tier": run.get("tier"), "trivial": trivial, "reviewers": need,
                   "derived_areas": sorted(derived) if derived is not None else None,
                   "findings": findings, "open_findings": open_findings}


FLAGS = ("--required", "--record-only", "--json")


def main(argv):
    args = [a for a in argv if not a.startswith("--")]
    flags = [a for a in argv if a.startswith("--")]
    diff_base = None
    for f in flags:
        if f.startswith("--diff="):
            diff_base = f.split("=", 1)[1]
        elif f not in FLAGS:
            print("requirements-check: unknown flag %s (known: %s, --diff=<base>)" % (f, ", ".join(FLAGS)),
                  file=sys.stderr)
            return 2
    as_json, required, record_only = "--json" in flags, "--required" in flags, "--record-only" in flags
    if len(args) != 1 or (diff_base is not None and not diff_base):
        print(__doc__.split("\n\n")[1], file=sys.stderr)
        return 2
    path = args[0]
    if not os.path.exists(path):
        print("requirements-check: %s does not exist" % path, file=sys.stderr)
        return 2
    is_folder = os.path.isdir(path)
    if not is_folder and (record_only or diff_base):
        print("requirements-check: --record-only and --diff read a record folder, not a file", file=sys.stderr)
        return 2
    lines, result = [], {}
    rc = 0
    if is_folder:
        wrong, record = check_record(path, diff_base)
        lines += ["RECORD %s" % w for w in wrong]
        if wrong:
            lines.append("run record: FAIL — %s: %d problem(s)" % (path, len(wrong)))
        else:
            lines.append("run record: PASS — /%s, tier %s, %d reviewer(s), %d finding(s), every one closed"
                         % (record["command"], record["tier"], len(record["reviewers"]), record["findings"]))
        result.update({"folder": path, "record": record, "record_wrong": wrong})
        rc = 1 if wrong else 0
    if not record_only:
        list_rc, list_lines, data = check_list(os.path.join(path, "requirements.md") if is_folder else path, required)
        lines += list_lines
        result["list"] = data
        rc = rc or list_rc
    if as_json:
        result["exit"] = rc
        print(json.dumps(result, ensure_ascii=False, indent=2))
    else:
        print("\n".join(lines))
    return rc


def check_list(path, required):
    """-> (exit code, the lines to print, the list as data)."""
    out = []
    if not os.path.exists(path):
        if required:
            return 1, ["requirements: FAIL — this card needs a requirement list and %s has none" % path], {"file": None}
        return 0, ["requirements: none (a small card: the brief's Steps are its list)"], {"file": None}
    rows, fence_at = read_rows(path)
    for r in rows:
        r["verdict"], r["why"] = judge(r.pop("status"))
    open_rows = [r for r in rows if r["verdict"] == "OPEN"]
    open_cells, cell_count, actions_wrong = read_actions(path, rows)
    later = [r for r in rows if r["verdict"] in ("QUESTION", "SKIPPED")]
    data = {"file": path, "rows": rows, "open": len(open_rows) + len(open_cells), "open_actions": open_cells,
            "not_in_this_round": [r["id"] for r in later]}
    for r in open_rows:
        out.append("OPEN %s (%s:%d): %s" % (r["id"], path, r["line"], r["why"]))
    for c in open_cells:
        out.append("OPEN %s × %s (%s:%d): %s" % (c["action"], c["kind"], path, c["line"], c["why"]))
    if later:
        out.append("Not in this round:")
        out += ["  %s — %s" % (r["id"], r["text"][:160]) for r in later]
    if fence_at:
        return 1, out + ["requirements: FAIL — the code fence opened at %s:%d is never closed" % (path, fence_at)], data
    if not rows:
        return 1, out + ["requirements: FAIL — %s has no numbered line (R1, R2, …)" % path], data
    if actions_wrong:
        return 1, out + ["requirements: FAIL — %s: %s" % (path, actions_wrong)], data
    counts = {}
    for r in rows:
        counts[r["verdict"]] = counts.get(r["verdict"], 0) + 1
    summary = " · ".join("%d %s" % (counts[k], k.lower()) for k in ("BUILT", "QUESTION", "SKIPPED", "OPEN")
                         if k in counts)
    if cell_count:
        summary += " · actions: %d cell(s), %d open" % (cell_count, len(open_cells))
    failed = bool(open_rows or open_cells)
    out.append("requirements: %s — %d line(s): %s" % ("FAIL" if failed else "PASS", len(rows), summary))
    return (1 if failed else 0), out, data


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
