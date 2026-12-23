#!/usr/bin/env python3
"""requirements-check.py — a card closes against its run record and its requirement list, not the
build's own account.

Usage:  requirements-check.py <record-folder> [--required] [--record-only] [--json]
                              [--diff=<base> [--worktree=<card worktree>]]
                              [--session=<id> [--session-transcript=<path>]]
        requirements-check.py <requirements.md> [--json]        (the list alone: a direct run)
        requirements-check.py <file> --change-record [--json]   (a change with no card, or a task file:
                                                                 Actions, Gaps, What already exists)
        requirements-check.py <requirements.md> --study [--json]  (the list as the study wrote it, below)
        requirements-check.py --path --files=<a>,<b>… --lines=<n>   (the path a card earns, before the build;
        requirements-check.py --path --diff=<base> [--worktree=<path>]   or from what is built so far)
        requirements-check.py --version                         (`requirements-check record <n>`)
Exit:   0  the run record holds and every numbered line is closed, or the folder has no
           requirements.md and --required was not given (a small card: its brief's Steps are its list)
        1  the run record fails (RUN RECORD below), a line or an Actions cell is open, the file has
           no numbered line, a list started from 2026-12-19 on has no Actions (from 2026-12-22 on,
           no Gaps or What already exists either), a section is malformed (SECTIONS below), a code
           fence is never closed, or --required was given and the folder has no requirements.md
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
  - TESTS FIRST (/fix-bug at every tier, /add-feature above T0): a `red` stage — the failing run of
    the new tests before the code — no later than `build`, with no product code committed before its
    head, naming the `cmd` whose non-zero run test-lane.sh recorded in the worktree's
    .claude/evidence/test-runs.jsonl between the dispatch and the stage;
    Its `cmd` names a test file of the card's diff. A change that runs nothing — documentation and
    configuration only — says `"red": "n-a — <reason>"` in run.json instead: no red stage and no
    verdict, and the PASS line lists it for the person;
  - INDEPENDENT VERIFICATION (the same tiers: the ones where the command dispatches @verifier):
    ai/runs/<run_id>/verdict.json in acceptance mode, stamped by persist-verdict.sh for a dispatched
    `verifier` (its transcript held to the session like a reviewer's), PASS, and fresh — no file of
    the card changed since it judged it. A FAIL, or no verdict (persist-verdict.sh not wired), stops
    the card;
  - A CARD /task BUILT ITSELF (`"command": "task"`, tier small | medium | large; opened before 2026-12-24): the tests
    are red first, the same command is green in a recorded run on the final code (it has no verifier), and
    its path is at least the one its real diff earned (earned_path): over `largeCardLines` large, a risky
    area or over `smallCardLines` medium. brief.md's `path:` line may lower a size, never a risky area
    (`lowered to small by <role> <date>`), and the PASS line prints it. small has no design read and no
    second reader; large adds architecture-reviewer. A card that grew (`small — … · raised to medium <date>`)
    has its design read after that code and before the review;
  - review.md, second-reader.md and (above trivial) design.md exist and are not empty;
  - every reviewer required is in `agents` (exact names) with its verdict at `review-<agent>.json`
    in the folder: JSON naming the agent, a `verdict`, and a `findings` list whose every `F<n>` id
    is in that agent's `## <agent>` section of review.md. Required: plan-critic above trivial,
    code-reviewer always, the reviewer of each risky area in `touches` (REVIEWERS), and on a card over
    REVIEW_SIZE's small card also test-reviewer and the reviewer of every other area. `UNREVIEWED` fails like a missing reviewer. The a11y area is
    `ux-reviewer`'s where the ui-ux pack is installed (accessibility-auditor defers to it) and
    `accessibility-auditor`'s otherwise: either one's stamp holds it;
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
With --session=<id> (the card-record-gate hook passes Claude Code's own `session_id`), every stamp of
the CURRENT build (run.json's run_id) must have its reviewer transcript in that session's folder
(`projects/<slug>/<id>/subagents/`): a stamp from another session — one the builder ran to stamp in —
is refused. An earlier build's stamps (a card back from QA) are checked against their own transcripts. --session-transcript=<path>
(the hook input's `transcript_path`) names that session's transcript; the config root the stamps
are read under is then the one it lies in, never CLAUDE_CONFIG_DIR, and it must be <root>/projects/
<slug>/<id>.jsonl.

`study-before-build.md` § 6 *The requirement list* defines the file. Only its `Requirements`
section is read when it has one (a heading containing "Requirements" or «المتطلبات»); otherwise
the whole file. A requirement line starts with `R<n>`, as a list item (`- R3 …`, `1. R3 …`) or a
table row (`| R3 | … |`). Its status is the last ` · ` field, or the table's `Status` / «الحالة»
column (the last cell when the table has no header naming one):

    R3 · § 3 · the image door asks the currency step · built apps/web/import.ts:88 + "asks currency"
    R4 · § 3 · the AI-text door asks the header steps · question 2 — answered: next round (the product owner 2026-12-09)
    R5 · § 4 · the old CSV export · skipped — approved by the product owner 2026-12-09

Closed:
  built <path:line> + <test>     — a path with a file extension, a line, and the test that holds it;
                                   never with "not built", "partly", "partial", "missing" or "todo"
  question <n> — answered …      — posted and answered; an unanswered question keeps the card open
  skipped — approved by <role>   — a role ("the product owner") or a name; never "not yet approved",
                                   "awaiting", "pending"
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

With `actions` and `recordKinds` in the project's .claude/task-flow.json (found upward from the list),
the table answers for each of them: every action is a row or is named on a `Left out: <a>, <b> — <why>`
line under the table, every kind a column or on a `Kinds not touched: <a>, <b> — <why>` line (names
split on commas only); a name on either line that the project does not list, or that is also in the
table, fails. `none — <why>` still names every action on a `Left out` line. A column headed `Named by
the card` is read as no kind. Without the two keys the table is read as it stands. A task-flow.json
that does not parse fails the list in one line that names it. On a list from 2026-12-22 on, a cell
still holding one of the templates' own placeholders (`<why>`, `<Z>`, `<the search, or file:line>`;
never HTML, a generic type, or text in backticks or quotes) is open. `started:` may carry a time.

SECTIONS (study-before-build § 2b, § 4, § 5), read and required only on a list started from 2026-12-22
on (an older list keeps the shape the § 6 of its day allowed); a section may hold several tables, and
any line of it still holding a template's own placeholder fails:
  Places                — each table row names the search that found it and a verdict: `inherits`,
                          `differs because <Z>` or `question`.
  Gaps («Gaps in the card») — `none — <why>`, or a table `| G<n> | <gap> | <proposal> | <state> |`
                          whose state is `decided — <the sentence, rule or precedent>`, `answered — …`
                          or `asked — Q<n>`. This runs at the close, so an asked gap is open until
                          its answer is written on the row (`answered — <answer> (<role> <date>)`),
                          and one questions.md's second reader `answered` is decided, not asked.
  What already exists   — (`What is already there`, `Existing records`) `none — <why>`, or a table `| <group> | <how many> | <what happens to it> |`
                          whose every count holds a number and every group its fate.
--change-record checks one file that has no numbered lines — the record of a change with no card
(`.claude/templates/card/record.md`), or a task file the list's sections were copied into
(`task-file.py record`, which carries the list's `Started:`) — and judges it by the rules of that
date: Actions, Gaps and What already exists from 2026-12-22 on (or with no date: written by hand,
now), Actions alone from 2026-12-19, none before or with `Started: undated` (a copy of a list that
carried no date).

--study checks the list when the study ends, before anything is built, so a list missing a section is
found then and not at the close. What only the build or an answer can close is allowed: a line still
`open` or a `question` waiting, an Actions cell on such a line, a gap `asked — Q<n>`. Everything else
holds as at the close: the sections, a search behind each place, every action and kind, the counts. A
`Design elements` section with no row is refused: the section is there only with a design file.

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
# The approver is a role ("the product owner", "a developer") or a name: task-file.md writes roles.
_NOBODY = r"(?!(?:pending|nobody|tbd|later)\b)"
SKIP_OK = re.compile(r"approved by\s+" + _NOBODY + r"(?:(?:the|a|an)\s+" + _NOBODY + r"[^\s,;)]+|(?!(?:the|a|an)(?:\s|$))[^\s,;)]+)", re.I)
STARTED = re.compile(r"^\s*(?:[-*]\s+)?started\s*:\s*(\d{4}-\d{2}-\d{2})(?:T[\d:.]+Z?)?(?![\w-])", re.I | re.M)
ACTIONS_FROM = "2026-12-19"
UNDATED = re.compile(r"^\s*started\s*:\s*undated\b", re.I | re.M)
# A list started from this day on carries `Gaps` and `What already exists` too (study-before-build § 6).
SECTIONS_FROM = "2026-12-22"
LEFT_OUT = re.compile(r"^\s*(?:[-*]\s+)?left out\s*:\s*(.+?)\s+[—–-]+\s+(.*\S.*)$", re.I)
KINDS_OUT = re.compile(r"^\s*(?:[-*]\s+)?kinds not touched\s*:\s*(.+?)\s+[—–-]+\s+(.*\S.*)$", re.I)
REASON = re.compile(r"\w{2,}.*\w{2,}")
GAP_STATE = re.compile(r"^(decided|answered|asked)\s*[—–:-]+\s*(\S.*)$", re.I)
# A template's own placeholder left unfilled: one of the words the templates use alone (`<why>`, `<Z>`,
# `<path:line>`), or `<` and a lowercase word followed by a space or a comma (`<the search, or
# file:line>`, `<gap, with an example>`) where no word runs into the `<` (`Map<string, number>`). Text,
# not a placeholder: HTML (`<br>`, `<b>bold</b>`, `<a href…>`), an autolink (`<https://…>`), an email
# (`<me@ex.com>`), a generic type (`Promise<void>`, `Map<string, number>`, `<T, U>`), and anything in
# backticks, curly quotes or guillemets. Straight quotes are not skipped: one left open would hide the
# rest of the line.
_PLACEHOLDER = re.compile(r"<(?i:why|place|gap|proposal|n|z|x|y|role|action|kind|group|answer|requirement|"
                          r"card|slug|branch|sha|key|title|yyyy-mm-dd|path:line|file:line)>"
                          r"|(?<!\w)<(?!(?:a|abbr|b|br|code|details|div|em|font|i|img|kbd|p|pre|small|span|strong|"
                          r"sub|summary|sup|td|th|tr|u)\b)(?![a-z][a-z0-9+.-]*://)[a-z][a-z-]*[ ,][^<>|@]*>")
_QUOTED = re.compile(r"`[^`]*`|“[^”]*”|«[^»]*»")


def placeholder(text):
    """-> the first template placeholder left in text outside code and quotes, or None."""
    m = _PLACEHOLDER.search(_QUOTED.sub(" ", text))
    return m.group(0) if m else None
PLACE_VERDICT = re.compile(r"^(inherits\b.*|differs because\s+\S.*|question\b.*)$", re.I)
NONE = re.compile(r"^\s*(?:[-*]\s+)?none\s*[—–:-]+\s*\S", re.I)
UNAFFECTED = re.compile(r"^not affected\s*[—–:-]+\s*\w", re.I)
SKIP_BAD = re.compile(r"\b(not|awaiting|pending|yet|waiting)\b[^.;]*\bapproved\b|\bapproved by\s+\S+\s+(pending|later)\b", re.I)

TIERS = {  # the routed command → its own tier words → is that tier trivial (the design read may be skipped)
    "add-feature": {"t0": True, "t1": False, "t2": False, "t3": False},
    "fix-bug": {"trivial": True, "standard": False, "heavy": False},
    "enhance-ui": {"leaf-local": True, "token": False, "wrapper-variant": False, "wrapper-extract": False},
    "refactor": {"trivial": True, "standard": False},
    "optimize": {"standard": False, "heavy": False},
    "task": {"small": True, "medium": False, "large": False},  # built by /task's own session before 2026-12-24
}
PATHS = ("small", "medium", "large")
STAGES = ("design", "design-review", "build", "tests", "review", "second-reader")  # in the order they run
DESIGN_READ = ("design", "design-review")
# Tests first: the failing run of the new tests, before the code. It may come before the design read
# (/fix-bug 4c writes the regression test first) and never after `build`.
RED = "red"
STAGE_NAMES = STAGES + (RED,)


def verifies(command, trivial):
    """The tiers whose command runs the new tests red first and dispatches @verifier: /fix-bug at every
    tier (4c, 4e), /add-feature above T0 (P5, P12)."""
    return command == "fix-bug" or (command == "add-feature" and not trivial)


def red_first(command, trivial):
    """The tiers whose new tests fail before the code: those the verifier judges, and every path /task builds."""
    return command == "task" or verifies(command, trivial)


# The a11y area's judge: ux-reviewer (ui-ux pack) where it is installed — accessibility-auditor defers
# to it there — and accessibility-auditor (frontend pack) otherwise. Either one's stamp holds the area.
STANDS_IN = {"accessibility-auditor": "ux-reviewer"}
VERDICT_MARKER = "refract/verdict/v1"
# `red: n-a — <reason>` in run.json: a change that runs nothing (documentation, configuration) has no
# failing test to write first, and so no regression verdict; the PASS line lists it for the person.
RED_NA = re.compile(r"^n-?a\s*[—–:-]+\s*\w.*\w", re.I)
CONFIG_PATH = re.compile(r"\.(json|ya?ml|toml|ini|cfg|conf|properties|editorconfig)$|(^|/)\.[\w.-]*rc$", re.I)
REVIEWERS = {"api": "api-reviewer", "ui": "ui-reviewer", "i18n": "i18n-auditor",
             "a11y": "accessibility-auditor", "tenant": "tenant-isolation-reviewer",
             "schema": "schema-reviewer", "security": "security-auditor", "money": "domain-model-auditor"}
# Where a missed fault loses money, data or a tenant's privacy: its reviewer reads every later change to its area.
RISKY_AREAS = {"schema", "security", "tenant", "money"}
# THR-REVIEW-SIZE (thresholds.json), in changed lines of product code; task-flow.json `reviewSize` sets a project's own.
# A card up to the first is read by one code-reviewer and the reviewers of its risky areas; a change up to the
# second, made once the fixes have been read and outside every risky area, is held by its tests and the verifier.
# `largeCardLines`: over it such a card's path is large.
REVIEW_SIZE = {"smallCardLines": 150, "smallFixLines": 40, "largeCardLines": 800}
# THR-CARD-TIME (thresholds.json): the minutes a path is given before the code, on it and after it.
CARD_TIME = {"small": (5, 15, 10), "medium": (10, 35, 15), "large": (20, 60, 40)}
GENERATED_PATH = re.compile(r"(^|/)(__generated__|generated)/|\.(snap|lock)$|(^|/)(package-lock\.json|pnpm-lock\.yaml|openapi\.json)$")
# The areas a changed path reaches, read from the path alone. Generic on purpose: a project lists its
# own as globs under `areaPaths` in .claude/task-flow.json, and `areaPaths.<area>` REPLACES that area's
# default (`[]` switches the area off: `"tenant": []` for a project that holds one tenant's data).
# `security` is access control and secrets: auth / permission / session / crypto directories and the
# file names that say so as a word (`auth.service.ts`, `jwt.strategy.ts`, `refresh-token.ts`,
# `api-key.service.ts`, any framework `*.guard.ts`) — never a business `*.policy.ts` or a `guard`
# inside an ordinary name (`order.guards.ts`, `merchant-catalog-guard.ts`). Globs match case-insensitively.
AREA_PATHS = {
    "api": r"(^|/)(controllers?|routes?|handlers?|endpoints?|resolvers?)/|\.(controller|route|routes|handler|dto|resolver)\.[a-z]+$",
    "schema": r"(^|/)(migrations?|entities|schema)/|\.(entity|orm-entity)\.[a-z]+$|\.sql$|schema\.prisma$",
    "ui": r"(^|/)(components?|pages?|screens?|views?|layouts?|styles?)/|\.(tsx|jsx|vue|svelte|css|scss|sass|less)$",
    "a11y": r"\.(tsx|jsx|vue|svelte|html)$",
    "i18n": r"(^|/)(i18n|locales?|lang|translations?)/|\.(po|xlf|arb)$",
    "security": r"(^|/)(auth|authn|authz|authentication|authorization|oauth|permissions?|rbac|acl|sessions?|security|crypto|secrets?)/"
                r"|(^|/)[\w-]*\b(auth|authn|authz|authentication|authorization|oauth|oidc|saml|jwt|passwords?|permissions?|rbac|sessions?|crypto|secrets?|csrf|mfa|totp)\b[\w.-]*\.[a-z]+$"
                r"|(^|/)[\w-]*\b(access|refresh|api|auth|csrf|session|bearer)[-_.]tokens?\b[\w.-]*\.[a-z]+$"
                r"|(^|/)[\w-]*\bapi[-_]keys?\b[\w.-]*\.[a-z]+$|\.guard\.[a-z]+$",
    "money": r"(^|/)(wallets?|payments?|payouts?|refunds?|invoices?|billing|ledgers?|settlements?|pricing|commissions?)/"
             r"|(^|/)[\w./-]*(wallet|payment|payout|refund|invoice|billing|balance|ledger|settlement|price|pricing|money|commission)[\w.-]*$",
}
TENANT_DEFAULT = r"(^|/)(repositor(y|ies)|queries|entities)/|\.(repository|queries|query|entity|orm-entity)\.[a-z]+$"
# A trivial T0 change is documentation or configuration that does not run.
DOC_PATH = re.compile(r"\.(md|mdx|txt|rst|adoc)$|(^|/)docs?/|(^|/)(README|CHANGELOG|LICENSE|CONTRIBUTING)[^/]*$|"
                      r"(^|/)\.(editorconfig|gitattributes|gitignore|prettierrc[\w.]*)$", re.I)
TEST_PATH = re.compile(r"(^|/)(tests?|__tests__|e2e)/|\.(test|spec|e2e-spec|test-data|fixtures?)\.[a-z]+$", re.I)
FINDING = re.compile(r"^\s*(?:[-*+]\s+|\d+[.)]\s+|\|\s*)(?:\*\*)?(F\d+(?:\.\d+)?)(?:\*\*)?(?=[\s:·.|—-]|$)")
# Any line whose first word, past quote, heading, emphasis and list marks, is an F-id: it must be a
# well-formed finding line (FINDING), or it is a finding hidden from the check.
F_LEAD = re.compile(r"^[\s>#*_`|]*(?:[-+]\s+|\d+[.)]\s+)?[*_`]*(F-?\d+(?:\.\d+)?)\b")
F_ANY = re.compile(r"\bF-?\d+(?:\.\d+)?\b")
LIST_ITEM = re.compile(r"^\s*(?:[-*+]|\d+[.)])\s+\S")
NONE_LINE = re.compile(r"^\s*[-*+]\s+none\s*$|^\s*(?:[-*+]\s+)?none\s+[—–-]+\s*\S", re.I)
OUTCOME = re.compile(r"^(fixed\s+`?([0-9a-f]{7,40})`?(\W|$)|(decided|asked)\s*[—–:-]+\s*\S)", re.I)
DISPATCHED = re.compile(r"^\s*(?:[-*]\s+)?dispatched\s*:\s*(\S+)\s+([0-9a-f]{7,40})\b", re.I)
BRANCH = re.compile(r"^\s*(?:[-*]\s+)?branch\s*:\s*`?([^\s`]+)`?\s*$", re.I)
PATH_LINE = re.compile(r"^\s*(?:[-*]\s+)?path\s*:\s*`?(small|medium|large)\b`?(.*)$", re.I)
PATH_RAISED = re.compile(r"\braised to `?(medium|large)\b", re.I)
PATH_LOWERED = re.compile(r"\blowered to `?(small|medium)`? by\s+(\S.*)", re.I)
RUN_ID = re.compile(r"^[0-9]{8}-[a-z0-9][a-z0-9-]{0,60}-[0-9a-f]{4}$")
CHECKS = ("A1", "A2", "A3", "B1", "B2", "B3", "B4", "B5", "B6", "B7")
READER_LENS = "second-reader"
MARKER = "refract/findings/v1"
NO_FINDINGS = "refract/no-findings/v1"  # persist-review.sh: a reviewer briefed with the run ended without MARKER
EXCLUDED = ("ai/runs/", ".claude/evidence/", ".claude/locks/")
# A command the session ran that executes the stamping engine by hand: a stamp made that way is the
# builder's, whatever it claims. Only a COMMAND POSITION counts (shell_commands): text the session
# merely wrote — a heredoc body, a quoted string, an echo, a commit message — runs nothing.
ENGINE_PY = re.compile(r"(^|/)refract_records\.py$|\.py$")
ENGINE_VERB = ("persist-review", "persist-verdict")
ENGINE_SH = re.compile(r"(^|/)persist-(review|verdict)\.sh$")
HEREDOC = re.compile(r"<<-?\s*(['\"]?)([A-Za-z_][\w-]*)\1")
RECORD_CHECK_VERSION = 12  # `--version` prints it; /task refuses a copy older than the record it checks
# 9: the list answers for every action and kind the project names, its Gaps and What already exists.
# 12: the three paths; a late small fix is held by its tests only after a reading with no IMPORTANT finding.
# 11: one review round, then one reader; a small card has one reviewer beside its risky areas.
# 10: the `red` stage and its test-lane record, the verifier's PASS verdict, ux-reviewer for a11y.
# --session / --session-transcript (main): the session every stamp must come from, as the gate hook read
# it from Claude Code's own input.
SESSION = {"id": None, "transcript": None}

def shell_commands(command):
    """-> the argument lists of the simple commands a shell line runs: heredoc bodies dropped, quotes
    honoured, split on ; & | && || ( ) and newlines, leading VAR=value assignments dropped."""
    import shlex
    lines, kept, until = (command or "").replace("\\\n", " ").split("\n"), [], []
    for line in lines:
        if until:
            if line.lstrip("\t") == until[0]:
                until.pop(0)
            continue
        kept.append(line)
        until = [m.group(2) for m in HEREDOC.finditer(line.replace("<<<", " "))]
    text = " ; ".join(kept)
    try:
        lex = shlex.shlex(text, posix=True, punctuation_chars=";&|()<>")
        lex.whitespace_split = True
        lex.commenters = ""
        tokens = list(lex)
    except ValueError:                                  # an unclosed quote: what is outside it still runs
        tokens = [t for line in kept for t in re.split(r"\s+|([;&|()])", re.sub(r"[\"'].*$", "", line)) + [";"] if t]
    out, cur = [], []
    for t in tokens + [";"]:
        if t and set(t) <= set(";&|()"):
            if cur:
                out.append(cur)
            cur = []
        elif t and set(t) <= set("<>"):
            cur.append(t)
        elif t and not (not cur and re.match(r"^[A-Za-z_]\w*=", t)):
            cur.append(t)
    return out


def runs_the_engine(command):
    """True when a simple command in the line executes persist-review / persist-verdict: the engine
    with that verb, or the hook script run directly or by a shell."""
    if "persist-" not in (command or ""):
        return False
    for argv in shell_commands(command):
        while argv and argv[0] in ("sudo", "exec", "command", "env", "time", "nohup", "xargs"):
            argv = argv[1:]
        if not argv:
            continue
        word = os.path.basename(argv[0])
        if ENGINE_SH.search(argv[0]):
            return True
        if word in ("bash", "sh", "zsh", "dash", "source", ".") and any(ENGINE_SH.search(a) for a in argv[1:2]
                                                                         + [a for a in argv[1:] if not a.startswith("-")][:1]):
            return True
        if re.match(r"^python[0-9.]*$", word):
            args = [a for a in argv[1:] if not a.startswith("-")]
            if len(args) >= 2 and args[0].endswith(".py") and args[1] in ENGINE_VERB:
                return True
    return False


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


# What a line may say before anything is built (`--study`).
WAITS = re.compile(r"^(open\b|question\b)", re.I)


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


def names_in(value):
    """`a, b, c` -> ["a", "b", "c"], each lower-cased, quotes and backticks dropped. Commas only: an
    action may hold "and" in its name (`cancel and reopen`)."""
    return [n.strip(" `*\"'").lower() for n in value.split(",") if n.strip(" `*\"'")]


def read_actions(path, rows, config=None, late=False):
    """-> (open cells, how many cells, what is wrong with the section, coverage problems), each cell as
    read_rows gives one. A column headed `Named by the card` is the sheet's, not a kind of record.

    With `actions` / `recordKinds` in the project's .claude/task-flow.json, the table answers for each:
    an action is a row or is named on a `Left out: <a>, <b> — <why>` line, a kind is a column or is
    named on a `Kinds not touched: <a>, <b> — <why>` line. A rule built for creating and lost on
    editing, or for one kind of record and lost on another, is half built, and shows only after
    release; without the project's list a forgotten action leaves no empty cell to find."""
    with open(path, encoding="utf-8") as f:
        text = f.read()
    lines = text.split("\n")
    started = STARTED.search(text)
    found = find_section(lines, r"^actions\b|^الحركات")
    if not found:
        needs = started and started.group(1) >= ACTIONS_FROM
        return [], 0, "this list started %s and has no Actions section" % started.group(1) if needs else None, []
    verdicts = {r["id"]: r["verdict"] for r in rows}
    kinds, cells_read, open_cells, none, covered = None, 0, [], False, []
    actions, left_out, kinds_out = [], {}, {}
    for idx in range(*found):
        raw = lines[idx]
        if not raw.lstrip().startswith("|"):
            none = none or bool(NONE.match(raw))
            if late and (NONE.match(raw) or LEFT_OUT.match(raw) or KINDS_OUT.match(raw)) and placeholder(raw):
                covered.append("`%s` still holds the template's %s (%s:%d)" % (raw.strip()[:60], placeholder(raw), path, idx + 1))
            for pattern, into in ((LEFT_OUT, left_out), (KINDS_OUT, kinds_out)):
                m = pattern.match(raw)
                if m:
                    if not REASON.search(m.group(2)):
                        covered.append("`%s` names no reason (%s:%d)" % (raw.strip()[:60], path, idx + 1))
                    for n in names_in(m.group(1)):
                        into[n] = idx + 1
            continue
        cs = cells(raw)
        if all(re.fullmatch(r":?-{2,}:?", c) for c in cs if c):
            continue
        if kinds is None:
            kinds = [(at, k) for at, k in enumerate(cs[1:], 1) if not re.fullmatch(r"named by the card", k, re.I)]
            continue
        actions.append(cs[0].strip(" `*").lower())
        for at, kind in kinds:
            cells_read += 1
            value = (cs[at] if at < len(cs) else "").strip("`* ")
            if late and placeholder(value):
                open_cells.append({"action": cs[0], "kind": kind, "line": idx + 1,
                                   "why": "still holds the template's %s" % placeholder(value)})
                continue
            if UNAFFECTED.match(value):
                continue
            if re.fullmatch(r"R\d+", value):
                why = {None: "%s is not on the list" % value, "OPEN": "%s is open" % value}.get(verdicts.get(value))
            else:
                why = "a gap" if value.lower().startswith("gap") else judge(value)[1]
            if why:
                open_cells.append({"action": cs[0], "kind": kind, "line": idx + 1, "why": why, "line_id": value})
    if not cells_read and not none:
        return [], 0, "the Actions section has no table and no `none — <why>`", covered
    if cells_read:
        covered += coverage(config or {}, actions, [k.lower() for _, k in kinds or []], left_out, kinds_out, path)
    else:  # `none — <why>`: no record changes, yet every action the project names is still answered for
        covered += coverage({"actions": (config or {}).get("actions")}, [], [], left_out, {}, path)
    return open_cells, cells_read, None, covered


def coverage(config, actions, kinds, left_out, kinds_out, path):
    """What the Actions table leaves unanswered of the project's own actions and kinds of record."""
    out = []
    for key, have, away, what, line in (("actions", actions, left_out, "action", "Left out"),
                                        ("recordKinds", kinds, kinds_out, "kind of record", "Kinds not touched")):
        named = [str(n).strip().lower() for n in config.get(key) or [] if str(n).strip()]
        if not named:
            continue
        for n in sorted(set(have) & set(away)):
            out.append("the %s `%s` is both in the table and on the `%s` line (%s:%d)" % (what, n, line, path, away[n]))
        for n in sorted(set(away) - set(named)):
            out.append("`%s` on the `%s` line is no %s of .claude/task-flow.json's `%s` (%s:%d)" % (n, line, what, key, path, away[n]))
        missing = [n for n in named if n not in have and n not in away]
        if missing:
            out.append("the Actions table does not answer for the %s(s) %s: a %s, or the `%s: <…> — <why>` line (%s)"
                       % (what, ", ".join("`%s`" % n for n in missing), "row" if key == "actions" else "column", line, path))
    return out


def table_rows(lines, span):
    """-> [(line no, cells, its table's header cells lower-cased)] of every table in lines[span]. A
    section may hold several tables (one per portal, say): each one's first row is its header."""
    head, out = None, []
    for idx in range(*span):
        raw = lines[idx]
        if not raw.lstrip().startswith("|"):
            head = None
            continue
        cs = cells(raw)
        if all(re.fullmatch(r":?-{2,}:?", c) for c in cs if c):
            continue
        if head is None:
            head = [c.lower().strip("* ") for c in cs]
            continue
        out.append((idx + 1, cs, head))
    return out


def column(head, pattern, default):
    return next((at for at, name in enumerate(head) if re.search(pattern, name)), default)


def second_readings(folder):
    """questions.md beside the list -> {Q<n>: its `second reader:` verdict word, or ""}."""
    path = os.path.join(folder, "questions.md")
    if not os.path.isfile(path):
        return {}
    out, current = {}, None
    for raw in read_text(path).split("\n"):
        m = re.match(r"^\s*#{2,}\s+(Q\d+)\b", raw)
        if m:
            current = m.group(1)
            out[current] = ""
            continue
        m = re.match(r"^\s*[-*]\s*second reader\s*:\s*(\w+)", raw, re.I)
        if m and current:
            out[current] = m.group(1).lower()
    return out


EXISTING_HEADING = r"^(what (is )?already (exists|there)|existing records)\b"


def read_sections(path, late, study=False):
    """-> what is wrong with the list's Places, Gaps and What already exists (study-before-build § 2b,
    § 4, § 5). Read only on a list from SECTIONS_FROM on (`late`): an older list wrote them as the § 6
    of its day allowed — bullets, a prose count — and a card in flight is not refused for it."""
    if not late:
        return []
    lines = read_text(path).split("\n")
    wrong = []

    def none_line(span):
        return any(NONE.match(lines[i]) for i in range(*span))

    def cell(cs, at):
        return cs[at] if at < len(cs) else ""

    def unfilled(name, span):
        for i in range(*span):
            m = placeholder(lines[i]) if lines[i].lstrip().startswith("|") or NONE.match(lines[i]) else None
            if m:
                wrong.append("the %s section still holds the template's %s (%s:%d)" % (name, m, path, i + 1))

    found = find_section(lines, r"^places\b")
    if found:
        unfilled("Places", found)
        for n, cs, head in table_rows(lines, found):
            by, verdict = column(head, r"found|search", 1), column(head, r"verdict", 2)
            if not cell(cs, by).strip(" `"):
                wrong.append("the place `%s` does not say the search that found it (%s:%d)" % (cs[0][:50], path, n))
            if not PLACE_VERDICT.match(cell(cs, verdict).strip(" `*")):
                wrong.append("the place `%s` has no verdict: inherits / differs because <Z> / question (%s:%d)"
                             % (cs[0][:50], path, n))

    found = find_section(lines, r"^gaps\b")
    if not found:
        wrong.append("no `Gaps` section: the card's own gaps, or `none — <why>`")
    else:
        unfilled("Gaps", found)
        rows = table_rows(lines, found)
        if not rows and not none_line(found):
            wrong.append("the Gaps section has no table and no `none — <why>`")
        readings = second_readings(os.path.dirname(path))
        for n, cs, head in rows:
            proposal, state = column(head, r"proposal", 2), column(head, r"^state|^status", 3)
            gid = cs[0].strip(" `*")
            if not re.fullmatch(r"G\d+", gid) or len(cs) < 2 or not cs[1]:
                wrong.append("a gap with no `G<n>` or no text (%s:%d)" % (path, n))
                continue
            if not cell(cs, proposal).strip():
                wrong.append("%s has no proposal (%s:%d)" % (gid, path, n))
            m = GAP_STATE.match(cell(cs, state).strip(" `*"))
            if not m:
                wrong.append("%s is neither `decided — <the sentence, rule or precedent>`, `answered — <…>` nor "
                             "`asked — Q<n>` (%s:%d)" % (gid, path, n))
                continue
            if m.group(1).lower() != "asked":
                continue
            # This check runs at the close: a gap still asked is a question with no answer, and keeps the
            # card open as an unanswered `question` line does. Its answer is written on the row.
            q = re.search(r"\bQ\d+\b", m.group(2))
            if study and q and readings.get(q.group(0)) != "answered":
                continue
            if q and readings.get(q.group(0)) == "answered":
                wrong.append("%s is asked, but the second reader answered %s from the files: it is `decided` with "
                             "that quote (%s:%d)" % (gid, q.group(0), path, n))
            else:
                wrong.append("%s is still asked (%s): the card waits for its answer — write it on the row as "
                             "`answered — <answer> (<role> <date>)` (%s:%d)" % (gid, q.group(0) if q else "no Q<n>", path, n))

    found = find_section(lines, EXISTING_HEADING)
    if not found:
        wrong.append("no `What already exists` section: the live records the rule meets, counted, or `none — <why>`")
    else:
        unfilled("What already exists", found)
        rows = table_rows(lines, found)
        if not rows and not none_line(found):
            wrong.append("the What already exists section has no table and no `none — <why>`")
        for n, cs, head in rows:
            count, fate = column(head, r"how many|count", 1), column(head, r"happens|fate", 2)
            if not re.search(r"\d", cell(cs, count)):
                wrong.append("what already exists: `%s` is not counted (%s:%d)" % (cs[0][:50], path, n))
            if not cell(cs, fate).strip():
                wrong.append("what already exists: `%s` does not say what happens to it (%s:%d)" % (cs[0][:50], path, n))
    return wrong


def project_config(path):
    """.claude/task-flow.json of the project the list lives in, found upward from it -> (dict, error)."""
    d = os.path.dirname(os.path.realpath(path))
    while True:
        f = os.path.join(d, ".claude", "task-flow.json")
        if os.path.isfile(f):
            try:
                cfg = json.loads(read_text(f))
            except ValueError as e:
                return {}, "%s does not parse as JSON (%s)" % (f, e)
            return (cfg if isinstance(cfg, dict) else {}), None
        if os.path.isdir(os.path.join(d, ".git")) or os.path.isfile(os.path.join(d, ".git")) or os.path.dirname(d) == d:
            return {}, None
        d = os.path.dirname(d)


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


def all_matches(text, pattern):
    """-> every match of pattern on a line outside a code fence, in order."""
    return [m for _, raw, fence, inside in unfenced(text) if not (fence or inside)
            for m in [pattern.match(raw)] if m]


def last_match(text, pattern):
    found = all_matches(text, pattern)
    return found[-1] if found else None


class Git:
    """git -C <worktree>; every call returns (lines, None) or (None, what went wrong)."""
    def __init__(self, where):
        self.where = where

    def __call__(self, *args, data=None):
        import subprocess
        try:
            res = subprocess.run(["git", "-C", self.where, "-c", "core.quotepath=false"] + list(args),
                                 capture_output=True, text=True, check=True, input=data,
                                 stdin=None if data is not None else subprocess.DEVNULL)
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

    def show(self, ref, path):
        import subprocess
        res = subprocess.run(["git", "-C", self.where, "show", "%s:%s" % (ref, path)], capture_output=True,
                             stdin=subprocess.DEVNULL)
        return res.stdout if res.returncode == 0 else None

    def commits(self, rng):
        """-> [(sha, [files])] on the first-parent line of rng, a merge read against its first parent."""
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

    def blobs(self, paths):
        """-> {path: blob of the file in the working tree, or "deleted"}."""
        top = self("rev-parse", "--show-toplevel")[0]
        root = top[0] if top else self.where
        present = [p for p in paths if os.path.isfile(os.path.join(root, p))]
        found = {}
        if present:
            out, _ = self("hash-object", "--stdin-paths", data="\n".join(present) + "\n")
            found = dict(zip(present, out or []))
        return {p: found.get(p, "deleted") for p in paths}


def agent_base(agent_type):
    """`plugin:code-reviewer` and `code-reviewer` are the same role."""
    return str(agent_type or "").rsplit(":", 1)[-1]


def read_config(git, ref):
    raw = git.show(ref, ".claude/task-flow.json") if ref else None
    if raw is None:
        return {}, None
    try:
        cfg = json.loads(raw.decode("utf-8"))
    except ValueError:
        return None, ".claude/task-flow.json at %s does not parse" % ref[:12]
    return (cfg if isinstance(cfg, dict) else {}), None


def ls_remote(git, *args):
    """-> (lines, None) from `git ls-remote <args>` against the real remote, or (None, why not)."""
    import subprocess
    try:
        out = subprocess.run(["git", "-C", git.where, "ls-remote"] + list(args), capture_output=True, text=True,
                             timeout=30, stdin=subprocess.DEVNULL, env=dict(os.environ, GIT_TERMINAL_PROMPT="0"))
    except (OSError, subprocess.TimeoutExpired) as e:
        return None, str(e)
    if out.returncode != 0:
        return None, (out.stderr or "").strip()[:120] or "exit %d" % out.returncode
    return out.stdout.splitlines(), None


def default_branch(git, remote):
    """-> (the branch the remote's HEAD names, None) or (None, why not), from the remote itself."""
    lines, why = ls_remote(git, "--symref", remote, "HEAD")
    for line in lines or []:
        m = re.match(r"ref:\s+refs/heads/(\S+)\s+HEAD$", line.strip())
        if m:
            return m.group(1), None
    return None, ("the remote `%s` could not be reached, or its HEAD names no branch, to find its default branch "
                  "(%s) — the check refuses rather than trust local refs" % (remote, why or "no answer"))


def branch_ref(git):
    """-> (the branchFrom ref as `<remote>/<branch>`, None) or (None, why not). The config is read where
    the remote's default branch is, never from the card's working tree: `branchFrom` absent → the remote's
    default branch; `main` → `<remote>/main`; `origin/HEAD` → what the remote's HEAD names."""
    remotes = [r for r in (git("remote")[0] or []) if r.strip()]
    if not remotes:
        return None, "%s has no remote: the base must be checked against the remote" % git.where
    remote = "origin" if "origin" in remotes else remotes[0]
    home, why = default_branch(git, remote)
    if why:
        return None, why
    start = "%s/%s" % (remote, home)
    if not git.sha(start):
        return None, "the remote's default branch %s is not in this clone — `git fetch %s` first" % (start, remote)
    cfg, why = read_config(git, start)
    if why:
        return None, why
    want = str(((cfg or {}).get("git") or {}).get("branchFrom") or "").strip()
    if want.startswith("refs/remotes/"):
        want = want[len("refs/remotes/"):]
    elif want.startswith("refs/heads/"):
        want = want[len("refs/heads/"):]
    if not want:
        return start, None
    owner = next((r for r in remotes if want.startswith(r + "/")), None)
    if owner is None:
        owner, branch = remote, want             # a bare branch name is that branch as the remote has it
    else:
        branch = want[len(owner) + 1:]
    if branch == "HEAD":
        branch, why = default_branch(git, owner)
        if why:
            return None, why
    ref = "%s/%s" % (owner, branch)
    if not git.sha(ref):
        return None, ("branchFrom `%s` is %s, which this clone does not hold — `git fetch %s` first"
                      % (want, ref, owner))
    return ref, None


def remote_tip(git, ref):
    """-> (the sha the real remote holds for a remote-tracking ref, None) or (None, why not). Never the
    local ref's word: a ref moved locally could hide code under the card's base."""
    remotes, _ = git("remote")
    remote = next((r for r in remotes or [] if ref.startswith(r + "/")), None)
    if not remote:
        return None, ("branchFrom `%s` is not a remote-tracking ref (e.g. origin/main): the base must be checked "
                      "against the remote" % ref)
    branch = ref[len(remote) + 1:]
    lines, why = ls_remote(git, "--exit-code", remote, "refs/heads/%s" % branch)
    if why or not lines or not lines[0].split():
        return None, ("the remote `%s` could not be reached, or has no branch `%s` (%s) — the check refuses rather "
                      "than trust local refs" % (remote, branch, why or "no answer"))
    tip = lines[0].split()[0]
    if not git.sha(tip):
        return None, "the remote's %s is at %s, which this clone does not hold — `git fetch %s` first" % (ref, tip[:12], remote)
    return tip, None


def areas_of(names, cfg, task_glob):
    import fnmatch
    extra = (cfg or {}).get("areaPaths") or {}
    areas, code = set(), []
    for name in names:
        if TEST_PATH.search(name) or fnmatch.fnmatch(name, task_glob):
            continue
        code.append(name)
        if DOC_PATH.search(name):
            continue
        low = name.lower()
        for area, pattern in AREA_PATHS.items():
            if area not in extra and re.search(pattern, low):
                areas.add(area)
        if "tenant" not in extra and re.search(TENANT_DEFAULT, low):
            areas.add("tenant")
        for area, globs in extra.items():
            if area in REVIEWERS and any(fnmatch.fnmatchcase(low, str(g).lower()) for g in globs or []):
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
            wrong.append("review.md:%d `%s` is not a well-formed finding line (`- F<round>.<n> · … · <outcome>`)"
                         % (n, f_lead.group(1)))
            continue
        if f_m and "." not in f_m.group(1):
            wrong.append("review.md:%d `%s` has no round: a finding is `F<round>.<n>`, the round its reviewer's stamp "
                         "carries, so a re-review's F-1 is never taken for an earlier one" % (n, f_m.group(1)))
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
                wrong.append("review.md:%d a table row in `## %s` that is not a finding (F<round>.<n>)" % (n, current))
                continue
        elif NONE_LINE.match(raw):
            sections[current].setdefault("none", (n, "none"))
            continue
        elif f_m:
            parts = [p.strip() for p in re.split(r"\s+·(?:\s+|$)", raw.strip())]
            status = parts[-1] if len(parts) >= 2 else ""
        elif LIST_ITEM.match(raw):
            wrong.append("review.md:%d a list item in `## %s` that is neither a finding (F<round>.<n>) nor `- none`"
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


# ── the stamp, checked against what Claude Code itself wrote ─────────────────────────────────────
def config_root():
    if SESSION["transcript"]:  # <root>/projects/<slug>/<session>.jsonl, from the hook input
        return os.path.dirname(os.path.dirname(os.path.dirname(os.path.realpath(SESSION["transcript"]))))
    return os.path.realpath(os.environ.get("CLAUDE_CONFIG_DIR") or os.path.expanduser("~/.claude"))


def config_root_wrong(worktree, test_root):
    """A config root in a temp dir or in the card's worktree is one the builder could have filled."""
    import tempfile
    root = config_root() + os.sep
    if test_root:
        return None
    for place in {os.path.realpath(tempfile.gettempdir()), os.path.realpath(os.environ.get("TMPDIR") or "/tmp"),
                  os.path.realpath(worktree)}:
        if root.startswith(place + os.sep):
            return ("the Claude Code config root %s is under %s — the transcripts the stamps rest on must be Claude "
                    "Code's own, never a folder the session wrote" % (root.rstrip(os.sep), place))
    return None


def final_record(transcript, marker=MARKER):
    """The agent's own last `marker` object in its transcript (refract/findings/v1 for a reviewer, as
    persist-review reads it; refract/verdict/v1 for the verifier, as persist-verdict reads it)."""
    found = None
    for line in open(transcript, encoding="utf-8", errors="replace"):
        if marker not in line:
            continue
        try:
            content = (json.loads(line).get("message") or {}).get("content")
        except ValueError:
            continue
        for c in content if isinstance(content, list) else []:
            if c.get("type") == "tool_use" and c.get("name") == "SubagentHandback":
                t = (c.get("input") or {}).get("message") or ""
            elif c.get("type") == "text":
                t = c.get("text") or ""
            else:
                continue
            if marker in t:
                found = t
    if not found:
        return None
    blocks = re.findall(r"```(?:json)?[ \t]*\n(.*?)```", found, re.S)
    cands = [b for b in blocks if marker in b][::-1]
    if found.strip().startswith("{"):
        cands.append(found.strip())
    i, j = found.find("{"), found.rfind("}")
    if 0 <= i < j:
        cands.append(found[i:j + 1])
    for c in cands:
        try:
            obj = json.loads(c)
        except ValueError:
            continue
        if isinstance(obj, dict) and obj.get("schema") == marker:
            return obj
    return None


def tool_uses(transcript):
    """-> [(tool name, input)] of every tool call in a session transcript."""
    found = []
    for line in open(transcript, encoding="utf-8", errors="replace"):
        if '"tool_use"' not in line:
            continue
        try:
            content = (json.loads(line).get("message") or {}).get("content")
        except ValueError:
            continue
        for c in content if isinstance(content, list) else []:
            if isinstance(c, dict) and c.get("type") == "tool_use":
                found.append((c.get("name"), c.get("input") or {}, c.get("id")))
    return found


def signed_by_a_reviewer(where, rec, agent, sessions_seen, current=True, marker=MARKER):
    """-> what is wrong with the claim that `agent` itself produced rec: the subagent transcript Claude
    Code wrote, its meta, the parent session's dispatch of it, the same findings, no stamping by hand."""
    signer = rec.get("signer") or {}
    agent_id, path = str(signer.get("agent_id") or ""), signer.get("transcript")
    projects = os.path.join(config_root(), "projects") + os.sep
    if not path or not agent_id:
        return ["%s names no reviewer transcript — persist-review.sh stamps the path Claude Code gives it; a stamp "
                "made without one was not made by a dispatched reviewer" % where]
    real = os.path.realpath(os.path.expanduser(path))
    if not real.startswith(projects) or os.path.basename(real) != "agent-%s.jsonl" % agent_id \
            or os.path.basename(os.path.dirname(real)) != "subagents" or not os.path.isfile(real):
        return ["%s: its transcript %s is not Claude Code's subagent transcript agent-%s.jsonl under %s"
                % (where, path, agent_id, projects)]
    folder = os.path.dirname(os.path.dirname(real))
    # --session holds the CURRENT build's stamps only: an earlier build (archived under runs/<n>/, a card
    # back from QA) was reviewed in the session that built it, and is checked against its own transcripts.
    if current and SESSION["id"] and (os.path.basename(folder) != SESSION["id"] or (
            SESSION["transcript"] and folder != os.path.realpath(SESSION["transcript"])[:-len(".jsonl")])):
        return ["%s: its reviewer ran in session %s, not in this one (%s) — every stamp must come from the session "
                "that opens the card's PR or moves it to review; dispatch the reviewer again here"
                % (where, os.path.basename(folder), SESSION["id"])]
    try:
        meta = json.loads(read_text(real[:-len(".jsonl")] + ".meta.json"))
    except (OSError, ValueError):
        return ["%s: agent-%s.meta.json, which Claude Code writes beside the transcript, is missing" % (where, agent_id)]
    kind = agent_base(meta.get("agentType"))
    if meta.get("finished") is not True or kind != agent_base(signer.get("agent_type")) or (agent and kind != agent):
        return ["%s: the transcript's meta says agent `%s`, finished %s — not a finished `%s`"
                % (where, meta.get("agentType"), meta.get("finished"), agent or signer.get("agent_type"))]
    session = os.path.dirname(os.path.dirname(real)) + ".jsonl"
    # the dispatch is in the session's transcript, or — for an agent started by an agent — in its parent's
    parent = session
    if meta.get("parentAgentId"):
        parent = os.path.join(os.path.dirname(real), "agent-%s.jsonl" % meta.get("parentAgentId"))
    if not os.path.isfile(parent) or not os.path.isfile(session):
        return ["%s: the transcript %s that dispatched the reviewer is missing" % (where, parent)]
    wrong = []
    calls = tool_uses(parent)
    mine = [inp for n, inp, i in calls if n in ("Agent", "Task") and i == meta.get("toolUseId")]
    if not mine:
        wrong.append("%s: %s never dispatched `%s` with tool use %s" % (where, os.path.basename(parent), kind, meta.get("toolUseId")))
    elif not mine[0].get("subagent_type"):
        wrong.append("%s: `%s` was launched with no subagent_type — dispatch the reviewer by its subagent_type "
                     "(`code-reviewer`, `general-purpose` for the reader), so the dispatch names what ran" % (where, kind))
    elif agent_base(mine[0].get("subagent_type")) != kind:
        wrong.append("%s: the dispatch asked for `%s` and `%s` ran" % (where, mine[0].get("subagent_type"), kind))
    if session not in sessions_seen:
        sessions_seen.add(session)
        calls = tool_uses(session) + [c for f in sorted(os.listdir(os.path.dirname(real))) if f.endswith(".jsonl")
                                      for c in tool_uses(os.path.join(os.path.dirname(real), f))]
        hand = [inp.get("command") for n, inp, _ in calls if n == "Bash" and runs_the_engine(str(inp.get("command") or ""))]
        if hand:
            wrong.append("the session %s ran the stamping engine by hand (`%s`) — its stamps are the builder's"
                         % (os.path.basename(session), str(hand[0])[:120]))
    own = final_record(real, marker)
    fields = ("run_id", "mode", "verdict", "criteria") if marker == VERDICT_MARKER else ("run_id", "lens", "findings")
    if own is None or any(own.get(f) != rec.get(f) for f in fields):
        wrong.append("%s: its %s are not the ones the %s returned in its own transcript"
                     % (where, "verdict and criteria" if marker == VERDICT_MARKER else "findings",
                        "verifier" if marker == VERDICT_MARKER else "reviewer"))
    return wrong


def stamped(worktree, run_id, wrong, sessions_seen, current=True):
    """-> {(agent, lens): stamp} for every stamp in ai/runs/<run_id>/reviews/ that a dispatched
    reviewer produced; what is wrong with the others goes to wrong."""
    import glob
    found = {}
    if not run_id:
        return found
    for path in sorted(glob.glob(os.path.join(worktree, "ai", "runs", run_id, "reviews", "*.json"))):
        name = os.path.basename(path)
        where = "ai/runs/%s/reviews/%s" % (run_id, name)
        try:
            rec = json.loads(read_text(path))
        except (ValueError, OSError):
            continue
        if isinstance(rec, dict) and rec.get("schema") == NO_FINDINGS and rec.get("run_id") == run_id:
            wrong.append("reviewer `%s` returned no findings object — dispatch it again (%s; its brief names run %s and "
                         "it ended without the `%s` object)" % (rec.get("agent") or agent_base(rec.get("agent_type")), where, run_id, MARKER))
            continue
        if not isinstance(rec, dict) or rec.get("schema") != MARKER:
            continue
        signer = rec.get("signer") or {}
        if rec.get("run_id") != run_id or signer.get("stamped_by") != "persist-review.sh":
            wrong.append("%s is not a persist-review.sh stamp of run %s" % (where, run_id))
            continue
        agent = agent_base(signer.get("agent_type"))
        if agent in [agent_base(a) for a in rec.get("authors") or []]:
            wrong.append("%s: its signer `%s` edited a path it judged — a reviewer that edits is a builder" % (where, agent))
            continue
        problems = signed_by_a_reviewer(where, rec, None, sessions_seen, current)
        if problems:
            wrong += problems
            continue
        found[(agent, rec.get("lens"))] = rec
    return found


def stale_paths(rec, current, card_paths, task_glob):
    """The card's paths, as they are now, that this stamp did not judge: changed since, or never in its
    scope. Untracked by-products and the task file are not the change."""
    import fnmatch
    judged = {e.get("path"): e.get("blob") for e in (rec.get("scope") or {}).get("paths") or []}
    return {p for p in card_paths if not p.startswith(EXCLUDED) and not fnmatch.fnmatch(p, task_glob)
            and (p not in judged or current.get(p, "deleted") != judged[p])}


def review_size(cfg, name):
    own = (cfg.get("reviewSize") or {}).get(name)
    return own if isinstance(own, int) and not isinstance(own, bool) and own >= 0 else REVIEW_SIZE[name]


def is_product(path):
    return not (TEST_PATH.search(path) or DOC_PATH.search(path) or GENERATED_PATH.search(path))


def lines_changed(git, rows):
    """Added + removed lines over `git diff --numstat` rows, or None when one cannot be counted (a binary)."""
    total = 0
    for row in rows:
        added, removed = (row.split("\t") + ["", ""])[:2]
        if not (added.isdigit() and removed.isdigit()):
            return None
        total += int(added) + int(removed)
    return total


def earned_path(size, areas, cfg):
    """-> (small | medium | large, why): the lightest path a change of this size in these areas may take.
    Size None: it cannot be counted, so it is never small."""
    risky = sorted(areas & RISKY_AREAS)
    if size is not None and size > review_size(cfg, "largeCardLines"):
        return "large", "%d changed lines of product code, over %d" % (size, review_size(cfg, "largeCardLines"))
    if risky:
        return "medium", "it reaches %s, which is never small" % ", ".join(risky)
    if size is None:
        return "medium", "its size cannot be counted"
    if size > review_size(cfg, "smallCardLines"):
        return "medium", "%d changed lines of product code, over %d" % (size, review_size(cfg, "smallCardLines"))
    return "small", "%d changed lines of product code, no risky area" % size


def path_problems(brief_text, tier, size, areas, cfg):
    """-> (what is wrong, the person's word that lowered the path or None) of a card /task built itself: the
    path it took is at least the one its real change earned."""
    line = last_match(brief_text, PATH_LINE)
    if not line:
        return ["brief.md has no `path: small | medium | large — <why>` line: the study writes the card's path "
                "(requirements-check.py --path)"], None
    wrong, word = [], None
    if line.group(1).lower() == "large" and not PATH_LOWERED.search(line.group(2)):
        wrong.append("brief.md says `path: large` and the card was built by /task: a large card goes to /add-feature")
    path, why = earned_path(size, areas, cfg)
    lowered = PATH_LOWERED.search(line.group(2))
    if lowered and not areas & RISKY_AREAS and PATHS.index(lowered.group(1).lower()) < PATHS.index(path):
        path, word = lowered.group(1).lower(), line.group(0).strip()
    if PATHS.index(tier) < PATHS.index(path):
        wrong.append("this card earned the `%s` path and took `%s` (%s): run what `%s` adds and record it as "
                     "`tier: %s` — nothing done so far is done again" % (path, tier, why, path, path))
    return wrong, word


def lines_since(git, rec, gap, current):
    """How many lines of product code changed since this stamp judged the card, or None when that cannot be
    read (a blob the repository does not hold)."""
    judged = {e.get("path"): e.get("blob") for e in (rec.get("scope") or {}).get("paths") or []}
    empty = git("hash-object", "-w", "--stdin", data="")[0]
    rows = []
    for path in gap:
        if not is_product(path):
            continue
        before, after = (b if b and b != "deleted" else (empty or [None])[0] for b in (judged.get(path), current.get(path)))
        out, why = git("diff", "--numstat", str(before), str(after))
        if why:
            return None
        rows += out
    return lines_changed(git, rows)


def finding_ids(where, rec, wrong):
    """-> ({F<round>.<n>: severity}) of a stamp."""
    rnd = int(rec.get("round") or 1)
    ids = {}
    for f in rec.get("findings") or []:
        m = re.fullmatch(r"F-?(\d+)", str((f or {}).get("id") if isinstance(f, dict) else f))
        if not m:
            wrong.append("%s has a finding with no `F-<n>` id" % where)
            continue
        fid = "F%d.%d" % (rnd, int(m.group(1)))
        if fid in ids:
            wrong.append("%s repeats %s" % (where, fid))
        ids[fid] = (f or {}).get("severity") if isinstance(f, dict) else None
    return ids


def check_self(git, worktree, base):
    """The check never runs code the card's builder controls: a copy of it inside the worktree must be
    the copy the card's base holds."""
    me = os.path.realpath(os.path.abspath(__file__))
    top = (git("rev-parse", "--show-toplevel")[0] or [worktree])[0]
    root = os.path.realpath(top) + os.sep
    if not me.startswith(root):
        return None
    rel = me[len(root):]
    held = git.show(base, rel) if base else None
    if held is None or held != open(me, "rb").read():
        return ("this check is the card worktree's own %s, and it differs from the card's base — run the main "
                "checkout's or the global copy, never the one the builder can edit" % rel)
    return None


def built_before_records(git, base, head, ref, code):
    """A card whose code was written before this check came into the project has no first dispatch at the fork
    point, and never will: a card back from the tester on its old branch would be refused for good. True when
    every commit of its own up to that dispatch that changes product code is older than the check's first
    commit on branchFrom. What was built then is still read: the reviews cover the whole diff from the base."""
    came, _ = git("log", "--diff-filter=A", "--format=%ct", ref, "--", ".claude/scripts/requirements-check.py")
    if not base or not came:
        return False
    own, why = git("log", "--first-parent", "--no-merges", "--format=@%ct", "--name-only", "%s..%s" % (base, head))
    if why:
        return False
    at, files = None, {}
    for line in own:
        if line.startswith("@"):
            at = int(line[1:])
            files.setdefault(at, [])
        elif line.strip():
            files[at].append(line.strip())
    return bool(files) and all(t < int(came[-1]) or not code(f) for t, f in files.items())


def test_runs(worktree):
    """-> every record test-lane.sh wrote in the worktree's .claude/evidence/test-runs.jsonl."""
    path = os.path.join(worktree, ".claude", "evidence", "test-runs.jsonl")
    runs = []
    if os.path.isfile(path):
        for line in open(path, encoding="utf-8", errors="replace"):
            try:
                rec = json.loads(line)
            except ValueError:
                continue
            if isinstance(rec, dict):
                runs.append(rec)
    return runs


def red_problems(git, worktree, first, first_dict, d_head, dispatched, code, command, tier, names=()):
    """Tests first: the `red` stage is there, no later than `build`, with no product code before its
    head, and its `cmd` failed in a run test-lane.sh recorded between the dispatch and the stage."""
    import datetime
    if RED not in first:
        return ["stage `red` is missing: /%s %s runs the new tests red before the code, through "
                "`.claude/hooks/test-lane.sh record '<cmd>'`, and appends `red` with that `cmd`" % (command, tier)]
    wrong = []
    t, at, r_head = first[RED]
    if "build" in first and t > first["build"][0]:
        wrong.append("stage `red` (%s) is after `build` (%s): the failing run comes before the code" % (at, first["build"][1]))
    if r_head and d_head:
        early, _ = git.commits("%s..%s" % (d_head, r_head))
        for sha, files in early or []:
            if code(files):
                wrong.append("commit %s changes %s before the red run (red head %s): the code comes after its failing test"
                             % (sha[:8], ", ".join(code(files)[:3]), r_head[:8]))
    cmd = str(first_dict[RED].get("cmd") or "").strip()
    if not cmd:
        return wrong + ["stage `red` names no `cmd` — the test command whose failing run test-lane.sh recorded"]
    tests = [n for n in names if TEST_PATH.search(n)]
    if not any(t in cmd or os.path.basename(t) in cmd.split() or os.path.basename(t) in cmd for t in tests):
        wrong.append("stage `red`: its `cmd` (`%s`) names no test file of the card's diff (%s) — the red run is the "
                     "card's own new test, named in the command" % (cmd[:80], ", ".join(tests[:3]) or "the diff has none"))
    late = t + datetime.timedelta(seconds=60)
    found = False
    for rec in test_runs(worktree):
        when_ = when(rec.get("ts"))
        if rec.get("cmd") != cmd or not isinstance(rec.get("exit_code"), int) or rec["exit_code"] == 0 or when_ is None:
            continue
        if (dispatched and when_ < dispatched) or when_ > late:
            continue
        h = git.sha(str(rec.get("head") or "")) if rec.get("head") else None
        if h and r_head and not git.ancestor(h, r_head):
            continue
        found = True
        break
    if not found:
        wrong.append("stage `red`: no non-zero run of `%s` in %s between the dispatch and the stage — run the new tests "
                     "through `.claude/hooks/test-lane.sh record '%s'` before the code"
                     % (cmd[:80], os.path.join(".claude", "evidence", "test-runs.jsonl"), cmd[:80]))
    return wrong


def green_problems(git, worktree, cmd):
    """A card with no verifier: the command that was red is green in a recorded run on the code as it ends."""
    for rec in reversed(test_runs(worktree)):
        h = git.sha(str(rec.get("head") or "")) if rec.get("cmd") == cmd and rec.get("exit_code") == 0 else None
        if not h:
            continue
        since, why = git("diff", "--name-only", h, "HEAD")
        if not why and not [f for f in since or [] if f.strip() and not DOC_PATH.search(f) and not f.startswith(EXCLUDED)]:
            return []
    return ["no green run of `%s` on the code as it ends: commit, then run `.claude/hooks/test-lane.sh record '%s'`"
            % (cmd[:80], cmd[:80])]


def read_verdict(worktree, run_id):
    """-> the parsed ai/runs/<run_id>/verdict.json, None when absent, or the parse error as a string."""
    path = os.path.join(worktree, "ai", "runs", run_id, "verdict.json")
    if not os.path.isfile(path):
        return None
    try:
        rec = json.loads(read_text(path))
    except (ValueError, OSError) as e:
        return "does not parse: %s" % e
    return rec if isinstance(rec, dict) else "is not an object"


def verdict_problems(rec, run_id, command, tier, current, card_paths, task_glob, sessions_seen):
    """The independent judge: the verifier's acceptance verdict, stamped by persist-verdict.sh from its
    own transcript, PASS, and fresh."""
    where = "ai/runs/%s/verdict.json" % (run_id or "<run_id>")
    if not run_id:
        return []
    if rec is None:
        return ["no %s: /%s %s dispatches @verifier in acceptance mode, and persist-verdict.sh (SubagentStop, "
                "matcher verifier) writes its verdict — verification is off until that hook is wired "
                "(.claude/_proposed-settings-hooks.diff, or apply-baseline-sync.sh --apply --wire-hooks); then "
                "dispatch the verifier" % (where, command, tier)]
    if isinstance(rec, str):
        return ["%s %s" % (where, rec)]
    signer = rec.get("signer") or {}
    if rec.get("schema") != VERDICT_MARKER or rec.get("mode") != "acceptance" or rec.get("run_id") != run_id:
        return ["%s is not an acceptance verdict of run %s" % (where, run_id)]
    if signer.get("stamped_by") != "persist-verdict.sh" or agent_base(signer.get("agent_type")) != "verifier":
        return ["%s is not a persist-verdict.sh stamp of the `verifier` (signer %s, stamped by %s)"
                % (where, signer.get("agent_type"), signer.get("stamped_by"))]
    if "verifier" in [agent_base(a) for a in rec.get("authors") or []]:
        return ["%s: its signer edited a path it judged — a judge that edits is a builder" % where]
    wrong = signed_by_a_reviewer(where, rec, "verifier", sessions_seen, marker=VERDICT_MARKER)
    if rec.get("verdict") != "PASS":
        failing = [str(c.get("id")) for c in rec.get("criteria") or [] if isinstance(c, dict) and c.get("status") != "PASS"]
        wrong.append("%s says %s%s — the verifier's FAIL stops the card: fix the code (never the locked tests) "
                     "and dispatch it again" % (where, rec.get("verdict"), " (not passing: %s)" % ", ".join(failing) if failing else ""))
    gap = stale_paths(rec, current, card_paths, task_glob)
    if gap:
        wrong.append("%s judged another change: %s changed since — STALE: dispatch the verifier again on the change "
                     "as it is" % (where, ", ".join(sorted(gap)[:3])))
    return wrong


def check_record(folder, base_arg, worktree, test_root=False):
    """-> (what is wrong, a summary). An empty list means the run record holds."""
    import datetime
    import fnmatch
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
    second_read = not (command == "task" and tier.lower() == "small")  # its code-reviewer reads the list too
    run_id = str(run.get("run_id") or "")
    if not str(run.get("tier_reason") or "").strip():
        wrong.append("run.json has no `tier_reason`")
    if not RUN_ID.match(run_id):
        wrong.append("run.json has no `run_id` (<YYYYMMDD>-<slug>-<4hex>): the reviewers persist their stamped "
                     "output under ai/runs/<run_id>/reviews/")
        run_id = ""
    git = Git(worktree)
    head = git.sha("HEAD")
    if not head:
        return wrong + ["%s is not a git worktree with a HEAD" % worktree], {}
    root_wrong = config_root_wrong(worktree, test_root)
    if root_wrong:
        return wrong + [root_wrong], {}
    # the base, from the remote's branchFrom; the project's config as the base holds it
    ref, why = branch_ref(git)
    if why:
        return wrong + [why], {}
    mb, _ = git("merge-base", "HEAD", ref)
    base = mb[0] if mb else None
    tip, why = remote_tip(git, ref)
    if why:
        return wrong + [why], {}
    if base and not git.ancestor(base, tip):
        return wrong + ["the card's base %s is not on %s as the remote has it (tip %s): the local ref holds commits the "
                        "remote does not — `git fetch`, or the card rests on code nobody reviewed" % (base[:12], ref, tip[:12])], {}
    if not base or git.sha(base_arg) != base:
        wrong.append("--diff=%s is not the card's base: the merge-base of HEAD and %s is %s"
                     % (base_arg, ref, (base or "?")[:12]))
    me = check_self(git, worktree, base)
    if me:
        return wrong + [me], {}
    cfg, why = read_config(git, base)
    if why:
        return wrong + [why], {}
    task_glob = str(cfg.get("taskFile") or "ai/tasks/*.md").replace("<key>", "*")

    def product(files):
        return [f for f in files if not fnmatch.fnmatch(f, task_glob) and not f.startswith(EXCLUDED)]

    def code(files):
        return [f for f in product(files) if not TEST_PATH.search(f)]

    brief_text = read_text(os.path.join(folder, "brief.md")) if os.path.isfile(os.path.join(folder, "brief.md")) else ""
    card_branch = last_match(brief_text, BRANCH)
    on, _ = git("rev-parse", "--abbrev-ref", "HEAD")
    if not card_branch:
        wrong.append("brief.md has no `branch:` line — /task writes the card's branch there")
    elif on and on[0] != card_branch.group(1):
        wrong.append("the worktree is on `%s`, brief.md's card branch is `%s` — --worktree names the wrong checkout"
                     % (on[0], card_branch.group(1)))
    # the dispatches: the first one is the fork point, on branchFrom; each later one follows it
    lines = all_matches(brief_text, DISPATCHED)
    heads, d_head, dispatched = [], None, None
    for m in lines:
        h = git.sha(m.group(2))
        if not h:
            wrong.append("brief.md's dispatch head %s is no commit of %s" % (m.group(2), worktree))
            heads = None
            break
        heads.append(h)
    if not lines:
        wrong.append("brief.md has no `dispatched: <time> <head sha>` line — /task writes one before every dispatch")
    elif heads:
        if not git.ancestor(heads[0], ref) and not built_before_records(git, base, heads[0], ref, code):
            wrong.append("the first dispatch head %s is not on %s: a card's first build starts at the fork point, so "
                         "nothing of the card exists before it" % (lines[0].group(2), ref))
        for prev, nxt, m in zip(heads, heads[1:], lines[1:]):
            if not git.ancestor(prev, nxt):
                wrong.append("the dispatch head %s does not follow the one before it" % m.group(2))
        if not git.ancestor(heads[-1], head):
            wrong.append("the dispatch head %s is not an ancestor of HEAD" % lines[-1].group(2))
        own, _ = git("rev-list", "--first-parent", "--no-merges", "%s..HEAD" % heads[0])
        on_ref = [c for c in own or [] if git.ancestor(c, ref)]
        if on_ref:
            wrong.append("%s holds the card's own commit %s — the branchFrom ref was moved onto the card; the base "
                         "cannot be read from it" % (ref, on_ref[0][:12]))
        d_head = heads[-1]
    last = lines[-1] if lines else None
    if last:
        at, d_sha = last.group(1), last.group(2)
        dispatched = when(at)
        if dispatched is None:
            wrong.append("brief.md's last `dispatched:` time `%s` is not an ISO-8601 time" % at)
        got = run.get("dispatch") if isinstance(run.get("dispatch"), dict) else {}
        if got.get("at") != at or str(got.get("head") or "") != d_sha:
            wrong.append("run.json `dispatch` (%s %s) is not the latest dispatch in brief.md (%s %s): this record "
                         "is an earlier build's" % (got.get("at"), got.get("head"), at, d_sha))
    # an earlier build of the card is proved by its archived record, not by a folder's name
    sessions_seen = set()
    if heads and len(heads) > 1:
        for n, h in enumerate(heads[:-1], 1):
            arch = os.path.join(folder, "runs", str(n), "run.json")
            try:
                old = json.loads(read_text(arch))
            except (OSError, ValueError):
                wrong.append("brief.md names %d dispatches and runs/%d/run.json, the record of build %d, is missing"
                             % (len(heads), n, n))
                continue
            if git.sha(str((old.get("dispatch") or {}).get("head") or "")) != h:
                wrong.append("runs/%d/run.json is not the record of the build dispatched at %s" % (n, lines[n - 1].group(2)))
                continue
            old_trivial = TIERS.get(str(old.get("command") or "").lstrip("/"), {}).get(str(old.get("tier") or "").lower(), False)
            if old_trivial:
                continue
            dr = [git.sha(str(s.get("head") or "")) for s in old.get("stages") or [] if s.get("stage") == "design-review"]
            if not dr or not dr[0]:
                wrong.append("runs/%d/run.json has no design-review head" % n)
                continue
            early, _ = git.commits("%s..%s" % (h, dr[0]))
            if any(code(f) for _, f in early or []):
                wrong.append("build %d committed code before its design was read" % n)
            old_critic = stamped(worktree, str(old.get("run_id") or ""), wrong, sessions_seen, current=False)
            if not any(a == "plan-critic" for a, _ in old_critic):
                wrong.append("build %d (runs/%d) has no plan-critic stamp of its own run" % (n, n))
    elif os.path.isdir(os.path.join(folder, "runs")) and heads:
        wrong.append("runs/ holds an earlier build, but brief.md names one dispatch only")
    # the stages: time, head, order
    now = datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(minutes=5)
    first, first_dict, reviews, ended = {}, {}, [], None
    for st in run.get("stages") or []:
        if not (isinstance(st, dict) and st.get("stage")):
            continue
        name, t = str(st["stage"]), when(st.get("at"))
        if name not in STAGE_NAMES:
            wrong.append("stage `%s` is not one of %s" % (name, ", ".join(STAGE_NAMES)))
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
        ended = max(ended or t, t)
        first.setdefault(name, (t, st.get("at"), s_head))
        first_dict.setdefault(name, st)
        if name == "review" and s_head:
            reviews.append(s_head)
    previous = None
    # a card that began small and grew: its design is read after the code it grew by, and before the review
    path_line = last_match(brief_text, PATH_LINE)
    raised = command == "task" and not trivial and bool(path_line) and path_line.group(1).lower() == "small" \
        and bool(PATH_RAISED.search(path_line.group(2)))
    if raised and "design-review" in first and "review" in first and first["design-review"][0] > first["review"][0]:
        wrong.append("stage `design-review` (%s) is after `review` (%s): the design of a card that grew is read "
                     "before the panel" % (first["design-review"][1], first["review"][1]))
    for name in STAGES:
        if (trivial and name in DESIGN_READ) or (name == "second-reader" and not second_read):
            continue
        if name not in first:
            wrong.append("stage `%s` is missing (/%s %s requires it)" % (name, command, run.get("tier")))
            continue
        if raised and name in DESIGN_READ:
            continue
        if previous:
            if first[name][0] < first[previous][0]:
                wrong.append("stage `%s` (%s) is before `%s` (%s): the stages run %s"
                             % (name, first[name][1], previous, first[previous][1], " → ".join(STAGES)))
            elif first[name][2] and first[previous][2] and not git.ancestor(first[previous][2], first[name][2]):
                wrong.append("stage `%s` head is not after `%s` head" % (name, previous))
        previous = name
    if not trivial and not raised and d_head and first.get("design-review", (0, 0, None))[2]:
        early, _ = git.commits("%s..%s" % (d_head, first["design-review"][2]))
        for sha, files in early or []:
            if code(files):
                wrong.append("commit %s changes %s before the design was read (design-review head) — code waits for "
                             "plan-critic; a failing test may come first" % (sha[:8], ", ".join(code(files)[:3])))
    if reviews:
        latest = reviews[0]
        for r_head in reviews[1:]:
            if git.ancestor(latest, r_head):
                latest = r_head
        after, _ = git.commits("%s..HEAD" % latest)
        for sha, files in after or []:
            if product(files):
                wrong.append("commit %s changes %s after the last `review` stage (head %s): the command that made it "
                             "re-runs the reviewer of it and appends a later `review` stage"
                             % (sha[:8], ", ".join(product(files)[:3]), latest[:8]))
    for name in ("review.md",) + (("second-reader.md",) if second_read else ()) + (() if trivial else ("design.md",)):
        if not nonempty(os.path.join(folder, name)):
            wrong.append("%s is missing or empty" % name)
    # the change, the areas its paths reach, what the tier allows
    names, why = git("diff", "--name-only", "%s...HEAD" % (base or base_arg))
    names = [n for n in (names or []) if n.strip()]
    if why:
        wrong.append(why)
    elif not names:
        wrong.append("the card's diff (%s...HEAD) lists no file — run the check in the card's worktree" % (base or base_arg)[:12])
    touches = run.get("touches")
    if not isinstance(touches, list):
        wrong.append("run.json has no `touches` list (the areas the diff reaches; [] when none)")
        touches = []
    touches = [str(t) for t in touches]
    areas, changed = areas_of(names, cfg, task_glob)
    # Tests first, or `red: n-a — <reason>` for a change that runs nothing (documentation, configuration)
    red_na = str(run.get("red") or "").strip()
    red_off = False
    if red_first(command, trivial) and red_na:
        runnable = [c for c in changed if not DOC_PATH.search(c) and not CONFIG_PATH.search(c)]
        if not RED_NA.match(red_na):
            wrong.append("run.json `red` is `%s` — the only value is `n-a — <reason>`" % red_na[:60])
        elif runnable:
            wrong.append("run.json says `red: %s`, and the change runs code (%s): only a documentation or configuration "
                         "change has no failing test first" % (red_na[:60], ", ".join(runnable[:3])))
        elif RED in first:
            wrong.append("run.json says `red: n-a` and records a `red` stage: one or the other")
        else:
            red_off = True
    elif red_first(command, trivial):
        wrong += red_problems(git, worktree, first, first_dict, d_head, dispatched, code, command, run.get("tier"), names)
    for area in sorted(areas - set(touches)):
        wrong.append("the diff reaches `%s` and `touches` leaves it out, so %s never ran" % (area, REVIEWERS[area]))
    if trivial and command in ("fix-bug", "refactor") and len(changed) > 1:
        wrong.append("/%s `trivial` changes %d non-test files (%s): trivial is one site — promote the tier"
                     % (command, len(changed), ", ".join(changed[:5])))
    if trivial and command == "add-feature" and [c for c in changed if not DOC_PATH.search(c)]:
        wrong.append("/add-feature `T0` changes code (%s): T0 is documentation or configuration that does not run"
                     % ", ".join([c for c in changed if not DOC_PATH.search(c)][:5]))
    risky = areas & RISKY_AREAS
    if trivial and command == "enhance-ui" and risky:
        wrong.append("/enhance-ui `leaf-local` reaches %s: a trivial tier never does" % ", ".join(sorted(risky)))
    agents = {str(a["agent"]).strip().lstrip("@"): a for a in run.get("agents") or [] if isinstance(a, dict) and a.get("agent")}
    size_rows, _ = git("diff", "--numstat", base or base_arg)
    size = lines_changed(git, [row for row in size_rows or [] if is_product(row.split("\t")[-1])])
    small = size is not None and size <= review_size(cfg, "smallCardLines")
    path_word = None
    if command == "task":
        small = small or tier.lower() == "small"  # lowered on the person's word; path_problems refuses any other
        path_wrong, path_word = path_problems(brief_text, tier.lower(), size, areas | (set(touches) & RISKY_AREAS), cfg)
        wrong += path_wrong
        if not red_off and str((first_dict.get(RED) or {}).get("cmd") or "").strip():
            wrong += green_problems(git, worktree, str(first_dict[RED]["cmd"]).strip())
    need = ([] if trivial else ["plan-critic"]) + ["code-reviewer"] + ([] if small else ["test-reviewer"])
    if command == "task" and tier.lower() == "large":
        need.append("architecture-reviewer")
    for t in touches:
        if t not in REVIEWERS:
            wrong.append("`touches` names `%s`, not one of %s" % (t, ", ".join(sorted(REVIEWERS))))
        elif REVIEWERS[t] not in need and not (small and t not in RISKY_AREAS):
            need.append(REVIEWERS[t])
    for canonical, other in STANDS_IN.items():
        if canonical in need and canonical not in agents and other in agents:
            need[need.index(canonical)] = other
    if cfg.get("multiTenant") and "tenant" not in (cfg.get("areaPaths") or {}):
        wrong.append("task-flow.json (at the base) says multiTenant and lists no areaPaths.tenant")
    # the reviewers: their own output, stamped by the hook, signed by what Claude Code wrote
    stamps = stamped(worktree, run_id, wrong, sessions_seen)
    tracked, _ = git("diff", "--name-only", base or base_arg)
    card_paths = [p for p in (tracked or []) if p.strip() and not p.startswith(EXCLUDED) and not fnmatch.fnmatch(p, task_glob)]
    all_paths = set(card_paths)
    verdict = read_verdict(worktree, run_id) if verifies(command, trivial) and run_id and not red_off else None
    for rec in list(stamps.values()) + ([verdict] if isinstance(verdict, dict) else []):
        all_paths |= {e.get("path") for e in (rec.get("scope") or {}).get("paths") or []}
    current = git.blobs(sorted(p for p in all_paths if p))
    area_of = {}
    for area, reviewer in REVIEWERS.items():
        area_of.setdefault(reviewer, set()).add(area)
        if reviewer in STANDS_IN:
            area_of.setdefault(STANDS_IN[reviewer], set()).add(area)

    def important(key, rec):
        return key[0] != "plan-critic" and any(isinstance(f, dict) and f.get("severity") == "IMPORTANT" for f in rec.get("findings") or [])

    def holds(key, rec):
        """-> (ok, the stale paths). A stamp holds when every file of the card it judged is as it judged
        it. When not: an area reviewer still holds if the changed files are outside its area — and an
        area reviewer that only the brief's `touches` names (no card path in its area) holds only while
        no code changes. The whole panel reads the card once: after that the second reader,
        test-reviewer and an area reviewer outside RISKY_AREAS are carried by a later code-reviewer stamp
        that holds, so a round of fixes costs one reader. The reviewer of a risky area the change touched
        runs again; code-reviewer does too. After a reading that ended clean (code-reviewer's second round or a
        later one with no IMPORTANT finding, or a first round in which nobody had one) a change of at most
        `smallFixLines` lines outside every risky area sends nobody back: its tests hold it."""
        gap = stale_paths(rec, current, card_paths, task_glob)
        if not gap:
            return True, None
        fixes_read = key[0] == "code-reviewer" and key[1] != READER_LENS and int(rec.get("round") or 1) >= 2
        if key[0] != "plan-critic" and not any(important(k, r) for k, r in ([(key, rec)] if fixes_read else stamps.items())) \
                and not (areas_of(sorted(gap), cfg, task_glob)[0] & RISKY_AREAS):
            late = lines_since(git, rec, gap, current)
            if late is not None and late <= review_size(cfg, "smallFixLines"):
                return True, None
        if key[0] == "code-reviewer" and key[1] != READER_LENS:
            return False, sorted(gap)
        agent = key[0] if key[1] != READER_LENS else "second-reader"

        def carried():
            t = when(rec.get("persisted_at"))
            return any(k[0] == "code-reviewer" and k[1] != READER_LENS and t and when(f.get("persisted_at"))
                       and when(f.get("persisted_at")) > t and holds(k, f)[0] for k, f in stamps.items())
        if agent != "plan-critic" and not (area_of.get(agent, set()) & RISKY_AREAS) and carried():
            return True, None
        if agent in area_of:
            if not (areas & area_of[agent]):
                # in `touches` by the brief's word, and no path of the card names its area: its area is
                # wherever the card is, so any change to code after its review runs it again
                if [p for p in gap if not TEST_PATH.search(p) and not DOC_PATH.search(p)]:
                    return False, sorted(gap)
                return True, None
            in_area, _ = areas_of(sorted(gap), cfg, task_glob)
            if not (in_area & area_of[agent]):
                return True, None
            return False, sorted(gap)
        return False, sorted(gap)
    severity, reported = {}, {}
    for name in need:
        if name not in agents:
            wrong.append("reviewer `%s` did not run (no entry in `agents`)%s" % (
                name, " — or `%s`, its judge where that pack is installed" % STANDS_IN[name] if name in STANDS_IN else ""))
            continue
        if str(agents[name].get("verdict") or "").upper().startswith("UNREVIEWED"):
            wrong.append("reviewer `%s` is UNREVIEWED: install its pack (/setup-project --include=<pack>)" % name)
            continue
        mine = {k: r for k, r in stamps.items() if k[0] == name and k[1] != READER_LENS}
        if not mine:
            wrong.append("reviewer `%s` has no stamp in ai/runs/%s/reviews/ that it produced itself — persist-review.sh "
                         "writes one when the dispatched reviewer returns" % (name, run_id or "<run_id>"))
            continue
        ids = {}
        for key, rec in mine.items():
            if name != "plan-critic":
                ok, gap = holds(key, rec)
                if not ok:
                    wrong.append("the `%s` review (lens %s) judged another change: %s changed since — STALE: it runs "
                                 "again on the change as it is" % (name, key[1], ", ".join(gap[:3])))
            ids.update(finding_ids("ai/runs/%s/reviews/%s-%s.json" % (run_id, name, key[1]), rec, wrong))
        reported[name] = ids
        severity.update({(name, k): v for k, v in ids.items()})
    if verifies(command, trivial) and not red_off:
        wrong += verdict_problems(verdict, run_id, command, run.get("tier"), current, card_paths, task_glob, sessions_seen)
    if second_read and "second-reader" not in agents:
        wrong.append("`agents` has no `second-reader` entry")
    readers = {k: r for k, r in stamps.items() if k[1] == READER_LENS}
    reader_ids = {}
    if second_read and not readers:
        wrong.append("no second-reader stamp (lens `%s`) produced by a dispatched reader in ai/runs/%s/reviews/"
                     % (READER_LENS, run_id or "<run_id>"))
    for key, rec in readers.items():
        ok, gap = holds(key, rec)
        if not ok:
            wrong.append("the second reader judged another change: %s changed since and no later code-reviewer run "
                         "judged it — STALE" % ", ".join(gap[:3]))
        reader_ids.update(finding_ids("ai/runs/%s/reviews/%s-%s.json" % (run_id, key[0], READER_LENS), rec, wrong))
    if second_read or readers:
        reported["second-reader"] = reader_ids
    findings, open_findings, decided_important = 0, 0, []
    card_commits, _ = git("rev-list", "--first-parent", "%s..HEAD" % (heads[0] if heads else (base or base_arg)))
    card_commits = set(card_commits or [])
    if nonempty(os.path.join(folder, "review.md")):
        sections = review_sections(os.path.join(folder, "review.md"), wrong)
        for name in need + (["second-reader"] if second_read else []):
            if name not in sections:
                wrong.append("review.md has no `## %s` section" % name)
            elif not sections[name]:
                wrong.append("review.md `## %s` lists no finding and does not say `- none`" % name)
        for name, ids in reported.items():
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
                    if not full or full not in card_commits:
                        wrong.append("review.md:%d %s (%s) is `fixed %s`, which is not a commit of the card"
                                     % (n, fid, name, sha))
                        continue
                    shown, _ = git("show", "--format=", "--name-only", "-m", "--first-parent", full)
                    if not code([f for f in shown or [] if f.strip()]):
                        wrong.append("review.md:%d %s (%s) is `fixed %s`, a commit that changes only tests or the task "
                                     "file" % (n, fid, name, sha))
        if nonempty(os.path.join(folder, "second-reader.md")):
            listed = reader_lines(folder, wrong)
            plain = sorted("F%s" % f.split(".", 1)[1] for f in reader_ids)
            if sorted(listed) != plain:
                wrong.append("second-reader.md lists %s and the stamped reader reports %s"
                             % (", ".join(listed) or "none", ", ".join(plain) or "none"))
    return wrong, {"command": command, "tier": run.get("tier"), "trivial": trivial, "reviewers": need,
                   "areas": sorted(areas), "findings": findings, "open_findings": open_findings,
                   "decided_important": decided_important, "base": base, "ref": ref, "tip": tip,
                   "red_na": red_na if red_off else "", "path_word": path_word or "", "time": phase_minutes(dispatched, first, ended),
                   "config": config_root(), "test_root": test_root}


FLAGS = ("--required", "--record-only", "--json", "--test-config-root", "--change-record", "--study")


def phase_minutes(dispatched, first, ended):
    """Minutes before the code, on it and after it, from the stages; None where one of the three is not timed."""
    marks = [dispatched, (first.get("build") or (None,))[0], (first.get("tests") or (None,))[0], ended]
    if None in marks:
        return None
    return tuple(max(0, round((b - a).total_seconds() / 60)) for a, b in zip(marks, marks[1:]))


def time_line(minutes, tier):
    """The three times beside the path's own; a phase over its time is named, for the report to say why."""
    names, given = ("before the code", "the code", "after the code"), CARD_TIME.get(tier)
    line = "time: " + " · ".join("%s %d min" % pair for pair in zip(names, minutes))
    if not given:
        return line
    over = [n for n, m, g in zip(names, minutes, given) if m > g]
    return line + " (given %d · %d · %d%s)" % (given + (" — OVER: " + ", ".join(over) + "; say why in the report" if over else "",))


def print_path(argv):
    """--path: the path a card earns, before the build from the files it will touch, or from what is built."""
    given = dict(a.split("=", 1) for a in argv if a.startswith("--") and "=" in a)
    unknown = [a for a in argv if a != "--path" and a.split("=", 1)[0] not in ("--files", "--lines", "--diff", "--worktree")]
    worktree, lines = given.get("--worktree") or ".", given.get("--lines")
    if unknown or bool(given.get("--files")) == bool(given.get("--diff")) or (
            given.get("--files") and not (lines or "").isdigit()) or (given.get("--diff") and lines is not None):
        print("usage: requirements-check.py --path --files=<path>,<path>… --lines=<product lines expected> [--worktree=<path>]\n"
              "       requirements-check.py --path --diff=<the card's base> [--worktree=<path>]", file=sys.stderr)
        return 2
    if given.get("--files"):
        cfg, why = project_config(os.path.join(worktree, "x"))
        names, size = [n.strip() for n in given["--files"].split(",") if n.strip()], int(lines)
    else:
        git = Git(worktree)
        cfg, why = read_config(git, given["--diff"])
        rows, bad = git("diff", "--numstat", given["--diff"])
        why = why or bad
        names = [row.split("\t")[-1] for row in rows or []]
        size = lines_changed(git, [row for row in rows or [] if is_product(row.split("\t")[-1])])
    if why:
        print("requirements-check: %s" % why, file=sys.stderr)
        return 2
    areas, _ = areas_of(names, cfg, str((cfg or {}).get("taskFile") or "ai/tasks/*.md").replace("<key>", "*"))
    print("path: %s — %s · areas: %s" % (earned_path(size, areas, cfg or {}) + (", ".join(sorted(areas)) or "none",)))
    return 0


def main(argv):
    if argv == ["--version"]:
        print("requirements-check record %d" % RECORD_CHECK_VERSION)
        return 0
    if "--path" in argv:
        return print_path(argv)
    args = [a for a in argv if not a.startswith("--")]
    flags = [a for a in argv if a.startswith("--")]
    diff_base, worktree = None, None
    for f in flags:
        if f.startswith("--diff="):
            diff_base = f.split("=", 1)[1]
        elif f.startswith("--worktree="):
            worktree = f.split("=", 1)[1]
        elif f.startswith("--session="):
            SESSION["id"] = f.split("=", 1)[1]
        elif f.startswith("--session-transcript="):
            SESSION["transcript"] = f.split("=", 1)[1]
        elif f not in FLAGS:
            print("requirements-check: unknown flag %s (known: %s, --diff=<base>, --worktree=<path>, --session=<id>, "
                  "--session-transcript=<path>, --version)" % (f, ", ".join(FLAGS)), file=sys.stderr)
            return 2
    st = SESSION["transcript"]
    if SESSION["id"] is not None and not re.fullmatch(r"[A-Za-z0-9_-]+", SESSION["id"]) or st is not None and (
            not SESSION["id"] or os.path.basename(st) != "%s.jsonl" % SESSION["id"]
            or os.path.basename(os.path.dirname(os.path.dirname(os.path.realpath(st)))) != "projects"):
        print("requirements-check: --session=<id> takes a Claude Code session id, and --session-transcript=<path> "
              "that session's <root>/projects/<slug>/<id>.jsonl", file=sys.stderr)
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
    if "--change-record" in flags and (is_folder or required):
        print("requirements-check: --change-record reads one file (a change record or a task file), not a folder", file=sys.stderr)
        return 2
    if "--study" in flags and (is_folder or "--change-record" in flags):
        print("requirements-check: --study reads one requirements.md, before the build", file=sys.stderr)
        return 2
    if not is_folder and (record_only or diff_base or worktree):
        print("requirements-check: --record-only, --diff and --worktree read a record folder, not a file", file=sys.stderr)
        return 2
    if not is_folder and SESSION["id"] is not None:
        print("requirements-check: --session reads a record folder's stamps, not a file", file=sys.stderr)
        return 2
    if is_folder and not diff_base:
        print("requirements-check: a record folder is checked against the card's commits: give "
              "--diff=<the card's base> --worktree=<the card's worktree>", file=sys.stderr)
        return 2
    lines, result = [], {}
    rc = 0
    if is_folder:
        wrong, record = check_record(path, diff_base, worktree or ".", "--test-config-root" in flags)
        lines += ["RECORD %s" % w for w in wrong]
        if wrong:
            lines.append("run record: FAIL — %s: %d problem(s)" % (path, len(wrong)))
        else:
            note = ""
            if record["decided_important"]:
                note = " — IMPORTANT finding(s) closed as decided, for the person to read: %s" % "; ".join(record["decided_important"])
            if record.get("red_na"):
                note += " — no red run and no verdict, for the person to read: red %s" % record["red_na"]
            if record.get("path_word"):
                note += " — a lighter path than its size, on the person's word: %s" % record["path_word"]
            if record.get("time"):
                lines.append(time_line(record["time"], record["tier"]))
            lines.append("run record: PASS — /%s, tier %s, base %s (merge-base with %s; the remote's tip %s), "
                         "transcripts from %s%s, %d reviewer(s), %d finding(s), every one closed%s"
                         % (record["command"], record["tier"], record["base"][:12], record["ref"], record["tip"][:12],
                            record["config"], " (TEST CONFIG ROOT — --test-config-root, never for a real card)"
                            if record["test_root"] else "", len(record["reviewers"]), record["findings"], note))
        result.update({"folder": path, "record": record, "record_wrong": wrong})
        rc = 1 if wrong else 0
    if not record_only:
        list_rc, list_lines, data = check_list(os.path.join(path, "requirements.md") if is_folder else path, required,
                                               "--change-record" in flags, "--study" in flags)
        lines += list_lines
        result["list"] = data
        rc = rc or list_rc
    if as_json:
        result["exit"] = rc
        print(json.dumps(result, ensure_ascii=False, indent=2))
    else:
        print("\n".join(lines))
    return rc


def check_list(path, required, change_record=False, study=False):
    """-> (exit code, the lines to print, the list as data). A change record (`--change-record`: the
    record of a change with no card, or a task file's copy of its list) has no numbered lines; its
    Actions, Gaps and What already exists are all required. `study`: before the build (`--study`)."""
    out = []
    if not os.path.exists(path):
        if required:
            return 1, ["requirements: FAIL — this card needs a requirement list and %s has none" % path], {"file": None}
        return 0, ["requirements: none (a small card: the brief's Steps are its list)"], {"file": None}
    config, config_wrong = project_config(path)
    if config_wrong:
        return 1, ["requirements: FAIL — %s: fix it, the list's actions and kinds of record are read from it"
                   % config_wrong], {"file": path, "config": config_wrong}
    rows, fence_at = ([], None) if change_record else read_rows(path)
    for r in rows:
        status = r.pop("status")
        r["verdict"], r["why"] = judge(status)
        r["waits"] = bool(WAITS.match(status.strip().strip("`*").strip()))
    open_rows = [r for r in rows if r["verdict"] == "OPEN"]
    # A list is judged by the rules of the day it started. A change record carries its list's
    # `Started:` (task-file.py record copies it); one with none was written now, by hand.
    started = STARTED.search(read_text(path))
    # `Started: undated` is a copy of a list that carried no date, which is an old list.
    # Only a copy: a file that says undated and holds none of the copied sections is a record written now.
    undated = change_record and not started and bool(UNDATED.search(read_text(path))) and any(
        find_section(read_text(path).split("\n"), h) for h in (r"^actions\b|^الحركات", r"^gaps\b", EXISTING_HEADING))
    late = bool(started.group(1) >= SECTIONS_FROM) if started else (change_record and not undated)
    if study:  # a line waits for its build or its answer; an unknown status is still wrong
        open_rows = [r for r in open_rows if r["waits"] is False]
    open_cells, cell_count, actions_wrong, uncovered = read_actions(path, rows, config, late)
    if study:
        listed = {r["id"] for r in rows}
        open_cells = [c for c in open_cells if c.get("line_id") not in listed]
    if change_record and actions_wrong is None and not cell_count and not undated \
            and (not started or started.group(1) >= ACTIONS_FROM) \
            and not find_section(read_text(path).split("\n"), r"^actions\b|^الحركات"):
        actions_wrong = "a change record has no Actions section: the table, or `none — <why>`"
    sections_wrong = uncovered + read_sections(path, late, study)
    if study:
        lines = read_text(path).split("\n")
        design = find_section(lines, r"^design elements\b")
        if design and not table_rows(lines, design):
            sections_wrong.append("the Design elements section has no row: it is there only with a design file, "
                                  "take it out")
    later = [r for r in rows if r["verdict"] in ("QUESTION", "SKIPPED")]
    data = {"file": path, "rows": rows, "open": len(open_rows) + len(open_cells) + len(sections_wrong),
            "open_actions": open_cells, "sections": sections_wrong,
            "not_in_this_round": [r["id"] for r in later]}
    for r in open_rows:
        out.append("OPEN %s (%s:%d): %s" % (r["id"], path, r["line"], r["why"]))
    for c in open_cells:
        out.append("OPEN %s × %s (%s:%d): %s" % (c["action"], c["kind"], path, c["line"], c["why"]))
    for w in sections_wrong:
        out.append("OPEN %s" % w)
    if later:
        out.append("Not in this round:")
        out += ["  %s — %s" % (r["id"], r["text"][:160]) for r in later]
    if fence_at:
        return 1, out + ["requirements: FAIL — the code fence opened at %s:%d is never closed" % (path, fence_at)], data
    if not rows and not change_record:
        return 1, out + ["requirements: FAIL — %s has no numbered line (R1, R2, …)" % path], data
    if actions_wrong:
        return 1, out + ["requirements: FAIL — %s: %s" % (path, actions_wrong)], data
    counts = {}
    for r in rows:
        counts[r["verdict"]] = counts.get(r["verdict"], 0) + 1
    summary = " · ".join("%d %s" % (counts[k], k.lower()) for k in ("BUILT", "QUESTION", "SKIPPED", "OPEN")
                         if k in counts) or "a change record"
    if cell_count:
        summary += " · actions: %d cell(s), %d open" % (cell_count, len(open_cells))
    if sections_wrong:
        summary += " · %d section problem(s)" % len(sections_wrong)
    failed = bool(open_rows or open_cells or sections_wrong)
    out.append("requirements: %s — %d line(s): %s" % ("FAIL" if failed else "PASS", len(rows), summary))
    return (1 if failed else 0), out, data


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
