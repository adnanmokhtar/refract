#!/usr/bin/env python3
"""requirements-check.py — a card closes against its run record and its requirement list, not the
build's own account.

Usage:  requirements-check.py <record-folder> [--required] [--record-only] [--json]
                              [--diff=<base> [--worktree=<card worktree>]]
        requirements-check.py <requirements.md> [--json]        (the list alone: a direct run)
        requirements-check.py --version                         (`requirements-check record <n>`)
Exit:   0  the run record holds and every numbered line is closed, or the folder has no
           requirements.md and --required was not given (a small card: its brief's Steps are its list)
        1  the run record fails (RUN RECORD below), a line or an Actions cell is open, the file has
           no numbered line, a list started from 2026-12-19 on has no Actions, a code fence is never
           closed, or --required was given and the folder has no requirements.md
        2  usage: an unknown flag, or the path does not exist
--json prints one object (record, list, exit) and nothing else. `--version` is how /task tells a
current copy from an older one, which dropped every flag it did not know and passed.

RUN RECORD. A record folder is a card's. The command `/task` routed the card to writes `run.json`,
`design.md`, `review.md` and one `review-<agent>.json` per reviewer into it, and `/task` adds the
second reader (`templates/snippets/card-run-record.md`), so a folder is always checked for them: a
card built outside its routed command cannot close. `--record-only` checks the record and not the
list, beside a project's own closure check. A path to a `requirements.md` file checks the list alone.
The record holds when:
  - run.json names a routed `command` and one of that command's own tiers (TIERS), a `tier_reason`,
    a `touches` list, and the `dispatch` that brief.md's last unfenced `dispatched: <ISO time> <sha>`
    line names — a record from an earlier build of the card is refused;
  - every stage is there with an `at` time no earlier than that dispatch, the first of each in the
    order design → design-review → build → tests → review → second-reader (a resumed run appends a
    later `review`). A trivial tier skips only the design read (design, design-review, design.md,
    plan-critic);
  - review.md, second-reader.md and (above trivial) design.md exist and are not empty;
  - every reviewer required is in `agents` (exact names) with its verdict at `review-<agent>.json`
    in the folder: JSON naming the agent, a `verdict`, and a `findings` list whose every `F<n>` id
    is in that agent's `## <agent>` section of review.md. Required: plan-critic above trivial,
    code-reviewer and test-reviewer always, and at EVERY tier the reviewer of each area in
    `touches` (REVIEWERS). `UNREVIEWED` fails like a missing reviewer;
  - review.md has a section for each of them and for `second-reader`; each list item or table row
    in a section is a finding (`- F<n> · … · <outcome>`, `1. F<n> …`, `| F<n> | … |`) or `- none`,
    no F-id repeats in a section, no line that starts with an F-id is anything else (a quote, a
    heading, a paragraph, bold), no code fence sits in a section, no finding sits outside one, and
    every finding ends in `fixed <sha>`, `decided — <reason>` or `asked — <where>`;
  - second-reader.md has a line for each check A1–A3, B1–B7, a `checked: … findings: <n>` line whose
    n is its F-line count, no fence, and every F<n> of it in `## second-reader`.
With --diff=<base> (and --worktree=<the card's worktree>, default the current directory), from
`git -C <worktree>`: base...HEAD must list a file and the worktree must be on brief.md's `branch:`;
the areas the paths reach (AREA_PATHS, plus `areaPaths` globs in .claude/task-flow.json) must all
be in `touches`; a `trivial` /fix-bug or /refactor changes one non-test file; a T0 /add-feature or
a leaf-local /enhance-ui reaches no schema, security or tenant path; every `fixed <sha>` is a
commit in base..HEAD; and no commit after the last `review` stage changes more than the task file.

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
# Any line whose first word, past quote, heading, emphasis and list marks, is an F-id: it must be a
# well-formed finding line (FINDING), or it is a finding hidden from the check.
F_LEAD = re.compile(r"^[\s>#*_`|]*(?:[-+]\s+|\d+[.)]\s+)?[*_`]*(F-?\d+)\b")
LIST_ITEM = re.compile(r"^\s*(?:[-*+]|\d+[.)])\s+\S")
NONE_LINE = re.compile(r"^\s*[-*+]\s+none\s*$|^\s*(?:[-*+]\s+)?none\s+[—–-]+\s*\S", re.I)
OUTCOME = re.compile(r"^(fixed\s+`?([0-9a-f]{7,40})`?(\W|$)|(decided|asked)\s*[—–:-]+\s*\S)", re.I)
DISPATCHED = re.compile(r"^\s*(?:[-*]\s+)?dispatched\s*:\s*(\S+)\s+([0-9a-f]{7,40})\b", re.I)
BRANCH = re.compile(r"^\s*(?:[-*]\s+)?branch\s*:\s*`?([^\s`]+)`?\s*$", re.I)
CHECKS = ("A1", "A2", "A3", "B1", "B2", "B3", "B4", "B5", "B6", "B7")
RECORD_CHECK_VERSION = 3  # `--version` prints it; /task refuses a copy older than the record it checks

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


def unfenced(text):
    """-> [(line no, line, opens_or_closes_a_fence, inside_a_fence)] for every line of text."""
    out, inside = [], False
    for n, raw in enumerate(text.split("\n"), 1):
        if raw.lstrip().startswith("```"):
            out.append((n, raw, True, inside))
            inside = not inside
            continue
        out.append((n, raw, False, inside))
    return out


def last_match(text, pattern):
    """-> the last match of pattern on a line outside a code fence, or None."""
    found = None
    for _, raw, fence, inside in unfenced(text):
        m = None if fence or inside else pattern.match(raw)
        found = m or found
    return found


class Git:
    """git -C <worktree>; every call returns (lines, None) or (None, what went wrong)."""
    def __init__(self, where):
        self.where = where

    def __call__(self, *args):
        import subprocess
        try:
            res = subprocess.run(["git", "-C", self.where] + list(args), capture_output=True, text=True, check=True)
        except (OSError, subprocess.CalledProcessError) as e:
            return None, "git -C %s %s failed: %s" % (self.where, " ".join(args), (getattr(e, "stderr", "") or str(e)).strip())
        return res.stdout.splitlines(), None


def diff_facts(git, base, brief_text):
    """-> (facts, wrong): the changed paths, the areas they reach, the commits with their time and
    files, and that the worktree is the card's branch with something on it."""
    import fnmatch
    wrong = []
    names, why = git("diff", "--name-only", "%s...HEAD" % base)
    if why:
        return None, [why]
    names = [n for n in names if n.strip()]
    if not names:
        wrong.append("git diff %s...HEAD in %s lists no file — run the check in the card's worktree "
                     "(--worktree=<path>), where the card's commits are" % (base, git.where))
    head, why = git("rev-parse", "--abbrev-ref", "HEAD")
    if why:
        return None, [why]
    card = last_match(brief_text, BRANCH)
    if not card:
        wrong.append("brief.md has no `branch:` line — /task writes the card's branch there")
    elif head and head[0] != card.group(1):
        wrong.append("the worktree is on `%s`, brief.md's card branch is `%s` — --worktree names the wrong checkout"
                     % (head[0], card.group(1)))
    top, why = git("rev-parse", "--show-toplevel")
    extra, task_glob = {}, "ai/tasks/*.md"
    flow = os.path.join(top[0], ".claude", "task-flow.json") if top else ""
    if flow and os.path.isfile(flow):
        try:
            cfg = json.loads(read_text(flow))
        except ValueError:
            return None, ["%s does not parse" % flow]
        extra = cfg.get("areaPaths") or {}
        task_glob = str(cfg.get("taskFile") or task_glob).replace("<key>", "*")
    areas, code = set(), []
    for name in names:
        if TEST_PATH.search(name):
            continue
        code.append(name)
        for area, pattern in AREA_PATHS.items():
            if re.search(pattern, name.lower()):
                areas.add(area)
        for area, globs in extra.items():
            if area in REVIEWERS and any(fnmatch.fnmatch(name, g) for g in globs):
                areas.add(area)
    log, why = git("log", "--format=@%H\t%cI", "--name-only", "%s..HEAD" % base)
    if why:
        return None, [why]
    commits = []
    for line in log:
        if line.startswith("@"):
            sha, at = line[1:].split("\t", 1)
            commits.append({"sha": sha, "at": when(at), "files": []})
        elif line.strip() and commits:
            commits[-1]["files"].append(line.strip())
    facts = {"names": names, "code": code, "areas": areas, "commits": commits,
             "shas": [c["sha"] for c in commits], "task_glob": task_glob}
    return facts, wrong


def read_verdict(folder, name, wrong):
    """-> the F-ids review-<name>.json reports, or None when the file is not a verdict of `name`."""
    path = os.path.join(folder, "review-%s.json" % name)
    try:
        data = json.loads(read_text(path))
    except (ValueError, OSError) as e:
        wrong.append("reviewer `%s`: review-%s.json is not JSON: %s" % (name, name, e))
        return None
    if not isinstance(data, dict) or data.get("agent") != name:
        wrong.append("reviewer `%s`: review-%s.json does not say `\"agent\": \"%s\"`" % (name, name, name))
        return None
    if not str(data.get("verdict") or "").strip():
        wrong.append("reviewer `%s`: review-%s.json has no `verdict`" % (name, name))
    found = data.get("findings")
    if not isinstance(found, list):
        wrong.append("reviewer `%s`: review-%s.json has no `findings` list (`[]` when none)" % (name, name))
        return None
    ids = []
    for f in found:
        raw = f.get("id") if isinstance(f, dict) else f
        m = re.fullmatch(r"F-?(\d+)", str(raw or ""))
        if not m:
            wrong.append("reviewer `%s`: review-%s.json has a finding with no `F<n>` id (%r)" % (name, name, raw))
            continue
        ids.append("F%d" % int(m.group(1)))
    return ids


def review_sections(path, wrong):
    """-> {agent: {finding id: (line no, outcome or None)}, …} from review.md; what breaks its shape goes to wrong."""
    sections, current = {}, None
    rows = unfenced(read_text(path))
    for i, (n, raw, fence, inside) in enumerate(rows):
        if fence:
            if current is not None and not inside:
                wrong.append("review.md:%d a code fence inside `## %s` — a finding there is hidden from the check"
                             % (n, current))
            continue
        if inside:
            continue
        f_lead, f_m = F_LEAD.match(raw), FINDING.match(raw)
        if f_lead and not f_m:
            wrong.append("review.md:%d `%s` is not a well-formed finding line (`- F<n> · … · <outcome>`)"
                         % (n, f_lead.group(1)))
            continue
        m = HEADING.match(raw)
        if m:
            if len(m.group(1)) == 1:
                current = None
            elif len(m.group(1)) == 2:
                current = re.split(r"\s+[—–(·]", m.group(2).strip(), maxsplit=1)[0].strip("`@* ")
                sections.setdefault(current, {})
            continue
        if current is None:
            if f_m:
                wrong.append("review.md:%d %s is outside a `## <agent>` section" % (n, f_m.group(1)))
            continue
        if raw.lstrip().startswith("|"):
            cs = cells(raw)
            nxt = rows[i + 1][1] if i + 1 < len(rows) else ""
            if f_m:
                status = cs[-1] if len(cs) >= 2 else ""
            elif all(re.fullmatch(r":?-{2,}:?", c) for c in cs if c):
                continue
            elif nxt.lstrip().startswith("|") and all(re.fullmatch(r":?-{2,}:?", c) for c in cells(nxt) if c):
                continue
            else:
                wrong.append("review.md:%d a table row in `## %s` that is not a finding (F<n>)" % (n, current))
                continue
        elif NONE_LINE.match(raw):
            sections[current].setdefault("none", (n, "none"))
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
        fid, status = f_m.group(1), status.strip("`* ")
        if fid in sections[current]:
            wrong.append("review.md:%d %s appears twice in `## %s`" % (n, fid, current))
            continue
        sections[current][fid] = (n, status if OUTCOME.match(status) else None)
    return sections


def check_reader(folder, recorded, wrong):
    """second-reader.md: finished, one line per check, its count true, every finding in review.md."""
    text = read_text(os.path.join(folder, "second-reader.md"))
    ids, seen, checked = [], set(), None
    for n, raw, fence, inside in unfenced(text):
        if fence and not inside:
            wrong.append("second-reader.md:%d a code fence — its findings are written as lines, never in a block" % n)
        if fence or inside:
            continue
        f_lead, f_m = F_LEAD.match(raw), FINDING.match(raw)
        if f_lead and not (f_m and LIST_ITEM.match(raw)):
            wrong.append("second-reader.md:%d `%s` is not a well-formed finding line (`- F<n> · …`)" % (n, f_lead.group(1)))
            continue
        if f_m:
            ids.append(f_m.group(1))
        if LIST_ITEM.match(raw):
            seen.update(c for c in CHECKS if re.search(r"(?:^|[\s·(])%s\b" % c, raw))
        m = re.match(r"^\s*(?:[-*]\s+)?checked\s*:(.*)$", raw, re.I)
        if m:
            checked = m.group(1)
    if checked is None:
        wrong.append("second-reader.md has no `checked:` line — the reader did not finish")
    else:
        count = re.search(r"findings\s*:\s*(\d+)", checked)
        if not count or int(count.group(1)) != len(ids):
            wrong.append("second-reader.md says `findings: %s` and lists %d F-line(s)"
                         % (count.group(1) if count else "?", len(ids)))
    for c in CHECKS:
        if c not in seen:
            wrong.append("second-reader.md has no line for check %s (a finding citing it, or `- %s · none — …`)" % (c, c))
    for fid in ids:
        if fid not in recorded:
            wrong.append("second-reader.md %s is not in review.md `## second-reader`" % fid)


def check_record(folder, diff_base=None, worktree=None):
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
    command = str(run.get("command") or "").strip().lstrip("/")
    tier = str(run.get("tier") or "").strip()
    if command not in TIERS:
        return ["run.json `command` is `%s`, not a routed build command (%s)" % (command, ", ".join(sorted(TIERS)))], {}
    if tier.lower() not in TIERS[command]:
        return ["run.json `tier` `%s` is not a tier of /%s (%s)" % (tier, command, ", ".join(TIERS[command]))], {}
    tier = tier.lower()
    trivial = TIERS[command][tier]
    if not str(run.get("tier_reason") or "").strip():
        wrong.append("run.json has no `tier_reason`")
    # the latest dispatch: /task writes it to brief.md before each one, and the record must be that run's
    brief = os.path.join(folder, "brief.md")
    brief_text = read_text(brief) if os.path.isfile(brief) else ""
    last = last_match(brief_text, DISPATCHED)
    dispatched = None
    if not last:
        wrong.append("brief.md has no `dispatched: <time> <head sha>` line — /task writes one before every dispatch")
    else:
        at, head = last.group(1), last.group(2)
        dispatched = when(at)
        if dispatched is None:
            wrong.append("brief.md's last `dispatched:` time `%s` is not an ISO-8601 time" % at)
        got = run.get("dispatch") if isinstance(run.get("dispatch"), dict) else {}
        if got.get("at") != at or str(got.get("head") or "") != head:
            wrong.append("run.json `dispatch` (%s %s) is not the latest dispatch in brief.md (%s %s): this record "
                         "is an earlier build's" % (got.get("at"), got.get("head"), at, head))
    first, reviews = {}, []
    for st in run.get("stages") or []:
        if not (isinstance(st, dict) and st.get("stage")):
            continue
        name, t = str(st["stage"]), when(st.get("at"))
        if name not in STAGES:
            wrong.append("stage `%s` is not one of %s" % (name, ", ".join(STAGES)))
            continue
        if t is None:
            wrong.append("stage `%s` has no `at` time" % name)
            continue
        if dispatched and t < dispatched:
            wrong.append("stage `%s` (%s) is before the latest dispatch (%s): an earlier build's record"
                         % (name, st.get("at"), last.group(1)))
        first.setdefault(name, (t, st.get("at")))
        if name == "review":
            reviews.append(t)
    previous = None
    for name in STAGES:
        if trivial and name in DESIGN_READ:
            continue
        if name not in first:
            wrong.append("stage `%s` is missing (/%s %s requires it)" % (name, command, run.get("tier")))
            continue
        if previous and first[name][0] < first[previous][0]:
            wrong.append("stage `%s` (%s) is before `%s` (%s): the stages run %s"
                         % (name, first[name][1], previous, first[previous][1], " → ".join(STAGES)))
        previous = name
    for name in ("review.md", "second-reader.md") + (() if trivial else ("design.md",)):
        if not nonempty(os.path.join(folder, name)):
            wrong.append("%s is missing or empty" % name)
    touches = run.get("touches")
    if not isinstance(touches, list):
        wrong.append("run.json has no `touches` list (the areas the diff reaches; [] when none)")
        touches = []
    touches = [str(t) for t in touches]
    need = ([] if trivial else ["plan-critic"]) + ["code-reviewer", "test-reviewer"]
    for t in touches:
        if t not in REVIEWERS:
            wrong.append("`touches` names `%s`, not one of %s" % (t, ", ".join(sorted(REVIEWERS))))
        elif REVIEWERS[t] not in need:
            need.append(REVIEWERS[t])
    facts = None
    if diff_base:
        facts, more = diff_facts(Git(worktree or "."), diff_base, brief_text)
        wrong += more
    if facts:
        for area in sorted(facts["areas"] - set(touches)):
            wrong.append("the diff reaches `%s` (--diff=%s) and `touches` leaves it out, so %s never ran"
                         % (area, diff_base, REVIEWERS[area]))
        if trivial and command in ("fix-bug", "refactor") and len(facts["code"]) > 1:
            wrong.append("/%s `trivial` changes %d non-test files (%s): trivial is one site — promote the tier"
                         % (command, len(facts["code"]), ", ".join(facts["code"][:5])))
        risky = facts["areas"] & {"schema", "security", "tenant"}
        if trivial and command in ("add-feature", "enhance-ui") and risky:
            wrong.append("/%s `%s` reaches %s: a trivial tier never touches schema, security or tenant data"
                         % (command, run.get("tier"), ", ".join(sorted(risky))))
        import fnmatch
        if reviews:
            for c in facts["commits"]:
                if c["at"] and c["at"] > max(reviews) and \
                        any(not fnmatch.fnmatch(f, facts["task_glob"]) for f in c["files"]):
                    wrong.append("commit %s (%s) came after the last `review` stage: the command that made it "
                                 "re-runs its review on it and appends a later `review` stage" % (c["sha"][:8], c["at"]))
    agents = {}
    for ag in run.get("agents") or []:
        if isinstance(ag, dict) and ag.get("agent"):
            agents[str(ag["agent"]).strip().lstrip("@")] = ag
    reported = {}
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
        else:
            ids = read_verdict(folder, name, wrong)
            if ids is not None:
                reported[name] = ids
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
        for name, ids in reported.items():
            for fid in ids:
                if fid not in sections.get(name, {}):
                    wrong.append("review-%s.json reports %s and review.md `## %s` does not list it" % (name, fid, name))
        for name, rows in sections.items():
            for fid, (n, outcome) in rows.items():
                if fid == "none":
                    continue
                findings += 1
                if outcome is None:
                    open_findings += 1
                    wrong.append("review.md:%d %s (%s) has no outcome: `fixed <sha>`, `decided — <reason>` "
                                 "or `asked — <where>`" % (n, fid, name))
                elif facts and outcome.lower().startswith("fixed"):
                    sha = OUTCOME.match(outcome).group(2)
                    if not any(full.startswith(sha) for full in facts["shas"]):
                        wrong.append("review.md:%d %s (%s) is `fixed %s`, which is not a commit in %s..HEAD"
                                     % (n, fid, name, sha, diff_base))
        if nonempty(os.path.join(folder, "second-reader.md")):
            check_reader(folder, sections.get("second-reader", {}), wrong)
    return wrong, {"command": command, "tier": run.get("tier"), "trivial": trivial, "reviewers": need,
                   "derived_areas": sorted(facts["areas"]) if facts else None,
                   "findings": findings, "open_findings": open_findings}


FLAGS = ("--required", "--record-only", "--json")


def main(argv):
    if argv == ["--version"]:
        print("requirements-check record %d" % RECORD_CHECK_VERSION)
        return 0
    args = [a for a in argv if not a.startswith("--")]
    flags = [a for a in argv if a.startswith("--")]
    diff_base, worktree = None, None
    for f in flags:
        if f.startswith("--diff="):
            diff_base = f.split("=", 1)[1]
        elif f.startswith("--worktree="):
            worktree = f.split("=", 1)[1]
        elif f not in FLAGS:
            print("requirements-check: unknown flag %s (known: %s, --diff=<base>, --worktree=<path>, --version)"
                  % (f, ", ".join(FLAGS)), file=sys.stderr)
            return 2
    as_json, required, record_only = "--json" in flags, "--required" in flags, "--record-only" in flags
    if len(args) != 1 or (diff_base is not None and not diff_base) or (worktree is not None and not worktree) \
            or (worktree and not diff_base):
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
        wrong, record = check_record(path, diff_base, worktree)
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
