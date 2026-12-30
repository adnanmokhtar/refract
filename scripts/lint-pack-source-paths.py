#!/usr/bin/env python3
"""lint-pack-source-paths.py — an installed artifact never cites a path that exists only in Refract.

Usage:  lint-pack-source-paths.py [--repo=<dir>] [--fix]
Exit:   0  no installable pack file cites a pack-source path (or --fix rewrote every one)
        1  at least one does; each is printed as `file:line  token  →  installed spelling`
        2  usage

WHY. A pack lays its kinds out as siblings under `templates/packs/<pack>/`; a project does not.
On install, agents, commands, rules, skills and lenses land under `.claude/<kind>/` and ai-patterns
under `ai/patterns/`, and the pack's own name is gone. The deploy step already retargets Markdown
LINKS (`](../ai-patterns/x.md)`, apply-study-decisions.sh § rewrite_ai_pattern_links). A path
written in prose, in backticks, was never retargeted: a scan of one real project's installed
agents and skills found 127 dead paths of this kind — `backend/rules/migration-backend.md`,
`security/ai-patterns/auth-flow.md`, `code-quality/skills/test-shield/SKILL.md`,
`ai-patterns/missing-counterparts.md` — each an instruction to open a file that is not there.

The fix lives in the pack SOURCE, not in a fourth deploy rewrite: the installed copy is the pack
copy, so a source that already says `.claude/rules/x.md` / `ai/patterns/x.md` needs no rewriter,
and the two comparers that measure an installed file against its pack (study-existing.sh,
pack-coverage-scan.sh) see no phantom drift. This lint keeps it that way.

SCOPE. Every Markdown file under an installable kind directory of a pack (agents, commands, rules,
skills — sidecars included — ai-patterns, lenses, references), outside fenced code blocks. A token
is one backticked span:
  `<pack>/<kind>/<rest>` or `templates/packs/<pack>/<kind>/<rest>`, <pack> a real pack name;
  `ai-patterns/<rest>`.
A span with a placeholder (`<`, `*`, `{`) is an illustration, not a citation, and is skipped.
`_examples/` copies are the pack's examples of itself and are checked like their originals.
--fix rewrites each token to its installed spelling in place; run
`validate-pack-consistency.sh --recopy-apply` after it so `_examples/` match. Standard library only.
"""
import os
import re
import sys

KIND_DEST = {
    "agents": ".claude/agents/",
    "commands": ".claude/commands/",
    "rules": ".claude/rules/",
    "skills": ".claude/skills/",
    "lenses": ".claude/lenses/",
    "ai-patterns": "ai/patterns/",
}
INSTALLABLE = ("agents", "commands", "rules", "skills", "ai-patterns", "lenses", "references", "_examples")


def opt(argv, name):
    for a in argv:
        if a.startswith("--%s=" % name):
            return a.split("=", 1)[1]
    return None


def main(argv):
    if any(a in ("-h", "--help") for a in argv):
        print(__doc__)
        return 0
    unknown = [a for a in argv if not (a == "--fix" or a.startswith("--repo="))]
    if unknown:
        print("lint-pack-source-paths: unknown argument %s" % unknown[0], file=sys.stderr)
        return 2
    repo = opt(argv, "repo") or os.path.abspath(os.path.join(os.path.dirname(os.path.realpath(__file__)), ".."))
    fix = "--fix" in argv
    packs_root = os.path.join(repo, "templates", "packs")
    if not os.path.isdir(packs_root):
        print("lint-pack-source-paths: %s has no templates/packs" % repo, file=sys.stderr)
        return 2
    packs = sorted(d for d in os.listdir(packs_root)
                   if os.path.isdir(os.path.join(packs_root, d)) and not d.startswith(("_", ".")))
    kinds = "|".join(re.escape(k) for k in KIND_DEST)
    token = re.compile(r"`(?:templates/packs/)?(?:(%s)/)?(%s)/([^`\s]+)`" % ("|".join(map(re.escape, packs)), kinds))

    def installed(m):
        pack, kind, rest = m.group(1), m.group(2), m.group(3)
        if pack is None and kind != "ai-patterns":
            return None            # a same-pack `skills/x` already reads right once installed
        if any(c in rest for c in "<*{"):
            return None
        return "`" + KIND_DEST[kind] + rest + "`"

    hits, files_fixed = [], 0
    for pack in packs:
        for kind_dir in INSTALLABLE:
            base = os.path.join(packs_root, pack, kind_dir)
            if not os.path.isdir(base):
                continue
            for root, _dirs, files in os.walk(base):
                for name in sorted(files):
                    if not name.endswith(".md"):
                        continue
                    path = os.path.join(root, name)
                    with open(path, encoding="utf-8") as fh:
                        lines = fh.read().split("\n")
                    fence, changed = False, False
                    for i, line in enumerate(lines):
                        if line.lstrip().startswith("```"):
                            fence = not fence
                            continue
                        if fence:
                            continue

                        def sub(m):
                            new = installed(m)
                            if new is None:
                                return m.group(0)
                            hits.append((os.path.relpath(path, repo).replace(os.sep, "/"), i + 1, m.group(0), new))
                            return new
                        out = token.sub(sub, line)
                        if out != line:
                            lines[i] = out
                            changed = True
                    if fix and changed:
                        with open(path, "w", encoding="utf-8") as fh:
                            fh.write("\n".join(lines))
                        files_fixed += 1
    if fix:
        print("pack-source-paths: rewrote %d token(s) in %d file(s) to their installed spelling"
              % (len(hits), files_fixed))
        return 0
    for rel, n, old, new in hits:
        print("  %s:%d  %s  →  %s" % (rel, n, old, new))
    if hits:
        print("pack-source-paths: FAIL — %d pack-source path(s) in installable files; "
              "run scripts/lint-pack-source-paths.py --fix, then validate-pack-consistency.sh --recopy-apply"
              % len(hits))
        return 1
    print("pack-source-paths: every installable pack file cites installed paths")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
