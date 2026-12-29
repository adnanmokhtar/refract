#!/usr/bin/env bash
# PreToolUse hook (Bash · mcp__.*) — a card's PR is not opened, and the card is not moved to the
# review list, while its run record does not hold.
# Exit 2 = block (Claude sees the stderr reason). Exit 0 = allow.
#
# WHY A HOOK. `/task` Phase 6 runs the closure check (requirements-check.py) itself, so the session
# whose work is judged also chooses where the check reads Claude Code's transcripts from: a session
# that writes the three files a stamp rests on into a folder of its own, and points
# CLAUDE_CONFIG_DIR there, passes. This hook runs the same check with what only Claude Code writes —
# the hook input's `session_id` and `transcript_path` — and without CLAUDE_CONFIG_DIR from the
# environment: every reviewer stamp must come from THIS session's own `subagents/` folder, under the
# config root its transcript lies in.
#
# WHEN.
#   - a PR opened: `gh pr create` / `gh pr new` run as a command in a Bash command line — gh where a
#     command can start (the start, after a separator, assignments or a prefix word such as env, sudo,
#     xargs, `bash -c`, eval), never gh named as text in a message, an echo or a grep pattern (a quoted
#     string holding whitespace, or a heredoc that is a message or is read by no shell, is text
#     unless `bash -c` / `eval` or a call in it runs it) — in any form an ordinary shell command takes: gh by any path (`/opt/homebrew/bin/gh`), escaped (`\gh`), through a variable
#     (`$GH`), inside `bash -c "…"` / `$(…)` / backticks, `-R`/`--repo` before or after `pr`, any
#     whitespace, a `\` line continuation, quoted or escaped words (`gh "pr" create`, `cr\eate`: the
#     command is matched with `\`+newline joined and every quote and backslash removed); `gh api
#     …/pulls` sending fields (`-f head=x`, `-fhead=x`) or `-X POST`; a GraphQL `createPullRequest`
#     (`gh api graphql`, curl); curl POSTing to api.github.com/repos/…/pulls; or a GitHub MCP tool
#     whose name holds `create_pull_request`. Where the call names its head (`--head`, `-f head=…`,
#     `"head": "…"`, `headRefName`) it is read from the command as written; otherwise — no head, or
#     a `--head` only the flattened command shows (`--head \`+newline, a tab, `"--head"`, `--he\ad`) —
#     the branch cannot be read (§ WHICH CARD, "name --head literally");
#     NOT CAUGHT, by design: deliberate evasion — a shell function or alias wrapping gh, a script
#     file, a python / node subprocess, an API call assembled at run time. The gate holds an honest
#     session to the card's record; it is not a sandbox, and does not chase those;
#   - a Trello REST move to the review list from Bash — `…/1/cards/<id>?idList=<reviewListId>` (query,
#     `-d`, JSON body) or `…/1/cards/<id>/idList?value=<reviewListId>`;
#   - a tracker MCP call (`mcp__…`) whose tool_input carries `idList` / `listId` equal to
#     `reviewListId`, or `status` / `state` / `transition` / `transitionName` / `listName` equal to the
#     `review` list name (case-insensitive) — both read from `.claude/task-flow.json`. No
#     `reviewListId` → a list-id move is not recognised (the name → id lookup is the tracker's).
# WHICH CARD. A record folder in the main checkout's `ops-local/refine/<card-key>/`.
#   - A PR: the folder whose brief.md says `branch: <b>`, b being the `--head`/`-H` (or the MCP call's
#     `head`), else the branch checked out where the command runs — the directory of the LAST `cd
#     <dir>` before `gh pr`, else the payload `cwd`. A `$v` / `${v}` in either is read from a `v=<literal>`
#     (or `export v=`) earlier in the same command, so the owner's `export PATH=…; cd "$WT" || exit 1;
#     b=feat/x; git push …; gh pr create --head $b` is gated. A branch no brief names — a docs PR, a
#     merge/conflict branch — is not a card: allowed. A head that is partly literal
#     (`merge/main-into-staging-$S`, `${rest%%:*}` after a literal) is a pattern — each unknown part
#     `*` — and only the checked-out cards whose branch matches it are checked. The head is read as one shell word: `"f""eat/x"` and
#     `feat/x\y` are what the shell passes. When nothing names the branch at
#     all, every card whose branch is checked out in a worktree must hold, or the PR is refused with
#     "name --head literally". A `cd` into a directory that is no repository (`cd /tmp && gh -R …`)
#     falls back to the payload cwd's repository.
#   - A move: the folder named by an IDENTIFYING field of the call only — the REST URL's card id, or the
#     MCP call's cardId / idCard / card_id / id / shortLink / issueKey / issueId / key / task_id / taskId
#     / number — equal to the folder name or to a value on the brief's `card-id:` header line. Never a
#     destination field (a list name appears in many briefs' headers). No folder → allowed (a move
#     carries no title or body to tell a card from another list's).
#   - A card that is no longer in progress here is no candidate, whichever way it was found: its branch
#     checked out in no worktree, or already merged into `git.branchFrom` (default origin/main) — a
#     shipped card keeps its brief.
# A CARD WITH ONE FILE. The card's branch, checked out in a worktree, holds a file in the `taskFile` folder with a
#     `## Done when` section and that `Branch:`: `card-file.py check` alone decides, and nothing below is read. The
#     run record is the full path's (`/task … --path=full`) and of cards opened before 2026-12-24. A branch that
#     brings code and adds one file there with no `Branch:` or no `## Done when` is held the same way: the less a
#     card's file said, the less was asked of it.
# SEVERAL CARDS JOINED. A `merge/<slug>-into-<target>` branch that brings two card files or more is a batch:
#     `join-cards.py check` decides (its joined test passed on this content, every pair read, the target in).
# A CARD WITH NO FOLDER. Only the PR's branch, or a card reference at the very start of its title, makes
# it a card's PR — never its body: a release PR lists several cards, a fix links the card it follows
# up, and prose holds `UTF-8` and `#12`. A branch (the head, else the checked-out branch) or a title
# prefix (`[KEY-1] …`, `(KEY-1) …`, `KEY-1: …`, `feat(KEY-1): …`; `--title`/`-t`, or the MCP call's
# `title`) naming a card of the configured provider (`provider` in .claude/task-flow.json; none → any
# tracker URL or `trello:`/`jira:`/`linear:`/`clickup:`/`gh:` prefix, never a bare key) is that card's
# PR: the folder whose name or `card-id:` holds the reference is checked, and no folder at all is
# refused — a card built without /task never reaches a PR unchecked. Refs (task-providers.md): a
# trello.com/c/<shortLink>, …/browse/KEY-1, linear.app/…/issue/KEY-1, github.com/…/issues/<n>,
# app.clickup.com/t/<id> URL; with `provider` jira or linear a bare KEY-1 (a GitHub `#<n>` is never
# read: it is how a PR cites an issue it does not close). A PR naming no card is not a card's: allowed.
# WHAT IS CHECKED, each from the main checkout's copy (else the global one) — never the card
# worktree's, which the builder can edit — every one exit 0 or the PR / the move is refused.
# ONE BUDGET, AND RUNNING OUT REFUSES. Every check, and every card a PR may be, shares one wall-clock
# budget counted from the hook's start: REFRACT_CARD_GATE_TIMEOUT (default 240 s, at most 280 s),
# below the 300 s `timeout` its wiring in settings.json sets. Claude Code kills a hook at that
# timeout and a killed PreToolUse hook does not block, so the hook must answer first: a check still
# running at the deadline is killed with its whole process group, one not started by then is not
# started, and a watchdog refuses whatever else is still running — each says so and refuses.
#   1. the run record, requirements-check.py --record-only, in the worktree that has the card's branch
#      checked out, against the merge-base with `git.branchFrom` (default origin/main). A copy older
#      than record 8 (no --session) → block: stale install;
#   2. the list: the project's `closureCheck` (task-flow.json, `<key>` → the card's key, `<worktree>` → the
#      worktree of its branch, run in the main checkout) when it names one, else the same requirements-check.py run without --record-only, so
#      the list in the record folder is read too (`--required` when brief.md says `requirements: list`);
#   3. the task file (`taskFile`, default ai/tasks/<key>.md, in the card worktree):
#      `task-file.py check <file> --stage=close --record=<folder>`; no task file refuses;
#   4. gate-check: a FAIL recorded in the card worktree's .claude/evidence/<HEAD>/ by a check not in
#      shadow mode, or G0 (the acceptance lock) FAILing in any mode — recorded, or run now
#      (`gate-check.py --local --only=G0 --no-evidence`, cheap: hashes, no tests). /task Phase 5 moves
#      no card on a FAIL; this is what holds a session that skips it.
# Only the CURRENT build's stamps are held to this session (an earlier build — a card back from QA —
# was reviewed in its own session). A card whose current build ran in another session is refused, and
# the message names that session (brief.md `session:`): the PR and the move belong there, or the
# reviewers run again here (`claude attach <id>` takes a background session's short id or name).
# Opt out per project: create .claude/.no-card-record-gate

set -uo pipefail

[ -f ".claude/.no-card-record-gate" ] && exit 0
payload=$(cat)
# Fast path: no python for a command that opens no PR and moves no card. Matched with every quote and
# backslash removed, so `gh pr cr\eate`, `gh "pr" create` and a JSON `\t` still reach python.
# By tr: bash 3.2 (macOS) takes seconds to do it itself on a 15 KB command, and minutes on a longer one.
flat=$(printf '%s' "$payload" | LC_ALL=C tr -d "\\\\\"'")
case "$flat" in
  *pr*create*|*pr*new*|*pulls*|*createPullRequest*|*mcp__*|*api.trello.com*) ;;
  *) exit 0 ;;
esac
# On Windows Python reads files in the machine's own encoding unless told, and `python3` may be the shop's
# stub, which runs nothing: the real one is `python`.
export PYTHONUTF8=1
PY=python3
"$PY" -c "" >/dev/null 2>&1 || PY=python
if ! "$PY" -c "import sys; sys.exit(sys.version_info[0] != 3)" >/dev/null 2>&1; then
  case "$flat" in
    *pr*create*|*pr*new*|*create_pull_request*|*/pulls*|*createPullRequest*)
      echo "Blocked by card-record-gate: python3 is missing, so the card's run record cannot be checked before its PR opens." >&2
      exit 2 ;;
  esac
  exit 0
fi

printf '%s' "$payload" | "$PY" -c '
import json, os, re, shutil, signal, subprocess, sys, time

# One budget for the whole hook, below its settings.json timeout (§ ONE BUDGET).
try:
    BUDGET = min(max(int(os.environ.get("REFRACT_CARD_GATE_TIMEOUT") or 240), 1), 280)
except ValueError:
    BUDGET = 240
DEADLINE = time.monotonic() + BUDGET
CHILD = []


def kill(proc):
    """The process and all it started; Windows has no process groups, so the process alone."""
    try:
        os.killpg(proc.pid, signal.SIGKILL) if hasattr(os, "killpg") else proc.kill()
    except OSError:
        pass


def out_of_time(*_):
    for c in CHILD:
        kill(c)
    print("Blocked by card-record-gate: its checks did not finish in %ds (REFRACT_CARD_GATE_TIMEOUT, the "
          "whole hook\x27s budget) — a check that cannot finish refuses. Run them yourself (/task Phase 6), "
          "then try again." % BUDGET, file=sys.stderr)
    os._exit(2)


if hasattr(signal, "setitimer"):        # not on Windows: there each command below still has its own limit
    signal.signal(signal.SIGALRM, out_of_time)
    signal.setitimer(signal.ITIMER_REAL, BUDGET + 5)

try:
    p = json.loads(sys.stdin.read() or "{}")
except ValueError:
    sys.exit(0)
tool, ti = p.get("tool_name") or "", p.get("tool_input") or {}
cwd = p.get("cwd") or os.getcwd()
sid, transcript = str(p.get("session_id") or ""), str(p.get("transcript_path") or "")


def git(d, *a):
    r = subprocess.run(["git", "-C", d] + list(a), capture_output=True, text=True)
    return r.stdout.strip() if r.returncode == 0 else ""


def bounded(args, **kw):
    """-> the CompletedProcess, or None when the budget ran out before it finished (it is killed, its
    whole process group with it) or before it started."""
    left = DEADLINE - time.monotonic()
    if left <= 0:
        return None
    try:
        proc = subprocess.Popen(args, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
                                start_new_session=True, **kw)
    except OSError as e:
        return subprocess.CompletedProcess(args, 127, "", str(e))
    CHILD.append(proc)
    try:
        out, err = proc.communicate(timeout=left)
    except subprocess.TimeoutExpired:
        kill(proc)
        proc.communicate()
        return None
    finally:
        CHILD.remove(proc)
    return subprocess.CompletedProcess(args, proc.returncode, out, err)


def main_of(d):
    common = git(d, "rev-parse", "--git-common-dir")
    if not common:
        return ""
    if not os.path.isabs(common):
        common = os.path.join(d, common)
    return os.path.dirname(os.path.realpath(common))


def load(path):
    try:
        return json.load(open(path))
    except (OSError, ValueError):
        return {}


ID_KEYS = ("cardId", "idCard", "card_id", "id", "shortLink", "issueKey", "issueId", "issue_id", "key",
           "task_id", "taskId", "number", "issue_number")


def expand(tok, known):
    """A shell word with its $v / ${v} replaced from `v=<literal>` assignments seen earlier in the same
    command (HOME from the environment); None when anything stays unresolved."""
    if len(tok) > 1 and tok[0] == tok[-1] == "\x27":
        return tok[1:-1]
    t = tok[1:-1] if len(tok) > 1 and tok[0] == tok[-1] == "\"" else tok
    miss = []
    def sub(m):
        n = m.group(1) or m.group(2)
        v = known.get(n, os.environ.get("HOME") if n == "HOME" else None)
        if v is None:
            miss.append(n)
            return ""
        return v
    def trim(m):                                          # ${v%%pat} ${v%pat} ${v##pat} ${v#pat}
        import fnmatch
        v = known.get(m.group(1))
        if v is None:
            miss.append(m.group(1))
            return ""
        op, pat = m.group(2), m.group(3)
        cuts = range(len(v) + 1)
        if op.startswith("%"):
            hits = [i for i in cuts if fnmatch.fnmatchcase(v[i:], pat)]
            return v[:hits[0] if op == "%%" else hits[-1]] if hits else v
        hits = [i for i in cuts if fnmatch.fnmatchcase(v[:i], pat)]
        return v[hits[-1] if op == "##" else hits[0]:] if hits else v
    t = re.sub(r"\$\{(\w+)(%%|%|##|#)([^}]*)\}", trim, t)
    t = re.sub(r"\$\{(\w+)\}|\$(\w+)", sub, t)
    return None if miss or "$" in t or "`" in t else t


def as_pattern(tok, known):
    """The same word as a glob: each part the command does not set — $v, ${v…}, $(…), `…` — becomes *."""
    t = tok[1:-1] if len(tok) > 1 and tok[0] == tok[-1] and tok[0] in "\"\x27" else tok
    def sub(m):
        n = m.group(1) or m.group(2)
        return known.get(n) or "*" if n else "*"
    t = re.sub(r"\$\{(\w+)\}|\$(\w+)|\$\{[^}]*\}|\$\([^)]*\)|`[^`]*`", sub, t)
    return re.sub(r"\*+", "*", t)


def shell_word(raw):
    """A word as the shell reads it: quoted parts joined, quotes and backslashes removed. A $ inside
    single quotes, or escaped, is kept literal (as \x00, restored by the caller)."""
    out = []
    for m in re.finditer(r"\"((?:[^\"\\]|\\.)*)\"|\x27([^\x27]*)\x27|\\(.)|([^\"\x27\\]+)", raw):
        if m.group(1) is not None:
            out.append(re.sub(r"\\(.)", r"\1", m.group(1)))
        elif m.group(2) is not None:
            out.append(m.group(2).replace("$", "\x00"))
        elif m.group(3) is not None:
            out.append("\x00" if m.group(3) == "$" else m.group(3))
        else:
            out.append(m.group(4))
    return "".join(out)


# A PR opened from a shell (§ WHEN), matched on the flattened command: gh where a command can start —
# the start, after ; & | ( ` $( && || or a newline — after VAR=val assignments and prefix words
# (command, env, sudo, time, nohup, exec, nice, stdbuf, xargs, if / while / then / do / else, `{`, `!`, each
# with its flags; `timeout 120`, `flock <file>`; `op run --`, `mise exec --`; `bash -c` / `sh -lc`; eval),
# each by name or by path, or through a variable. Never after an ordinary argument:
# `git commit -m "run gh pr create"`, `echo …`, `grep "gh pr create"` are text.
#
# Read one word at a time (gh_commands), never as one pattern: a flag may or may not take the next word as
# its value, and `op run` takes any number, so a pattern tries every combination — hours on 30 wrappers.
B = r"[^\S\n]"                                            # a newline ends a command; it never joins two words
BY_PATH = r"(?:[^\s;&|()`]*/)?"
STARTS = re.compile(r"\A|[;&|(`\n]")
GH_WORD = re.compile(BY_PATH + r"(?:gh|\$\{?\w+\}?)(?=" + B + ")", re.I)
STEPS = {}
for state, pattern, then in (
        ("command", r"[A-Za-z_]\w*=[^\s;&|()`]*" + B + "+", "command"),
        ("command", BY_PATH + r"(?:command|builtin|env|sudo|doas|time|nohup|exec|nice|ionice|caffeinate|xargs"
         r"|stdbuf|setsid|unbuffer|noglob|if|while|until|then|do|else|elif|!|\{)(?=" + B + ")", "flags"),
        ("command", BY_PATH + r"(?:g?timeout|flock)(?=" + B + ")", "flags then a word"),
        ("command", BY_PATH + r"(?:(?:op|doppler|infisical)" + B + r"+run|(?:mise|direnv|aws-vault)" + B + r"+exec)(?="
         + B + ")", "words"),
        ("command", BY_PATH + r"(?:bash|sh|zsh|dash|ksh)(?=" + B + ")", "shell flags"),
        ("command", r"eval" + B + "+", "command"),
        ("flags", B + r"+-\S+", "flags"),
        ("flags", B + r"+-\S+" + B + r"+[^-\s;&|()]\S*", "flags"),
        ("flags", B + "+", "command"),
        ("flags then a word", B + r"+-\S+", "flags then a word"),
        ("flags then a word", B + r"+-\S+" + B + r"+[^-\s;&|()]\S*", "flags then a word"),
        ("flags then a word", B + r"+[^\s;&|()]+" + B + "+", "command"),
        ("words", B + r"+[^\s;&|()]+", "words"),
        ("words", B + "+", "command"),
        ("shell flags", B + r"+-\w+", "shell flags"),
        ("shell flags", B + r"+-(?=\w*c)\w+" + B + "+", "command")):
    STEPS.setdefault(state, []).append((re.compile(pattern), then))
FLAGS = r"(?:-[^\s;&|()]+(?:" + B + r"+[^-\s;&|()][^\s;&|()]*)?" + B + "+)*"
PR_CLI = re.compile(BY_PATH + r"(?:gh|\$\{?\w+\}?)" + B + "+" + FLAGS + "pr" + B + "+" + FLAGS + r"(?:create|new)\b")
PR_API = re.compile(BY_PATH + r"(?:gh|\$\{?\w+\}?)" + B + "+" + FLAGS + r"api\b(?=[^;&|\n]*\brepos/[^\s/]+/[^\s/]+/pulls/?[\"\x27]?(?:[\s;&|)]|$))"
                    r"(?![^;&|\n]*\s(?:-X\s*|--method[\s=]+)[\"\x27]?GET\b)"
                    r"(?=[^;&|\n]*(?:\s(?:-X\s*|--method[\s=]+)[\"\x27]?POST\b|\s(?:-f|-F)\S|\s(?:-f|-F|--field|--raw-field|--input)[\s=]))", re.I)


def gh_commands(flat):
    """-> (where its command starts, where gh stands) for each gh run as a command. A place in the text is
    read once in each state, whatever led to it, so the time grows with the length alone."""
    found, seen = [], set()
    for start in STARTS.finditer(flat):
        todo = [("command", re.compile(B + "*").match(flat, start.end()).end())]
        while todo:
            place = todo.pop()
            if place in seen:
                continue
            seen.add(place)
            state, at = place
            if state == "command" and GH_WORD.match(flat, at):
                found.append((start.start(), at))
            for pattern, then in STEPS[state]:
                step = pattern.match(flat, at)
                if step:
                    todo.append((then, step.end()))
    return found


def flatten(c):
    """-> c with `\\`+newline as a space and every quote and backslash removed, and the index in c of
    each kept character: what the shell runs, for matching; the head is still read from c."""
    out, idx, i = [], [], 0
    while i < len(c):
        if c[i] == "\\" and c[i + 1:i + 2] == "\n":
            out.append(" ")
            idx.append(i)
            i += 2
            continue
        if c[i] not in "\"\x27\\":
            out.append(c[i])
            idx.append(i)
        i += 1
    return "".join(out), idx


HEREDOC = re.compile(r"(?<!<)<<(?!<)-?\s*(\\?)([\"\x27]?)([A-Za-z_][\w-]*)\2")
SEP = re.compile(r"\|\||&&|[;&|(`]|\$\(")
MESSAGE_FLAG = re.compile(r"(?:^|\s)(?:-m|--message|-b|--body|-t|--title|-F)(?:\s|=|$)")
STDIN_MESSAGE = re.compile(r"(?:^|\s)(?:-F|--file|--body-file)(?:\s+|=)-(?:\s|$|<)")
RUNS = re.compile(r"(?:(?:^|[\s;&|(`])(?:\S*/)?(?:bash|sh|zsh|dash|ksh)(?:\s+-\w+)*\s+-\w*c\w*|(?:^|[\s;&|(`])eval)\s*$")


# What reads a heredoc as text. An interpreter may still start gh: a call that runs a command is kept.
READS_TEXT = re.compile(r"(?:\S*/)?(?:cat|tee|(python[\d.]*|node))$")
CALLS = re.compile(r"\b(?:system|popen|run|call|check_call|check_output|exec\w*|spawn\w*)\(\s*\w?(?:\"[^\"\n]*\"|\x27[^\x27\n]*\x27|`[^`\n]*`)", re.I)


def first_word(t):
    words = t.split()
    while words and re.match(r"[A-Za-z_]\w*=", words[0]):
        words.pop(0)
    return words[0] if words else ""


def open_substitution(t):
    """-> the index of the innermost `$(`, `<(`, `>(` or backtick still open at the end of t, or -1."""
    stack, j = [], 0
    while j < len(t):
        if t[j:j + 2] in ("$(", "<(", ">("):
            stack.append((j, "sub"))
            j += 2
            continue
        if t[j] == "(":
            stack.append((j, "("))
        elif t[j] == ")" and stack:
            stack.pop()
        elif t[j] == "`":
            if stack and stack[-1][1] == "`":
                stack.pop()
            else:
                stack.append((j, "`"))
        j += 1
    return next((pos for pos, k in reversed(stack) if k != "("), -1)


def blank(c):
    """-> c, the same length, with text that is not a command blanked: the body of a heredoc that is a
    message, or data for a command that is no shell (its `$(…)` kept when the delimiter is unquoted; for
    an interpreter, a call that runs a command too), and the inside of a quoted string holding whitespace (a message, a pattern, a sentence) unless `bash -c` / `eval` runs it
    (a double-quoted one keeps its `$(…)` and backticks). One word in quotes — `"create"`, `"--head"` —
    is kept: it is a word of the command. Unbalanced quotes blank no quoted string."""
    b = list(c)

    def wipe(i, j, keep_subs, keep_calls=False):
        keep = set()
        if keep_calls:
            for m in CALLS.finditer(c, i, j):
                keep.update(range(m.start(), m.end()))
        if keep_subs:
            for m in re.finditer(r"\$\([^()]*\)|`[^`]*`", c[i:j]):
                keep.update(range(i + m.start(), i + m.end()))
        for k in range(i, j):
            if c[k] != "\n" and k not in keep:
                b[k] = " "
    lines, offs, o = c.split("\n"), [], 0
    for line in lines:
        offs.append(o)
        o += len(line) + 1
    bodies, i = [], 0
    while i < len(lines):
        line, i = lines[i], i + 1
        for m in HEREDOC.finditer(line):
            quoted, before = bool(m.group(1) or m.group(2)), line[:m.start()]
            seg = SEP.split(before)[-1]
            word = first_word(seg)
            reader = READS_TEXT.match(word)
            message = reader is not None or (word in ("git", "gh") and STDIN_MESSAGE.search(seg + " ") is not None)
            op = open_substitution(before)
            if op >= 0:
                outer = SEP.split(before[:op])[-1]
                message = message and first_word(outer) in ("git", "gh") and MESSAGE_FLAG.search(outer) is not None
            message = message and not re.search(r"(?<!\|)\|(?!\|)|>\(", line[m.end():])
            j = i
            while j < len(lines) and lines[j].strip() != m.group(3):
                j += 1
            if j < len(lines) and j > i:
                bodies.append((offs[i], offs[j]))
                if message:
                    wipe(offs[i], offs[j], not quoted, reader is not None and reader.group(1) is not None)
            i = j + 1 if j < len(lines) else j
    quoted_b, k = list(b), 0
    while k < len(c):
        span = next(((x, y) for x, y in bodies if x <= k < y), None)
        if span:
            k = span[1]
            continue
        ch = c[k]
        if ch == "\\":
            k += 2
            continue
        if ch in "\"\x27":
            end, depth, q = k + 1, 0, ch
            while end < len(c):
                if q == "\"" and c[end] == "\\":
                    end += 2
                    continue
                if q == "\"" and c[end:end + 2] == "$(":
                    depth, end = depth + 1, end + 2
                    continue
                if depth and c[end] == ")":
                    depth -= 1
                elif not depth and c[end] == q:
                    break
                end += 1
            if end >= len(c):
                return "".join(quoted_b)
            if re.search(r"\s", c[k + 1:end]) and not RUNS.search(c[max(0, k - 200):k]):
                wipe(k + 1, end, q == "\"")
            k = end
        k += 1
    return "".join(b)


def graphql_pr(c):
    """-> where a GraphQL createPullRequest starts: the mutation, and gh … graphql or its URL, anywhere; or None."""
    name, gh = re.search(r"\bcreatePullRequest\b", c), re.search(r"\bgh\s", c)
    url = re.search(r"api\.github\.com/graphql", c)
    call = gh if gh and re.compile(r"\bgraphql\b").search(c, gh.end()) else url
    return min(name.start(), call.start()) if name and call else None


PR_CURL = re.compile(r"\bcurl\b(?=[^;&|\n]*api\.github\.com/repos/[^\s/]+/[^\s/]+/pulls/?[\"\x27?]?(?:[\s;&|)]|$))"
                     r"(?=[^;&|\n]*\s(?:-X\s*[\"\x27]?POST\b|--request[\s=]+[\"\x27]?POST\b|-d\b|--data\b|--data-\w+|--json\b))", re.I)


def pr_title(seg):
    """The title a `gh pr create` passes: --title/-t (never the body)."""
    import shlex
    try:
        words = shlex.split(seg)
    except ValueError:
        words = seg.split()
    for i, w in enumerate(words):
        if w in ("&&", "||", ";", "|"):
            break
        name, val = (w.split("=", 1) + [None])[:2] if w.startswith("--") else (w, None)
        if name in ("--title", "-t"):
            return val if val is not None else (words[i + 1] if i + 1 < len(words) else "")
    return ""


URL_REFS = {"trello": r"trello\.com/c/([A-Za-z0-9]+)", "jira": r"/browse/([A-Z][A-Z0-9]+-\d+)",
            "linear": r"linear\.app/[^/\s]+/issue/([A-Z][A-Z0-9]+-\d+)", "github": r"github\.com/[^/\s]+/[^/\s]+/issues/(\d+)",
            "clickup": r"app\.clickup\.com/t/(?:\d+/)?([A-Za-z0-9][A-Za-z0-9-]*)"}
PREFIX_REFS = {"trello": r"\btrello:([A-Za-z0-9]+)", "jira": r"\bjira:([A-Z][A-Z0-9]+-\d+)",
               "linear": r"\blinear:([A-Z][A-Z0-9]+-\d+)", "clickup": r"\bclickup:([A-Za-z0-9][A-Za-z0-9-]*)",
               "github": r"\bgh:[\w.-]+/[\w.-]+#(\d+)"}
BARE_REFS = {"jira": r"(?<![\w-])([A-Z][A-Z0-9]{1,9}-\d+)(?![\w])", "linear": r"(?<![\w-])([A-Z][A-Z0-9]{1,9}-\d+)(?![\w])"}


def card_refs(text, provider):
    """-> the card references in text for the configured provider (any tracker URL or prefix when none
    is configured; a bare key only for the provider whose keys look so)."""
    names = [provider] if provider in URL_REFS else list(URL_REFS)
    refs = []
    for n in names:
        for table in (URL_REFS, PREFIX_REFS) + ((BARE_REFS,) if provider == n else ()):
            if n in table:
                refs += [m.group(1) for m in re.finditer(table[n], text or "")]
    return list(dict.fromkeys(refs))


def title_refs(title, provider):
    """-> the card references in the title\x27s prefix only: `[KEY-1] …`, `(KEY-1) …`, `feat(KEY-1): …`, `KEY-1: …`."""
    m = re.match(r"\s*(?:\[([^\]]+)\]|\(([^)]+)\)|\w+\(([^)]+)\)!?:|([^\s\[\]()]+):(?:\s|$))", title or "")
    return card_refs(next(g for g in m.groups() if g), provider) if m else []


kind, where, heads, hints, listed, unresolved, head_glob, title, head_given = None, cwd, [], [], "", False, "", "", False
if tool == "Bash":
    cmd = str(ti.get("command") or "")
    flat, idx = flatten(blank(cmd))
    runs = gh_commands(flat)
    by, start = next(((rx, s) for rx in (PR_CLI, PR_API) for s, gh in runs if rx.match(flat, gh)), (None, 0))
    curl = PR_CURL.search(cmd)
    at = idx[start] if by else graphql_pr(cmd)
    if at is None and curl:
        at = curl.start()
    if at is not None:
        kind = "pr"
        before, seg = cmd[:at], cmd[at:]
        known = {}
        for a in re.finditer(r"(?:^|[;&|(\s\"\x27`])(?:export\s+)?([A-Za-z_]\w*)=(\"[^\"]*\"|\x27[^\x27]*\x27|[^\s;&|()]*)", before):
            known[a.group(1)] = expand(a.group(2), known)
        cds = list(re.finditer(r"(?:^|[;&|(\"\x27`]\s*|\s)cd\s+(\"[^\"]+\"|\x27[^\x27]+\x27|[^\s;&|()]+)", before))
        if cds:                                               # the LAST cd before the PR is where it runs
            d = expand(cds[-1].group(1), known)
            if d is None:
                unresolved = True
            else:
                d = os.path.expanduser(d)
                d = d if os.path.isabs(d) else os.path.join(cwd, d)
                where = d if os.path.isdir(d) else cwd
        # the head as ONE shell word: `"f""eat/x"`, `feat/x\y` and `"$b"` read as the shell reads them
        title = pr_title(seg)
        if by is PR_CLI:
            h = re.search(r"(?:--head[ =]|-H\s+)((?:\"(?:[^\"\\]|\\.)*\"|\x27[^\x27]*\x27|\\.|[^\s;&|()\"\x27\\])+)", seg)
            if not h and re.search(r"(?:^|\s)(?:--head|-H)(?:[\s=]|$)", flat[start:]):
                head_given = unresolved = True               # `--head \`+newline, a tab, `"--head"`, `--he\ad`
        else:                                               # the API names its head in a field, or not at all
            h = re.search(r"(?:(?:-[fF]|\b)head=|\\?[\"\x27]head\\?[\"\x27]\s*:\s*|\bheadRefName\s*:\s*)((?:\\?\"[^\"\\\s]*\\?\"|[^\s;&|()\"\x27\\,}]+))", seg)
            unresolved = unresolved or not h
        if h:
            head_given = True
            word = shell_word(h.group(1))
            v = expand(word, known)
            if v is None:
                unresolved = True
                g = as_pattern(word, known).replace("\x00", "$").split(":")[-1]
                head_glob = g if g.strip("*") else ""       # partly literal: a pattern of the branch
            else:
                heads.append(v.replace("\x00", "$").split(":")[-1])
    else:
        c = re.search(r"api\.trello\.com/1/cards/([A-Za-z0-9]+)(/idList\b)?", cmd)
        lst = re.search(r"\bidList[=\"\x27:\s]+([A-Za-z0-9]+)", cmd)
        if c and c.group(2):
            lst = re.search(r"\bvalue[=\"\x27:\s]+([A-Za-z0-9]+)", cmd) or lst
        if c and lst:
            kind, hints, listed = "move?", [c.group(1)], lst.group(1)
elif tool.startswith("mcp__") and "create_pull_request" in tool:
    kind = "pr"
    title = str(ti.get("title") or "")
    if str(ti.get("head") or ""):
        head_given = True
        heads.append(str(ti["head"]).split(":")[-1])
elif tool.startswith("mcp__"):
    kind = "move?"
    hints = [str(ti[k]).strip() for k in ID_KEYS if isinstance(ti.get(k), (str, int)) and str(ti[k]).strip()]
if not kind or not os.path.isdir(where):
    sys.exit(0)
main = main_of(where) or main_of(cwd)        # `cd /tmp && gh -R o/r pr create …`: the repository of the session
if not main:
    sys.exit(0)
flow = load(os.path.join(main, ".claude", "task-flow.json"))
if kind == "move?":
    review_id, review_name = str(flow.get("reviewListId") or ""), str(flow.get("review") or "").casefold()
    if tool == "Bash":
        moved = bool(review_id) and listed == review_id
    else:
        moved = bool(review_id) and str(ti.get("idList") or ti.get("listId") or "") == review_id
        moved = moved or bool(review_name) and any(
            isinstance(ti.get(k), str) and ti[k].strip().casefold() == review_name
            for k in ("status", "state", "transition", "transitionName", "listName"))
    if not moved:
        sys.exit(0)
    kind = "move"


def header_value(head, key):
    m = [re.search(r"(?:^|[\s·])%s\s*:\s*`?([^`·\n]+)" % key, l) for l in head]
    return next((x.group(1).strip() for x in m if x), "")


refine = os.path.join(main, "ops-local", "refine")
briefs = []
for name in sorted(os.listdir(refine)) if os.path.isdir(refine) else []:
    path = os.path.join(refine, name, "brief.md")
    if os.path.isfile(path):
        head = open(path, encoding="utf-8", errors="replace").read().split("\n")[:15]
        ids = set(re.findall(r"[A-Za-z0-9][\w-]*", " ".join(re.findall(r"(?:^|[\s·])card-id\s*:\s*([^\n]+)", "\n".join(head)))))
        briefs.append({"name": name, "path": os.path.dirname(path), "ids": ids | {name}, "head": head,
                       "branch": header_value(head, "branch").split()[0] if header_value(head, "branch") else "",
                       "session": header_value(head, "session").split()[0] if header_value(head, "session") else ""})
what = "the PR" if kind == "pr" else "the move to the review list"
checked_out = {}
cur = None
for line in git(main, "worktree", "list", "--porcelain").split("\n"):
    if line.startswith("worktree "):
        cur = line[len("worktree "):]
    elif line.startswith("branch refs/heads/") and cur:
        checked_out[line[len("branch refs/heads/"):]] = cur
base_ref = str((flow.get("git") or {}).get("branchFrom") or "origin/main")


def live(b):
    """A card still in progress here: its branch checked out in a worktree and not merged into the base."""
    if b["branch"] not in checked_out:
        return False
    r = subprocess.run(["git", "-C", main, "merge-base", "--is-ancestor", "refs/heads/" + b["branch"], base_ref],
                       capture_output=True, text=True)
    return r.returncode != 0


def card_file(branch="", hint=""):
    """The one file of a card (/task page, its "## Done when"), in a worktree of a branch still in progress
    -> (its path, that worktree), found by its own Branch: line, or for a move by its Card: link."""
    folder = os.path.dirname(str(flow.get("taskFile") or "ai/tasks/<key>.md"))
    for name, wt in checked_out.items():
        if branch and name != branch or not live({"branch": name}):
            continue
        at = os.path.join(wt, folder)
        for f in sorted(os.listdir(at)) if os.path.isdir(at) else []:
            path = os.path.join(at, f)
            if not f.endswith(".md") or not os.path.isfile(path):
                continue
            text = open(path, encoding="utf-8", errors="replace").read()
            head = text.split("\n## ")[0].split("\n")
            if not re.search(r"^## Done when\s*$", text, re.M) or header_value(head, "Branch").split()[:1] != [name]:
                continue
            if branch or hint in re.findall(r"[A-Za-z0-9][\w-]*", header_value(head, "Card") + " " + f[:-3]):
                return path, wt
    return None


def bare_card(branch):
    """The one card file a branch adds beside code without saying it is its own: no Branch: line, or no
    "## Done when". Unread, it would open its PR as the PR of no card. -> (its path, that worktree)"""
    wt = checked_out.get(branch)
    if not wt or not live({"branch": branch}) or any(b["branch"] == branch for b in briefs):
        return None
    folder = os.path.dirname(str(flow.get("taskFile") or "ai/tasks/<key>.md"))
    changed = git(wt, "diff", "--name-only", "--no-renames", base_ref + "...HEAD").split("\n")
    added = [n for n in git(wt, "diff", "--name-only", "--no-renames", "--diff-filter=A", base_ref + "...HEAD", "--", folder).split("\n")
             if n.endswith(".md") and not re.match(r"_|readme\.", os.path.basename(n), re.I)]
    if len(added) != 1 or all(n.endswith(".md") for n in changed if n):
        return None        # several cards are a join, and pages alone are a record
    path = os.path.join(wt, added[0])
    if not os.path.isfile(path):
        return None
    head = open(path, encoding="utf-8", errors="replace").read().split("\n## ")[0].split("\n")
    if header_value(head, "State") or header_value(head, "Branch").split()[:1] not in ([], [branch]):
        return None        # the task file of the full path, or the card of another branch
    return path, wt


def one_file_wrong(path, wt):
    """What card-file.py says is open in it; [] when it holds."""
    script = os.path.join(main, ".claude", "scripts", "card-file.py")
    script = script if os.path.isfile(script) else os.path.expanduser("~/.claude/scripts/card-file.py")
    if not os.path.isfile(script):
        return ["card-file.py is not installed (%s). Stale install: run /setup-project --refresh." % script]
    r = bounded([sys.executable, script, "check", path, "--base=" + base_ref], cwd=wt)
    if r is None:
        return ["card-file.py did not finish in %ds (REFRACT_CARD_GATE_TIMEOUT)." % BUDGET]
    return [] if r.returncode == 0 else ["its file does not hold (`card-file.py check %s`):" % os.path.relpath(path, wt)] \
        + [l for l in (r.stdout + r.stderr).strip().split("\n") if l.strip()][:20]


here = git(where, "rev-parse", "--abbrev-ref", "HEAD") if kind == "pr" and not head_given else ""
found = next((c for c in ([card_file(hint=h) for h in hints] if kind == "move" else
                          [card_file(branch=n) or bare_card(n) for n in heads or ([here] if here and here != "HEAD" else [])]) if c), None)
if found:
    why = one_file_wrong(*found)
    if why:
        print("Blocked by card-record-gate: %s for card %s — %s" % (
            "the PR" if kind == "pr" else "the move to the review list", os.path.basename(found[0])[:-3], why[0]), file=sys.stderr)
        for l in why[1:]:
            print(l, file=sys.stderr)
        sys.exit(2)
    sys.exit(0)

joiner = os.path.join(main, ".claude", "scripts", "join-cards.py")
for name in (heads or [here]) if kind == "pr" and os.path.isfile(joiner) else []:
    if name.startswith("merge/") and name in checked_out:
        r = bounded([sys.executable, joiner, "check", name], cwd=checked_out[name])
        if r is None or r.returncode != 0:
            print("Blocked by card-record-gate: the joined cards of %s are not ready for their PR:\n%s" % (
                name, (r.stdout + r.stderr).strip() if r else "the check did not finish in %ds" % BUDGET), file=sys.stderr)
            sys.exit(2)

card_brief = None
if kind == "move":
    card_brief = next((b for b in briefs if any(h in b["ids"] for h in hints)), None)
else:
    here = git(where, "rev-parse", "--abbrev-ref", "HEAD") if not head_given else ""
    branches = heads or ([here] if here and here != "HEAD" else [])
    if not head_glob:
        card_brief = next((b for n in branches for b in briefs if b["branch"] == n), None)   # the branch names the PR exactly
# Only the branch or a title prefix makes a PR a card\x27s — never its body (§ A CARD WITH NO FOLDER).
if kind == "pr" and card_brief is None:
    provider = str(flow.get("provider") or "").strip().lower()
    named = list(dict.fromkeys(card_refs("\n".join(branches + [head_glob]), provider) + title_refs(title, provider)))
    if named:
        card_brief = next((b for b in briefs for r in named if r in b["ids"] or r.upper() in {i.upper() for i in b["ids"]}
                           or any(r in l for l in b["head"])), None)
        if card_brief is None:
            print("Blocked by card-record-gate: the PR names card %s and no record folder (ops-local/refine/<card-key>/ "
                  "in %s) names that card or this PR\x27s branch, so its run record cannot be checked." % (", ".join(named[:3]), main),
                  file=sys.stderr)
            print("Build the card through /task (its brief, run record and task file), or bring its folder from the "
                  "task-briefs branch when it was built on another machine. A PR that is no card\x27s names no card.", file=sys.stderr)
            sys.exit(2)
if kind == "pr" and card_brief is not None and not live(card_brief):
    sys.exit(0)        # shipped, or not checked out here: not a card in progress (§ WHICH CARD)


def block(card, lines):
    print("Blocked by card-record-gate: %s for card %s — %s" % (what, card, lines[0]), file=sys.stderr)
    for l in lines[1:]:
        print(l, file=sys.stderr)
    sys.exit(2)


def tail(r, n=12):
    return [l for l in (r.stdout + r.stderr).strip().split("\n") if l.strip()][-n:]


def project_script(name):
    script = os.path.join(main, ".claude", "scripts", name)
    return script if os.path.isfile(script) else os.path.expanduser("~/.claude/scripts/" + name)


def more_checks(b, wt):
    """The list\x27s own closure check, the task file\x27s close and gate-check\x27s FAILs, each exit 0 or the lines why."""
    folder, card = b["path"], b["name"]
    closure = str(flow.get("closureCheck") or "").strip()
    if closure:
        import shlex
        cmd = closure.replace("<key>", shlex.quote(card)).replace("<worktree>", shlex.quote(wt))
        r = bounded([shutil.which("bash") or "bash", "-c", cmd], cwd=main)
        if r is None:
            return ["the project\x27s closureCheck (`%s`) did not finish in %ds (REFRACT_CARD_GATE_TIMEOUT, the hook\x27s whole budget)." % (cmd, BUDGET)]
        if r.returncode != 0:
            return ["the project\x27s closureCheck (`%s`) exits %d:" % (cmd, r.returncode)] + tail(r)
    tf = str(flow.get("taskFile") or "ai/tasks/<key>.md").replace("<key>", card)
    path = os.path.join(wt, tf)
    if not os.path.isfile(path):
        return ["it has no task file at %s in its worktree — /task writes and closes one for every card "
                "(`task-file.py check <file> --stage=close`)." % tf]
    script = project_script("task-file.py")
    if not os.path.isfile(script):
        return ["task-file.py is not installed (%s), so the task file\x27s close cannot be checked. Stale install: run "
                "/setup-project --refresh." % script]
    r = bounded([sys.executable, script, "check", path, "--stage=close", "--record=" + folder], cwd=wt)
    if r is None:
        return ["the task file\x27s close check did not finish in %ds (REFRACT_CARD_GATE_TIMEOUT, the hook\x27s whole budget)." % BUDGET]
    if r.returncode != 0:
        return ["its task file does not close (`task-file.py check %s --stage=close --record=%s`):" % (tf, folder)] + tail(r)
    head = git(wt, "rev-parse", "HEAD")
    edir = os.path.join(wt, ".claude", "evidence", head) if head else ""
    failed = []
    for f in sorted(os.listdir(edir)) if edir and os.path.isdir(edir) else []:
        rec = load(os.path.join(edir, f)) if f.endswith(".json") else {}
        if rec.get("verdict") == "FAIL" and (rec.get("mode") not in (None, "shadow") or rec.get("gate") == "G0"):
            failed.append("%s %s FAIL (%s): %s" % (rec.get("gate"), rec.get("check"), rec.get("mode"), str(rec.get("reason") or "")[:150]))
    gc = project_script("gate-check.py")
    if os.path.isfile(gc):
        r = bounded([sys.executable, gc, "--local", "--only=G0", "--no-evidence", "--json", "--repo=" + wt], cwd=wt)
        if r is None:
            return ["gate-check G0 (the acceptance lock) did not finish in %ds (REFRACT_CARD_GATE_TIMEOUT, the hook\x27s "
                    "whole budget) — a lock that cannot be read refuses." % BUDGET]
        try:
            recs = json.loads(r.stdout).get("records") or []
        except ValueError:
            recs = []
        for rec in recs:
            if rec.get("gate") == "G0" and rec.get("verdict") == "FAIL" and not any(x.startswith("G0 ") for x in failed):
                failed.append("G0 %s FAIL (now): %s" % (rec.get("check"), str(rec.get("reason") or "")[:150]))
    if failed:
        return ["gate-check FAILs on its HEAD %s — /task moves no card on a FAIL; fix the cause (never the locked "
                "tests), run `gate-check.py --local` again:" % (head or "?")[:12]] + failed
    return []


def check(b):
    """-> [] when the run record of card b holds, else the lines that say why (a stale install blocks here)."""
    folder, branch, card = b["path"], b["branch"], b["name"]
    one = card_file(branch=branch) if branch else None
    if one:
        return one_file_wrong(*one)
    wt = checked_out.get(branch, "")
    if not wt:
        return ["its branch `%s` is checked out in no worktree of %s, and the check reads the card commits there." % (branch, main)]
    script = os.path.join(main, ".claude", "scripts", "requirements-check.py")
    if not os.path.isfile(script):
        script = os.path.expanduser("~/.claude/scripts/requirements-check.py")
    r = bounded([sys.executable, script, "--version"]) if os.path.isfile(script) else None
    if os.path.isfile(script) and r is None:
        return ["its closure check did not report its version in %ds (REFRACT_CARD_GATE_TIMEOUT, the hook\x27s whole budget)." % BUDGET]
    ver = r.stdout if r is not None else ""
    m = re.match(r"requirements-check record (\d+)\s*$", ver)
    if not m or int(m.group(1)) < 8:
        block(card, ["the closure check here (%s) predates the session-bound record (record 8)." % script,
                     "Stale install: run /setup-project --refresh, then try again."])
    if not re.fullmatch(r"[A-Za-z0-9_-]+", sid):
        block(card, ["the hook input carries no session id, so the stamps cannot be held to this session."])
    ref = str((flow.get("git") or {}).get("branchFrom") or "origin/main")
    fork = git(wt, "merge-base", "HEAD", ref) or ref
    # without the project own closure check, the list in the record folder is read in the same run
    whole = not str(flow.get("closureCheck") or "").strip()
    listed_req = header_value(b["head"], "requirements").lower().startswith("list")
    args = [sys.executable, script, folder, "--diff=" + fork, "--worktree=" + wt, "--session=" + sid] + (
        ["--required"] if whole and listed_req else [] if whole else ["--record-only"])
    if transcript and os.path.basename(transcript) == sid + ".jsonl" and os.path.isfile(transcript):
        args.append("--session-transcript=" + transcript)
    env = {k: v for k, v in os.environ.items() if k != "CLAUDE_CONFIG_DIR"}
    r = bounded(args, env=env, cwd=main)
    if r is None:
        return ["its closure check did not finish in %ds (REFRACT_CARD_GATE_TIMEOUT, the hook\x27s whole budget)." % BUDGET]
    if r.returncode == 0:
        return more_checks(b, wt)
    out = [l for l in (r.stdout + r.stderr).split("\n")
           if l.startswith(("RECORD", "run record:", "requirements-check:", "OPEN", "requirements:"))]
    lines = ["its run record or requirement list does not hold:"] + (out[:20] or [(r.stdout + r.stderr).strip()[-600:]])
    if any("not in this one" in l for l in out):
        own = b["session"]
        lines.append("Its reviewers ran in another session%s. Open the PR or move the card from the session that built "
                     "it%s, or dispatch plan-critic and every reviewer again in this one." % (
                         " (brief.md `session: %s`)" % own if own else "",
                         " — `claude attach %s` for a background session (an id, a short id or its name), "
                         "`claude --resume %s` for a full session id" % (own, own) if own else ""))
    else:
        lines.append("Build the card through its routed command (/task Phase 4) in this session, close each finding, then try again.")
    return lines


if card_brief is not None:
    why = check(card_brief)
    if why:
        block(card_brief["name"], why)
    sys.exit(0)
# A head that is partly literal (`merge/main-into-staging-$S`): only the cards whose branch matches it
# as a pattern can be this PR — none, and it is the PR of no card.
if kind == "pr" and head_glob:
    import fnmatch
    for b in briefs:
        if live(b) and fnmatch.fnmatchcase(b["branch"], head_glob):
            why = check(b)
            if why:
                block(b["name"], ["the --head `%s` of this PR may be the branch `%s` of this card, and its record does not hold. "
                                  "Name the branch literally, or close the run record of this card." % (head_glob, b["branch"])]
                      + why[1:])
    sys.exit(0)
# A PR whose branch could not be read at all (a `cd` or `--head` through a variable this command does
# not set): it may be any card checked out here. Every card whose branch is checked out must hold.
if kind == "pr" and unresolved:
    for b in briefs:
        if live(b):
            why = check(b)
            if why:
                block(b["name"], ["this command opens a PR whose branch the gate cannot read (a variable in `cd` or "
                                  "`--head` that the command does not set), and this card, checked out at %s, does not "
                                  "hold. Name the branch literally — `gh pr create --head <branch>` — or close the run record of "
                                  "this card." % checked_out[b["branch"]]] + why[1:])
sys.exit(0)
'
code=$?
case "$code" in 0 | 2) exit "$code" ;; esac
# Any other end is the gate's own failure. Passed over, the gate would be gone and nobody told.
case "$flat" in
  *pr*create* | *pr*new* | *create_pull_request* | */pulls* | *createPullRequest*)
    echo "Blocked by card-record-gate: the gate itself broke (exit $code; its error is above), so nothing checked this card. Run \`card-file.py check <its file>\` and tell the person what broke." >&2
    exit 2 ;;
esac
exit 0
