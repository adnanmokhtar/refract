#!/usr/bin/env python3
"""join-cards.py: several finished cards onto one integration branch, in one command that skips no step.

Usage:  join-cards.py <target> <branch> [<branch>…] [--name=<slug>] [--no-pr]   join, test, open the PR; run again to go on
        join-cards.py read <slug> <pair> "<what the two make together, or: nothing>"
        join-cards.py times <slug>                                     how long each stage took
        join-cards.py check <head branch>                              0 when its PR may open (the PR gate asks this)
Exit:   0 done · 1 it stops here, and says for what · 2 usage

A copy ships to every project as .claude/scripts/join-cards.py; the two files stay byte-identical.

WHY ONE COMMAND. Each card is held to its steps by its file; between the cards and the PR onto the integration
branch everything rested on memory: bring the release branch in first, merge in migration order, make the
generated files again, read the pairs with the target counted as one of them, the project's joined test, the PR.
On one batch the target was left out of the pair read, and a test's last parts never ran (2026-12-25).

THE SAME LINE IS RUN AGAIN until it ends. It goes on from what is there, and stops only for a head: a conflict
with two meanings, a red test, a pair nobody read. The pairs are printed before the test starts, so they are read
while it runs. A new branch on the line joins what is already joined; the target moved, it is taken in first.

RESOLVED HERE, never by hand: a file the project generates (testing.json `generated`: the target's copy, then
the project's own command), and a number both sides raised with their reasons beside it (both reasons stay, both
raises are added). Every other conflict is left for a reader of both sides.

CONFIG. task-flow.json `git` (branchFrom, prTo, worktree) and `taskFile`; testing.json `joined` (else `stage2`), `<base>` replaced;
`prepare` (makes a new worktree ready); `envFiles`; `generated`: {"paths": […], "write": "<command>"}.
The record is <git common dir>/card-joins/<slug>.json. It never merges a PR: that is a person's word.
"""
import datetime
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys

BASH = shutil.which("bash") or "bash"  # by PATH: Windows on its own takes its Linux one, which sees no project tool

NUMBER = re.compile(r"\d+")
HUNK = re.compile(r"<<<<<<< [^\n]*\n(.*?)\|\|\|\|\|\|\| ?[^\n]*\n(.*?)=======\n(.*?)>>>>>>> [^\n]*\n", re.S)
MIGRATION = re.compile(r"(^|/)migrations?/.*\d")


class Stop(Exception):
    """The run stops here for a head, or refuses; the text says for what."""


def git(cwd, *args, check=True):
    run = subprocess.run(["git", "-C", cwd, *args], capture_output=True, text=True, encoding="utf-8")
    if check and run.returncode:
        raise Stop(f"git {' '.join(args)}: {(run.stderr or run.stdout).strip()}")
    return run.stdout.strip() if check else run


def lines(cwd, *args):
    return [line for line in git(cwd, *args).splitlines() if line]


def now():
    return datetime.datetime.now().replace(microsecond=0)


def config(top, name):
    path = os.path.join(top, ".claude", name)
    if not os.path.isfile(path):
        return {}
    with open(path, encoding="utf-8") as f:
        return json.load(f)


class Join:
    def __init__(self, repo, slug, target=None):
        self.common = git(repo, "rev-parse", "--path-format=absolute", "--git-common-dir")
        self.main = os.path.dirname(self.common)
        self.flow, self.testing = config(repo, "task-flow.json"), config(repo, "testing.json")
        rules = self.flow.get("git") or {}
        self.release = rules.get("branchFrom", "origin/main")
        self.targets = rules.get("prTo") or []
        self.pattern = rules.get("worktree") or os.path.join("..", "worktrees", "<slug>")
        self.slug = slug
        self.file = os.path.join(self.common, "card-joins", slug + ".json")
        self.load()
        self.target = target or self.state.get("target") or ""
        self.branch = f"merge/{slug}-into-{self.target}"
        self.onto = "origin/" + self.target
        self.tree = next((tree for tree, branch in worktrees(self.main) if branch == self.branch), None)

    def load(self):
        """Read before each write: pairs are read by another call while the joined test runs."""
        self.state = {"branches": [], "pairs": {}, "events": []}
        if os.path.isfile(self.file):
            with open(self.file, encoding="utf-8") as f:
                self.state = json.load(f)

    def save(self):
        os.makedirs(os.path.dirname(self.file), exist_ok=True)
        with open(self.file + ".new", "w", encoding="utf-8") as f:
            json.dump(self.state, f, indent=1)
        os.replace(self.file + ".new", self.file)

    def event(self, what, began, note=""):
        self.load()
        self.state["events"].append({"what": what, "from": str(began), "to": str(now()), "note": note})
        self.save()

    # ---------- the tree ----------

    def open_tree(self):
        if self.tree:
            return
        where = os.path.expanduser(self.pattern.replace("<slug>", self.slug + "-into-" + self.target))
        where = os.path.normpath(os.path.join(self.main, where))
        known = git(self.main, "rev-parse", "-q", "--verify", "refs/heads/" + self.branch, check=False).returncode == 0
        git(self.main, "worktree", "add", *([where, self.branch] if known else ["-b", self.branch, "--no-track", where, self.onto]))
        self.tree = where
        for name in self.testing.get("envFiles") or []:
            here, there = os.path.join(self.main, name), os.path.join(where, name)
            if os.path.isfile(here) and not os.path.exists(there):
                shutil.copy2(here, there)
        if self.testing.get("prepare") and subprocess.run([BASH, "-c", self.testing["prepare"]], cwd=where).returncode:
            raise Stop(f"`{self.testing['prepare']}` failed in {where}")

    def holds(self, ref):
        return git(self.tree, "merge-base", "--is-ancestor", ref, "HEAD", check=False).returncode == 0

    def ordered(self):
        """The cards with a migration first, oldest migration first; the others as they were named."""
        def first(branch):
            changed = lines(self.tree, "diff", "--name-only", "--diff-filter=A", f"{self.release}...origin/{branch}")
            return min((os.path.basename(name) for name in changed if MIGRATION.search(name)), default="~")
        return sorted(self.state["branches"], key=first)

    def merge_all(self):
        if git(self.tree, "rev-parse", "-q", "--verify", "MERGE_HEAD", check=False).returncode == 0:
            self.finish(None)
        elif lines(self.tree, "status", "--porcelain", "--untracked-files=no"):
            raise Stop(f"{self.tree} holds changes no commit has: commit them, or put them on their card's own branch")
        for ref in [self.onto, self.release] + ["origin/" + branch for branch in self.ordered()]:
            if self.holds(ref):
                continue
            began = now()
            style = ["-c", "merge.conflictStyle=diff3"]
            git(self.tree, *style, "merge", "--no-commit", "--no-ff", "-m", f"chore(merge): {ref[7:]} into {self.branch}", ref, check=False)
            self.finish(ref)
            self.event("join", began, ref[7:])
            print(f"  joined {ref[7:]}", flush=True)

    def check_first(self):
        """A card whose worktree is here passes its own check before it is joined, a fix made while its batch waits too:
        found by the joined test, what that check says in a minute costs the batch a round. Every red card is told in one."""
        passed, check = self.testing.get("cardPassed"), self.testing.get("card")
        red = []
        for tree, branch in worktrees(self.main) if passed and check else ():
            if branch not in self.state["branches"] or self.holds("origin/" + branch):
                continue
            if git(tree, "rev-parse", "HEAD") != git(self.main, "rev-parse", "origin/" + branch):
                raise Stop(f"{tree} is not at what {branch} holds on origin: push it or bring it up to date, then run this line again")
            if subprocess.run([BASH, "-c", passed], cwd=tree, capture_output=True).returncode == 0:
                continue
            began = now()
            code = subprocess.run([BASH, "-c", check], cwd=tree).returncode
            self.event("card's own check", began, f"{branch}: {'passed' if code == 0 else f'red ({code})'}")
            if code:
                red.append(branch)
        if red:
            raise Stop("".join(f"{branch} does not pass its own check\n" for branch in red) + "  fix what each says above on its own branch, push, and run this line again")

    def finish(self, ref):
        """The merge in hand: what a rule settles is settled here, the rest stops the run."""
        made = self.testing.get("generated") or {}
        for name in lines(self.tree, "diff", "--name-only", "--diff-filter=U"):
            path = os.path.join(self.tree, name)
            if name in (made.get("paths") or []):
                git(self.tree, "checkout", "--theirs" if ref == self.onto else "--ours", "--", name)
                git(self.tree, "add", "--", name)
            elif os.path.isfile(path) and add_the_raises(path):
                git(self.tree, "add", "--", name)
        left = lines(self.tree, "diff", "--name-only", "--diff-filter=U")
        if left:
            raise Stop("two meanings met in:\n" + "".join(f"    {name}\n" for name in left)
                       + f"  In {self.tree}: read both sides of each and what each was for, keep both, `git add` them, then run this line again.")
        # A line of the merge's own marks, new to both sides, was left by whoever settled the file.
        marked = [{line.split(":")[0] for line in git(self.tree, "diff", "--cached", "--check", side, check=False).stdout.splitlines()
                   if line.endswith("leftover conflict marker")} for side in ("HEAD", "MERGE_HEAD")]
        if marked[0] & marked[1]:
            raise Stop("a mark of the merge is still in:\n" + "".join(f"    {name}\n" for name in sorted(marked[0] & marked[1]))
                       + f"  In {self.tree}: take out every line that begins with <<<<<<<, |||||||, ======= or >>>>>>>, `git add`, then run this line again.")
        if made.get("write") and subprocess.run([BASH, "-c", made["write"]], cwd=self.tree).returncode:
            raise Stop(f"`{made['write']}` failed in {self.tree}")
        for name in made.get("paths") or []:
            if os.path.exists(os.path.join(self.tree, name)):
                git(self.tree, "add", "--", name)
        git(self.tree, "commit", "--no-edit")

    # ---------- the pairs ----------

    def pairs(self):
        """Every two sides that touch one file, the target counted as a side. -> [(name, files, key)]; the key changes
        when either side changes one of those files, so a pair is read again only for what is new in it."""
        made = set((self.testing.get("generated") or {}).get("paths") or [])
        sides = [self.onto] + ["origin/" + branch for branch in self.ordered()]
        touched = {side: set(lines(self.tree, "diff", "--name-only", f"{self.release}...{side}")) - made for side in sides}
        found = []
        for i, one in enumerate(sides):
            for two in sides[i + 1:]:
                shared = sorted(touched[one] & touched[two])
                if shared:
                    text = "".join(git(self.tree, "diff", f"{self.release}...{side}", "--", *shared) for side in (one, two))
                    found.append((f"{one[7:]} x {two[7:]}", shared, hashlib.sha256(text.encode()).hexdigest()[:16]))
        return found

    def unread(self):
        return [(n, *pair) for n, pair in enumerate(self.pairs(), 1) if self.state["pairs"].get(pair[2]) is None]

    def tell_pairs(self):
        left = self.unread()
        if left:
            self.state.setdefault("asked", str(now()))
            self.save()
            print(f"\n  {len(left)} pair(s) to read, while the test runs. One reader takes both changes of each: what do they make "
                  "together\n  that neither makes alone? (a check one adds that the other's door does not pass, a save that drops the other's field)")
            for n, name, shared, _ in left:
                print(f"    {n}. {name}: {', '.join(shared[:6])}{f' and {len(shared) - 6} more' if len(shared) > 6 else ''}")
            print(f"  then: join-cards.py read {self.slug} <pair> \"<what they make together, or: nothing>\"\n", flush=True)

    # ---------- the test and the PR ----------

    def tested(self):
        return self.state.get("tested") == git(self.tree, "rev-parse", "HEAD^{tree}")

    def test(self):
        command = self.testing.get("joined") or self.testing.get("stage2")
        if not command:
            print("  joined test: not configured (.claude/testing.json `joined`)")
        elif self.tested():
            print("  joined test: passed on this content before")
            return
        else:
            began = now()
            code = subprocess.run([BASH, "-c", command.replace("<base>", self.onto)], cwd=self.tree).returncode
            self.event("joined test", began, "passed" if code == 0 else f"red ({code})")
            if code:
                raise Stop("the joined test is red. Each fault is fixed on its own card's branch (only what two cards make together is fixed "
                           "here), pushed, and this line run again.")
        content = git(self.tree, "rev-parse", "HEAD^{tree}")
        self.load()
        self.state["tested"] = content
        self.save()

    def why_not(self):
        """What still stands between this join and its PR; [] when nothing does."""
        wrong = [] if self.tested() else ["its joined test has not passed on this content"]
        wrong += [f"nobody read the pair {name}" for _, name, _, _ in self.unread()]
        if not self.holds(self.onto):
            ours = set(lines(self.tree, "diff", "--name-only", f"{self.onto}...HEAD"))
            theirs = set(lines(self.tree, "diff", "--name-only", f"HEAD...{self.onto}"))
            if ours & theirs:
                wrong.append(f"{self.target} moved in {len(ours & theirs)} file(s) these cards touch")
        return wrong

    def reached(self, target, branch):
        """The target holds the card already: a batch brought it there under its own pull request."""
        return git(self.tree, "merge-base", "--is-ancestor", f"origin/{branch}", f"origin/{target}", check=False).returncode == 0

    def pull_request(self):
        for branch in self.state["branches"]:
            for other in self.targets:
                if other != self.target and not self.reached(other, branch) and not gh(self.tree, "pr", "list", "--head", branch, "--base", other, "--state", "all", "--json", "number", "-q", ".[].number"):
                    raise Stop(f"{branch} has no pull request into {other}: a card reaches every target from its own branch")
        git(self.tree, "push", "-u", "origin", self.branch)
        there = gh(self.tree, "pr", "list", "--head", self.branch, "--base", self.target, "--state", "open", "--json", "url", "-q", ".[].url")
        names = ", ".join(self.state["branches"])
        if there:
            gh(self.tree, "pr", "edit", there, "--body", self.body(names), must=True)
        else:
            title = f"chore(merge): {len(self.state['branches'])} cards joined into {self.target}"
            there = gh(self.tree, "pr", "create", "--head", self.branch, "--base", self.target, "--title", title, "--body", self.body(names), must=True)
        print(f"\n  ready, and not merged: {there}\n{self.times()}")

    def body(self, names):
        added = lines(self.tree, "diff", "--name-only", "--diff-filter=A", f"{self.onto}...HEAD")
        migrations = [os.path.basename(name) for name in added if MIGRATION.search(name)]
        read = [f"- {name}: {self.state['pairs'][key]}" for name, _, key in self.pairs()]
        return "\n".join([f"Joined: {names}.", "", "Database changes: " + (", ".join(migrations) or "none") + ".", "",
                          "Read two by two:", *(read or ["- no two of them touch one file"])])

    def times(self):
        rows, total = [], 0
        for e in self.state["events"]:
            took = int((stamp(e["to"]) - stamp(e["from"])).total_seconds())
            rows.append(f"  {e['from'][11:16]}  {took // 60:>4} min {took % 60:02d} s  {e['what']}: {e['note']}")
        if self.state["events"]:
            total = int((stamp(self.state["events"][-1]["to"]) - stamp(self.state["events"][0]["from"])).total_seconds()) // 60
        return "\n".join(rows + [f"  from the first join to the last step: {total // 60} h {total % 60:02d}"])


def stamp(text):
    return datetime.datetime.strptime(text, "%Y-%m-%d %H:%M:%S")


def gh(cwd, *args, must=False):
    run = subprocess.run(["gh", *args], cwd=cwd, capture_output=True, text=True)
    if run.returncode:
        raise Stop(f"gh {' '.join(args[:2])}: {run.stderr.strip()}")
    return run.stdout.strip()


def worktrees(main):
    tree = ""
    for line in git(main, "worktree", "list", "--porcelain").splitlines():
        if line.startswith("worktree "):
            tree = line[9:]
        elif line.startswith("branch refs/heads/"):
            yield tree, line[18:]


def add_the_raises(path):
    """Every hunk of the file is one number both sides raised, each with its reason: both stay. -> whether it was."""
    with open(path, encoding="utf-8") as f:
        text = f.read()
    settled = True

    def one(hunk):
        nonlocal settled
        ours, base, theirs = (part.splitlines(keepends=True) for part in hunk.groups())
        if ours and base and theirs:
            said = [NUMBER.findall(side[-1]) for side in (ours, base, theirs)]
            alike = len({NUMBER.sub("#", side[-1]) for side in (ours, base, theirs)}) == 1
            before = base[:-1]
            if alike and all(len(n) == 1 for n in said) and ours[:len(before)] == before and theirs[:len(before)] == before:
                mine, was, other = (int(n[0]) for n in said)
                return "".join(before + ours[len(before):-1] + theirs[len(before):-1]) + NUMBER.sub(str(mine + other - was), base[-1])
        settled = False
        return hunk.group(0)
    text = HUNK.sub(one, text)
    if settled and "<<<<<<< " not in text:
        with open(path, "w", encoding="utf-8") as f:
            f.write(text)
        return True
    return False


def cards_in(top, flow, onto, head):
    """The card files a head brings to the target: two or more make it a batch, whoever joined it."""
    folder = os.path.dirname(flow.get("taskFile") or "ai/tasks/<key>.md")
    run = git(top, "diff", "--name-only", "--diff-filter=AM", f"{onto}...{head}", "--", folder, check=False)
    return [name for name in run.stdout.split() if re.search(r"^## Done when", git(top, "show", f"{head}:{name}", check=False).stdout, re.M)]


def check(top, head):
    named = re.match(r"merge/(.+)-into-(.+)$", head)
    flow = config(top, "task-flow.json")
    if not named or named.group(2) not in ((flow.get("git") or {}).get("prTo") or []):
        return []
    join = Join(top, *named.groups())
    if len(cards_in(top, flow, join.onto, "refs/heads/" + head)) < 2:
        return []
    if not join.state["branches"] or not join.tree:
        return ["it joins several cards and join-cards.py did not join them: "
                f"python3 .claude/scripts/join-cards.py {named.group(2)} <each card's branch> --name={named.group(1)}"]
    return join.why_not()


def run(top, target, branches, slug, pull):
    join = Join(top, slug, target)
    git(join.main, "fetch", "-q", "origin")
    if join.targets and target not in join.targets:
        raise Stop(f"{target} is no target of this project ({', '.join(join.targets)})")
    for branch in branches:
        there = git(join.main, "rev-parse", "-q", "--verify", f"refs/remotes/origin/{branch}", check=False).stdout.strip()
        here = git(join.main, "rev-parse", "-q", "--verify", f"refs/heads/{branch}", check=False).stdout.strip()
        if not there or here and git(join.main, "merge-base", "--is-ancestor", here, there, check=False).returncode:
            raise Stop(f"{branch} is not pushed: what is joined is what its own PR holds")
        if branch not in join.state["branches"]:
            join.state["branches"].append(branch)
    join.state["target"] = target
    join.save()
    join.open_tree()
    join.check_first()
    join.merge_all()
    join.tell_pairs()
    join.test()
    git(join.main, "fetch", "-q", "origin")
    wrong = join.why_not()
    if wrong:
        raise Stop("before its PR:\n" + "".join(f"    {what}\n" for what in wrong) + "  then run this line again; what passed is not run again.")
    if pull:
        join.pull_request()
    else:
        print(join.times())


def main(argv):
    options = {a.split("=", 1)[0]: a.split("=", 1)[-1] for a in argv if a.startswith("--")}
    args = [a for a in argv if not a.startswith("--")]
    top = git(".", "rev-parse", "--show-toplevel")
    if len(args) == 2 and args[0] == "check":
        wrong = check(top, args[1])
        print("".join(f"OPEN {what}\n" for what in wrong), end="")
        return 1 if wrong else 0
    if len(args) == 2 and args[0] == "times":
        print(Join(top, args[1]).times())
        return 0
    if len(args) == 4 and args[0] == "read" and args[2].isdigit() and args[3].strip():
        join = Join(top, args[1])
        pairs = join.pairs() if join.tree else []
        if not 1 <= int(args[2]) <= len(pairs):
            raise Stop(f"{args[1]} has {len(pairs)} pair(s)")
        name, _, key = pairs[int(args[2]) - 1]
        join.load()
        join.state["pairs"][key] = args[3].strip()
        left = sum(join.state["pairs"].get(one) is None for _, _, one in pairs)
        asked = join.state.get("asked", str(now())) if left else join.state.pop("asked", str(now()))
        join.save()
        if not left:
            join.event("pairs read", stamp(asked), f"{len(pairs)} pair(s)")
        print(f"read: {name}. {left} left.")
        return 0
    if len(args) < 2 or args[0] in ("check", "times", "read"):
        print(__doc__.split("\n\n")[1], file=sys.stderr)
        return 2
    run(top, args[0], args[1:], options.get("--name") or f"cards-{now():%Y-%m-%d}", "--no-pr" not in options)
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main(sys.argv[1:]))
    except Stop as why:
        print(f"join-cards: {why}", file=sys.stderr)
        sys.exit(1)
