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
             "schema": "schema-reviewer", "security": "security-auditor", "money": "domain-model-auditor"}
# The areas a changed path reaches, read from the path alone. Generic on purpose: a project lists its
# own as globs under `areaPaths` in .claude/task-flow.json. `tenant` has a default (repositories, queries,
# entities) a project switches off with `"tenant": []` when it holds one tenant's data.
AREA_PATHS = {
    "api": r"(^|/)(controllers?|routes?|handlers?|endpoints?|resolvers?)/|\.(controller|route|routes|handler|dto|resolver)\.[a-z]+$",
    "schema": r"(^|/)(migrations?|entities|schema)/|\.(entity|orm-entity)\.[a-z]+$|\.sql$|schema\.prisma$",
    "ui": r"(^|/)(components?|pages?|screens?|views?|layouts?|styles?)/|\.(tsx|jsx|vue|svelte|css|scss|sass|less)$",
    "a11y": r"\.(tsx|jsx|vue|svelte|html)$",
    "i18n": r"(^|/)(i18n|locales?|lang|translations?)/|\.(po|xlf|arb)$",
    "security": r"(^|/)(auth|authn|authz|permissions?|guards?|security|crypto|policies)/|(^|/)[\w.-]*(auth|permission|guard|policy|crypto|secret)[\w.-]*\.[a-z]+$",
    "money": r"(^|/)[\w./-]*(wallet|payment|payout|refund|invoice|billing|balance|ledger|settlement|price|pricing|money|commission)[\w.-]*$",
}
TENANT_DEFAULT = r"(^|/)(repositor(y|ies)|queries|entities)/|\.(repository|queries|query|entity|orm-entity)\.[a-z]+$"
# A trivial T0 change is documentation or configuration that does not run.
DOC_PATH = re.compile(r"\.(md|mdx|txt|rst|adoc)$|(^|/)docs?/|(^|/)(README|CHANGELOG|LICENSE|CONTRIBUTING)[^/]*$|"
                      r"(^|/)\.(editorconfig|gitattributes|gitignore|prettierrc[\w.]*)$", re.I)
TEST_PATH = re.compile(r"(^|/)(tests?|__tests__|e2e)/|\.(test|spec|e2e-spec)\.[a-z]+$", re.I)
FINDING = re.compile(r"^\s*(?:[-*+]\s+|\d+[.)]\s+|\|\s*)(?:\*\*)?(F\d+)(?:\*\*)?(?=[\s:·.|—-]|$)")
# Any line whose first word, past quote, heading, emphasis and list marks, is an F-id: it must be a
# well-formed finding line (FINDING), or it is a finding hidden from the check.
F_LEAD = re.compile(r"^[\s>#*_`|]*(?:[-+]\s+|\d+[.)]\s+)?[*_`]*(F-?\d+)\b")
F_ANY = re.compile(r"\bF-?\d+\b")
LIST_ITEM = re.compile(r"^\s*(?:[-*+]|\d+[.)])\s+\S")
NONE_LINE = re.compile(r"^\s*[-*+]\s+none\s*$|^\s*(?:[-*+]\s+)?none\s+[—–-]+\s*\S", re.I)
OUTCOME = re.compile(r"^(fixed\s+`?([0-9a-f]{7,40})`?(\W|$)|(decided|asked)\s*[—–:-]+\s*\S)", re.I)
DISPATCHED = re.compile(r"^\s*(?:[-*]\s+)?dispatched\s*:\s*(\S+)\s+([0-9a-f]{7,40})\b", re.I)
BRANCH = re.compile(r"^\s*(?:[-*]\s+)?branch\s*:\s*`?([^\s`]+)`?\s*$", re.I)
RUN_ID = re.compile(r"^[0-9]{8}-[a-z0-9][a-z0-9-]{0,60}-[0-9a-f]{4}$")
CHECKS = ("A1", "A2", "A3", "B1", "B2", "B3", "B4", "B5", "B6", "B7")
READER_LENS = "second-reader"
RECORD_CHECK_VERSION = 4  # `--version` prints it; /task refuses a copy older than the record it checks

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
            res = subprocess.run(["git", "-C", self.where, "-c", "core.quotepath=false"] + list(args),
                                 capture_output=True, text=True, check=True, stdin=subprocess.DEVNULL)
        except (OSError, subprocess.CalledProcessError) as e:
            return None, "git -C %s %s failed: %s" % (self.where, " ".join(args), (getattr(e, "stderr", "") or str(e)).strip())
        return res.stdout.splitlines(), None

    def sha(self, ref):
        out, why = self("rev-parse", "--verify", "-q", "%s^{commit}" % ref)
        return out[0] if out else None

    def ancestor(self, a, b):
        """a is b, or an ancestor of b."""
        import subprocess
        return subprocess.run(["git", "-C", self.where, "merge-base", "--is-ancestor", a, b],
                              capture_output=True, stdin=subprocess.DEVNULL).returncode == 0

    def commits(self, rng):
        """-> [(sha, [files])] in rng, merges listed against their first parent."""
        out, why = self("log", "-m", "--first-parent", "--format=@%H", "--name-only", rng)
        if why:
            return None, why
        found = []
        for line in out:
            if line.startswith("@"):
                found.append((line[1:], []))
            elif line.strip() and found:
                found[-1][1].append(line.strip())
        return found, None


def load_records_module(worktree):
    """The project's refract_records.py: the stamp persist-review.sh writes is read with its own code."""
    import importlib.util
    sys.dont_write_bytecode = True      # a __pycache__ in the worktree would read as a change no reviewer judged
    for where in (os.path.join(worktree, ".claude", "scripts"), os.path.dirname(os.path.abspath(__file__))):
        path = os.path.join(where, "refract_records.py")
        if os.path.isfile(path):
            spec = importlib.util.spec_from_file_location("refract_records", path)
            mod = importlib.util.module_from_spec(spec)
            spec.loader.exec_module(mod)
            return mod
    return None


def project_config(worktree):
    path = os.path.join(worktree, ".claude", "task-flow.json")
    if not os.path.isfile(path):
        return {}, None
    try:
        return json.loads(read_text(path)), None
    except ValueError:
        return None, "%s does not parse" % path


def branch_from(git, cfg):
    """-> the ref cards are cut from: task-flow.json git.branchFrom, else the first of origin/main, main, master."""
    want = ((cfg.get("git") or {}).get("branchFrom")) if cfg else None
    for ref in ([want] if want else []) + ["origin/main", "main", "master"]:
        if git.sha(ref):
            return ref
    return None


def areas_of(names, cfg):
    import fnmatch
    extra = (cfg or {}).get("areaPaths") or {}
    areas, code = set(), []
    for name in names:
        if TEST_PATH.search(name):
            continue
        code.append(name)
        low = name.lower()
        for area, pattern in AREA_PATHS.items():
            if re.search(pattern, low):
                areas.add(area)
        if "tenant" not in extra and re.search(TENANT_DEFAULT, low):
            areas.add("tenant")
        for area, globs in extra.items():
            if area in REVIEWERS and any(fnmatch.fnmatch(name, g) for g in globs or []):
                areas.add(area)
    return areas, code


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


def reader_lines(folder, wrong):
    """second-reader.md: finished, one check per line, its count true. -> the F-ids it lists."""
    text = read_text(os.path.join(folder, "second-reader.md"))
    ids, seen, checked = [], set(), None
    for n, raw, fence, inside in unfenced(text):
        if fence and not inside:
            wrong.append("second-reader.md:%d a code fence — its findings are written as lines, never in a block" % n)
        if fence or inside:
            continue
        m = re.match(r"^\s*(?:[-*]\s+)?checked\s*:(.*)$", raw, re.I)
        if m:
            checked = m.group(1)
            continue
        f_m = FINDING.match(raw)
        if F_ANY.search(raw) and not (f_m and LIST_ITEM.match(raw)):
            wrong.append("second-reader.md:%d `%s` is a finding not written as `- F<n> · …`"
                         % (n, F_ANY.search(raw).group(0)))
            continue
        if f_m:
            ids.append(f_m.group(1))
        if LIST_ITEM.match(raw):
            named = [c for c in CHECKS if re.search(r"(?:^|[\s·(])%s\b" % c, raw)]
            if len(named) > 1:
                wrong.append("second-reader.md:%d names %d checks (%s) — one check per line" % (n, len(named), " ".join(named)))
            seen.update(named)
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
    if len(ids) != len(set(ids)):
        wrong.append("second-reader.md repeats an F-id")
    return ids


def stamped_reviews(rr, git, worktree, run_id, agent, lens_is_reader, task_glob, need_fresh, wrong):
    """-> [(record name, stamped record)] for `agent`: the files persist-review.sh wrote for it in
    ai/runs/<run_id>/reviews/, each signed by that agent and (need_fresh) judging today's change."""
    import fnmatch
    import glob
    found = []
    if rr is None or not run_id:
        return found
    folder = os.path.join(worktree, "ai", "runs", run_id, "reviews")
    for path in sorted(glob.glob(os.path.join(folder, "*.json"))):
        try:
            rec = json.loads(read_text(path))
        except (ValueError, OSError):
            continue
        signer = rec.get("signer") or {}
        if rr.agent_base(signer.get("agent_type")) != agent and not (lens_is_reader and rec.get("lens") == READER_LENS):
            continue
        if (rec.get("lens") == READER_LENS) != lens_is_reader:
            continue
        name = os.path.basename(path)
        where = "ai/runs/%s/reviews/%s" % (run_id, name)
        if rec.get("schema") != "refract/findings/v1" or rec.get("run_id") != run_id:
            wrong.append("%s is not a refract/findings/v1 record of run %s" % (where, run_id))
            continue
        if signer.get("stamped_by") != "persist-review.sh" or not signer.get("agent_id"):
            wrong.append("%s carries no stamp of persist-review.sh with the reviewer's agent_id — not the "
                         "reviewer's own output" % where)
            continue
        if rr.agent_base(signer.get("agent_type")) in [rr.agent_base(a) for a in rec.get("authors") or []]:
            wrong.append("%s: its signer `%s` edited a path it judged — a reviewer that edits is a builder"
                         % (where, signer.get("agent_type")))
            continue
        if need_fresh:
            fresh, diffs = rr.freshness(worktree, rec)
            diffs = [d for d in diffs if not fnmatch.fnmatch(d.rsplit(": ", 1)[-1], task_glob)]
            if not fresh and diffs:
                wrong.append("%s judged another change than this one (%s) — STALE: the review runs again"
                             % (where, "; ".join(diffs[:3])))
                continue
        found.append((name, rec))
    return found


def finding_ids(where, rec, wrong):
    ids, sev = [], {}
    for f in rec.get("findings") or []:
        m = re.fullmatch(r"F-?(\d+)", str((f or {}).get("id") if isinstance(f, dict) else f))
        if not m:
            wrong.append("%s has a finding with no `F<n>` id" % where)
            continue
        fid = "F%d" % int(m.group(1))
        if fid in ids:
            wrong.append("%s repeats %s" % (where, fid))
        ids.append(fid)
        sev[fid] = (f or {}).get("severity") if isinstance(f, dict) else None
    return ids, sev


def check_record(folder, base, worktree):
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
    trivial = TIERS[command][tier.lower()]
    run_id = str(run.get("run_id") or "")
    if not str(run.get("tier_reason") or "").strip():
        wrong.append("run.json has no `tier_reason`")
    if not RUN_ID.match(run_id):
        wrong.append("run.json has no `run_id` (<YYYYMMDD>-<slug>-<4hex>): the reviewers persist their stamped "
                     "output under ai/runs/<run_id>/reviews/")
        run_id = ""
    git = Git(worktree)
    cfg, why = project_config(worktree)
    if why:
        return wrong + [why], {}
    rr = load_records_module(worktree)
    if rr is None:
        wrong.append("refract_records.py is not installed (.claude/scripts/) — the reviewers' stamps cannot be "
                     "read: /setup-project --refresh")
    # the card's worktree, the card's branch, the card's base
    head = git.sha("HEAD")
    if not head:
        return wrong + ["%s is not a git worktree with a HEAD" % worktree], {}
    brief_text = read_text(os.path.join(folder, "brief.md")) if os.path.isfile(os.path.join(folder, "brief.md")) else ""
    card_branch = last_match(brief_text, BRANCH)
    on, _ = git("rev-parse", "--abbrev-ref", "HEAD")
    if not card_branch:
        wrong.append("brief.md has no `branch:` line — /task writes the card's branch there")
    elif on and on[0] != card_branch.group(1):
        wrong.append("the worktree is on `%s`, brief.md's card branch is `%s` — --worktree names the wrong checkout"
                     % (on[0], card_branch.group(1)))
    source = branch_from(git, cfg)
    fork = None
    if not source:
        wrong.append("no branchFrom ref (task-flow.json git.branchFrom, origin/main, main) exists in %s" % worktree)
    else:
        mb, _ = git("merge-base", "HEAD", source)
        fork = mb[0] if mb else None
        if git.sha(base) != fork:
            wrong.append("--diff=%s is not the card's base: the merge-base of HEAD and %s is %s"
                         % (base, source, (fork or "?")[:12]))
    names, why = git("diff", "--name-only", "%s...HEAD" % (fork or base))
    names = [n for n in (names or []) if n.strip()]
    if why:
        wrong.append(why)
    elif not names:
        wrong.append("the card's diff (%s...HEAD) lists no file — run the check in the card's worktree" % (fork or base)[:12])
    task_glob = str((cfg or {}).get("taskFile") or "ai/tasks/*.md").replace("<key>", "*")
    import fnmatch

    def product(files):
        return [f for f in files if not fnmatch.fnmatch(f, task_glob)]
    # the dispatch, in brief.md and in git
    last = last_match(brief_text, DISPATCHED)
    dispatched, d_head = None, None
    if not last:
        wrong.append("brief.md has no `dispatched: <time> <head sha>` line — /task writes one before every dispatch")
    else:
        at, d_sha = last.group(1), last.group(2)
        dispatched = when(at)
        if dispatched is None:
            wrong.append("brief.md's last `dispatched:` time `%s` is not an ISO-8601 time" % at)
        got = run.get("dispatch") if isinstance(run.get("dispatch"), dict) else {}
        if got.get("at") != at or str(got.get("head") or "") != d_sha:
            wrong.append("run.json `dispatch` (%s %s) is not the latest dispatch in brief.md (%s %s): this record "
                         "is an earlier build's" % (got.get("at"), got.get("head"), at, d_sha))
        d_head = git.sha(d_sha)
        if not d_head:
            wrong.append("the dispatch head %s is no commit of %s" % (d_sha, worktree))
        elif not git.ancestor(d_head, head):
            wrong.append("the dispatch head %s is not an ancestor of HEAD" % d_sha)
        elif fork and not os.path.isdir(os.path.join(folder, "runs")) and d_head != fork:
            wrong.append("the first build's dispatch head %s is not the fork point %s: the card had commits before "
                         "it was dispatched" % (d_sha, fork[:12]))
        elif fork and not git.ancestor(fork, d_head):
            wrong.append("the dispatch head %s is not on the card's branch" % d_sha)
    # the stages: time, head, order
    import datetime
    now = datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(minutes=5)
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
        if t > now:
            wrong.append("stage `%s` is timed %s, later than now" % (name, st.get("at")))
        if dispatched and t < dispatched:
            wrong.append("stage `%s` (%s) is before the latest dispatch (%s): an earlier build's record"
                         % (name, st.get("at"), last.group(1)))
        s_head = git.sha(str(st.get("head") or "")) if st.get("head") else None
        if not s_head:
            wrong.append("stage `%s` (%s) names no `head` commit of the worktree — the HEAD when it ended"
                         % (name, st.get("at")))
        elif not git.ancestor(s_head, head) or (d_head and not git.ancestor(d_head, s_head)):
            wrong.append("stage `%s` head %s is not between the dispatch and HEAD" % (name, str(st.get("head"))[:12]))
            s_head = None
        first.setdefault(name, (t, st.get("at"), s_head))
        if name == "review" and s_head:
            reviews.append(s_head)
    previous = None
    for name in STAGES:
        if trivial and name in DESIGN_READ:
            continue
        if name not in first:
            wrong.append("stage `%s` is missing (/%s %s requires it)" % (name, command, run.get("tier")))
            continue
        if previous:
            if first[name][0] < first[previous][0]:
                wrong.append("stage `%s` (%s) is before `%s` (%s): the stages run %s"
                             % (name, first[name][1], previous, first[previous][1], " → ".join(STAGES)))
            elif first[name][2] and first[previous][2] and not git.ancestor(first[previous][2], first[name][2]):
                wrong.append("stage `%s` head is not after `%s` head" % (name, previous))
        previous = name
    if not trivial and d_head and first.get("design-review", (0, 0, None))[2]:
        early, why = git.commits("%s..%s" % (d_head, first["design-review"][2]))
        for sha, files in early or []:
            if product(files):
                wrong.append("commit %s changes %s before the design was read (design-review head) — code waits for "
                             "plan-critic" % (sha[:8], ", ".join(product(files)[:3])))
    if reviews:
        latest = reviews[0]
        for r_head in reviews[1:]:
            if git.ancestor(latest, r_head):
                latest = r_head
        after, why = git.commits("%s..HEAD" % latest)
        for sha, files in after or []:
            if product(files):
                wrong.append("commit %s changes %s after the last `review` stage (head %s): the command that made it "
                             "re-runs its review and appends a later `review` stage"
                             % (sha[:8], ", ".join(product(files)[:3]), latest[:8]))
    for name in ("review.md", "second-reader.md") + (() if trivial else ("design.md",)):
        if not nonempty(os.path.join(folder, name)):
            wrong.append("%s is missing or empty" % name)
    # the areas the paths reach, and what the tier allows
    touches = run.get("touches")
    if not isinstance(touches, list):
        wrong.append("run.json has no `touches` list (the areas the diff reaches; [] when none)")
        touches = []
    touches = [str(t) for t in touches]
    areas, code = areas_of(names, cfg)
    for area in sorted(areas - set(touches)):
        wrong.append("the diff reaches `%s` and `touches` leaves it out, so %s never ran" % (area, REVIEWERS[area]))
    if trivial and command in ("fix-bug", "refactor") and len(code) > 1:
        wrong.append("/%s `trivial` changes %d non-test files (%s): trivial is one site — promote the tier"
                     % (command, len(code), ", ".join(code[:5])))
    if trivial and command == "add-feature" and [c for c in code if not DOC_PATH.search(c)]:
        wrong.append("/add-feature `T0` changes code (%s): T0 is documentation or configuration that does not run"
                     % ", ".join([c for c in code if not DOC_PATH.search(c)][:5]))
    risky = areas & {"schema", "security", "tenant", "money"}
    if trivial and command == "enhance-ui" and risky:
        wrong.append("/enhance-ui `leaf-local` reaches %s: a trivial tier never does" % ", ".join(sorted(risky)))
    need = ([] if trivial else ["plan-critic"]) + ["code-reviewer", "test-reviewer"]
    for t in touches:
        if t not in REVIEWERS:
            wrong.append("`touches` names `%s`, not one of %s" % (t, ", ".join(sorted(REVIEWERS))))
        elif REVIEWERS[t] not in need:
            need.append(REVIEWERS[t])
    if (cfg or {}).get("multiTenant") and "tenant" not in ((cfg or {}).get("areaPaths") or {}):
        wrong.append("task-flow.json says multiTenant and lists no areaPaths.tenant — the tenant reviewer cannot be "
                     "required by path")
    # the reviewers: their own stamped output, copied unchanged, every finding of it in review.md
    agents = {}
    for ag in run.get("agents") or []:
        if isinstance(ag, dict) and ag.get("agent"):
            agents[str(ag["agent"]).strip().lstrip("@")] = ag
    reported, severity = {}, {}
    for name in need:
        ag = agents.get(name)
        if ag is None:
            wrong.append("reviewer `%s` did not run (no entry in `agents`)" % name)
            continue
        if str(ag.get("verdict") or "").upper().startswith("UNREVIEWED"):
            wrong.append("reviewer `%s` is UNREVIEWED: install its pack (/setup-project --include=<pack>)" % name)
            continue
        stamped = stamped_reviews(rr, git, worktree, run_id, name, False, task_glob, name != "plan-critic", wrong)
        if not stamped:
            wrong.append("reviewer `%s` has no stamped review in ai/runs/%s/reviews/ — persist-review.sh writes one "
                         "when the reviewer itself returns; a verdict written by anyone else is not one" % (name, run_id))
            continue
        ids = []
        for fname, rec in stamped:
            copy = os.path.join(folder, "review-" + fname)
            try:
                same = json.loads(read_text(copy)) == rec
            except (ValueError, OSError):
                same = False
            if not same:
                wrong.append("review-%s in the record folder is not an unchanged copy of ai/runs/%s/reviews/%s"
                             % (fname, run_id, fname))
            got, sev = finding_ids("ai/runs/%s/reviews/%s" % (run_id, fname), rec, wrong)
            ids += got
            severity.update({(name, k): v for k, v in sev.items()})
        reported[name] = ids
    if "second-reader" not in agents:
        wrong.append("`agents` has no `second-reader` entry")
    reader = stamped_reviews(rr, git, worktree, run_id, None, True, task_glob, True, wrong)
    if not reader:
        wrong.append("no stamped second-reader review in ai/runs/%s/reviews/ (lens `%s`) — the reader ends with its "
                     "refract/findings/v1 object and persist-review.sh stamps it" % (run_id, READER_LENS))
    reader_ids = []
    for fname, rec in reader:
        copy = os.path.join(folder, "review-" + fname)
        try:
            same = json.loads(read_text(copy)) == rec
        except (ValueError, OSError):
            same = False
        if not same:
            wrong.append("review-%s in the record folder is not an unchanged copy of the stamped reader" % fname)
        reader_ids += finding_ids("ai/runs/%s/reviews/%s" % (run_id, fname), rec, wrong)[0]
    findings, open_findings, decided_important = 0, 0, []
    if nonempty(os.path.join(folder, "review.md")):
        sections = review_sections(os.path.join(folder, "review.md"), wrong)
        for name in need + ["second-reader"]:
            if name not in sections:
                wrong.append("review.md has no `## %s` section" % name)
            elif not sections[name]:
                wrong.append("review.md `## %s` lists no finding and does not say `- none`" % name)
        for name, ids in list(reported.items()) + [("second-reader", reader_ids)]:
            for fid in ids:
                if fid not in sections.get(name, {}):
                    wrong.append("the stamped review of `%s` reports %s and review.md `## %s` does not list it"
                                 % (name, fid, name))
        for name, rows in sections.items():
            for fid, (n, outcome) in rows.items():
                if fid == "none":
                    continue
                findings += 1
                if outcome is None:
                    open_findings += 1
                    wrong.append("review.md:%d %s (%s) has no outcome: `fixed <sha>`, `decided — <reason>` "
                                 "or `asked — <where>`" % (n, fid, name))
                    continue
                if outcome.lower().startswith("decided") and severity.get((name, fid)) == "IMPORTANT":
                    decided_important.append("%s %s (%s)" % (name, fid, outcome[:60]))
                if outcome.lower().startswith("fixed"):
                    sha = OUTCOME.match(outcome).group(2)
                    full = git.sha(sha)
                    if not full or not fork or not git.ancestor(fork, full) or full == fork or not git.ancestor(full, head):
                        wrong.append("review.md:%d %s (%s) is `fixed %s`, which is not a commit of the card"
                                     % (n, fid, name, sha))
                        continue
                    shown, _ = git("show", "--format=", "--name-only", "-m", "--first-parent", full)
                    real = [f for f in product(shown or []) if f.strip() and not TEST_PATH.search(f)]
                    if not real:
                        wrong.append("review.md:%d %s (%s) is `fixed %s`, a commit that changes only tests or the task "
                                     "file" % (n, fid, name, sha))
        if nonempty(os.path.join(folder, "second-reader.md")):
            listed = reader_lines(folder, wrong)
            if sorted(listed) != sorted(reader_ids):
                wrong.append("second-reader.md lists %s and the stamped reader reports %s"
                             % (", ".join(listed) or "none", ", ".join(reader_ids) or "none"))
    return wrong, {"command": command, "tier": run.get("tier"), "trivial": trivial, "reviewers": need,
                   "areas": sorted(areas), "findings": findings, "open_findings": open_findings,
                   "decided_important": decided_important}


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
    if len(args) != 1 or (diff_base is not None and not diff_base) or (worktree is not None and not worktree):
        print(__doc__.split("\n\n")[1], file=sys.stderr)
        return 2
    path = args[0]
    if not os.path.exists(path):
        print("requirements-check: %s does not exist" % path, file=sys.stderr)
        return 2
    is_folder = os.path.isdir(path)
    if not is_folder and (record_only or diff_base or worktree):
        print("requirements-check: --record-only, --diff and --worktree read a record folder, not a file", file=sys.stderr)
        return 2
    if is_folder and not diff_base:
        print("requirements-check: a record folder is checked against the card's commits: give "
              "--diff=<the card's base> --worktree=<the card's worktree>", file=sys.stderr)
        return 2
    lines, result = [], {}
    rc = 0
    if is_folder:
        wrong, record = check_record(path, diff_base, worktree or ".")
        lines += ["RECORD %s" % w for w in wrong]
        if wrong:
            lines.append("run record: FAIL — %s: %d problem(s)" % (path, len(wrong)))
        else:
            note = ""
            if record["decided_important"]:
                note = " — IMPORTANT finding(s) closed as decided, for the person to read: %s" % "; ".join(record["decided_important"])
            lines.append("run record: PASS — /%s, tier %s, %d reviewer(s), %d finding(s), every one closed%s"
                         % (record["command"], record["tier"], len(record["reviewers"]), record["findings"], note))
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
