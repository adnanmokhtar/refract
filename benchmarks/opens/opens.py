#!/usr/bin/env python3
"""opens.py <a project set up with Refract> --model=<id> [--runs=1] [--only=<text in the ask>] [--side=6]

Does the right page open from plain words? Each line of asks.tsv is asked of a fresh session in that project that can
only read, and the first pages it opens are compared with those that fit. A line whose pages are `none` is a near
neighbour: nothing should open. Every run is a real model call. Prints one line an ask, then the share that held.
"""
import concurrent.futures, json, os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))


def ask(where, model, text):
    """The pages one fresh session opened, in order; None when it did not run."""
    env = {k: v for k, v in os.environ.items() if k not in ("CLAUDECODE", "CLAUDE_CODE_ENTRYPOINT")}
    run = subprocess.run([os.environ.get("CLAUDE_BIN", "claude"), "-p", text, "--model", model, "--tools", "Skill,Read,Grep,Glob", "--max-turns", "3",
                          "--strict-mcp-config", "--output-format", "stream-json", "--verbose"],
                         cwd=where, env=env, stdin=subprocess.DEVNULL, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=300)
    opened, spoke = [], False
    for line in run.stdout.splitlines():
        try:
            row = json.loads(line)
        except ValueError:
            continue
        for part in (row.get("message") or {}).get("content") or [] if row.get("type") == "assistant" else []:
            spoke = True
            if part.get("type") == "tool_use" and part.get("name") == "Skill":
                opened.append(str(part["input"].get("skill") or "").split(":")[-1])
    return opened if spoke else None


def main(argv):
    flags = dict(a[2:].split("=", 1) for a in argv if a.startswith("--") and "=" in a)
    where = [a for a in argv if not a.startswith("--")]
    if len(where) != 1 or not os.path.isdir(where[0]) or not flags.get("model"):
        print(__doc__, file=sys.stderr)
        return 2
    with open(os.path.join(HERE, "asks.tsv"), encoding="utf-8") as lines:
        rows = [line.rstrip("\n").split("\t") for line in lines if line.strip() and not line.startswith("#")]
    rows = [(text, set(fit.split())) for text, fit in rows if flags.get("only", "") in text]
    runs = int(flags.get("runs", 1))
    with concurrent.futures.ThreadPoolExecutor(int(flags.get("side", 6))) as pool:
        done = list(pool.map(lambda job: (job, ask(where[0], flags["model"], job[0])), [r for r in rows for _ in range(runs)]))
    held = {True: [0, 0], False: [0, 0]}        # should open · should not
    for text, fit in rows:
        mine = [opened for (said, _), opened in done if said == text]
        ran = [o for o in mine if o is not None]
        good = sum(not o if fit == {"none"} else bool(set(o) & fit) for o in ran)
        held[fit != {"none"}][0] += good
        held[fit != {"none"}][1] += len(ran)
        print(f"{'ok  ' if good == len(ran) and ran else 'MISS'} {good}/{len(ran)}{' (%d did not run)' % (len(mine) - len(ran)) if len(mine) > len(ran) else ''}  "
              f"{text}  → {' | '.join(', '.join(o) or '-' for o in ran)}")
    print(f"opened the right page: {held[True][0]} of {held[True][1]} · stayed out: {held[False][0]} of {held[False][1]}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
