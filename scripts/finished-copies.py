#!/usr/bin/env python3
"""finished-copies.py: which working copies (git worktrees) are finished, and takes away the ones you name.

Usage:  finished-copies.py                    every copy: finished, or what it still holds
        finished-copies.py --say              one line when some are finished, else nothing (for a script that makes a new one)
        finished-copies.py --room             the disk is short: the copies whose work is saved elsewhere, biggest first, in one line
        finished-copies.py remove <name>…     each is asked again, then `git worktree remove` and `git branch -d`
Exit:   0 done · 1 one named is not finished, and stays · 2 usage, or not a git repository

A copy is finished when every commit it holds is in a branch others share (--into=<branch>[,…]; default: the remote's own
default branch, and `base` of .claude/testing.json), nothing in it is uncommitted, and the files git ignores are only what a
build, an install or a hook writes (its `.env` goes with it). One touched in the last twelve hours may be somebody's work of now: it is listed as such
and `remove` leaves it, unless you add --mine, which also takes one of yours that is pushed and not merged yet: its branch stays. A project says in .claude/testing.json what else may go with a copy, and which
copy is no card's: "copies": {"disposable": "<path pattern>", "keep": "<name pattern>"}.

A copy that another session or person made is theirs: look at its branch before you name it here.
A copy ships to every project as .claude/scripts/finished-copies.py; the two files stay byte-identical."""
import concurrent.futures, json, os, re, subprocess, sys, time

HERE_ANYWAY = re.compile(r"(^|/)(node_modules|dist|build|out|target|coverage|test-results|playwright-report|storybook-static|__pycache__|"
                         r"\.(turbo|next|nuxt|vite|cache|npmcache|pnpm-store|venv|pytest_cache|mypy_cache|ruff_cache|gradle|parcel-cache|eslintcache|DS_Store))(/|$)|"
                         r"\.(log|tsbuildinfo|pyc)$|(^|/)\.env(\.[\w.]+)?$|"
                         r"^\.claude/(evidence|backups|baselines|holdouts|\.cc-writes)/|^\.claude/(\.no-verify-gate|_refresh-decisions\.md)$|^ai/dynamic/")
FRESH = 12 * 3600


def git(where, *args):
    run = subprocess.run(["git", "--no-optional-locks", "-C", where, *args], capture_output=True, text=True, encoding="utf8", errors="replace")
    return run.stdout if run.returncode == 0 else None


def copies(top):
    """Each copy but the main one: its folder and branch. A locked one is somebody's word to leave it."""
    found = []
    for block in (git(top, "worktree", "list", "--porcelain") or "").strip().split("\n\n")[1:]:
        said = dict((line.split(" ", 1) + [""])[:2] for line in block.splitlines())
        if "locked" not in said and "prunable" not in said:
            found.append((said["worktree"], said.get("branch", "").replace("refs/heads/", "", 1)))
    return found


def config(top):
    try:
        with open(os.path.join(top, ".claude", "testing.json"), encoding="utf8") as file:
            return json.load(file)
    except (OSError, ValueError):
        return {}


def shared(top, asked):
    if asked:
        return [name if "/" in name else "origin/" + name for name in asked.split(",")]
    names = [(git(top, "rev-parse", "--abbrev-ref", "origin/HEAD") or "").strip(), config(top).get("base", "")]
    names = [n for n in dict.fromkeys(names) if n and git(top, "rev-parse", "--verify", "-q", n)]
    return names or [n for n in ("origin/main", "origin/master") if git(top, "rev-parse", "--verify", "-q", n)]


def holds(folder, into, disposable):
    """What this copy still has that nobody else does, in words; an empty list: it is finished. The quick question first."""
    if not any(subprocess.run(["git", "-C", folder, "merge-base", "--is-ancestor", "HEAD", ref], capture_output=True).returncode == 0 for ref in into):
        return ["commits that are not in " + " or ".join(into)]
    return loose(folder, disposable)


def loose(folder, disposable):
    """The files of this copy that no commit holds and no build wrote, in words."""
    status = git(folder, "status", "--porcelain")
    if status is None:
        return ["git cannot read it"]
    changed = [line[3:] for line in status.splitlines()]
    if changed:
        return ["%d uncommitted: %s" % (len(changed), ", ".join(changed[:3]))]
    ignored = [line[3:].strip('"') for line in (git(folder, "status", "--porcelain", "--ignored") or "").splitlines()]
    kept = [name for name in ignored if not HERE_ANYWAY.search(name) and not (disposable and re.search(disposable, name))]
    return ["files git ignores: " + ", ".join(kept[:3])] if kept else []


def saved(folder, disposable):
    """Every commit of it is on a remote, merged or not, and nothing else is in it: the folder can be made again."""
    return git(folder, "rev-list", "-n1", "HEAD", "--not", "--remotes") == "" and not loose(folder, disposable)


def megabytes(folder):
    try:
        run = subprocess.run(["du", "-sk", folder], capture_output=True, text=True, timeout=20)
        return int(run.stdout.split()[0]) // 1024
    except (OSError, ValueError, IndexError, subprocess.TimeoutExpired):
        return 0


def touched(folder):
    """Hours since the last commit, merge or switch in this copy. Not its index: asking for a status writes that."""
    place = (git(folder, "rev-parse", "--absolute-git-dir") or "").strip()
    times = [os.path.getmtime(p) for p in (os.path.join(place, n) for n in ("HEAD", "logs/HEAD")) if place and os.path.exists(p)]
    return (time.time() - max(times)) / 3600 if times else 0


def main(argv):
    flags = dict((a[2:].split("=", 1) + ["1"])[:2] for a in argv if a.startswith("--"))
    words = [a for a in argv if not a.startswith("--")]
    here = git(".", "rev-parse", "--show-toplevel")
    if set(flags) - {"say", "room", "into", "mine"} or (words and (words[0] != "remove" or len(words) < 2)) or not here:
        print(__doc__ if here else "finished-copies: not in a git repository", file=sys.stderr)
        return 2
    # From the main copy, so that no answer depends on where it was asked.
    top = os.path.dirname((git(".", "rev-parse", "--path-format=absolute", "--git-common-dir") or "").strip())
    own = config(top).get("copies", {})
    into, here = shared(top, flags.get("into")), os.path.realpath(here.strip())
    all_of = [c for c in copies(top) if not (own.get("keep") and re.search(own["keep"], os.path.basename(c[0])))]
    if "room" in flags:
        with concurrent.futures.ThreadPoolExecutor(6) as pool:
            safe = [c[0] for c, yes in zip(all_of, pool.map(lambda c: os.path.realpath(c[0]) != here and saved(c[0], own.get("disposable")), all_of)) if yes]
            sizes = sorted(zip(pool.map(megabytes, safe), safe), reverse=True)
        if sizes:
            print("%d working copies hold nothing that is not saved elsewhere, about %.1f GB: %s%s. `finished-copies.py remove <name> --mine` takes away yours; its branch stays."
                  % (len(sizes), sum(mb for mb, _ in sizes) / 1024, ", ".join("%s %.1f GB" % (os.path.basename(f), mb / 1024) for mb, f in sizes[:6]), " …" if len(sizes) > 6 else ""))
        return 0
    if not into:
        print("finished-copies: no shared branch to compare with, name it: --into=<branch>", file=sys.stderr)
        return 2
    with concurrent.futures.ThreadPoolExecutor(6) as pool:
        left = dict(zip((folder for folder, _ in all_of), pool.map(lambda c: holds(c[0], into, own.get("disposable")), all_of)))
    hours = {folder: touched(folder) for folder, _ in all_of if not left[folder]}
    done = [c for c in all_of if not left[c[0]] and hours[c[0]] * 3600 >= FRESH and os.path.realpath(c[0]) != here]
    if words:
        refused = 0
        for name in words[1:]:
            match = [c for c in all_of if os.path.basename(c[0]) == name or os.path.realpath(c[0]) == os.path.realpath(name)]
            folder, branch = match[0] if len(match) == 1 else ("", "")
            why = ("no copy of that name" if not match else "%d copies have that name, give the whole path" % len(match) if len(match) > 1
                   else ("" if "mine" in flags and saved(folder, own.get("disposable")) else "; ".join(left[folder])) or ("you are standing in it" if os.path.realpath(folder) == here else
                        "" if folder in {c[0] for c in done} or "mine" in flags else "touched %.0f hours ago, add --mine when it is yours" % touched(folder)))
            if not why and git(top, "worktree", "remove", folder) is None:  # git refuses once more what is not clean
                why = "git would not remove it"
            if why:
                refused = 1
                print("stays    %s: %s" % (name, why))
            else:
                gone = branch and git(top, "branch", "-d", branch) is not None
                print("removed  %s%s" % (name, " and its branch " + branch if gone else ", its branch %s stays" % branch if branch else ""))
        return refused
    if "say" in flags:
        if done:
            names = [os.path.basename(folder) for folder, _ in done]
            print("%d working copies are finished and still on the disk: %s%s. `finished-copies.py remove <name>` takes away the ones that are yours."
                  % (len(names), ", ".join(names[:5]), " …" if len(names) > 5 else ""))
        return 0
    for folder, branch in all_of:
        said = "; ".join(left[folder]) or ("finished" if (folder, branch) in done else "finished, touched %.0f hours ago" % hours[folder])
        print("%-44s %s" % (os.path.basename(folder), said))
    print("%d copies, %d finished (compared with %s)" % (len(all_of), len(done), ", ".join(into)))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
