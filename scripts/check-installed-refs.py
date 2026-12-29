#!/usr/bin/env python3
"""check-installed-refs.py — an installed artifact names only commands and rules this project has.

Usage:  check-installed-refs.py <target-repo> [--json | --record]
Exit:   0  every `/command` and `.claude/rules/<x>.md` an installed artifact names resolves or is recorded
        1  at least one is neither; each is printed as `file:line  ref  — why`
        2  usage

--record writes one `UNRESOLVED-REF <file> <ref>` row per open reference into
`.claude/_phase-4-6-decisions.md`: the reader knows the command is not here and which pack brings it.

WHY. A pack command composes other commands and cites rules, and the packs a project installs are
a subset. Measured on a real project without the align pack: `/enhance-ui` named `/align-recheck`
sixteen times and `/align-status` as its failure path, five UI commands cited
`.claude/rules/align-discipline.md`, `/add-feature` routed to `/prompt-eval` and `/token-audit`
from packs the project never installed, and three reviewers cited `.claude/rules/multi-tenancy.md`,
which no pack ships. Each is an instruction an agent follows into nothing, silently.

WHAT RESOLVES. A command resolves when `.claude/commands/<name>.md` (or `<name>/SKILL.md` as a skill
of that name) exists in the target, or it is one of Refract's global commands (`commands/*.md` in
the checkout this script runs from, synced to `~/.claude/commands/`). A rule resolves when the
file exists under the target's `.claude/rules/`. Only names of commands Refract ships anywhere are
checked, so an API route written `/orders` is never mistaken for a command.

WHAT IS NOT A DEFECT. A line that already conditions the reference — "when installed", "if
installed", "(if present)", "not installed", "absent", "when the <x> pack" — is a stated fallback,
and fenced examples are illustrations. The generated anchor block is skipped.

Phase 4.6 of /setup-project runs this after the anchors: each hit is rewritten to the installed
equivalent the command itself names for that case, or recorded in `.claude/_phase-4-6-decisions.md`
as `UNRESOLVED-REF <file> <ref>` (`--record`). Standard library only.
"""
import json
import os
import re
import sys

CONDITIONED = re.compile(
    r"when (it is |they are )?installed|if (it is )?installed|\(if present\)|if present|not installed|"
    r"is absent|are absent|when absent|without (it|the [a-z-]+ pack)|when the [a-z-]+ pack|"
    r"\([a-z-]+ pack, when installed\)|pack is installed|pack is not", re.I)
CMD = re.compile(r"`/([a-z][a-z0-9-]*[a-z0-9])(?=[\s`])")
RULE = re.compile(r"`?\.claude/rules/([A-Za-z0-9_.-]+\.md)`?")


def refract_commands(repo):
    names = set()
    gl = os.path.join(repo, "commands")
    if os.path.isdir(gl):
        names.update(f[:-3] for f in os.listdir(gl) if f.endswith(".md") and not f.startswith("_"))
    packs = os.path.join(repo, "templates", "packs")
    if os.path.isdir(packs):
        for p in os.listdir(packs):
            d = os.path.join(packs, p, "commands")
            if os.path.isdir(d):
                names.update(f[:-3] for f in os.listdir(d) if f.endswith(".md") and not f.startswith("_"))
            s = os.path.join(packs, p, "skills")
            if os.path.isdir(s):
                names.update(n for n in os.listdir(s) if os.path.isdir(os.path.join(s, n)))
    base = os.path.join(repo, "templates", "repo-baseline", ".claude", "commands")
    if os.path.isdir(base):
        names.update(f[:-3] for f in os.listdir(base) if f.endswith(".md") and not f.startswith("_"))
    return names


def pack_of(repo, name):
    """The packs that ship command <name>, for the message."""
    packs = os.path.join(repo, "templates", "packs")
    if not os.path.isdir(packs):
        return ""
    own = [p for p in sorted(os.listdir(packs))
           if os.path.isfile(os.path.join(packs, p, "commands", name + ".md"))
           or os.path.isdir(os.path.join(packs, p, "skills", name))]
    return " or ".join(own)


def main(argv):
    args = [a for a in argv if not a.startswith("--")]
    if len(args) != 1 or any(a not in ("--json", "--record") for a in argv if a.startswith("--")):
        print(__doc__.split("\n\n")[1], file=sys.stderr)
        return 2
    target = os.path.abspath(args[0])
    if not os.path.isdir(target):
        print("check-installed-refs: %s is not a directory" % target, file=sys.stderr)
        return 2
    repo = os.path.abspath(os.path.join(os.path.dirname(os.path.realpath(__file__)), ".."))
    known = refract_commands(repo)
    globals_ = {f[:-3] for f in os.listdir(os.path.join(repo, "commands")) if f.endswith(".md")} \
        if os.path.isdir(os.path.join(repo, "commands")) else set()
    cl = os.path.join(target, ".claude")

    def command_here(name):
        return (name in globals_ or os.path.isfile(os.path.join(cl, "commands", name + ".md"))
                or os.path.isfile(os.path.join(cl, "skills", name, "SKILL.md"))
                or os.path.isfile(os.path.join(cl, "skills", name + ".md")))

    log = os.path.join(cl, "_phase-4-6-decisions.md")
    recorded = set()
    if os.path.isfile(log):
        with open(log, encoding="utf-8", errors="replace") as fh:
            recorded = set(re.findall(r"UNRESOLVED-REF `?([^\s`]+)`? `?([^\s`]+)`?", fh.read()))
    hits = []
    for kind in ("commands", "agents", "skills", "rules"):
        base = os.path.join(cl, kind)
        if not os.path.isdir(base):
            continue
        for root, _d, files in os.walk(base):
            if "/backups" in root:
                continue
            for name in sorted(files):
                if not name.endswith(".md") or name.startswith("_"):
                    continue
                path = os.path.join(root, name)
                rel = os.path.relpath(path, target).replace(os.sep, "/")
                fence = anchor = False
                with open(path, encoding="utf-8", errors="replace") as fh:
                    for n, line in enumerate(fh, 1):
                        s = line.rstrip("\n")
                        if s.lstrip().startswith("```"):
                            fence = not fence
                            continue
                        if s.startswith("<!-- project-specific:start -->"):
                            anchor = True
                            continue
                        if s.startswith("<!-- project-specific:end -->"):
                            anchor = False
                            continue
                        if fence or anchor or CONDITIONED.search(s):
                            continue
                        for m in CMD.finditer(s):
                            c = m.group(1)
                            if c in known and not command_here(c):
                                own = pack_of(repo, c)
                                hits.append((rel, n, "/" + c, "command not installed here"
                                             + ("; it comes with the %s pack" % own if own else "")))
                        for m in RULE.finditer(s):
                            r = m.group(1)
                            if "<" in r or "*" in r:
                                continue
                            if not os.path.isfile(os.path.join(cl, "rules", r)):
                                hits.append((rel, n, ".claude/rules/" + r, "rule file not installed here"))
    seen, uniq = set(), []
    for h in hits:
        if h[:3] not in seen:
            seen.add(h[:3])
            uniq.append(h)
    kept = [h for h in uniq if (h[0], h[2]) in recorded]
    uniq = [h for h in uniq if (h[0], h[2]) not in recorded]
    if "--record" in argv and uniq:
        new = not os.path.isfile(log)
        with open(log, "a", encoding="utf-8") as fh:
            fh.write("# Phase 4.6 decisions\n\n" if new else "\n")
            for f, r, w in sorted({(h[0], h[2], h[3]) for h in uniq}):
                fh.write("- UNRESOLVED-REF %s %s (%s)\n" % (f, r, w))
        print("installed-refs: %d reference(s) recorded in .claude/_phase-4-6-decisions.md" % len(uniq))
        return 0
    if "--json" in argv:
        print(json.dumps([{"file": f, "line": n, "ref": r, "why": w} for f, n, r, w in uniq], indent=2))
    else:
        for f, n, r, w in uniq:
            print("  %s:%d  %s  — %s" % (f, n, r, w))
    if uniq:
        print("installed-refs: FAIL — %d reference(s) to commands or rules this project does not have"
              % len(uniq))
        return 1
    print("installed-refs: every command and rule an installed artifact names is here"
          + (", %d recorded as not installed" % len(kept) if kept else ""))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
