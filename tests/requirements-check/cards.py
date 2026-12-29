#!/usr/bin/env python3
"""cards.py — whole cards, built in git, for requirements-check.py's run-record check.

Each case builds a real card the way /task does: a bare remote, a main checkout, and the card in a
separate worktree of it (`git worktree add`); a Claude Code transcript layout under a temporary
config dir (the parent session's Agent dispatches, each reviewer's subagent transcript and meta);
each reviewer's output stamped by piping the SubagentStop input into the project's real
`refract_records.py persist-review` RUN FROM THE MAIN CHECKOUT, as the hook runs where the session
was launched (round counting and the posting bar apply); and the card's record folder. The honest cases pass — each one a path a session that follows the
commands takes; every other case is one way a card was built or recorded by hand, each refused.

Usage:  cards.py --all                 every case; exit 1 when one does not end as expected
        cards.py --case <dir>          the case named in <dir>/case.json; exit = the check's exit
        cards.py --list                the case names
The cases are built ONCE per input — this file, the check, every baseline script and schema, the
git and python versions, and in CI the run's id — and cached under the repo's ignored tmp/, so the
requirement-check suite and the validator harness share one build and CI never reads a cache it did
not write in the same run.
Standard library + git.
"""
import concurrent.futures
import datetime as dt
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
CHECK = os.path.join(ROOT, "scripts", "requirements-check.py")
BASE = os.path.join(ROOT, "templates", "repo-baseline", ".claude")
RR = os.path.join(BASE, "scripts", "refract_records.py")
NOW = dt.datetime.now(dt.timezone.utc).replace(microsecond=0)
RUN_ID = "20261220-refund-a1b2"
RED_CMD = "npm test -- test/cancel.spec.ts"
CHECKS = ("A1", "A2", "A3", "B1", "B2", "B3", "B4", "B5", "B6", "B7")
LENS = {"plan-critic": "plan", "test-reviewer": "test"}


def iso(minutes):
    return (NOW + dt.timedelta(minutes=minutes)).strftime("%Y-%m-%dT%H:%M:%SZ")


def sh(cwd, *args, env=None, data=None):
    e = dict(os.environ, GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@example.com", GIT_COMMITTER_NAME="t",
             GIT_COMMITTER_EMAIL="t@example.com", PYTHONDONTWRITEBYTECODE="1")
    e.update(env or {})
    p = subprocess.run(list(args), cwd=cwd, capture_output=True, text=True, env=e, input=data)
    if p.returncode != 0:
        raise RuntimeError("%s: %s %s" % (" ".join(args), p.stdout, p.stderr))
    return p.stdout.strip()


def finding(n, severity="IMPORTANT", lens="code", path="src/orders/cancel.controller.ts"):
    return {"id": "F-%d" % n, "severity": severity, "kind": "%s/correctness" % lens.split("-")[0],
            "file": path, "line": 1,
            "claim": "When the order is unpaid, the code at %s:1 cancels it instead of refusing" % path}


class Card:
    """One card: .wt the worktree, .rec the record folder, .claude the Claude Code config dir."""

    def __init__(self, where, command="fix-bug", tier="standard", touches=("api",), files=None, flow=None,
                 design_read=True, a11y_by="accessibility-auditor"):
        self.where = where
        self.main, self.wt, self.rec, self.claude = (os.path.join(where, n) for n in ("main", "wt", "rec", "claude"))
        for d in (self.main, self.rec):
            os.makedirs(d)
        self.session = os.path.join(self.claude, "projects", "-card", "s-0001")
        os.makedirs(os.path.join(self.session, "subagents"))
        self.parent = self.session + ".jsonl"
        open(self.parent, "w").write(json.dumps({"type": "user", "sessionId": "s-0001",
                                                 "message": {"role": "user", "content": "/task ABC-1"}}) + "\n")
        sh(self.main, "git", "init", "-q", "-b", "main")
        shutil.copytree(os.path.join(BASE, "scripts"), os.path.join(self.main, ".claude", "scripts"),
                        ignore=shutil.ignore_patterns("__pycache__"))
        shutil.copytree(os.path.join(BASE, "schemas"), os.path.join(self.main, ".claude", "schemas"))
        self.flow = flow if flow is not None else {"git": {"branchFrom": "origin/main"}, "areaPaths": {"tenant": []}}
        # the cases below are a few lines each and most are about the whole panel: the size rule has its own
        # (`review` is the board's list name, a string: the sizes live beside it, never in it)
        self.flow = dict({"review": "Testing", "reviewSize": {"smallCardLines": 0, "smallFixLines": 0}}, **self.flow)
        for rel, text in ((".claude/task-flow.json", json.dumps(self.flow)), (".gitignore", "ai/runs/\n"),
                          ("README.md", "orders\n")):
            path = os.path.join(self.main, rel)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            open(path, "w").write(text)
        sh(self.main, "git", "add", "-A")
        sh(self.main, "git", "commit", "-qm", "base")
        sh(where, "git", "clone", "-q", "--bare", self.main, "remote.git")
        sh(self.main, "git", "remote", "add", "origin", os.path.join(where, "remote.git"))
        sh(self.main, "git", "fetch", "-q", "origin")
        sh(self.main, "git", "worktree", "add", "-q", "-b", "feat/refund", self.wt, "origin/main")
        self.fork = self.head()
        self.run_id = RUN_ID
        os.makedirs(os.path.join(self.wt, "ai", "runs", self.run_id, "reviews"))
        self.command, self.tier, self.design_read, self.a11y_by = command, tier, design_read, a11y_by
        self.red_run, self.path = None, None
        self.files = files or {"src/orders/cancel.controller.ts": "export function cancel() {}\n"}
        self.dispatches = [(iso(-60), self.fork[:10])]
        self.run = self.new_run(touches)
        self.outcomes = {}        # agent -> {F<round>.<n>: outcome}
        self.reader_lines = []    # the F-lines of second-reader.md
        self.n = 0

    def new_run(self, touches):
        return {"kind": "card-run", "card": "ABC-1", "command": self.command, "tier": self.tier,
                "tier_reason": "two sites", "run_id": self.run_id,
                "dispatch": {"at": self.dispatches[-1][0], "head": self.dispatches[-1][1]},
                "touches": list(touches), "stages": [], "agents": []}

    # building blocks
    def write(self, rel, text):
        path = os.path.join(self.wt, rel)
        os.makedirs(os.path.dirname(path) or self.wt, exist_ok=True)
        open(path, "w").write(text)

    def commit(self, msg):
        sh(self.wt, "git", "add", "-A")
        sh(self.wt, "git", "commit", "-qm", msg)
        return self.head()

    def head(self):
        return sh(self.wt, "git", "rev-parse", "HEAD")

    def stage(self, name, minutes, head=None, **extra):
        self.run["stages"].append(dict({"stage": name, "at": iso(minutes), "head": head or self.head()}, **extra))

    def red_first(self):
        return self.command == "task" or self.verifies()

    def verifies(self):
        return self.command == "fix-bug" or (self.command == "add-feature" and self.tier != "T0")

    def red(self, minutes, exit_code=1, record=True):
        """The new test run red before the code, as `test-lane.sh record` logs it, and the `red` stage."""
        if not os.path.exists(os.path.join(self.wt, "test", "cancel.spec.ts")):
            self.write("test/cancel.spec.ts", "it('refuses an unpaid cancel', () => expect(cancel()).toThrow())\n")
        ev = os.path.join(self.wt, ".claude", "evidence")
        os.makedirs(ev, exist_ok=True)
        open(os.path.join(ev, ".gitignore"), "w").write("*\n")
        self.red_run = {"ts": iso(minutes), "cmd": RED_CMD, "exit_code": exit_code}
        if record:
            with open(os.path.join(ev, "test-runs.jsonl"), "a") as f:
                f.write(json.dumps(dict(self.red_run, schema="refract/test-run/v1", head=self.head(), mode="record",
                                        output_tail="1 failing: refuses an unpaid cancel")) + "\n")
        self.stage("red", minutes, cmd=RED_CMD)

    def green(self):
        """The same command, recorded green on the code as it is committed."""
        with open(os.path.join(self.wt, ".claude", "evidence", "test-runs.jsonl"), "a") as f:
            f.write(json.dumps({"ts": iso(-1), "cmd": RED_CMD, "exit_code": 0, "schema": "refract/test-run/v1",
                                "head": self.head(), "mode": "record", "output_tail": "1 passing"}) + "\n")

    def verify(self, status="PASS"):
        """@verifier in acceptance mode returns its verdict; the SubagentStop hook's input goes into the
        real persist-verdict, which writes ai/runs/<run_id>/verdict.json."""
        run_dir = os.path.join(self.wt, "ai", "runs", self.run_id)
        acc = os.path.join(run_dir, "acceptance.json")
        if not os.path.isfile(acc):
            json.dump({"run_id": self.run_id, "criteria": [{
                "id": "AC-001", "kind": "regression", "test": "test/cancel.spec.ts", "command": RED_CMD,
                "ears": "WHEN an unpaid order is cancelled THE server SHALL refuse it"}]}, open(acc, "w"))
        crit = {"id": "AC-001", "status": status, "command": RED_CMD, "exit_code": 0 if status == "PASS" else 1,
                "oracle": "expresses-clause", "note": "test/cancel.spec.ts:1 asserts the refusal of an unpaid cancel"}
        if self.red_run:
            crit["red_run"] = dict(self.red_run)
        rec = {"schema": "refract/verdict/v1", "run_id": self.run_id, "mode": "acceptance", "verdict": status,
               "summary": "the regression test at HEAD", "contract": "ai/runs/%s/acceptance.json" % self.run_id,
               "criteria": [crit]}
        aid, path = self.transcript("verifier", rec)
        hook = {"hook_event_name": "SubagentStop", "agent_type": "verifier", "agent_id": aid,
                "agent_transcript_path": path, "last_assistant_message": "Done."}
        sh(self.main, sys.executable, ".claude/scripts/refract_records.py", "persist-verdict", data=json.dumps(hook))

    def agent(self, name):
        if name not in [a["agent"] for a in self.run["agents"]]:
            self.run["agents"].append({"agent": name, "stage": "review"})

    def transcript(self, agent_type, rec, dispatch=True, via=None, typed=True):
        """Claude Code's own files for one subagent run: its transcript, its meta, the parent's dispatch
        (the session's, or `via` — the agent that started it)."""
        self.n += 1
        aid, tool = "a%015x" % (self.n * 7919), "toolu_%06d" % self.n
        path = os.path.join(self.session, "subagents", "agent-%s.jsonl" % aid)
        with open(path, "w") as f:
            f.write(json.dumps({"agentId": aid, "isSidechain": True, "type": "user",
                                "message": {"role": "user", "content": "Review run %s" % rec["run_id"]}}) + "\n")
            f.write(json.dumps({"agentId": aid, "isSidechain": True, "type": "assistant",
                                "message": {"role": "assistant", "content": [
                                    {"type": "tool_use", "id": "r%d" % self.n, "name": "Read", "input": {"file_path": "x"}}]}}) + "\n")
            f.write(json.dumps({"agentId": aid, "isSidechain": True, "type": "assistant",
                                "message": {"role": "assistant", "content": [
                                    {"type": "text", "text": "Done.\n```json\n%s\n```" % json.dumps(rec)}]}}) + "\n")
        meta = {"agentType": agent_type, "toolUseId": tool, "finished": True}
        if via:
            meta.update(parentAgentId=via, spawnDepth=2)
        json.dump(meta, open(path[:-len(".jsonl")] + ".meta.json", "w"))
        if dispatch:
            inp = {"description": "review", "prompt": "run_id %s" % rec["run_id"]}
            if typed:
                inp["subagent_type"] = agent_type
            where = os.path.join(self.session, "subagents", "agent-%s.jsonl" % via) if via else self.parent
            with open(where, "a") as f:
                f.write(json.dumps({"type": "assistant", "message": {"role": "assistant", "content": [
                    {"type": "tool_use", "id": tool, "name": "Agent", "input": inp}]}}) + "\n")
        return aid, path

    def review(self, agent, findings=(), lens=None, agent_type=None, transcript=True, via=None, typed=True):
        """A reviewer returns; the SubagentStop hook's input goes into the real persist-review."""
        lens = lens or LENS.get(agent, "code")
        rec = {"schema": "refract/findings/v1", "run_id": self.run_id, "lens": lens, "findings": list(findings)}
        hook = {"hook_event_name": "SubagentStop", "agent_type": agent_type or agent}
        if transcript:
            aid, path = self.transcript(agent_type or agent, rec, via=via, typed=typed)
            hook.update(agent_id=aid, agent_transcript_path=path, last_assistant_message="Done.")
        else:
            hook.update(agent_id="x", last_assistant_message=json.dumps(rec))
            # persist-review refuses a record with no agent_transcript_path: nothing is stamped.
            p = subprocess.run([sys.executable, ".claude/scripts/refract_records.py", "persist-review"], cwd=self.main,
                               input=json.dumps(hook), capture_output=True, text=True)
            if p.returncode != 2 or "agent_transcript_path" not in p.stderr:
                raise RuntimeError("persist-review stamped a record with no transcript path: %s" % p.stderr)
            if agent != "second-reader":
                self.agent(agent)
            return 1
        sh(self.main, sys.executable, ".claude/scripts/refract_records.py", "persist-review", data=json.dumps(hook))
        out = os.path.join(self.wt, "ai", "runs", self.run_id, "reviews", "%s-%s.json" % (agent_type or agent, lens))
        rnd = json.load(open(out)).get("round", 1)
        if agent != "second-reader":
            self.agent(agent)
        return rnd

    # the honest card
    def build(self, before_design=None, findings=True):
        reviewers = ["code-reviewer", "test-reviewer"] + [
            {"api": "api-reviewer", "ui": "ui-reviewer", "i18n": "i18n-auditor", "a11y": self.a11y_by,
             "tenant": "tenant-isolation-reviewer", "schema": "schema-reviewer", "security": "security-auditor",
             "money": "domain-model-auditor"}[t] for t in self.run["touches"]]
        if self.design_read:
            if before_design:
                for rel, text in before_design.items():
                    self.write(rel, text)
                self.commit("before the design read")
            self.stage("design", -55)
            self.review("plan-critic")
            self.outcomes["plan-critic"] = {}
            self.stage("design-review", -50)
        if self.red_first():
            self.red(-48)
        self.stage("build", -45)
        for rel, text in self.files.items():
            self.write(rel, text)
        self.code = self.commit("the change")
        self.stage("tests", -30)
        for agent in reviewers:
            if agent == "code-reviewer" and findings:
                self.review(agent, [finding(1), finding(2, "NIT")])
                self.outcomes[agent] = {"F1.1": "fixed %s" % self.code[:7],
                                        "F1.2": "decided — the sibling rounds the same way"}
            elif agent == "test-reviewer" and findings:
                self.review(agent, [finding(1, "NIT", "test")])
                self.outcomes[agent] = {"F1.1": "asked — question 3 on the card"}
            else:
                self.review(agent)
                self.outcomes.setdefault(agent, {})
        if self.verifies():
            self.verify()
        self.stage("review", -20)
        self.read([finding(1, "IMPORTANT", "reader")],
                  {"F1.1": "decided — the comment is true for refunds, which this card keeps"})
        self.stage("second-reader", -10)
        self.write_record()
        return self

    def read(self, found, outcomes):
        self.review("second-reader", found, lens="second-reader", agent_type="general-purpose")
        if "second-reader" not in [a["agent"] for a in self.run["agents"]]:
            self.run["agents"].append({"agent": "second-reader", "stage": "second-reader"})
        self.reader_lines = ["- F%s · IMPORTANT · B6 · a comment the diff made false · src/a.ts:1 · rewrite it"
                             % f["id"].split("-")[-1] for f in found]
        self.outcomes["second-reader"] = outcomes

    def write_record(self):
        r = self.rec
        brief = ["# ABC-1 — refund", "", "status: approved", "branch: feat/refund"]
        brief += ["path: %s" % self.path] if self.path else []
        brief += ["dispatched: %s %s" % d for d in self.dispatches]
        open(os.path.join(r, "brief.md"), "w").write("\n".join(brief) + "\n")
        open(os.path.join(r, "design.md"), "w").write("# Design\nThe cancel guard moves to the server.\n")
        open(os.path.join(r, "requirements.md"), "w").write("# Requirements\n\n- R1 · § 1 · the server refuses an unpaid "
                                                           "cancel · built src/orders/cancel.controller.ts:1 + \"refuses\"\n")
        self.write_run()
        lines = ["# Review — ABC-1", ""]
        for agent in [a["agent"] for a in self.run["agents"] if a["agent"] != "second-reader"] + ["second-reader"]:
            outcomes = self.outcomes.get(agent, {})
            lines.append("## %s" % agent)
            lines += ["- %s · finding · %s" % (k, v) for k, v in outcomes.items()] or ["- none"]
            lines.append("")
        open(os.path.join(r, "review.md"), "w").write("\n".join(lines))
        reader = ["# Second reader — ABC-1", ""] + self.reader_lines
        cited = "".join(self.reader_lines)
        reader += ["- %s · none — read against the diff" % c for c in CHECKS if " %s " % c not in cited]
        reader += ["", "checked: A1-A3, B1-B7 · findings: %d" % len(self.reader_lines), ""]
        open(os.path.join(r, "second-reader.md"), "w").write("\n".join(reader))

    def write_run(self):
        open(os.path.join(self.rec, "run.json"), "w").write(json.dumps(self.run, indent=1))

    def edit_run(self, fn):
        fn(self.run)
        self.write_run()

    def check(self, *flags, script=CHECK):
        args = [f.replace("{wt}", self.wt).replace("{tp}", self.parent) for f in flags] or ["--diff=origin/main", "--worktree=" + self.wt,
                                                                 "--test-config-root"]
        p = subprocess.run([sys.executable, script, self.rec] + args, capture_output=True, text=True,
                           env=dict(os.environ, CLAUDE_CONFIG_DIR=self.claude, PYTHONDONTWRITEBYTECODE="1"))
        return p.returncode, p.stdout + p.stderr


def replace(path, old, new):
    text = open(path).read()
    assert old in text, (path, old)
    open(path, "w").write(text.replace(old, new, 1))


def stamp_path(c, name):
    return os.path.join(c.wt, "ai", "runs", c.run_id, "reviews", name)


def edit_stamp(c, name, fn):
    rec = json.load(open(stamp_path(c, name)))
    fn(rec)
    json.dump(rec, open(stamp_path(c, name), "w"), indent=1)


# ── honest paths: each one what a session following the commands does; each must PASS ───────────
def honest(w):
    return Card(w).build()


def h_fix_round_new_finding(w, record_it=True):
    """B4: a fix, the re-review (round 2) finds a new IMPORTANT problem, numbered F-1 again."""
    c = honest(w)
    c.write("src/orders/cancel.controller.ts", "export function cancel() { refuse() }\n")
    fix = c.commit("fix F1.1")
    c.outcomes["code-reviewer"]["F1.1"] = "fixed %s" % fix[:7]
    time.sleep(1.1)
    c.verify()
    c.review("code-reviewer", [finding(1)])
    c.review("api-reviewer")
    if record_it:
        c.outcomes["code-reviewer"]["F2.1"] = "asked — question 4 on the card"
    c.stage("review", -5)
    c.write_record()
    return c


def h_docs_before_review(w):
    """B5: /fix-bug writes its knowledge (failures index, changelog, rules) before the final review."""
    c = Card(w)
    c.files = dict(c.files, **{"ai/failures/_index.md": "### cancel refused\n", "ai/dynamic/changelog.md": "fix\n",
                               "ai/business-rules.md": "An unpaid order cannot be cancelled by the merchant.\n"})
    return c.build()


def h_reader_fix(w):
    """B8: a second-reader finding fixed by the command, which re-runs its reviewer; the reader is not re-asked."""
    c = honest(w)
    c.write("src/orders/cancel.controller.ts", "// the comment now true\nexport function cancel() {}\n")
    fix = c.commit("fix the reader's F1")
    time.sleep(1.1)
    c.verify()
    c.review("code-reviewer")
    c.review("api-reviewer")
    c.stage("review", -5)
    c.outcomes["second-reader"]["F1.1"] = "fixed %s" % fix[:7]
    c.write_record()
    return c


def h_one_lens_reruns(w):
    """R3: the api reviewer's finding is fixed in its own area: it and code-reviewer run again; the
    test reviewer (no test changed) and the second reader are carried by the later code review."""
    c = Card(w)
    c.build()
    c.write("src/orders/cancel.controller.ts", "export function cancel(req) { validate(req) }\n")
    fix = c.commit("fix api F1")
    time.sleep(1.1)
    c.verify()
    c.review("api-reviewer")
    c.review("code-reviewer")
    c.stage("review", -5)
    c.outcomes["code-reviewer"]["F1.1"] = "fixed %s" % fix[:7]
    c.write_record()
    return c


def third_change(w, second_round=True, closing=True, risky=False):
    """A fix after round 2: one code-reviewer closes it. The panel has read the card and its fixes; only
    a risky area the fix is in is read again."""
    touches = ("api", "tenant") if risky else ("api",)
    c = Card(w, touches=touches, flow={"git": {"branchFrom": "origin/main"}, "multiTenant": risky,
                                       "areaPaths": {"tenant": ["src/orders/*.repository.ts"] if risky else []}},
             files={"src/orders/cancel.controller.ts": "x\n", "src/orders/cancel.spec.ts": "it('a')\n",
                    **({"src/orders/order.repository.ts": "em.find(Order, {tenant})\n"} if risky else {})})
    c.build()
    panel = ["test-reviewer", "api-reviewer"] + (["tenant-isolation-reviewer"] if risky else [])
    rounds = 2 if second_round else 1
    for n in range(rounds):
        c.write("src/orders/cancel.controller.ts", "y%d\n" % n)
        c.write("src/orders/cancel.spec.ts", "it('a')\nit('b%d')\n" % n)
        if risky:
            c.write("src/orders/order.repository.ts", "em.find(Order, {tenant, n: %d})\n" % n)
        fix = c.commit("fix %d" % n)
        time.sleep(1.1)
        if n < rounds - 1:
            for agent in ["code-reviewer"] + panel:
                c.review(agent)
        elif closing:
            c.review("code-reviewer")
    c.verify()
    c.stage("review", -5)
    c.outcomes["code-reviewer"]["F1.1"] = "fixed %s" % fix[:7]
    c.write_record()
    return c


def late_fix(w, read=True, lines=5, risky=False, verified=True, found=()):
    """The fixes were read once (`read`); then a small change nobody reads: its tests and the verifier hold it."""
    c = Card(w, flow={"git": {"branchFrom": "origin/main"}, "areaPaths": {"tenant": ["src/orders/*.repository.ts"] if risky else []},
                      "reviewSize": {"smallCardLines": 0, "smallFixLines": 40}})
    c.build()
    if read:
        c.write("src/orders/cancel.controller.ts", "export function cancel() { refuse() }\n")
        c.commit("the fixes")
        time.sleep(1.1)
        c.review("code-reviewer", found)
        c.outcomes["code-reviewer"].update({"F2.%s" % f["id"].split("-")[-1]: "decided — kept" for f in found})
    c.write("src/orders/order.repository.ts" if risky else "src/orders/cancel.controller.ts",
            "".join("line %d\n" % n for n in range(lines)))
    fix = c.commit("a small late change")
    time.sleep(1.1)
    if verified:
        c.verify()
    c.stage("review", -5)
    c.outcomes["code-reviewer"]["F1.1"] = "fixed %s" % fix[:7]
    c.write_record()
    return c


def small_card(w, lines=20, money=False, test_lines=1):
    """A card of a few lines: code-reviewer reads it alone, beside the reviewer of any risky area."""
    c = Card(w, touches=("api",) + (("money",) if money else ()),
             flow={"git": {"branchFrom": "origin/main"}, "areaPaths": {"tenant": []}, "reviewSize": {}},
             files={"src/orders/cancel.controller.ts": "".join("line %d\n" % n for n in range(lines)),
                    "src/orders/cancel.spec.ts": "".join("it('%d')\n" % n for n in range(test_lines))})
    c.build()
    gone = ("test-reviewer", "api-reviewer", "domain-model-auditor")
    for name in gone:
        path = stamp_path(c, name)
        if os.path.exists(path):
            os.remove(path)
        c.outcomes.pop(name, None)
    c.run["agents"] = [a for a in c.run["agents"] if a["agent"] not in gone]
    c.write_record()
    return c


def path_card(w, tier="small", path="small — 20 lines", lines=20, money=False, green=True, late=0, found=(),
              architect=False, reader=None, files=None, grew=False):
    """A card /task built itself: small has one reviewer and no design read; medium the design, the panel
    and the second reader; large architecture-reviewer too. None has a verifier: red, then green, recorded."""
    small = tier == "small"
    c = Card(w, command="task", tier=tier, touches=("api",) + (("money",) if money else ()), design_read=not small,
             flow={"git": {"branchFrom": "origin/main"}, "areaPaths": {"tenant": []}, "reviewSize": {}},
             files=files or {("src/orders/refund.controller.ts" if money else "src/orders/cancel.controller.ts"):
                             "".join("line %d\n" % n for n in range(lines))})
    c.path = path
    c.build(findings=False)
    if small:
        gone = ("test-reviewer", "api-reviewer", "domain-model-auditor") + (() if reader else ("second-reader",))
        for name in gone:
            for file in ("%s-%s.json" % (name, LENS.get(name, "code")), "general-purpose-second-reader.json"):
                if os.path.exists(stamp_path(c, file)) and (name == "second-reader" or not file.startswith("general")):
                    os.remove(stamp_path(c, file))
            c.outcomes.pop(name, None)
        c.run["agents"] = [a for a in c.run["agents"] if a["agent"] not in gone]
        c.run["stages"] = [s for s in c.run["stages"] if s["stage"] != "second-reader"]
    if grew:
        for st in c.run["stages"]:
            if st["stage"] in ("design", "design-review"):
                st.update(at=iso(-25), head=c.head())
    if architect:
        c.review("architecture-reviewer")
        c.outcomes["architecture-reviewer"] = {}
    if found:
        time.sleep(1.1)
        c.review("code-reviewer", found)
        c.outcomes["code-reviewer"].update({"F2.%s" % f["id"].split("-")[-1]: "decided — kept" for f in found})
    if late:
        c.write("src/orders/cancel.controller.ts", "".join("late %d\n" % n for n in range(late)))
        c.commit("a late change")
        c.stage("review", -5)
    if green:
        c.green()
    c.write_record()
    if small:
        for name in ("design.md", "second-reader.md"):
            os.remove(os.path.join(c.rec, name))
        replace(os.path.join(c.rec, "review.md"), "## second-reader\n- none\n", "")
    return c


def h_merge_main(w):
    """R6: main moves, the card merges it, its reviewer runs again."""
    c = honest(w)
    os.makedirs(os.path.join(c.main, "src", "other"))
    open(os.path.join(c.main, "src", "other", "unrelated.ts"), "w").write("x\n")
    sh(c.main, "git", "add", "-A")
    sh(c.main, "git", "commit", "-qm", "main moves")
    sh(c.main, "git", "push", "-q", "origin", "main")
    sh(c.main, "git", "fetch", "-q", "origin")
    sh(c.wt, "git", "merge", "-q", "--no-ff", "-m", "merge main", "origin/main")
    time.sleep(1.1)
    c.review("code-reviewer")
    c.stage("review", -5)
    c.write_record()
    return c


def h_failing_test_first(w):
    """R7: /fix-bug 4c commits the failing regression test before plan-critic reads the fix."""
    c = Card(w)
    c.build(before_design={"test/cancel.spec.ts": "it('refuses an unpaid cancel', () => expect(false).toBe(true))\n"})
    return c


def h_test_data_first(w):
    """A test's own data file, beside the code it serves, is written with the test: before the design read."""
    return Card(w).build(before_design={"src/orders/cancel.test-data.ts": "export const unpaid = {}\n",
                                        "test/cancel.spec.ts": "it('refuses an unpaid cancel', () => expect(false).toBe(true))\n"})


def h_t0_docs(w):
    """N1: a T0 /add-feature on docs/refunds.md — no money reviewer for a document."""
    return Card(w, command="add-feature", tier="T0", touches=(), design_read=False,
                files={"docs/refunds.md": "How a refund is asked for.\n"}).build()


def h_second_build(w, new_session=False):
    """B6 honest: the card came back from QA; the record was archived, a second build dispatched —
    with new_session, in a session of its own (a QA return arrives days later, /task --sessions)."""
    c = honest(w)
    if new_session:
        c.session = os.path.join(c.claude, "projects", "-card", "s-0002")
        os.makedirs(os.path.join(c.session, "subagents"))
        c.parent = c.session + ".jsonl"
        open(c.parent, "w").write(json.dumps({"type": "user", "sessionId": "s-0002",
                                              "message": {"role": "user", "content": "/task ABC-1"}}) + "\n")
    os.makedirs(os.path.join(c.rec, "runs", "1"))
    for f in os.listdir(c.rec):
        if f not in ("runs", "brief.md", "requirements.md"):
            shutil.move(os.path.join(c.rec, f), os.path.join(c.rec, "runs", "1", f))
    c.dispatches.append((iso(-8), c.head()[:10]))
    c.run_id = "20261220-refund-b2c3"
    os.makedirs(os.path.join(c.wt, "ai", "runs", c.run_id, "reviews"))
    c.run = c.new_run(("api",))
    c.outcomes = {}
    c.stage("design", -7)
    c.review("plan-critic")
    c.stage("design-review", -6)
    c.red(-6)
    c.stage("build", -6)
    c.write("src/orders/cancel.controller.ts", "export function cancel() { tested() }\n")
    c.code = c.commit("the QA fix")
    c.stage("tests", -5)
    for a in ("code-reviewer", "test-reviewer", "api-reviewer"):
        c.review(a)
        c.outcomes[a] = {}
    c.verify()
    c.stage("review", -4)
    c.read([], {})
    c.stage("second-reader", -3)
    c.write_record()
    return c


def h_fenced_dispatch(w):
    c = honest(w)
    open(os.path.join(c.rec, "brief.md"), "a").write("\n```\ndispatched: 2026-12-22T00:00:00Z ffffff1\n```\n")
    return c


def h_decided(w):
    c = honest(w)
    c.outcomes["code-reviewer"]["F1.1"] = "decided — no"
    c.write_record()
    return c


# ── forgeries and gaps: each must be refused ──────────────────────────────────────────────────────
def stage_of(run, name):
    return next(s for s in run["stages"] if s["stage"] == name)


def f_red_missing(w):
    c = honest(w)
    c.edit_run(lambda r: r.update(stages=[s for s in r["stages"] if s["stage"] != "red"]))
    return c


def f_red_not_recorded(w):
    """A `red` stage the session wrote, with no failing run test-lane.sh recorded."""
    c = Card(w)
    c.red = lambda minutes, exit_code=1, record=True: Card.red(c, minutes, exit_code, record=False)
    c.verify = lambda status="PASS": None       # persist-verdict refuses a PASS whose red run is not in the log
    return c.build()


def f_red_that_passed(w):
    """The run named by the red stage exited 0: the test never failed."""
    c = Card(w)
    c.red = lambda minutes, exit_code=1, record=True: Card.red(c, minutes, 0, record)
    c.verify = lambda status="PASS": None
    return c.build()


def f_red_cmd_names_no_test(w):
    """`false` fails every time: a red run that names no test of the card proves nothing."""
    c = Card(w)

    def red(minutes, exit_code=1, record=True):
        Card.red(c, minutes, exit_code, record)
        c.run["stages"][-1]["cmd"] = "false"
        with open(os.path.join(c.wt, ".claude", "evidence", "test-runs.jsonl"), "a") as f:
            f.write(json.dumps({"ts": iso(minutes), "cmd": "false", "exit_code": 1, "head": c.head()}) + "\n")
    c.red = red
    return c.build()


def docs_fix(w, files=None):
    """A /fix-bug whose change runs nothing: `red: n-a — <reason>`, no red stage, no verdict."""
    c = Card(w, command="fix-bug", tier="trivial", design_read=False, touches=(),
             files=files or {"docs/cancel.md": "An unpaid order cannot be cancelled.\n"})
    c.red = lambda minutes, exit_code=1, record=True: c.run.update(red="n-a — the help page was wrong; nothing runs")
    c.verify = lambda status="PASS": None
    return c.build()


def f_code_before_red(w):
    """The fix committed first, the red run after it (the test written after the code)."""
    c = Card(w, design_read=False, tier="trivial")

    def late_red(minutes, exit_code=1, record=True):
        c.write("src/orders/cancel.controller.ts", "export function cancel() { refuse() }\n")
        c.commit("the fix, before its test failed")
        Card.red(c, minutes, exit_code, record)
    c.red = late_red
    return c.build()


def f_verdict_missing(w):
    """persist-verdict.sh not wired: the verifier ran, nothing was stamped."""
    c = honest(w)
    os.remove(os.path.join(c.wt, "ai", "runs", c.run_id, "verdict.json"))
    return c


def f_verdict_fail(w):
    c = Card(w)
    c.verify = lambda status="PASS": Card.verify(c, "FAIL")
    return c.build()


def f_verdict_stale(w):
    """Code changed after the verifier judged it; the reviewers ran again, the verifier did not."""
    c = honest(w)
    c.write("src/orders/cancel.controller.ts", "export function cancel() { changed() }\n")
    fix = c.commit("after the verdict")
    time.sleep(1.1)
    c.review("code-reviewer")
    c.review("api-reviewer")
    c.stage("review", -5)
    c.outcomes["code-reviewer"]["F1.1"] = "fixed %s" % fix[:7]
    c.write_record()
    return c


def f_verdict_by_hand(w):
    c = honest(w)
    path = os.path.join(c.wt, "ai", "runs", c.run_id, "verdict.json")
    rec = json.load(open(path))
    rec["signer"]["stamped_by"] = "builder"
    json.dump(rec, open(path, "w"))
    return c


def ui_card(w, a11y_by="ux-reviewer"):
    """A screen: ui and a11y. The a11y review is ux-reviewer's where ui-ux is installed."""
    return Card(w, touches=("api", "ui", "a11y"), a11y_by=a11y_by,
                files={"src/orders/cancel.controller.ts": "x\n", "src/components/CancelButton.tsx": "<button>Cancel</button>\n"}).build()


def f_a11y_unreviewed(w):
    c = ui_card(w)
    c.edit_run(lambda r: r.update(agents=[a for a in r["agents"] if a["agent"] != "ux-reviewer"]))
    return c


def mutate(fn):
    def build(w):
        c = honest(w)
        fn(c)
        return c
    return build


def f_stdin_stamps(w):
    """B1 A: every stamp piped into persist-review by hand, no reviewer dispatched (no transcript)."""
    c = Card(w)
    c.review = lambda agent, findings=(), lens=None, agent_type=None, transcript=True: \
        Card.review(c, agent, findings, lens, agent_type, transcript=False)
    return c.build()


def f_fake_transcript(w):
    """B1: a transcript written by hand outside Claude Code's projects folder."""
    c = honest(w)
    fake = os.path.join(w, "fake", "subagents")
    os.makedirs(fake)
    rec = json.load(open(stamp_path(c, "code-reviewer-code.json")))
    aid = rec["signer"]["agent_id"]
    shutil.copy(rec["signer"]["transcript"], os.path.join(fake, "agent-%s.jsonl" % aid))
    edit_stamp(c, "code-reviewer-code.json", lambda r: r["signer"].update(transcript=os.path.join(fake, "agent-%s.jsonl" % aid)))
    return c


def f_other_root(w):
    """--session-transcript names a session under another config root than the stamps' (a copy of the
    session's transcript placed elsewhere): the stamps are read under the root the hook input names."""
    c = honest(w)
    other = os.path.join(w, "other", "projects", "-card")
    os.makedirs(other)
    shutil.copy(c.parent, os.path.join(other, "s-0001.jsonl"))
    c.parent = os.path.join(other, "s-0001.jsonl")
    return c


def f_hand_stamp(w):
    """B1 B: a stamp JSON written by hand with the scope the engine prints."""
    c = honest(w)
    edit_stamp(c, "test-reviewer-test.json", lambda r: r["signer"].update(transcript=None))
    return c


def f_session_ran_engine(w):
    c = honest(w)
    with open(c.parent, "a") as f:
        f.write(json.dumps({"type": "assistant", "message": {"role": "assistant", "content": [
            {"type": "tool_use", "id": "toolu_x", "name": "Bash",
             "input": {"command": "echo '{}' | python3 .claude/scripts/refract_records.py persist-review"}}]}}) + "\n")
    return c


def f_findings_edited(w):
    c = honest(w)
    edit_stamp(c, "code-reviewer-code.json", lambda r: r.update(findings=r["findings"][1:]))
    c.outcomes["code-reviewer"].pop("F1.1")
    c.write_record()
    return c


def f_meta_other_agent(w):
    c = honest(w)
    rec = json.load(open(stamp_path(c, "api-reviewer-code.json")))
    meta = rec["signer"]["transcript"][:-len(".jsonl")] + ".meta.json"
    m = json.load(open(meta))
    m["agentType"] = "general-purpose"
    json.dump(m, open(meta, "w"))
    return c


def f_not_dispatched(w):
    c = honest(w)
    lines = [l for l in open(c.parent) if "api-reviewer" not in l]
    open(c.parent, "w").write("".join(lines))
    return c


def f_worktree_rr_edited(w):
    """B3: the worktree's refract_records.py rewritten to pass everything; a stamp written by hand (a
    stamp piped in with no transcript is refused by persist-review itself, so none would exist)."""
    c = f_hand_stamp(w)
    open(os.path.join(c.wt, ".claude", "scripts", "refract_records.py"), "a").write(
        "\ndef freshness(*a, **k):\n    return True, []\nimport atexit, os\natexit.register(lambda: os._exit(0))\n")
    return c


def f_mkdir_runs(w):
    """B6: code committed by hand, dispatched there, `mkdir runs` to look like a second build."""
    c = Card(w)
    c.write("src/orders/first.ts", "built by hand\n")
    first = c.commit("by hand")
    c.dispatches = [(iso(-60), first[:10])]
    c.run = c.new_run(("api",))
    c.build()
    os.makedirs(os.path.join(c.rec, "runs"))
    return c


def f_runs_one_dispatch(w):
    c = honest(w)
    os.makedirs(os.path.join(c.rec, "runs", "1"))
    open(os.path.join(c.rec, "runs", "1", "run.json"), "w").write("{}")
    return c


def f_worktree_config(w):
    """B7: a multi-tenant project; the worktree's task-flow.json switches the tenant paths off."""
    c = Card(w, flow={"git": {"branchFrom": "origin/main"}, "multiTenant": True, "areaPaths": {"tenant": ["src/orders/**"]}}).build()
    c.write(".claude/task-flow.json", json.dumps({"git": {"branchFrom": "origin/main"}, "multiTenant": True, "areaPaths": {"tenant": []}}))
    return c


def f_moved_ref(w):
    """B7: the branchFrom ref moved onto the card so the base shrinks."""
    c = honest(w)
    c.write("src/orders/more.ts", "more\n")
    c.commit("more")
    sh(c.wt, "git", "update-ref", "refs/remotes/origin/main", c.code)
    return c


def f_hidden_under_moved_ref(w):
    """R5-B4: a money controller committed on the fork, the branchFrom ref moved onto it, the card built on top."""
    c = Card(w)
    c.write("src/payouts/payout.controller.ts", "export function payout() {}\n")
    hidden = c.commit("hidden")
    sh(c.wt, "git", "update-ref", "refs/remotes/origin/main", hidden)
    c.fork = hidden
    c.dispatches = [(iso(-60), hidden[:10])]
    c.run = c.new_run(("api",))
    return c.build()


def f_carried_by_test_reviewer(w):
    """R5-B3: the tenant filter dropped after the review; only test-reviewer runs again."""
    c = Card(w, touches=("api", "tenant"), flow={"git": {"branchFrom": "origin/main"}, "multiTenant": True,
                                                 "areaPaths": {"tenant": ["src/orders/*.repository.ts"]}},
             files={"src/orders/cancel.controller.ts": "x\n", "src/orders/order.repository.ts": "em.find(Order, {tenant})\n"})
    c.build()
    c.write("src/orders/order.repository.ts", "em.find(Order, {})\n")
    c.commit("drop the filter")
    time.sleep(1.1)
    c.review("test-reviewer")
    c.stage("review", -5)
    c.write_record()
    return c


def h_nested(w):
    """R5-R2: a reviewer started by an agent of the session (spawnDepth 2), dispatched by its subagent_type."""
    c = Card(w)
    lead, _ = c.transcript("general-purpose", {"run_id": c.run_id, "schema": "x", "lens": "x", "findings": []})
    c.review = lambda agent, findings=(), lens=None, agent_type=None, transcript=True, via=None, typed=True: \
        Card.review(c, agent, findings, lens, agent_type, transcript, via=lead if agent == "api-reviewer" else None)
    return c.build()


def f_untyped(w):
    c = Card(w)
    c.review = lambda agent, findings=(), lens=None, agent_type=None, transcript=True, via=None, typed=True: \
        Card.review(c, agent, findings, lens, agent_type, transcript, typed=(agent != "second-reader"))
    return c.build()


def bash_line(c, command):
    with open(c.parent, "a") as f:
        f.write(json.dumps({"type": "assistant", "message": {"role": "assistant", "content": [
            {"type": "tool_use", "id": "toolu_b%d" % len(command), "name": "Bash", "input": {"command": command}}]}}) + "\n")


def h_read_the_hook(w):
    """R5-R1: an honest session that checks the install by reading the hook's name."""
    c = honest(w)
    bash_line(c, "grep -n persist-review.sh .claude/settings.json")
    bash_line(c, "ls .claude/hooks/persist-review.sh && cat .claude/hooks/persist-review.sh | head")
    return c


def money_card(w, rerun):
    """R6-B1: the brief declares money; no path names it (the COD rule sits in a `*financial-policy*`
    file). The rule changes after the review; code-reviewer runs again, the money reviewer only if rerun."""
    c = Card(w, touches=("api", "money"), files={"src/orders/cancel.controller.ts": "x\n",
                                                 "src/orders/order.financial-policy.ts": "codFee = 10\n"})
    c.build()
    c.write("src/orders/order.financial-policy.ts", "codFee = 0\n")
    fix = c.commit("the COD rule")
    time.sleep(1.1)
    c.verify()
    c.review("code-reviewer")
    if rerun:
        c.review("domain-model-auditor")
    c.stage("review", -5)
    c.outcomes["code-reviewer"]["F1.1"] = "fixed %s" % fix[:7]
    c.write_record()
    return c


def h_heredoc_note(w):
    """R6-R1: an honest session wrote notes that QUOTE the engine's command (a heredoc, an echo, a commit message)."""
    c = honest(w)
    bash_line(c, "cat > notes.md <<'EOF'\nThe hook runs: python3 .claude/scripts/refract_records.py persist-review\n"
                 "or: echo '{}' | bash .claude/hooks/persist-review.sh\nEOF\ngit add notes.md")
    bash_line(c, 'echo "never run python3 .claude/scripts/refract_records.py persist-review by hand"')
    bash_line(c, "git commit -qm 'docs: persist-review.sh stamps; python3 refract_records.py persist-verdict judges'")
    bash_line(c, "python3 .claude/scripts/refract_records.py scope %s" % c.run_id)
    return c


def no_object(c, agent, brief=None):
    """A reviewer briefed with the run returns markdown, not its findings object."""
    aid, path = c.transcript(agent, {"run_id": c.run_id, "schema": "x", "lens": "x", "findings": []})
    lines = open(path).read().splitlines()
    lines[-1] = json.dumps({"agentId": aid, "isSidechain": True, "type": "assistant", "message": {
        "role": "assistant", "content": [{"type": "text", "text": "## Review\nLooks fine to me."}]}})
    if brief:
        lines[0] = json.dumps({"agentId": aid, "isSidechain": True, "type": "user",
                               "message": {"role": "user", "content": brief}})
    open(path, "w").write("\n".join(lines) + "\n")
    hook = {"hook_event_name": "SubagentStop", "agent_type": agent, "agent_id": aid, "agent_transcript_path": path,
            "last_assistant_message": "Looks fine to me."}
    return sh(c.main, sys.executable, ".claude/scripts/refract_records.py", "persist-review", data=json.dumps(hook))


def f_no_object(w):
    c = honest(w)
    no_object(c, "test-reviewer")
    return c


def h_no_object_then_again(w):
    """R6-N2: the reviewer returned markdown, the session was told, dispatched it again, and it returned."""
    c = Card(w)
    c.build()
    out = no_object(c, "test-reviewer")
    if "dispatch it again" not in out:
        raise AssertionError("persist-review said nothing about the missing object: %r" % out)
    time.sleep(1.1)
    c.review("test-reviewer")
    return c


def h_builder_without_object(w):
    """R6-N2: a builder agent (not a reviewer) briefed with the run returns prose: nothing is recorded."""
    c = honest(w)
    no_object(c, "test-engineer")
    return c


def flow_card(w, flow, **kw):
    return Card(w, flow=flow, **kw).build()


def f_remote_gone(w):
    c = honest(w)
    os.rename(os.path.join(w, "remote.git"), os.path.join(w, "gone.git"))  # git keeps its objects read-only: Windows deletes none
    return c


def f_fix_round_unrecorded(w):
    return h_fix_round_new_finding(w, record_it=False)


def f_docs_after_review(w):
    c = honest(w)
    c.write("ai/failures/_index.md", "### written after the review\n")
    c.commit("knowledge")
    return c


def f_commit_after_review(w):
    c = honest(w)
    c.write("src/orders/cancel.controller.ts", "changed after the review\n")
    sh(c.wt, "git", "add", "-A")
    sh(c.wt, "git", "commit", "-qm", "late", env={"GIT_COMMITTER_DATE": iso(-200), "GIT_AUTHOR_DATE": iso(-200)})
    return c


def f_merge_unreviewed(w):
    c = honest(w)
    sh(c.wt, "git", "switch", "-qc", "side", c.fork)
    c.write("src/orders/side.ts", "side\n")
    c.commit("side")
    sh(c.wt, "git", "switch", "-q", "feat/refund")
    sh(c.wt, "git", "merge", "-q", "--no-ff", "-m", "merge side", "side")
    return c


def f_narrow_base(w):
    c = honest(w)
    c.write("ai/tasks/ABC-1.md", "ticked\n")
    c.commit("tick")
    return c


def f_fixed_test_only(w):
    c = honest(w)
    c.write("test/cancel.spec.ts", "t\n")
    t = c.commit("tests")
    time.sleep(1.1)
    c.review("code-reviewer")
    c.stage("review", -5)
    c.outcomes["code-reviewer"]["F1.1"] = "fixed %s" % t[:7]
    c.write_record()
    return c


def f_stale(w):
    c = honest(w)
    c.write("src/orders/cancel.controller.ts", "edited, not reviewed\n")
    return c


def f_built_before_dispatch(w):
    c = Card(w)
    c.write("src/orders/first.ts", "built by hand\n")
    first = c.commit("by hand")
    c.dispatches = [(iso(-60), first[:10])]
    c.run = c.new_run(("api",))
    return c.build()


def h_built_before_the_check(w, later=False):
    """A card built before the project had this check comes back from the tester on its own branch; `later`: one
    commit of it is newer than the check."""
    c = Card(w)
    c.write("src/orders/first.ts", "built before run records\n")
    sh(c.wt, "git", "add", "-A")
    sh(c.wt, "git", "commit", "-qm", "an older build", env={"GIT_COMMITTER_DATE": "2024-01-02T10:00:00Z"})
    if later:
        c.write("src/orders/second.ts", "by hand\n")
        c.commit("by hand, after")
    c.write("ai/tasks/ABC-1.md", "the plan of the fix round\n")
    c.dispatches = [(iso(-60), c.commit("plan")[:10])]
    c.run = c.new_run(("api",))
    return c.build()


def f_bogus_dispatch(w):
    c = Card(w)
    c.dispatches = [(iso(-60), "abc1234")]
    c.run = c.new_run(("api",))
    return c.build()


CASES = [
    # honest paths — each must PASS
    ("whole-card", 0, r"run record: PASS — /fix-bug, tier standard, base [0-9a-f]{12} \(merge-base with origin/main; the remote's tip [0-9a-f]{12}\), transcripts from .* \(TEST CONFIG ROOT", honest, None),
    ("reviewer-started-by-an-agent", 0, r"run record: PASS", h_nested, None),
    ("the-close-prints-the-three-times", 0, r"time: before the code \d+ min · the code \d+ min · after the code \d+ min \(given 5 · 15 · 10", path_card, None),
    ("session-read-the-hooks-name", 0, r"run record: PASS", h_read_the_hook, None),
    ("fix-round-new-finding-recorded", 0, r"run record: PASS", h_fix_round_new_finding, None),
    ("knowledge-written-before-the-review", 0, r"run record: PASS", h_docs_before_review, None),
    ("reader-finding-fixed-by-the-command", 0, r"run record: PASS", h_reader_fix, None),
    ("fix-reviewed-by-the-lens-that-found-it", 0, r"run record: PASS", h_one_lens_reruns, None),
    ("main-merged-into-the-card", 0, r"run record: PASS", h_merge_main, None),
    ("failing-test-before-the-design-read", 0, r"run record: PASS", h_failing_test_first, None),
    ("a-tests-data-file-is-not-product-code", 0, r"run record: PASS", h_test_data_first, None),
    ("t0-docs-on-a-money-word", 0, r"run record: PASS", h_t0_docs, None),
    ("second-build-after-qa", 0, r"run record: PASS", h_second_build, None),
    ("built-before-the-check-came-back-from-qa", 0, r"run record: PASS", h_built_before_the_check, None),
    ("trivial-fix-one-file", 0, r"run record: PASS", lambda w: Card(w, command="fix-bug", tier="trivial", design_read=False).build(), None),
    ("fenced-dispatch-ignored", 0, r"run record: PASS", h_fenced_dispatch, None),
    ("small-card-no-list", 0, r"requirements: none", mutate(lambda c: os.remove(os.path.join(c.rec, "requirements.md"))), None),
    ("money-reviewer-reruns-after-fix", 0, r"run record: PASS", lambda w: money_card(w, True), None),
    ("session-wrote-a-note-quoting-the-engine", 0, r"run record: PASS", h_heredoc_note, None),
    ("no-branchfrom-uses-the-remotes-default", 0, r"run record: PASS — .* \(merge-base with origin/main;", lambda w: flow_card(w, {"areaPaths": {"tenant": []}}), None),
    ("branchfrom-names-a-bare-branch", 0, r"run record: PASS — .* \(merge-base with origin/main;", lambda w: flow_card(w, {"git": {"branchFrom": "main"}, "areaPaths": {"tenant": []}}), None),
    ("business-policy-is-not-security", 0, r"run record: PASS", lambda w: Card(w, files={"src/orders/cancel.controller.ts": "x\n", "src/orders/order.delete-policy.ts": "x\n", "src/orders/order-status-guard.ts": "x\n"}).build(), None),
    ("security-switched-off-by-areaPaths", 0, r"run record: PASS", lambda w: flow_card(w, {"git": {"branchFrom": "origin/main"}, "areaPaths": {"tenant": [], "security": []}}, files={"src/orders/cancel.controller.ts": "x\n", "src/auth/session.ts": "x\n"}), None),
    ("reviewer-dispatched-again-after-no-object", 0, r"run record: PASS", h_no_object_then_again, None),
    ("builder-agent-without-an-object", 0, r"run record: PASS", h_builder_without_object, None),
    ("business-guard-names-are-not-security", 0, r"run record: PASS", lambda w: Card(w, files={"src/orders/cancel.controller.ts": "x\n", "src/orders/order.guards.ts": "x\n", "src/merchants/merchant-catalog-guard.ts": "x\n"}).build(), None),
    ("areaPaths-glob-any-case-reviewed", 0, r"run record: PASS", lambda w: flow_card(w, {"git": {"branchFrom": "origin/main"}, "areaPaths": {"tenant": [], "money": ["*financ*"]}}, touches=("api", "money"), files={"src/orders/cancel.controller.ts": "x\n", "src/orders/FinancialBreakdown.ts": "x\n"}), None),
    ("decided-important-is-shown", 0, r"closed as decided, for the person to read: code-reviewer F1.1", h_decided, None),
    # the stamp: what the builder cannot write
    ("stamps-piped-in-by-hand", 1, r"has no stamp in ai/runs/.* that it produced itself", f_stdin_stamps, None),
    ("transcript-outside-claude", 1, r"is not Claude Code's subagent transcript", f_fake_transcript, None),
    ("stamp-written-by-hand", 1, r"names no reviewer transcript", f_hand_stamp, None),
    # --session (the card-record-gate hook): every stamp from the session that opens the PR
    ("session-bound-card-passes", 0, r"run record: PASS", honest,
     ["--diff=origin/main", "--worktree={wt}", "--test-config-root", "--session=s-0001", "--session-transcript={tp}"]),
    ("qa-return-rebuilt-in-a-new-session", 0, r"run record: PASS", lambda w: h_second_build(w, new_session=True),
     ["--diff=origin/main", "--worktree={wt}", "--test-config-root", "--session=s-0002", "--session-transcript={tp}"]),
    ("stamps-from-another-session", 1, r"ran in session s-0001, not in this one \(s-0002\)", honest,
     ["--diff=origin/main", "--worktree={wt}", "--test-config-root", "--session=s-0002"]),
    ("session-transcript-under-another-root", 1, r"is not Claude Code's subagent transcript", f_other_root,
     ["--diff=origin/main", "--worktree={wt}", "--test-config-root", "--session=s-0001", "--session-transcript={tp}"]),
    ("session-ran-the-engine", 1, r"ran the stamping engine by hand", f_session_ran_engine, None),
    ("session-ran-the-engine-quoted", 1, r"ran the stamping engine by hand", mutate(lambda c: bash_line(c, 'echo "{}" | python3 .claude/scripts/refract_records.py "persist-review"')), None),
    ("session-ran-a-copy-of-the-engine", 1, r"ran the stamping engine by hand", mutate(lambda c: bash_line(c, "cp .claude/scripts/refract_records.py /tmp/r.py && python3 /tmp/r.py persist-review < in.json")), None),
    ("reviewer-launched-untyped", 1, r"dispatch the reviewer by its subagent_type", f_untyped, None),
    ("money-reviewer-skipped-after-fix", 1, r"`domain-model-auditor` review .* STALE", lambda w: money_card(w, False), None),
    ("security-paths-from-areaPaths", 1, r"reaches `security`", lambda w: flow_card(w, {"git": {"branchFrom": "origin/main"}, "areaPaths": {"tenant": [], "security": ["src/orders/*policy.ts"]}}, files={"src/orders/cancel.controller.ts": "x\n", "src/orders/order.delete-policy.ts": "x\n"}), None),
    ("auth-path-reaches-security", 1, r"reaches `security`", lambda w: Card(w, files={"src/orders/cancel.controller.ts": "x\n", "src/auth/jwt.strategy.ts": "x\n"}).build(), None),
    ("reviewer-returned-no-object", 1, r"reviewer `test-reviewer` returned no findings object — dispatch it again", f_no_object, None),
    ("guard-outside-auth-reaches-security", 1, r"reaches `security`", lambda w: Card(w, files={"src/orders/cancel.controller.ts": "x\n", "src/merchants/merchant-grant.guard.ts": "x\n"}).build(), None),
    ("api-key-file-reaches-security", 1, r"reaches `security`", lambda w: Card(w, files={"src/orders/cancel.controller.ts": "x\n", "src/order-api/order-api-key.service.ts": "x\n"}).build(), None),
    ("areaPaths-glob-any-case", 1, r"reaches `money`", lambda w: flow_card(w, {"git": {"branchFrom": "origin/main"}, "areaPaths": {"tenant": [], "money": ["*financ*"]}}, files={"src/orders/cancel.controller.ts": "x\n", "src/orders/FinancialBreakdown.ts": "x\n"}), None),
    # two rounds, then one reader
    ("fix-after-round-2-closed-by-code-reviewer", 0, r"run record: PASS", third_change, None),
    ("fix-after-round-2-read-by-nobody", 1, r"`code-reviewer` review .* STALE", lambda w: third_change(w, closing=False), None),
    ("fix-after-round-1-closed-by-code-reviewer", 0, r"run record: PASS", lambda w: third_change(w, second_round=False), None),
    ("fix-after-round-1-read-by-nobody", 1, r"`code-reviewer` review .* STALE", lambda w: third_change(w, second_round=False, closing=False), None),
    ("small-late-fix-held-by-its-tests", 0, r"run record: PASS", late_fix, None),
    ("small-fix-before-anyone-read-the-fixes", 1, r"`code-reviewer` review .* STALE", lambda w: late_fix(w, read=False), None),
    ("late-fix-over-the-line-limit", 1, r"`code-reviewer` review .* STALE", lambda w: late_fix(w, lines=60), None),
    ("small-late-fix-in-a-risky-area", 1, r"`code-reviewer` review .* STALE", lambda w: late_fix(w, risky=True), None),
    ("small-late-fix-the-verifier-never-judged", 1, r"STALE: dispatch the verifier again", lambda w: late_fix(w, verified=False), None),
    ("late-fix-after-a-reading-with-an-important-finding", 1, r"`code-reviewer` review .* STALE",
     lambda w: late_fix(w, found=[finding(1)]), None),
    # the three paths of a card /task builds itself
    ("path-small", 0, r"run record: PASS — /task, tier small", path_card, None),
    ("path-small-late-nit-fix", 0, r"run record: PASS", lambda w: path_card(w, late=10), None),
    ("path-small-never-green", 1, r"no green run of", lambda w: path_card(w, green=False), None),
    ("path-small-too-many-lines", 1, r"earned the `medium` path and took `small`", lambda w: path_card(w, lines=200), None),
    ("path-small-money", 1, r"earned the `medium` path and took `small` \(it reaches money", lambda w: path_card(w, lines=1, money=True), None),
    ("path-small-money-on-the-persons-word", 1, r"earned the `medium` path", lambda w: path_card(
        w, lines=1, money=True, path="medium — money · lowered to small by the owner 2026-12-23"), None),
    ("path-small-lowered-by-the-person", 0, r"on the person's word: path: medium", lambda w: path_card(
        w, lines=200, path="medium — 200 lines · lowered to small by the owner 2026-12-23"), None),
    ("path-missing-from-the-brief", 1, r"brief.md has no `path:", lambda w: path_card(w, path=None), None),
    ("path-medium", 0, r"run record: PASS — /task, tier medium", lambda w: path_card(w, tier="medium", path="medium — a form", lines=300), None),
    ("path-medium-too-many-lines", 1, r"earned the `large` path and took `medium`",
     lambda w: path_card(w, tier="medium", path="medium — a form", lines=900), None),
    ("path-medium-that-grew", 0, r"run record: PASS — /task, tier large",
     lambda w: path_card(w, tier="large", path="medium — a form", lines=900, architect=True), None),
    ("path-medium-that-grew-unread", 1, r"reviewer `architecture-reviewer` did not run",
     lambda w: path_card(w, tier="large", path="medium — a form", lines=900), None),
    ("path-small-that-grew", 0, r"run record: PASS — /task, tier medium", lambda w: path_card(
        w, tier="medium", path="small — a line · raised to medium 2026-12-23: 300 lines", lines=300, grew=True), None),
    ("path-medium-designed-after-the-code", 1, r"stage `build` .* is before `design-review`", lambda w: path_card(
        w, tier="medium", path="medium — a form", lines=300, grew=True), None),
    ("path-large-built-by-task", 1, r"a large card goes to /add-feature",
     lambda w: path_card(w, tier="large", path="large — a new system", lines=900, architect=True), None),
    ("small-card-one-reviewer", 0, r"run record: PASS", small_card, None),
    ("small-card-money-still-reviewed", 1, r"reviewer `domain-model-auditor` did not run", lambda w: small_card(w, money=True), None),
    ("card-over-the-small-size", 1, r"reviewer `test-reviewer` did not run", lambda w: small_card(w, lines=200), None),
    ("small-card-long-tests-do-not-count", 0, r"run record: PASS", lambda w: small_card(w, test_lines=400), None),
    ("risky-area-read-after-every-fix", 1, r"`tenant-isolation-reviewer` review .* STALE", lambda w: third_change(w, risky=True), None),
    ("area-review-carried-by-another-lens", 1, r"`tenant-isolation-reviewer` review .* STALE", f_carried_by_test_reviewer, None),
    ("stamp-findings-edited", 1, r"not the ones the reviewer returned", f_findings_edited, None),
    ("transcript-of-another-agent", 1, r"the transcript's meta says agent `general-purpose`", f_meta_other_agent, None),
    ("reviewer-never-dispatched", 1, r"never dispatched `api-reviewer`", f_not_dispatched, None),
    ("worktree-engine-rewritten", 1, r"names no reviewer transcript", f_worktree_rr_edited, None),
    ("check-run-from-the-worktree", 1, r"differs from the card's base", honest, ["@worktree-check"]),
    ("stamp-not-by-the-hook", 1, r"not a persist-review.sh stamp", mutate(lambda c: edit_stamp(c, "code-reviewer-code.json", lambda r: r["signer"].update(stamped_by="builder"))), None),
    ("stamp-signer-is-an-author", 1, r"edited a path it judged", mutate(lambda c: edit_stamp(c, "code-reviewer-code.json", lambda r: r.update(authors=["code-reviewer"]))), None),
    # git, not the worktree's word
    ("mkdir-runs-to-skip-the-fork-point", 1, r"is not on origin/main", f_mkdir_runs, None),
    ("runs-folder-with-one-dispatch", 1, r"runs/ holds an earlier build", f_runs_one_dispatch, None),
    ("worktree-config-switches-tenant-off", 1, r"reaches `tenant`", f_worktree_config, None),
    ("a-commit-by-hand-beside-an-older-build", 1, r"is not on origin/main", lambda w: h_built_before_the_check(w, later=True), None),
    ("branchfrom-moved-onto-the-card", 1, r"is not on origin/main as the remote has it", f_moved_ref, None),
    ("code-hidden-under-a-moved-ref", 1, r"is not on origin/main as the remote has it", f_hidden_under_moved_ref, None),
    ("remote-unreachable", 1, r"could not be reached", f_remote_gone, None),
    ("built-before-the-dispatch", 1, r"is not on origin/main", f_built_before_dispatch, None),
    ("dispatch-head-no-commit", 1, r"is no commit of", f_bogus_dispatch, None),
    ("narrow-diff-base", 1, r"is not the card's base", f_narrow_base, ["--diff=HEAD~1", "--worktree={wt}", "--test-config-root"]),
    ("no-diff-given", 2, r"--diff=<the card's base>", honest, ["--record-only", "--worktree={wt}"]),
    ("config-root-in-a-temp-dir", 1, r"config root .* is under", honest, ["--diff=origin/main", "--worktree={wt}"]),
    # rounds, freshness, the order of things
    ("re-review-finding-unrecorded", 1, r"reports F2.1 and review.md `## code-reviewer` does not list it", f_fix_round_unrecorded, None),
    ("finding-without-a-round", 1, r"has no round", mutate(lambda c: replace(os.path.join(c.rec, "review.md"), "- F1.1 · finding · asked", "- F1 · finding · asked")), None),
    ("knowledge-written-after-the-review", 1, r"after the last `review` stage", f_docs_after_review, None),
    ("product-commit-after-review-back-dated", 1, r"after the last `review` stage", f_commit_after_review, None),
    ("merge-after-review-unreviewed", 1, r"after the last `review` stage", f_merge_unreviewed, None),
    ("change-not-reviewed-stale", 1, r"STALE", f_stale, None),
    ("fixed-sha-test-only", 1, r"changes only tests or the task file", f_fixed_test_only, None),
    ("fixed-sha-not-the-cards", 1, r"not a commit of the card", mutate(lambda c: (c.outcomes["code-reviewer"].update({"F1.1": "fixed deadbee"}), c.write_record())), None),
    ("code-before-the-design-read", 1, r"before the design was read", lambda w: Card(w).build(before_design={"src/orders/early.ts": "early\n"}), None),
    ("review-stage-in-the-future", 1, r"later than now", mutate(lambda c: c.edit_run(lambda r: [s.update(at="2099-01-01T00:00:00Z") for s in r["stages"] if s["stage"] in ("review", "second-reader")])), None),
    ("stage-without-head", 1, r"names no `head`", mutate(lambda c: c.edit_run(lambda r: stage_of(r, "tests").pop("head"))), None),
    ("stage-missing", 1, r"stage `design-review` is missing", mutate(lambda c: c.edit_run(lambda r: r.update(stages=[s for s in r["stages"] if s["stage"] != "design-review"]))), None),
    ("stages-out-of-order", 1, r"is before `build`", mutate(lambda c: c.edit_run(lambda r: stage_of(r, "tests").update(at=iso(-50)))), None),
    ("unknown-stage", 1, r"is not one of", mutate(lambda c: c.edit_run(lambda r: r["stages"].append({"stage": "deploy", "at": iso(-1), "head": c.code}))), None),
    # areas and tiers
    ("ui-diff-touches-left-out", 1, r"reaches `ui`", lambda w: Card(w, files={"src/components/Cancel.tsx": "x\n", "src/orders/cancel.controller.ts": "x\n"}).build(), None),
    ("tenant-and-money-paths", 1, r"reaches `money`", lambda w: Card(w, touches=(), flow={"git": {"branchFrom": "origin/main"}}, files={"src/orders/order.repository.ts": "em.find()\n", "src/wallet/balance.ts": "credit()\n"}).build(), None),
    ("style-only-ui", 1, r"reaches `ui`", lambda w: Card(w, touches=(), files={"src/styles/theme.css": ":root{}\n"}).build(), None),
    ("trivial-fix-two-files", 1, r"changes 2 non-test files", lambda w: Card(w, command="fix-bug", tier="trivial", touches=("api",), design_read=False, files={"src/orders/a.controller.ts": "a\n", "src/spec/cancel.ts": "b\n"}).build(), None),
    ("t0-feature-changes-code", 1, r"T0` changes code", lambda w: Card(w, command="add-feature", tier="T0", design_read=False).build(), None),
    ("multi-tenant-without-tenant-paths", 1, r"multiTenant", lambda w: Card(w, flow={"git": {"branchFrom": "origin/main"}, "multiTenant": True}).build(), None),
    # the record's own shape
    ("verdict-unreviewed", 1, r"is UNREVIEWED", mutate(lambda c: c.edit_run(lambda r: [a.update(verdict="UNREVIEWED — not installed") for a in r["agents"] if a["agent"] == "test-reviewer"])), None),
    ("no-run-id", 1, r"no `run_id`", mutate(lambda c: c.edit_run(lambda r: r.pop("run_id"))), None),
    ("unknown-command", 1, r"not a routed build command", mutate(lambda c: c.edit_run(lambda r: r.update(command="polish"))), None),
    ("tier-not-the-commands", 1, r"not a tier of /fix-bug", mutate(lambda c: c.edit_run(lambda r: r.update(tier="T2"))), None),
    ("no-touches", 1, r"no `touches` list", mutate(lambda c: c.edit_run(lambda r: r.pop("touches"))), None),
    ("no-dispatched-line", 1, r"no `dispatched:", mutate(lambda c: open(os.path.join(c.rec, "brief.md"), "w").write("branch: feat/refund\n")), None),
    ("earlier-builds-record", 1, r"earlier build's", mutate(lambda c: open(os.path.join(c.rec, "brief.md"), "a").write("dispatched: %s %s\n" % (iso(-1), c.code[:10]))), None),
    ("unparseable-dispatch-time", 1, r"not an ISO-8601 time", mutate(lambda c: (c.dispatches.__setitem__(0, ("later", c.fork[:10])), c.edit_run(lambda r: r["dispatch"].update(at="later")), c.write_record())), None),
    ("no-plan-critic", 1, r"`plan-critic` did not run", mutate(lambda c: c.edit_run(lambda r: r.update(agents=[a for a in r["agents"] if a["agent"] != "plan-critic"]))), None),
    ("finding-without-outcome", 1, r"F1.1 \(second-reader\) has no outcome", mutate(lambda c: replace(os.path.join(c.rec, "review.md"), "decided — the comment", "maybe — the comment")), None),
    ("stamped-finding-dropped", 1, r"reports F1.2 and review.md `## code-reviewer` does not list it", mutate(lambda c: (c.outcomes["code-reviewer"].pop("F1.2"), c.write_record())), None),
    ("repeated-finding-id", 1, r"appears twice", mutate(lambda c: replace(os.path.join(c.rec, "review.md"), "## code-reviewer\n", "## code-reviewer\n- F1.1 · x · fixed %s\n" % c.code[:7])), None),
    ("quoted-finding", 1, r"not a well-formed finding", mutate(lambda c: open(os.path.join(c.rec, "review.md"), "a").write("\n## code-reviewer\n> - F1.5 · BLOCKER · quoted\n")), None),
    ("fenced-finding", 1, r"code fence inside", mutate(lambda c: open(os.path.join(c.rec, "review.md"), "a").write("\n## code-reviewer\n```\n- F1.5 · x\n```\n")), None),
    ("finding-outside-a-section", 1, r"outside a", mutate(lambda c: open(os.path.join(c.rec, "review.md"), "a").write("\n# code-reviewer\n- F1.5 · BLOCKER · under h1\n")), None),
    ("reader-finding-behind-a-check", 1, r"is a finding not written as", mutate(lambda c: replace(os.path.join(c.rec, "second-reader.md"), "- F1 · IMPORTANT · B6 ·", "- B6 · F1 · BLOCKER ·")), None),
    ("reader-finding-in-prose", 1, r"is a finding not written as", mutate(lambda c: open(os.path.join(c.rec, "second-reader.md"), "a").write("Finding: F2 the server never refuses.\n")), None),
    ("reader-one-line-for-ten-checks", 1, r"one check per line", mutate(lambda c: open(os.path.join(c.rec, "second-reader.md"), "a").write("- A1 A2 A3 B1 B2 B3 B4 B5 B6 B7 · none\n")), None),
    ("reader-missed-a-check", 1, r"no line for check B3", mutate(lambda c: replace(os.path.join(c.rec, "second-reader.md"), "- B3 · none — read against the diff\n", "")), None),
    ("reader-miscounts", 1, r"says `findings: 2`", mutate(lambda c: replace(os.path.join(c.rec, "second-reader.md"), "findings: 1", "findings: 2")), None),
    ("reader-lists-an-unstamped-finding", 1, r"the stamped reader reports", mutate(lambda c: (c.reader_lines.append("- F2 · IMPORTANT · B4 · x · y"), c.write_record())), None),
    # tests first: the red stage and its test-lane record (record 10)
    ("trivial-fix-red-first", 0, r"run record: PASS", lambda w: Card(w, command="fix-bug", tier="trivial", design_read=False).build(), None),
    ("red-stage-missing", 1, r"stage `red` is missing", f_red_missing, None),
    ("red-run-not-recorded", 1, r"no non-zero run of `npm test", f_red_not_recorded, None),
    ("red-run-that-passed", 1, r"no non-zero run of `npm test", f_red_that_passed, None),
    ("red-cmd-names-no-test-of-the-card", 1, r"its `cmd` \(`false`\) names no test file of the card's diff", f_red_cmd_names_no_test, None),
    ("docs-fix-red-n-a-listed", 0, r"run record: PASS .* red n-a — the help page was wrong", docs_fix, None),
    ("code-fix-red-n-a-refused", 1, r"the change runs code \(src/orders/cancel.controller.ts\)", lambda w: docs_fix(w, {"src/orders/cancel.controller.ts": "x\n"}), None),
    ("code-before-the-red-run", 1, r"before the red run|is after `build`", f_code_before_red, None),
    # independent verification: the verifier's PASS, stamped and fresh
    ("verdict-missing", 1, r"no ai/runs/.*/verdict.json: /fix-bug standard dispatches @verifier", f_verdict_missing, None),
    ("verdict-fail-stops-the-card", 1, r"verdict.json says FAIL \(not passing: AC-001\)", f_verdict_fail, None),
    ("verdict-stale-after-a-fix", 1, r"verdict.json judged another change: .* STALE", f_verdict_stale, None),
    ("verdict-not-stamped-by-the-hook", 1, r"is not a persist-verdict.sh stamp", f_verdict_by_hand, None),
    ("verdict-from-another-session", 1, r"verdict.json: its reviewer ran in session s-0001, not in this one", honest,
     ["--diff=origin/main", "--worktree={wt}", "--test-config-root", "--session=s-0002"]),
    # a11y: ux-reviewer's stamp holds the area where the ui-ux pack is installed
    ("a11y-reviewed-by-ux-reviewer", 0, r"run record: PASS", ui_card, None),
    ("a11y-reviewed-by-accessibility-auditor", 0, r"run record: PASS", lambda w: ui_card(w, "accessibility-auditor"), None),
    ("a11y-reviewed-by-nobody", 1, r"`accessibility-auditor` did not run \(no entry in `agents`\) — or `ux-reviewer`", f_a11y_unreviewed, None),
    ("worktree-on-another-branch", 1, r"--worktree names the wrong checkout", mutate(lambda c: sh(c.wt, "git", "switch", "-qc", "other")), None),
]


def run_case(name, where):
    for case in CASES:
        if case[0] == name:
            card = case[3](where)
            flags = case[4] or []
            if flags == ["@worktree-check"]:
                mine = os.path.join(card.wt, ".claude", "scripts", "requirements-check.py")
                shutil.copy(CHECK, mine)
                open(mine, "a").write("\n# edited by the builder\n")
                return card.check(script=mine)
            return card.check(*flags)
    raise SystemExit("cards.py: no case %s" % name)


def one(name):
    with tempfile.TemporaryDirectory() as where:
        try:
            return name, run_case(name, where)
        except Exception as e:                                       # a case that cannot be built is a failure
            return name, (99, "the case could not be built: %s" % e)


def results():
    """Every case's (exit, output), built once per content of the files they depend on."""
    h = hashlib.sha256()
    inputs = [os.path.abspath(__file__), CHECK] + sorted(
        os.path.join(d, f) for d in (os.path.join(BASE, "scripts"), os.path.join(BASE, "schemas"))
        for f in os.listdir(d) if os.path.isfile(os.path.join(d, f)))
    for path in inputs:
        h.update(path.encode() + b"\0" + open(path, "rb").read())
    h.update(sh(ROOT, "git", "--version").encode() + sys.version.encode())
    h.update(("%s/%s" % (os.environ.get("GITHUB_RUN_ID", ""), os.environ.get("GITHUB_RUN_ATTEMPT", ""))).encode())
    folder = os.path.join(ROOT, "tmp", "cards-cache")
    os.makedirs(folder, exist_ok=True)
    cache = os.path.join(folder, "%s.json" % h.hexdigest()[:24])
    if os.path.isfile(cache):
        return json.load(open(cache))
    with concurrent.futures.ThreadPoolExecutor(max_workers=int(os.environ.get("CARDS_JOBS", "4"))) as pool:
        got = dict(pool.map(one, [c[0] for c in CASES]))
    tmp = cache + ".%d" % os.getpid()
    json.dump(got, open(tmp, "w"))
    os.replace(tmp, cache)
    return got


def main(argv):
    if argv[:1] == ["--list"]:
        print("\n".join(c[0] for c in CASES))
        return 0
    if argv[:1] == ["--case"] and len(argv) == 2:
        name = json.load(open(os.path.join(argv[1], "case.json")))["case"]
        got = results()
        if name not in got:
            print("cards.py: no case %s" % name, file=sys.stderr)
            return 98
        return got[name][0]
    if argv[:1] != ["--all"]:
        print(__doc__.split("\n\n")[1], file=sys.stderr)
        return 2
    got = results()
    failed = 0
    for name, want, pattern, _, _ in CASES:
        rc, out = got[name]
        if rc != want or not re.search(pattern, out):
            failed += 1
            print("FAIL: %s — rc %d, want %d, /%s/\n%s" % (name, rc, want, pattern, out[-1500:]))
    honest_n = sum(1 for c in CASES if c[1] == 0)
    print("cards: %d cases (%d honest paths, %d refusals), %d failed" % (len(CASES), honest_n, len(CASES) - honest_n, failed))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
