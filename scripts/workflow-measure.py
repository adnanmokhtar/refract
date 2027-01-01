#!/usr/bin/env python3
"""workflow-measure.py: where the work of the last days went, read from the sessions' own records.

Usage:  workflow-measure.py [--since=<YYYY-MM-DD | days>] [--repo=<dir>] [--session=<id>]… [--top=<n>] [--words]
        --since     default: the date of the last row of ai/workflow-reviews.md, else 7 days
        --session   only these sessions (an id or its beginning)
        --words     print what the person wrote, to read their corrections; it stays on the screen
Exit:   0 measured · 1 nothing to read · 2 usage

`/review-workflow` reads it. It counts and never judges: a long step may be worth its time. The shares of
time are the main sessions'; what the agents waited for and spent is a table of its own. It reads this machine's
transcripts only (~/.claude/projects) and the cards' files of every branch, and writes nothing. The last line is the row
to keep in ai/workflow-reviews.md, so the next review compares numbers and not memories.

What it cannot see is said, not guessed: a session on another machine, a transcript already deleted, and a file
written by a shell command with no name in it.
"""
import collections
import concurrent.futures
import datetime
import glob
import json
import os
import re
import statistics
import subprocess
import sys

HOME = os.path.expanduser(os.environ.get("CLAUDE_CONFIG_DIR", "~/.claude"))
CODE = re.compile(r"\.(tsx?|jsx?|mjs|cjs|vue|svelte|py|rb|go|rs|java|kt|php|cs|swift|dart|sql)$")
NOT_CODE = re.compile(r"(^|/)(ai|docs?|ops-local|\.claude|scratchpad|tmp|node_modules)/")
RULE = re.compile(r"(?:^|/)((?:CLAUDE|AGENTS|RECIPE|CONTRIBUTING)\.md|(?:ai|docs|\.claude)/[\w./-]+\.md)")
NOT_RULE = re.compile(r"/(?:cards|tasks|memory|projects)/")
TEST = re.compile(r"\b(jest|vitest|pytest|playwright|go test|cargo test|phpunit|rspec|e2e|test-lane|card-check|run-tests|"
                  r"(?:npm|pnpm|yarn)(?: run)? test)\b|test-branch|join-cards", re.I)
WAIT = re.compile(r"\bsleep \d|kill -0|\buntil\b|tail -f")
SLEEP = re.compile(r"\bsleep \d")
CUT = re.compile(r"<persisted-output>|Output too large")
STOPPED = re.compile(r"^\S+:\d+: no matches found: ", re.M)          # zsh refuses a pattern that matches no file: nothing ran
RED = re.compile(r"(?:FAIL|✗|✖|×|❯|●)[^\n\"]{0,60}?([\w.@-]+[._-](?:e2e-spec|spec|test)\.(?!json)\w+|test_[\w-]+\.py|[\w-]+_test\.\w+)")
# A shell command that writes a code file: a redirect, an in-place edit, or a script whose text writes.
SHELL_WRITE = re.compile(r">|\btee\b|sed -i|\.write\(|write_text|writeFileSync|git apply|\bpatch\b")
SHELL_CODE = re.compile(r"(?:src|app|lib|apps|packages)/[\w./@\[\]-]+\.(?:tsx?|jsx?|vue|svelte|py|rb|go|rs|java|kt|php|cs|swift|dart|sql)\b")
QUIET = re.compile(r"\d?>\s*(?:&\d|/dev/null)")                     # a redirect that writes no file
PART = re.compile(r"\.claude/(agents|skills|commands)/(?:[\w-]+/)*?([\w-]+)(?:/SKILL\.md|\.md)|((?:ai/patterns|\.claude/templates)/[\w./-]+\.md)")
TYPED = re.compile(r"<command-name>/?([\w-]+)")
FOUND = re.compile(r"^-\s*([\w@ ,()-]+?):.*?(\d+)\s+found", re.M)


def when(text):
    return datetime.datetime.fromisoformat(text.replace("Z", "+00:00"))


def git(repo, *args):
    run = subprocess.run(["git", "-C", repo, *args], capture_output=True, text=True, errors="replace")
    return run.stdout if run.returncode == 0 else ""


def kind(name, given):
    said = "%s %s" % (given.get("command") or "", given.get("description") or "")
    if name in ("Agent", "Task"):
        return "agents"
    if name in ("Monitor", "ScheduleWakeup"):
        return "waiting"
    if name != "Bash":
        return "reading and editing"
    if TEST.search(said):
        return "tests"
    return "waiting" if WAIT.search(said) else "other commands"


def shape(command):
    """The command without what changes from one call to the next, so the same step is counted as one."""
    text = re.sub(r"^\s*(?:(?:cd|export|set|source)\s[^;&\n]*(?:&&|;|\n)\s*|[A-Z_]+=\S+\s+)+", "", command.strip())
    if re.match(r"(?:for|while|until)\b", text):
        return "(a loop)"
    script = re.search(r"([\w.-]+\.(?:sh|py|mjs|cjs|js|ts))\b(?:\s+([a-z][\w-]*))?", text)
    if script:
        return " ".join(p for p in script.groups() if p)
    return " ".join(re.sub(r"[\"'`$({].*", "", text.split("\n")[0]).split()[:3]) or "(shell)"


def weight(usage):
    """One turn in tokens of new input: a cache read at a tenth, a cache write at 1.25, an answer at five."""
    of = lambda name: usage.get(name) or 0
    return of("input_tokens") + 1.25 * of("cache_creation_input_tokens") + 0.1 * of("cache_read_input_tokens") + 5 * of("output_tokens")


def words_of(content):
    if isinstance(content, str):
        return content
    return " ".join(p.get("text", "") for p in content or [] if isinstance(p, dict) and p.get("type") == "text")


def parts_of(text):
    """The installed parts a path or a command names: ("skills", "a-scan"), ("pages", "ai/patterns/b.md")."""
    return {(kind, name) if kind else ("pages", page) for kind, name, page in PART.findall(text)}


def installed(repo):
    """What the project gives a session to work with: each part's page, by its kind and name. Rules load by themselves."""
    kinds = {"agents": ".claude/agents/**/*.md", "skills": ".claude/skills/*/SKILL.md", "commands": ".claude/commands/*.md"}
    found = {}
    for kind, where in kinds.items():
        for path in glob.glob(os.path.join(repo, where), recursive=True):
            found[kind, os.path.basename(os.path.dirname(path) if kind == "skills" else path[:-3])] = path
    for where in ("ai/patterns/*.md", ".claude/templates/**/*.md"):
        for path in glob.glob(os.path.join(repo, where), recursive=True):
            found["pages", os.path.relpath(path, repo).replace(os.sep, "/")] = path
    return {part: open(path, errors="replace").read() for part, path in found.items()}


def not_used(texts, used):
    """Each part no work opened, and why: a part that names it ran and passed it over, none of those ran, or nothing names it."""
    names = {part: {w.rstrip(".") for w in re.findall(r"/?\w[\w.-]*", text)} for part, text in texts.items()}
    why = {}
    for part in set(texts) - set(used):
        kind, name = part[0], os.path.basename(part[1])
        said = {"/" + name, "/" + name + ".md"} if kind == "commands" else {name, "/" + name}
        callers = [other for other in texts if other != part and said & names[other]]
        ran = sorted((c for c in callers if c in used), key=lambda c: (-used[c], c))
        why[part] = ("passed over", ran[0]) if ran else ("their caller never ran" if callers else
                     "waiting for a person to type them" if kind == "commands" else "named by nothing", None)
    return why


def inside(path, trees):
    """The path from its own checkout, so a repository that lives under a folder named tmp or docs still has code."""
    return next((path[len(t):] for t in trees if path.startswith(t + "/")), path)


def read_session(path, since, trees):
    """One transcript: its minutes by kind, its slow, refused and red commands, and what it opened before its code."""
    s = {"id": os.path.basename(path)[:8], "agent": "subagents" in path.split(os.sep), "by": collections.Counter(),
         "slow": [], "looks": {}, "spent": {}, "cut": set(), "stopped": set(), "refused": [], "red": set(), "before": [], "after": [], "said": [], "cards": set(), "code": None, "opened": set(), "tooling": 0, "asked": 0, "first": 0}
    calls, last = {}, None
    with open(path, errors="replace") as lines:
        for line in lines:
            if '"timestamp"' not in line:
                continue
            try:
                row = json.loads(line)
                at = when(row["timestamp"])
            except (ValueError, KeyError, TypeError):
                continue
            if at < since or (row.get("isSidechain") and not s["agent"]):
                continue
            s.setdefault("start", at)
            gap, last, s["end"] = (at - last).total_seconds() if last else 0, at, at
            content = (row.get("message") or {}).get("content")
            parts = [p for p in content if isinstance(p, dict)] if isinstance(content, list) else []
            results = [p for p in parts if p.get("type") == "tool_result"]
            spent = (row.get("message") or {}).get("usage") if row.get("type") == "assistant" else None
            if spent:
                turn = (row["message"].get("id") or at.isoformat())
                looks = any(SLEEP.search(str((p.get("input") or {}).get("command") or "")) for p in parts if p.get("type") == "tool_use")
                s["first"] = s["first"] or sum(spent.get(k) or 0 for k in ("input_tokens", "cache_read_input_tokens", "cache_creation_input_tokens"))
                s["asked"] += sum(p.get("type") == "tool_use" for p in parts)
                s["spent"][turn] = (weight(spent), looks or s["spent"].get(turn, (0, False))[1])
            if results:
                name, given, _ = calls.get(results[0].get("tool_use_id"), ("?", {}, at))
                s["by"][kind(name, given)] += gap
            elif row.get("type") == "assistant":
                s["by"]["thinking and writing"] += gap
            else:
                s["by"]["nobody working"] += gap
                text = words_of(content).strip()
                s["opened"].update(("commands", n) for n in TYPED.findall(text))
                if row.get("type") == "user" and text and not row.get("isMeta") and not text.startswith(("<", "Caveat:")):
                    s["said"].append(text)
            for p in results:
                name, given, began = calls.get(p.get("tool_use_id"), ("?", {}, at))
                took = (at - began).total_seconds()
                out = p.get("content")
                out = out if isinstance(out, str) else words_of(out)
                if name == "Bash":
                    s["slow"].append((shape(given.get("command") or ""), took))
                    call = p.get("tool_use_id")
                    if SLEEP.search(given.get("command") or "") and took >= 20:
                        s["looks"][call] = took
                    if CUT.search(out):
                        s["cut"].add(call)
                    if STOPPED.search(out):
                        s["stopped"].add(call)
                    if TEST.search(given.get("command") or ""):
                        s["red"].update(RED.findall(out))
                if p.get("is_error"):
                    told = [x.strip() for x in out.split("\n") if x.strip() and not re.match(r"Exit code \d+$", x.strip())]
                    first = told[-1 if told[0].startswith("Traceback") else 0] if told else ""
                    s["refused"].append(re.sub(r"\s+", " ", re.sub(r"/[\w./-]{12,}|[0-9a-f]{7,}|\d+", "…", re.sub(r"<[^>]+>", "", first)))[:110])
            for p in parts:
                if p.get("type") != "tool_use":
                    continue
                given = p.get("input") if isinstance(p.get("input"), dict) else {}
                calls[p.get("id")] = (p.get("name"), given, at)
                target = str(given.get("file_path") or "")
                text = target if p.get("name") != "Bash" else str(given.get("command") or "")
                s["cards"].update(re.findall(r"ai/(?:cards|tasks)/([\w-]+)\.md", text))
                writes = p.get("name") in ("Edit", "Write", "MultiEdit")
                if p.get("name") in ("Agent", "Task"):
                    s["opened"].add(("agents", str(given.get("subagent_type") or "")))
                elif p.get("name") == "Skill":
                    s["opened"].update((k, str(given.get("skill") or "")) for k in ("skills", "commands"))
                elif writes:
                    s["tooling"] += bool(parts_of(target))
                else:
                    s["opened"] |= {part for part in parts_of(text) if part[0] != "agents"}     # reading an agent's page runs nobody
                wrote = writes and CODE.search(target) and not NOT_CODE.search(inside(target, trees))
                if p.get("name") == "Bash" and not TEST.search(text):
                    loud = QUIET.sub("", text)
                    wrote = SHELL_WRITE.search(loud) and SHELL_CODE.search(loud)
                if wrote and s["code"] is None:
                    s["code"] = at
                if not writes:
                    s["after" if s["code"] else "before"] += [m for m in RULE.findall(text) if not NOT_RULE.search(m)]
    return s if "start" in s else None


def transcripts(repo, trees, since):
    slug = re.sub(r"[^A-Za-z0-9]", "-", repo)
    slugs = {slug} | {re.sub(r"[^A-Za-z0-9]", "-", t) for t in trees}
    found = [f for g in slugs for f in glob.glob(os.path.join(HOME, "projects", g, "*.jsonl"))
             + glob.glob(os.path.join(HOME, "projects", g, "*", "subagents", "*.jsonl"))]
    return sorted(f for f in set(found) if os.path.getmtime(f) >= since.timestamp())


STAGES = (  # what each size owes, so that one card in two ways is seen: the stage, the sizes, and the line that proves it
    ("understood", ("small", "medium", "large"), r"^- Goal:\s*(?!<)\S"),
    ("cases", ("small", "medium", "large"), r"^- Cases:\s*(?!<)\S"),
    ("plan read", ("medium", "large"), r"\bplan-critic\b"),
    ("code read", ("medium", "large"), r"^- `?code-reviewer`?[^\n:]*:\s*\d+ found"),
    ("used by a tester", ("small", "medium", "large"), r"^- `?app-tester`?[^\n:]*:.*\bwalked\s+[1-9]\d*\s+of\b"),
    ("rules", ("small", "medium", "large"), r"^Rules:\s*(?!<)\S"),
    ("closed", ("line", "small", "medium", "large"), r"^For the user:\s*(?!<)\S"))
NO_CARD = re.compile(r"^(merge|release|chore|docs|ci|test|build|trial|wip|measure|replay|dependabot|task-briefs)(/|$)")


def stages(text, size):
    """The stages this card's size owes and its file does not show."""
    return [name for name, sizes, line in STAGES if size in sizes and not re.search(line, text, re.M)]


def no_file(repo, since):
    """Branches that brought code since then, and no card's file: nothing says which stages they went through."""
    brought = {}
    for row in git(repo, "log", "--all", "--merges", "--since=%s" % since.date(), "--format=%H %s").split("\n"):
        said = re.match(r"(\w+) Merge pull request #\d+ from [\w.-]+/(\S+)", row)
        if said and not NO_CARD.match(said.group(2)):
            brought.setdefault(said.group(2), []).append("%s^1...%s^2" % (said.group(1), said.group(1)))
    lone = []
    for branch, ranges in sorted(brought.items()):
        names = {n for r in ranges for n in git(repo, "diff", "--name-only", r).split("\n") if n}
        if any(CODE.search(n) and not NOT_CODE.search(n) for n in names) and not any(re.match(r"ai/(cards|tasks)/[^_/]", n) for n in names):
            lone.append(branch)
    return lone


def cards(repo, since):
    """What the readers found after the code, from each card's own file, wherever its branch is."""
    seen = {}
    log = git(repo, "log", "--all", "--no-merges", "--since=%s" % since.date(), "--format=@%H", "--name-only", "--", "ai/cards", "ai/tasks")
    sha = None
    for line in log.split("\n"):
        if line.startswith("@"):
            sha = line[1:]
        elif re.search(r"/[^_/][\w-]*\.md$", line) and not line.endswith("README.md") and line not in seen:
            text = git(repo, "show", "%s:%s" % (sha, line))
            part = re.search(r"^## Review\n(.*?)(?=^## |\Z)", text, re.M | re.S)
            seen[line] = (sum(int(n) for _, n in FOUND.findall(part.group(1))) if part else 0,
                          (re.search(r"^Size:\s*(\w+)", text, re.M) or [None, "?"])[1],
                          (re.search(r"^Time:\s*(.+)$", text, re.M) or [None, "not written"])[1],
                          bool(re.search(r"^Came back:\s*(?!no\b)\S", text, re.M)),
                          (re.search(r"^Started:\s*(\S+)", text, re.M) or [None, "?"])[1], text)
    return {os.path.basename(k)[:-3]: v for k, v in seen.items() if v[0] or v[2] != "not written"}


def table(title, rows, empty="nothing"):
    print("\n## %s" % title)
    print("\n".join("  " + r for r in rows) if rows else "  " + empty)


def minutes(seconds):
    return "%.1f h" % (seconds / 3600) if seconds >= 3600 else "%.0f min" % (seconds / 60)


def main(argv):
    flags = dict(a[2:].split("=", 1) if "=" in a else (a[2:], "1") for a in argv if a.startswith("--") and not a.startswith("--session"))
    only = [a.split("=", 1)[1] for a in argv if a.startswith("--session=")]
    if set(flags) - {"since", "repo", "top", "words"} or [a for a in argv if not a.startswith("--")]:
        print(__doc__, file=sys.stderr)
        return 2
    start = git(os.path.abspath(flags.get("repo", ".")), "rev-parse", "--path-format=absolute", "--git-common-dir").strip()
    repo = os.path.dirname(start) if start else os.path.abspath(flags.get("repo", "."))
    top, asked = int(flags.get("top", 12)), flags.get("since")
    if not asked:
        try:
            asked = (re.findall(r"^\|\s*(\d{4}-\d\d-\d\d)\s*\|", open(os.path.join(repo, "ai", "workflow-reviews.md")).read(), re.M) or ["7"])[-1]
        except OSError:
            asked = "7"
    now = datetime.datetime.now(datetime.timezone.utc)
    try:
        since = now - datetime.timedelta(days=int(asked)) if asked.isdigit() else datetime.datetime.fromisoformat(asked).astimezone()
    except ValueError:
        print("--since is a number of days or YYYY-MM-DD, not %r" % asked, file=sys.stderr)
        return 2
    trees = [l[9:] for l in git(repo, "worktree", "list", "--porcelain").split("\n") if l.startswith("worktree ")]
    trees = sorted({repo, *trees}, key=len, reverse=True)
    files = [f for f in transcripts(repo, trees, since) if not only or any(o in f for o in only)]
    if not files:
        print("no session of this repository on this machine since %s" % since.date())
        return 1
    work = files, [since] * len(files), [trees] * len(files)
    try:
        with concurrent.futures.ProcessPoolExecutor(max_workers=max(1, min(4, (os.cpu_count() or 2) // 2))) as pool:
            read = [s for s in pool.map(read_session, *work, chunksize=8) if s]
    except (OSError, NotImplementedError):  # a sandbox may refuse the semaphores a pool needs
        read = [s for s in map(read_session, *work) if s]
    mine = [s for s in read if not s["agent"]]
    print("# The work since %s — %d sessions, %d agents" % (since.date(), len(mine), len(read) - len(mine)))

    total = collections.Counter()
    for s in mine:
        total.update(s["by"])
    busy = sum(v for k, v in total.items() if k != "nobody working") or 1
    table("Where the sessions' minutes went (time nobody worked is left out)",
          ["%4.0f%%  %s  %s" % (100 * v / busy, minutes(v), k) for k, v in total.most_common() if k != "nobody working"])

    # Every session and every agent, a call once: a forked session's record repeats its parent's.
    looks, spent = {}, {}
    for s in read:
        looks.update(s["looks"])
        for turn, (cost, looked) in s["spent"].items():
            spent[turn] = (cost, looked or spent.get(turn, (0, False))[1])
    whole = sum(cost for cost, _ in spent.values()) or 1
    share = 100 * sum(cost for cost, looked in spent.values() if looked) / whole
    table("Waited for, cut or stopped, the agents' part included", [
        "%s of waiting with a sleep, in %d calls: %.0f%% of all tokens (each call sends the whole context again)" % (minutes(sum(looks.values())), len(looks), share),
        "%d results cut for their length" % len(set().union(*(s["cut"] for s in read))),
        "%d commands the shell stopped: a pattern with no quotes that matched no file" % len(set().union(*(s["stopped"] for s in read)))])

    table("What each step carries (a step sends the whole talk again: several questions in one message are one step)", [
        "%s: starts with %d,000 tokens, half of them over %d steps, %.1f questions a step" % (
            who, statistics.median(s["first"] for s in ran) // 1000, statistics.median(len(s["spent"]) for s in ran),
            sum(s["asked"] for s in ran) / sum(len(s["spent"]) for s in ran))
        for who, ran in (("sessions", [s for s in mine if s["spent"]]), ("agents", [s for s in read if s["agent"] and s["spent"]])) if ran])

    steps = collections.defaultdict(list)
    for s in read:
        for name, took in s["slow"]:
            steps[name].append(took)
    table("Commands that cost most", ["%s in %d calls, half under %.0f s, longest %s: %s" % (minutes(sum(v)), len(v), statistics.median(v), minutes(max(v)), k)
          for k, v in sorted(steps.items(), key=lambda x: -sum(x[1]))[:top]])

    for title, key in (("Refused or failed, the same way again (times · sessions)", "refused"), ("Tests that went red (sessions)", "red")):
        times, where = collections.Counter(), collections.defaultdict(set)
        for n, s in enumerate(read):
            times.update(s[key])
            for item in s[key]:
                where[item].add(n)
        rows = sorted((k for k in times if len(re.findall(r"[^\W\d_]", k)) > 11 and (len(where[k]) > 1 or times[k] > 3)), key=lambda k: (-len(where[k]), -times[k]))
        table(title, ["%d · %d  %s" % (times[k], len(where[k]), k) if key == "refused" else "%d  %s" % (len(where[k]), k) for k in rows[:top * 2]])

    built = sorted((s for s in mine if s["code"]), key=lambda s: s["start"])
    before, after = collections.Counter(), collections.Counter()
    for s in built:
        before.update(set(s["before"]))
        after.update(set(s["after"]) - set(s["before"]))
    table("Pages opened in the %d sessions that wrote code (before the first edit · only after it)" % len(built),
          ["%d · %d  %s" % (before[k], after[k], k) for k, _ in (before + after).most_common(top * 2)])

    # A session that writes these pages opens them all: it is no proof that the work uses them.
    texts, used = installed(repo), collections.Counter()
    for s in read:
        if s["tooling"] < 3:
            used.update(s["opened"] & set(texts))
    why = not_used(texts, used)
    rows = []
    for kind in ("agents", "skills", "commands", "pages"):
        there = [part for part in texts if part[0] == kind]
        idle = [part for part in there if part in why]
        reasons = collections.Counter(why[part][0] for part in idle)
        if there:
            rows.append("%s: %d there, %d used, %d never%s" % (kind, len(there), len(there) - len(idle), len(idle),
                        " (%s)" % ", ".join("%d %s" % (n, r) for r, n in reasons.most_common()) if idle else ""))
    told = sum(len((re.search(r"^description:\s*(.+)$", text, re.M) or [""])[0]) for part, text in texts.items() if part[0] in ("skills", "commands"))
    if told:
        rows.append("%d characters describe the skills and commands to each session; past the tool's limit the least used show a name alone, and stay unused" % told)
    table("There and not used", rows)
    passed = collections.defaultdict(list)
    for part, (reason, caller) in why.items():
        if caller:
            passed[caller].append(part[1])
    table("Named by what ran, and still never opened (its caller · times it ran)", ["%s · %d: %s" % (caller[1], used[caller], ", ".join(sorted(names)[:8]) + (" and %d more" % (len(names) - 8) if len(names) > 8 else ""))
          for caller, names in sorted(passed.items(), key=lambda x: -used[x[0]])[:top]])

    known = cards(repo, since)
    table("Cards: found by a reader after the code · size · time · came back",
          ["%3d · %s · %s%s  %s" % (v[0], v[1], v[2], " · CAME BACK" if v[3] else "", k) for k, v in sorted(known.items(), key=lambda x: -x[1][0])[:top * 2]])

    missed = {k: stages(v[5], v[1]) for k, v in known.items()}
    often = collections.Counter(name for names in missed.values() for name in names)
    lone = no_file(repo, since)
    table("Stages a card's size owes and its file does not show (a stage that comes and goes is a fault of ours, not of the card)",
          ["%s: %d of %d cards" % (name, n, len(known)) for name, n in often.most_common()]
          + ["%s · %s · %s: %s" % (k, known[k][4], known[k][1], ", ".join(names) or "every one") for k, names in sorted(missed.items(), key=lambda x: known[x[0]][4], reverse=True)[:top * 2]]
          + (["%d branches brought code and no card's file: %s" % (len(lone), ", ".join(lone[:top]) + (" and %d more" % (len(lone) - top) if len(lone) > top else ""))] if lone else []))

    if "words" in flags:
        table("What the person wrote (read it for corrections; keep none of it)", ["%s: %s" % (s["id"], re.sub(r"\s+", " ", t)[:300]) for s in mine for t in s["said"]])

    found = [v[0] for v in known.values()]
    reds = collections.Counter(r for s in read for r in s["red"])
    print("\n## The row to keep\n| %s | %d | %d | %s | %.0f%% | %.0f%% | %d | %d |" % (
        now.date(), len(mine), len(known), "%.0f" % statistics.median(found) if found else "none", 100 * total["tests"] / busy,
        100 * total["waiting"] / busy, sum(len(s["refused"]) for s in read), sum(1 for n in reds.values() if n > 1)))
    print("(date · sessions · cards · found after the code, middle card · share in tests · share waiting · refused or failed · tests red in 2+ sessions)")
    print("Under it: %.0f M tokens in all, agents included; %s of waiting with a sleep, %.0f%% of them." % (whole / 1e6, minutes(sum(looks.values())), share))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
