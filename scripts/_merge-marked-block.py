#!/usr/bin/env python3
"""_merge-marked-block.py — refresh a marker-bracketed block a project holds, by three-way merge.

    _merge-marked-block.py <template> <target> --start=<marker line> --end=<marker line> [--apply]
                           [--ledger=<file> --key=<ledger key>]

The block between the two marker lines is the pack's, but the project may have edited it. MEASURED
on a months-old install: replacing AGENTS.md's discipline block whole from the template brought
back three commands the project had removed from its list and two lines it had deleted. So the
block is merged like every other file a refresh touches (merge-decide.py § The base):

  * base   — the template version a version of the project's block equals, taken from the two git
             histories, the template version older than the project's commit (exact, never a guess);
  * ours   — the project's block today;
  * theirs — the template's block today.

A line the project changed or deleted stays as the project has it; a template change to a line the
project did not touch arrives; a hunk both changed keeps the project's side and is listed. No exact
base (the project edited the block and no history shows where it came from) → nothing is written,
the block is listed for a person.

Prints one status line first — NO-OP | REFRESH | REFRESH-WITH-CONFLICTS <n> | DEFER <why> | MISSING —
then one `conflict:` line per kept project hunk. Exit 0 on every status, 1 on a usage or read error.
"""
import importlib.util
import os
import sys
import time

HERE = os.path.dirname(os.path.realpath(__file__))
_spec = importlib.util.spec_from_file_location("merge_decide", os.path.join(HERE, "merge-decide.py"))
md = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(md)


def block_of(text, start, end):
    lines = text.split("\n")
    try:
        a = lines.index(start)
        b = lines.index(end, a + 1)
    except ValueError:
        return None, None, None
    return "\n".join(lines[a:b + 1]), a, b


def key_of(block):
    return tuple(l.rstrip() for l in block.split("\n") if l.strip())


def exact_block_base(template, target, start, end):
    """The template's block as it was when the project's block was copied from it, or None."""
    ttop, trel = md._repo_of(template)
    cands = {}
    tv = md._git_versions(ttop, trel) if ttop else []
    for ct, txt in tv:
        b = block_of(txt, start, end)[0]
        if b is not None:
            k = key_of(b)
            if k not in cands or ct < cands[k][0]:
                cands[k] = (ct, b)
    now_b = block_of(md._read_text(template), start, end)[0]
    if now_b is not None and key_of(now_b) not in cands:
        cands[key_of(now_b)] = (time.time() if tv else 0, now_b)
    gtop, grel = md._repo_of(target)
    gv = md._git_versions(gtop, grel) if gtop else []
    if not gv or gv[0][1] != md._read_text(target):
        return None        # no history, or an edit not committed yet: no version can be dated
    for ct, txt in gv:
        b = block_of(txt, start, end)[0]
        if b is None:
            continue
        hit = cands.get(key_of(b))
        if hit and hit[0] <= ct:
            return hit[1]
    return None


def ledger_row(path, key, row):
    lines = []
    if os.path.isfile(path):
        with open(path, encoding="utf-8") as f:
            lines = [l for l in f.read().split("\n") if ("`%s` →" % key) not in l]
    else:
        lines = ["# Refresh decisions ledger (M35)", "", "---"]
    while lines and not lines[-1].strip():
        lines.pop()
    if row:
        lines.append(row)
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")


def main(argv):
    opts = {a.split("=", 1)[0]: a.split("=", 1)[1] for a in argv if a.startswith("--") and "=" in a}
    pos = [a for a in argv if not a.startswith("--")]
    apply_ = "--apply" in argv
    if len(pos) != 2 or "--start" not in opts or "--end" not in opts:
        print(__doc__.split("\n\n")[1], file=sys.stderr)
        return 1
    template, target = pos
    start, end = opts["--start"], opts["--end"]
    try:
        theirs = block_of(md._read_text(template), start, end)[0]
        tgt_text = md._read_text(target)
    except OSError as e:
        print("cannot read: %s" % e, file=sys.stderr)
        return 1
    ours, a, b = block_of(tgt_text, start, end)
    if theirs is None or ours is None:
        print("MISSING")
        return 0
    ledger, key = opts.get("--ledger"), opts.get("--key")
    if ours == theirs:
        print("NO-OP")
        if apply_ and ledger and key:
            ledger_row(ledger, key, None)
        return 0
    base = exact_block_base(template, target, start, end)
    if base is None:
        why = ("no version of this block in the project's committed history equals a template "
               "version that existed at the time (or AGENTS.md has an edit not committed yet)")
        print("DEFER " + why)
        if apply_ and ledger and key:
            ledger_row(ledger, key, "- `%s` → DEFER (%s) — %s: nothing was written; DECISION FOR THE "
                       "PERSON — compare it with the template's block" % (key, time.strftime("%Y-%m-%d"), why))
        return 0
    merged, conflicts, err = md.merge3(ours + "\n", base + "\n", theirs + "\n", target)
    if err is not None:
        print("DEFER " + err)
        return 0
    merged = merged.rstrip("\n")
    if merged == ours:
        status = "NO-OP"
    else:
        status = "REFRESH" if not conflicts else "REFRESH-WITH-CONFLICTS %d" % len(conflicts)
    if status != "NO-OP" and apply_:
        lines = tgt_text.split("\n")
        out = "\n".join(lines[:a] + merged.split("\n") + lines[b + 1:])
        tmp = target + ".merge-tmp"
        with open(tmp, "w", encoding="utf-8") as f:
            f.write(out)
        os.replace(tmp, target)
    if conflicts and not status.startswith("REFRESH"):
        status = "NO-OP-WITH-CONFLICTS %d" % len(conflicts)
    print(status)
    for t_side, o_side in conflicts:
        print("conflict: template has «%s» — the project's «%s» was kept"
              % (t_side.replace("\n", " ⏎ ")[:300], o_side.replace("\n", " ⏎ ")[:300]))
    if apply_ and ledger and key:
        row = None
        if conflicts:
            row = ("- `%s` → RESOLVED (%s) — three-way merged against the template version it was "
                   "copied from; %d conflict(s) kept the project's side: DECISION FOR THE PERSON — %s"
                   % (key, time.strftime("%Y-%m-%d"), len(conflicts),
                      " | ".join(t.replace("\n", " ")[:160] for t, _o in conflicts[:3])))
        ledger_row(ledger, key, row)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
