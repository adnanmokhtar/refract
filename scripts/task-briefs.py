#!/usr/bin/env python3
"""task-briefs.py — keep /task's card briefs on a shared git branch, off the card.

Usage:  task-briefs.py pull [--repo=<dir>] [--remote=origin] [--branch=task-briefs]
        task-briefs.py push <card-key>…|--all [--repo=<dir>] [--remote=origin] [--branch=task-briefs]
        task-briefs.py path <card-key> [--repo=<dir>]   → the card's brief folder (main checkout)
        task-briefs.py members --me=<account id> | --only=<id>[,<id>…]   < cards.json
                       → one line per card, `take <key>` or `skip <key> — <its members>` (onlyMembers)
Exit:   0  done, or nothing to do (no remote, sharing off, no shared branch yet, nothing changed)
        1  conflict: this machine and the branch both changed the same file since the last sync
           (push: the other cards named were still pushed)
        2  usage or git error · 3 the remote could not be reached, or refused the push
        4  push: nobody has decided yet whether briefs may leave this machine (see SHARING)

A copy ships to every project as .claude/scripts/task-briefs.py (templates/repo-baseline/);
scripts/task-briefs.py is the global copy. The two files must stay byte-identical;
tests/task-briefs/run.sh fails when they differ.

WHY. /task writes each card's plan to ops-local/refine/<card-key>/brief.md and study.md. The card
itself carries only the questions, the answers and the test steps, so a teammate or a second
machine cannot rebuild the plan from the board. This script keeps those folders on one branch of
the project's own remote, so every machine reads the same plan, approval and gate record.

THE BRANCH holds one folder per card: <card-key>/brief.md, <card-key>/study.md. It shares no
history with the code. Each push is one commit whose message ends with "[skip ci]", so a CI that
runs on every branch does not try to build it. Nothing is ever deleted from it.

pull   fetches the branch and writes each card file to ops-local/refine/. A file this machine
       changed since its last sync is kept and reported as unpushed. A file both sides changed
       is a conflict: the local file stays, the branch's version is written beside it as
       <file>.remote, and the exit is 1. Merge the two into the file, delete the .remote copy,
       then push: push refuses a card while a .remote copy sits in its folder.
push   commits the named cards' files on top of the branch's latest commit, so another machine's
       cards are never dropped. A card whose file the branch changed since this machine's last
       sync, or that holds an unmerged .remote copy, is refused (exit 1) while the other cards
       named are still pushed: pull first. A push rejected because another machine pushed
       meanwhile is rebuilt on the new tip and retried, up to five attempts in all.

       --all pushes every card folder in ops-local/refine/: run it after a pull, so briefs this
       machine wrote offline, or before the branch existed, reach the other machines.

SHARING. A brief carries a private board's plans, so push sends nothing unless sharing is
settled: "shareBriefs": true in .claude/task-flow.json, or a GitHub remote that `gh repo view`
reports PRIVATE or INTERNAL. "shareBriefs": false, or a PUBLIC repository → exit 0, nothing sent.
Anything else (another host, no gh, gh not signed in) → exit 4: the caller asks the person once
and writes the answer to shareBriefs. TASK_BRIEFS_GH names another gh binary (the tests use it).

WHERE. The folder is always the main checkout's ops-local/refine/, found through the git common
dir, even when the script runs inside a card's worktree: briefs never land in a worktree, where a
routed command's commit could pick them up. Before the first write, ops-local/ is added to the
repository's local exclude file (.git/info/exclude) unless something already ignores it, so the
folder never shows in `git status` on any machine.

The last synced version of each file is recorded in ops-local/refine/.synced.json. A pull exits 1
for as long as a .remote copy is left unmerged, so a conflict is never forgotten.
"""
import json
import os
import random
import re
import subprocess
import sys
import tempfile
import time

KEY_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9#._-]*$")
STAMP = ".synced.json"
# What git prints when another push moved the branch between our read of it and our push.
RACE = ("[rejected]", "non-fast-forward", "fetch first", "cannot lock ref", "failed to update ref",
        "stale info", "incorrect old value")


def usage(msg=None):
    if msg:
        print("task-briefs: " + msg, file=sys.stderr)
    print("usage: task-briefs.py pull|push|path [<card-key>…|--all] [--repo=<dir>] "
          "[--remote=origin] [--branch=task-briefs]", file=sys.stderr)
    sys.exit(2)


def git(repo, *args, env=None, check=True, data=None):
    full_env = dict(os.environ)
    if env:
        full_env.update(env)
    p = subprocess.run(["git", "-C", repo] + list(args), input=data, capture_output=True,
                       env=full_env)
    if check and p.returncode != 0:
        err = p.stderr.decode("utf-8", "replace").strip()
        print("task-briefs: git " + " ".join(args[:2]) + " failed: " + err, file=sys.stderr)
        sys.exit(2)
    return p


def out(p):
    return p.stdout.decode("utf-8", "replace").strip()


def load_stamp(local):
    try:
        with open(os.path.join(local, STAMP), encoding="utf-8") as f:
            data = json.load(f)
        return data if isinstance(data, dict) else {}
    except (OSError, ValueError):
        return {}


def save_stamp(local, stamp):
    os.makedirs(local, exist_ok=True)
    tmp = os.path.join(local, STAMP + ".tmp")
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(stamp, f, indent=1, sort_keys=True)
        f.write("\n")
    os.replace(tmp, os.path.join(local, STAMP))


def remote_tip(repo, remote, branch):
    """Return (reachable, tip-or-None)."""
    p = git(repo, "ls-remote", "--heads", remote, "refs/heads/" + branch, check=False)
    if p.returncode != 0:
        return False, None
    line = out(p)
    return True, (line.split()[0] if line else None)


def fetch(repo, remote, branch):
    p = git(repo, "fetch", "--quiet", remote,
            "+refs/heads/%s:refs/remotes/%s/%s" % (branch, remote, branch), check=False)
    return p.returncode == 0


def tree_files(repo, commit):
    """{ '<key>/<file>': blob-sha } for the card files in a commit of the branch."""
    files = {}
    if not commit:
        return files
    for line in out(git(repo, "ls-tree", "-r", commit)).splitlines():
        meta, _, path = line.partition("\t")
        parts = meta.split()
        if len(parts) == 3 and parts[1] == "blob":
            files[path] = parts[2]
    return files


def card_files(local, key):
    """The files of one card folder that travel: regular files, no dot files, no .remote copies."""
    folder = os.path.join(local, key)
    names = []
    for name in sorted(os.listdir(folder)):
        path = os.path.join(folder, name)
        if name.startswith(".") or name.endswith(".remote") or not os.path.isfile(path):
            continue
        names.append(name)
    return names


def hash_file(repo, path, write=False):
    args = ["hash-object"] + (["-w"] if write else []) + ["--", path]
    return out(git(repo, *args))


def main_checkout(repo):
    """The main worktree's root, also when `repo` is a linked worktree of it."""
    p = git(repo, "rev-parse", "--show-toplevel", check=False)
    if p.returncode != 0:
        usage("not a git repository: " + repo)
    top = out(p)
    common = out(git(repo, "rev-parse", "--git-common-dir"))
    common = os.path.abspath(os.path.join(repo, common))
    if os.path.basename(common) == ".git" and os.path.isdir(os.path.dirname(common)):
        return os.path.dirname(common)
    return top


def ensure_excluded(top):
    """Keep ops-local/ out of `git status` with the repository's local exclude file."""
    if git(top, "check-ignore", "-q", "ops-local/", check=False).returncode == 0:
        return
    common = os.path.abspath(os.path.join(top, out(git(top, "rev-parse", "--git-common-dir"))))
    exclude = os.path.join(common, "info", "exclude")
    os.makedirs(os.path.dirname(exclude), exist_ok=True)
    with open(exclude, "a", encoding="utf-8") as f:
        f.write("\n# /task card briefs (task-briefs.py)\nops-local/\n")


def has_pre_push_hook(repo):
    # --git-path hooks already resolves core.hooksPath (husky and the like).
    hooks = os.path.join(repo, out(git(repo, "rev-parse", "--git-path", "hooks")))
    hook = os.path.join(hooks, "pre-push")
    return os.path.isfile(hook) and os.access(hook, os.X_OK)


def leftover_remotes(local):
    """Every '<key>/<file>' whose .remote copy is still unmerged."""
    found = []
    if not os.path.isdir(local):
        return found
    for key in sorted(os.listdir(local)):
        folder = os.path.join(local, key)
        if not KEY_RE.match(key) or not os.path.isdir(folder):
            continue
        for name in sorted(os.listdir(folder)):
            if name.endswith(".remote") and os.path.isfile(os.path.join(folder, name)):
                found.append(key + "/" + name[:-len(".remote")])
    return found


def pull(repo, local, remote, branch):
    if git(repo, "remote", "get-url", remote, check=False).returncode != 0:
        print("no remote '%s': briefs stay on this machine" % remote)
        return 0
    reachable, tip = remote_tip(repo, remote, branch)
    if not reachable:
        print("OFFLINE: could not reach '%s'; this machine's briefs are used as they are" % remote)
        return 3
    if not tip:
        print("no shared briefs yet (%s/%s does not exist)" % (remote, branch))
        return 0
    if not fetch(repo, remote, branch):
        print("OFFLINE: could not fetch %s/%s" % (remote, branch))
        return 3
    stamp = load_stamp(local)
    pulled, unpushed, conflicts = [], [], []
    for path, sha in sorted(tree_files(repo, tip).items()):
        key = path.split("/", 1)[0]
        if "/" not in path or not KEY_RE.match(key) or ".." in path.split("/"):
            continue
        dest = os.path.join(local, path)
        mine = hash_file(repo, dest) if os.path.isfile(dest) else None
        if mine == sha:
            stamp[path] = sha
            continue
        if mine is None or stamp.get(path) == mine:
            os.makedirs(os.path.dirname(dest), exist_ok=True)
            with open(dest, "wb") as f:
                f.write(git(repo, "cat-file", "blob", sha).stdout)
            stamp[path] = sha
            pulled.append(path)
        elif stamp.get(path) == sha:
            unpushed.append(path)
        else:
            with open(dest + ".remote", "wb") as f:
                f.write(git(repo, "cat-file", "blob", sha).stdout)
            stamp[path] = sha        # seen; push stays refused while the .remote file exists
            conflicts.append(path)
    save_stamp(local, stamp)
    conflicts = sorted(set(conflicts) | set(leftover_remotes(local)))
    unpushed = [p for p in unpushed if p not in conflicts]
    print("pulled %d file(s) from %s/%s" % (len(pulled), remote, branch))
    for path in unpushed:
        print("unpushed: %s (this machine's copy is newer; push it)" % path)
    for path in conflicts:
        print("CONFLICT: %s changed here and on the branch; the branch's copy is %s.remote"
              % (path, path))
    return 1 if conflicts else 0


def sharing(repo, remote):
    """('yes' | 'no' | 'ask', why). Briefs never travel to a repository anyone may read."""
    try:
        with open(os.path.join(repo, ".claude", "task-flow.json"), encoding="utf-8") as f:
            flow = json.load(f)
        said = flow.get("shareBriefs") if isinstance(flow, dict) else None
    except (OSError, ValueError):
        said = None
    if said is True:
        return "yes", "shareBriefs is true"
    if said is False:
        return "no", "shareBriefs is false in .claude/task-flow.json"
    url = out(git(repo, "config", "--get", "remote.%s.url" % remote, check=False))
    m = re.search(r"github\.com[:/]+([^/\s]+)/([^/\s]+?)(?:\.git)?/?$", url)
    if not m:
        return "ask", "the remote is not on GitHub, so its visibility cannot be read"
    try:
        p = subprocess.run([os.environ.get("TASK_BRIEFS_GH", "gh"), "repo", "view",
                            "%s/%s" % m.groups(), "--json", "visibility", "-q", ".visibility"],
                           capture_output=True, timeout=60)
        seen = p.stdout.decode("utf-8", "replace").strip().upper() if p.returncode == 0 else ""
    except (OSError, subprocess.TimeoutExpired):
        seen = ""
    if seen in ("PRIVATE", "INTERNAL"):
        return "yes", "the repository is " + seen.lower()
    if seen == "PUBLIC":
        return "no", "the repository is public"
    return "ask", "gh could not read the repository's visibility"


def push(repo, local, remote, branch, keys):
    for key in keys:
        if not KEY_RE.match(key):
            usage("not a card key: %r" % key)
        if not os.path.isdir(os.path.join(local, key)):
            usage("no brief folder for %s at %s" % (key, os.path.join(local, key)))
    if git(repo, "remote", "get-url", remote, check=False).returncode != 0:
        print("no remote '%s': briefs stay on this machine" % remote)
        return 0
    decision, why = sharing(repo, remote)
    if decision == "no":
        print("NOT SHARED: %s; the briefs stay on this machine" % why)
        return 0
    if decision == "ask":
        print("NOT SHARED: %s. Ask the person whether the card briefs may travel on the %s "
              "branch, and write \"shareBriefs\": true or false in .claude/task-flow.json"
              % (why, branch))
        return 4
    for attempt in range(1, 6):
        reachable, tip = remote_tip(repo, remote, branch)
        if not reachable:
            print("OFFLINE: could not reach '%s'; not pushed, push again later" % remote)
            return 3
        if tip and not fetch(repo, remote, branch):
            print("OFFLINE: could not fetch %s/%s; not pushed" % (remote, branch))
            return 3
        theirs = tree_files(repo, tip)
        stamp = load_stamp(local)
        staged, blocked, notes = {}, set(), []
        for key in keys:
            for name in card_files(local, key):
                path = key + "/" + name
                mine = hash_file(repo, os.path.join(local, key, name), write=True)
                other = theirs.get(path)
                if os.path.exists(os.path.join(local, key, name + ".remote")):
                    blocked.add(key)
                    notes.append("REFUSED: %s has an unmerged %s.remote; merge it into the file, "
                                 "delete it, push again" % (path, path))
                elif other and other != mine and stamp.get(path) != other:
                    blocked.add(key)
                    notes.append("REFUSED: %s changed on the branch since this machine's last "
                                 "sync; pull first" % path)
                staged[path] = mine
        staged = {p: sha for p, sha in staged.items() if p.split("/", 1)[0] not in blocked}
        sent = [k for k in keys if k not in blocked]
        if not staged:
            for note in notes:
                print(note)
            if not blocked:
                print("nothing to push: the card folders are empty")
            return 1 if blocked else 0
        fd, index = tempfile.mkstemp(prefix="task-briefs-index.")
        os.close(fd)
        os.unlink(index)
        env = {"GIT_INDEX_FILE": index}
        try:
            git(repo, "read-tree", *([tip] if tip else ["--empty"]), env=env)
            for path, sha in sorted(staged.items()):
                git(repo, "update-index", "--add", "--cacheinfo", "100644,%s,%s" % (sha, path),
                    env=env)
            tree = out(git(repo, "write-tree", env=env))
        finally:
            if os.path.exists(index):
                os.unlink(index)
        if tip and tree == out(git(repo, "rev-parse", tip + "^{tree}")):
            stamp.update(staged)
            save_stamp(local, stamp)
            for note in notes:
                print(note)
            print("nothing to push: %s/%s already has %s" % (remote, branch, ", ".join(sent)))
            return 1 if blocked else 0
        message = "brief: %s [skip ci]" % ", ".join(sent)
        commit = out(git(repo, "commit-tree", tree, "-m", message, *(["-p", tip] if tip else [])))
        p = git(repo, "push", "--quiet", remote, "%s:refs/heads/%s" % (commit, branch), check=False)
        if p.returncode == 0:
            git(repo, "update-ref", "refs/remotes/%s/%s" % (remote, branch), commit)
            stamp.update(staged)
            save_stamp(local, stamp)
            for note in notes:
                print(note)
            print("pushed %s to %s/%s (%s)" % (", ".join(sent), remote, branch, commit[:8]))
            return 1 if blocked else 0
        err = p.stderr.decode("utf-8", "replace")
        if any(sign in err for sign in RACE):
            time.sleep(random.uniform(0.2, 0.6) * attempt)   # another machine pushed meanwhile
            continue
        server = "[remote rejected]" in err or any(l.startswith("remote:") for l in err.splitlines())
        if not server and has_pre_push_hook(repo):
            print("NOT PUSHED: the project's pre-push hook refused it; the briefs stay on this "
                  "machine until the hook lets a push of the %s branch through" % branch)
            return 3
        last = err.strip().splitlines()[-1] if err.strip() else "no reason given"
        print("NOT PUSHED: %s refused the push: %s" % (remote, last))
        return 3
    print("NOT PUSHED: other machines kept pushing to %s/%s; push again" % (remote, branch))
    return 3


def members(argv):
    """onlyMembers (task.md § Board flow): a card is taken only when its members are exactly the
    accounts named — `--me=<id>` (the provider token's own account, from its me call) or
    `--only=<id>,…` (onlyMembers written as a list). stdin: a JSON list of cards, each with `key` and
    `members` (ids, as task-providers.md maps them). A card with no members, another person, or one
    more person is skipped; a card whose members could not be read (`members` missing) is skipped."""
    want = None
    for a in argv:
        if a.startswith("--me="):
            want = {a.split("=", 1)[1]}
        elif a.startswith("--only="):
            want = {x for x in a.split("=", 1)[1].split(",") if x}
        else:
            usage("members takes --me=<id> or --only=<id>[,<id>…], and the cards on stdin")
    if not want or "" in want:
        usage("members needs --me=<account id> or --only=<ids>")
    try:
        cards = json.load(sys.stdin)
    except ValueError as e:
        usage("members: the cards on stdin are not JSON: %s" % e)
    if not isinstance(cards, list):
        usage("members: stdin is a JSON list of cards")
    for card in cards:
        key = str((card or {}).get("key") or (card or {}).get("id") or "?")
        got = (card or {}).get("members")
        if not isinstance(got, list):
            print("skip %s — its members could not be read" % key)
        elif set(map(str, got)) == want:
            print("take %s" % key)
        else:
            print("skip %s — %s" % (key, ", ".join(map(str, got)) or "no member"))
    return 0


def main(argv):
    if argv and argv[0] == "members":
        return members(argv[1:])
    if not argv or argv[0] not in ("pull", "push", "path"):
        usage()
    cmd, rest = argv[0], argv[1:]
    repo, remote, branch, keys = ".", "origin", "task-briefs", []
    for a in rest:
        if a.startswith("--repo="):
            repo = a.split("=", 1)[1]
        elif a.startswith("--remote="):
            remote = a.split("=", 1)[1]
        elif a.startswith("--branch="):
            branch = a.split("=", 1)[1]
        elif a == "--all":
            keys.append(a)
        elif a.startswith("--"):
            usage("unknown flag " + a)
        else:
            keys.append(a)
    top = main_checkout(repo)
    local = os.path.join(top, "ops-local", "refine")
    ensure_excluded(top)
    if cmd == "path":
        if len(keys) != 1 or not KEY_RE.match(keys[0]):
            usage("path takes one card key")
        print(os.path.join(local, keys[0]))
        return 0
    if cmd == "pull":
        if keys:
            usage("pull takes no card keys")
        return pull(top, local, remote, branch)
    if keys == ["--all"]:
        keys = sorted(k for k in (os.listdir(local) if os.path.isdir(local) else [])
                      if KEY_RE.match(k) and os.path.isdir(os.path.join(local, k)))
        if not keys:
            print("nothing to push: no card folders in " + local)
            return 0
    elif "--all" in keys:
        usage("--all takes no card keys")
    if not keys:
        usage("push needs at least one card key, or --all")
    return push(top, local, remote, branch, keys)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
