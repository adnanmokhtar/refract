#!/usr/bin/env python3
"""_merge-hook-wiring.py — add MISSING baseline hook entries to a target settings.json.

Additive only. Called by apply-baseline-sync.sh --apply --wire-hooks.

The file being edited holds the user's permissions and their own hook entries, so the rules are
narrow on purpose:

  * a hook is matched by BASENAME, however they wrote the command. A project wiring
    `bash .claude/hooks/post-edit-check.sh` where we ship
    `cd "${CLAUDE_PROJECT_DIR:-.}" && .claude/hooks/post-edit-check.sh` keeps its own form; matching
    on the full string would have added a second entry and run the hook twice.
  * ...but per (event, matcher), not once per file. The baseline wires test-lock on `Edit|Write`
    AND on `Bash` (where a `sed -i` or a `cp` onto a locked test is caught), and wires
    artifact-ownership on the edit tools AND on `Read|Grep|Glob|Agent|Task`. Deduped by name
    alone, a project with the first entry never got the second: a lock a Bash `sed -i` walks past.
    A tool the target's groups already run the hook for is not added again; only the tools of the
    baseline's matcher the target does not cover are, in a group of exactly those tools.
  * nothing outside `hooks` is read or written — `permissions` is copied through untouched —
    unless `--with-deny` is given (the PROPOSAL only, never --wire-hooks): then a baseline
    `permissions.deny` entry the target lacks is added too. The review stamps live under
    `ai/runs/**/reviews/**`, and the baseline denies Write/Edit there so a session cannot write
    its own verdict; a project whose settings predate that never got it. An entry the project
    spells differently (`Bash(*:--no-verify:*)` for `Bash(*--no-verify*)`) counts as present.
    So is a baseline `env` line the target has no value for (a Windows machine needs them).
  * a matcher group is reused when one with the same matcher already exists, so events do not
    accumulate near-duplicate groups on repeated runs.
  * the write is atomic (temp file + replace), so an interrupted run cannot truncate settings.json.

Exit 0 on success (including "nothing to add"), 1 on any failure — the caller then leaves the file
alone rather than guessing.
"""
import json
import os
import re
import sys
import tempfile

HOOK_RE = re.compile(r"\.claude/hooks/([a-z0-9-]+\.sh)")


def basenames(cmd):
    return set(HOOK_RE.findall(cmd or ""))


def tools(matcher):
    """The tool names a matcher group runs for; no matcher (or `*`) is every tool."""
    if matcher in (None, "", "*"):
        return {"*"}
    if not re.fullmatch(r"[\w|-]+", matcher):
        return {matcher}                 # a regex (`^(.+:)?verifier$`) is one opaque matcher
    return {t.strip() for t in matcher.split("|") if t.strip()}


def wired_in(settings):
    """{(event, basename): the tools the target already runs it for}."""
    seen = {}
    for event, groups in (settings.get("hooks") or {}).items():
        for g in groups or []:
            for e in g.get("hooks") or []:
                for b in basenames(e.get("command")):
                    seen.setdefault((event, b), set()).update(tools(g.get("matcher")))
    return seen


def main():
    with_deny = "--with-deny" in sys.argv[1:]
    args = [a for a in sys.argv[1:] if not a.startswith("--only-present=") and a != "--with-deny"]
    present = next((a.split("=", 1)[1] for a in sys.argv[1:] if a.startswith("--only-present=")), None)
    if len(args) != 2:
        print("usage: _merge-hook-wiring.py <baseline-settings> <target-settings> "
              "[--only-present=<hooks-dir>] [--with-deny]", file=sys.stderr)
        return 1
    base_path, tgt_path = args
    try:
        with open(base_path) as f:
            base = json.load(f)
        with open(tgt_path) as f:
            tgt = json.load(f)
    except (OSError, ValueError) as exc:
        print(f"cannot read settings: {exc}", file=sys.stderr)
        return 1

    have = wired_in(tgt)
    tgt_hooks = tgt.setdefault("hooks", {})
    added = 0

    for event, groups in (base.get("hooks") or {}).items():
        for g in groups or []:
            want = tools(g.get("matcher"))
            for entry in g.get("hooks") or []:
                names = basenames(entry.get("command"))
                if not names:
                    continue
                if present and not all(os.path.isfile(os.path.join(present, b)) for b in names):
                    continue            # wiring a hook the project does not have would fail every call
                covered = set.union(*[have.get((event, b), set()) for b in names])
                if "*" in covered:
                    continue
                missing = want - covered
                if not missing:
                    continue
                if missing == want:
                    matcher = g.get("matcher")
                else:
                    matcher = "|".join(t for t in g.get("matcher").split("|") if t.strip() in missing)
                dest_groups = tgt_hooks.setdefault(event, [])
                target_group = next(
                    (x for x in dest_groups if x.get("matcher") == matcher), None
                )
                if target_group is None:
                    target_group = {"hooks": []}
                    if matcher is not None:
                        target_group["matcher"] = matcher
                    dest_groups.append(target_group)
                target_group.setdefault("hooks", []).append(dict(entry))
                for b in names:
                    have.setdefault((event, b), set()).update(missing)
                print("+ %s[%s] %s" % (event, matcher if matcher is not None else "*",
                                        " ".join(sorted(names))))
                added += 1

    if with_deny:
        same = lambda e: re.sub(r"[*:]", "", e)
        tgt_deny = tgt.setdefault("permissions", {}).setdefault("deny", [])
        have_deny = {same(e) for e in tgt_deny}
        for e in (base.get("permissions") or {}).get("deny") or []:
            if same(e) not in have_deny:
                tgt_deny.append(e)
                have_deny.add(same(e))
                print("+ permissions.deny %s" % e)
                added += 1

        for name, value in (base.get("env") or {}).items():
            if name not in tgt.setdefault("env", {}):
                tgt["env"][name] = value
                print("+ env %s" % name)
                added += 1

    if added == 0:
        return 0

    d = os.path.dirname(os.path.abspath(tgt_path))
    fd, tmp = tempfile.mkstemp(dir=d, suffix=".tmp")
    try:
        with os.fdopen(fd, "w") as f:
            json.dump(tgt, f, indent=2)
            f.write("\n")
        os.replace(tmp, tgt_path)
    except OSError as exc:
        os.path.exists(tmp) and os.unlink(tmp)
        print(f"write failed: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
