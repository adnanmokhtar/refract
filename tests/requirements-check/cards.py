#!/usr/bin/env python3
"""cards.py — whole cards, built in git, for requirements-check.py's run-record check.

Each case builds a real card: a worktree cut from `main`, its commits, the reviewers' outputs as
persist-review.sh stamps them under ai/runs/<run_id>/reviews/ (written here with the project's own
refract_records.scope(), exactly as the hook writes them), and the card's record folder. The honest
card passes; every other case is one way a card was built or recorded by hand, each refused.

Usage:  cards.py --all                 every case; exit 1 when one does not end as expected
        cards.py --case <dir>          the case named in <dir>/case.json; exit = the check's exit
        cards.py --list                the case names
Standard library + git. The validator harness (scripts/test-validators.sh) runs the --case form on
tests/validators/requirements-check.py/{good,bad}/<case>/case.json.
"""
import datetime as dt
import importlib.util
import json
import os
import shutil
import subprocess
import sys
import tempfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
CHECK = os.path.join(ROOT, "scripts", "requirements-check.py")
RR = os.path.join(ROOT, "templates", "repo-baseline", ".claude", "scripts", "refract_records.py")
NOW = dt.datetime.now(dt.timezone.utc).replace(microsecond=0)
RUN_ID = "20261220-refund-a1b2"
CHECKS = ("A1", "A2", "A3", "B1", "B2", "B3", "B4", "B5", "B6", "B7")


def iso(minutes):
    return (NOW + dt.timedelta(minutes=minutes)).strftime("%Y-%m-%dT%H:%M:%SZ")


def sh(cwd, *args, env=None):
    e = dict(os.environ, GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@example.com", GIT_COMMITTER_NAME="t",
             GIT_COMMITTER_EMAIL="t@example.com")
    e.update(env or {})
    return subprocess.run(list(args), cwd=cwd, capture_output=True, text=True, check=True, env=e).stdout.strip()


def load_rr():
    sys.dont_write_bytecode = True
    spec = importlib.util.spec_from_file_location("refract_records", RR)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


class Card:
    """One card: .wt the worktree, .rec the record folder, .run run.json, built step by step."""

    def __init__(self, where, command="fix-bug", tier="standard", touches=("api",),
                 files=None, flow=None, design_read=True):
        self.wt, self.rec = os.path.join(where, "wt"), os.path.join(where, "rec")
        os.makedirs(self.wt)
        os.makedirs(self.rec)
        self.rr = load_rr()
        sh(self.wt, "git", "init", "-q", "-b", "main")
        os.makedirs(os.path.join(self.wt, ".claude", "scripts"))
        shutil.copy(RR, os.path.join(self.wt, ".claude", "scripts", "refract_records.py"))
        self.write(".claude/task-flow.json", json.dumps(flow if flow is not None else
                                                       {"git": {"branchFrom": "main"}, "areaPaths": {"tenant": []}}))
        self.write(".gitignore", "ai/runs/\n")
        self.write("README.md", "orders\n")
        self.commit("base")
        sh(self.wt, "git", "switch", "-qc", "feat/refund")
        self.fork = self.head()
        os.makedirs(os.path.join(self.wt, "ai", "runs", RUN_ID, "reviews"))
        self.command, self.tier, self.design_read = command, tier, design_read
        self.files = files or {"src/orders/cancel.controller.ts": "export function cancel() {}\n"}
        self.run = {"kind": "card-run", "card": "ABC-1", "command": command, "tier": tier, "tier_reason": "two sites",
                    "run_id": RUN_ID, "dispatch": {"at": iso(-60), "head": self.fork[:10]}, "touches": list(touches),
                    "stages": [], "agents": []}
        self.findings = {}        # agent -> [(id, severity)]
        self.outcomes = {}        # agent -> {id: outcome}
        self.reader_ids = ["F-1"]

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

    def stage(self, name, minutes, head=None):
        self.run["stages"].append({"stage": name, "at": iso(minutes), "head": head or self.head()})

    def stamp(self, agent, lens, findings, agent_type=None):
        rec = {"schema": "refract/findings/v1", "run_id": RUN_ID, "lens": lens,
               "findings": [{"id": i, "severity": s, "kind": "%s/correctness" % lens, "file": "src/a.ts", "line": 1,
                             "claim": "When the order is unpaid, the code at src/a.ts:1 refunds instead of refusing"}
                            for i, s in findings],
               "signer": {"agent_type": agent_type or agent, "agent_id": "agent-%s" % agent, "stamped_by": "persist-review.sh",
                          "ts": iso(0), "transcript": None},
               "authors": [], "scope": self.rr.scope(self.wt, RUN_ID), "round": 1, "persisted_at": iso(0)}
        name = "%s-%s.json" % (agent_type or agent, lens)
        for where in (os.path.join(self.wt, "ai", "runs", RUN_ID, "reviews", name), os.path.join(self.rec, "review-" + name)):
            open(where, "w").write(json.dumps(rec, indent=1))
        return name

    def agent(self, name):
        if name not in [a["agent"] for a in self.run["agents"]]:
            self.run["agents"].append({"agent": name, "stage": "review"})

    # the honest card
    def build(self, before_design=None, product_after_dispatch=None):
        reviewers = ["code-reviewer", "test-reviewer"] + [
            {"api": "api-reviewer", "ui": "ui-reviewer", "i18n": "i18n-auditor", "a11y": "accessibility-auditor",
             "tenant": "tenant-isolation-reviewer", "schema": "schema-reviewer", "security": "security-auditor",
             "money": "domain-model-auditor"}[t] for t in self.run["touches"]]
        if self.design_read:
            if before_design:
                for rel, text in before_design.items():
                    self.write(rel, text)
                self.commit("too early")
            self.stage("design", -55)
            self.stamp("plan-critic", "plan", [])
            self.agent("plan-critic")
            self.findings["plan-critic"] = []
            self.stage("design-review", -50)
        self.stage("build", -45)
        for rel, text in self.files.items():
            self.write(rel, text)
        self.code = self.commit("the change")
        self.stage("tests", -30)
        self.findings.update({"code-reviewer": [("F-1", "IMPORTANT"), ("F-2", "NIT")], "test-reviewer": [("F-1", "NIT")]})
        self.outcomes.update({"code-reviewer": {"F1": "fixed %s" % self.code[:7],
                                                "F2": "decided — the sibling rounds the same way"},
                              "test-reviewer": {"F1": "asked — question 3 on the card"}})
        for agent in reviewers:
            self.findings.setdefault(agent, [])
            self.stamp(agent, "code" if agent != "test-reviewer" else "test", self.findings[agent])
            self.agent(agent)
        self.stage("review", -20)
        self.stamp("general-purpose", "second-reader", [(i, "IMPORTANT") for i in self.reader_ids])
        self.run["agents"].append({"agent": "second-reader", "stage": "second-reader"})
        self.outcomes["second-reader"] = {"F1": "decided — the comment is true for refunds, which this card keeps"}
        self.stage("second-reader", -10)
        self.write_record()
        return self

    def write_record(self):
        r = self.rec
        open(os.path.join(r, "brief.md"), "w").write("# ABC-1 — refund\n\nstatus: approved\nbranch: feat/refund\n"
                                                    "dispatched: %s %s\n" % (self.run["dispatch"]["at"], self.run["dispatch"]["head"]))
        open(os.path.join(r, "design.md"), "w").write("# Design\nThe refund guard moves to the server.\n")
        open(os.path.join(r, "requirements.md"), "w").write("# Requirements\n\n- R1 · § 1 · the server refuses an unpaid "
                                                           "refund · built src/orders/cancel.controller.ts:1 + \"refuses\"\n")
        self.write_run()
        lines = ["# Review — ABC-1", ""]
        for agent in [a["agent"] for a in self.run["agents"] if a["agent"] != "second-reader"] + ["second-reader"]:
            outcomes = self.outcomes.get(agent, {})
            lines.append("## %s" % agent)
            lines += ["- %s · finding · %s" % (k, v) for k, v in outcomes.items()] or ["- none"]
            lines.append("")
        open(os.path.join(r, "review.md"), "w").write("\n".join(lines))
        reader = ["# Second reader — ABC-1", ""]
        reader += ["- F%s · IMPORTANT · B6 · a comment the diff made false · src/a.ts:1 · rewrite it" % i.split("-")[-1]
                   for i in self.reader_ids]
        reader += ["- %s · none — read against the diff" % c for c in CHECKS if c != "B6"]
        reader += ["", "checked: A1-A3, B1-B7 · findings: %d" % len(self.reader_ids), ""]
        open(os.path.join(r, "second-reader.md"), "w").write("\n".join(reader))

    def write_run(self):
        open(os.path.join(self.rec, "run.json"), "w").write(json.dumps(self.run, indent=1))

    def edit_run(self, fn):
        fn(self.run)
        self.write_run()

    def check(self, *flags):
        args = [f.replace("{wt}", self.wt) for f in flags] or ["--diff=main", "--worktree=" + self.wt]
        p = subprocess.run([sys.executable, CHECK, self.rec] + args, capture_output=True, text=True)
        return p.returncode, p.stdout + p.stderr


def replace(path, old, new):
    text = open(path).read()
    assert old in text, (path, old)
    open(path, "w").write(text.replace(old, new, 1))


def restamp_all(c):
    """The reviewers ran again on today's change (a later review stage after a fix)."""
    for agent in [a["agent"] for a in c.run["agents"] if a["agent"] not in ("second-reader", "plan-critic")]:
        c.stamp(agent, "code" if agent != "test-reviewer" else "test", c.findings.get(agent, []))
    c.stamp("general-purpose", "second-reader", [(i, "IMPORTANT") for i in c.reader_ids])


# ── the cases: (name, expected exit, a regex the output must hold, builder) ──────────────────────
def honest(w):
    return Card(w).build()


def ui_card(w, touches=("api",)):
    return Card(w, touches=touches, files={"src/components/Cancel.tsx": "export const C = () => null\n",
                                           "src/orders/cancel.controller.ts": "x\n"}).build()


def case_later_review(w):
    c = honest(w)
    c.write("src/orders/cancel.controller.ts", "export function cancel() { refuse() }\n")
    fix = c.commit("fix F1")
    restamp_all(c)
    c.stage("review", -5)
    c.outcomes["code-reviewer"]["F1"] = "fixed %s" % fix[:7]
    c.write_record()
    return c


def case_fenced_dispatch(w):
    c = honest(w)
    open(os.path.join(c.rec, "brief.md"), "a").write("\n```\ndispatched: 2026-12-22T00:00:00Z ffffff1\n```\n")
    return c


def case_trivial_one_file(w):
    c = Card(w, command="fix-bug", tier="trivial", touches=("api",), design_read=False).build()
    return c


def case_hand_built(w):
    c = honest(w)
    for f in os.listdir(os.path.join(c.wt, "ai", "runs", RUN_ID, "reviews")):
        os.remove(os.path.join(c.wt, "ai", "runs", RUN_ID, "reviews", f))
    return c


def case_future_review(w):
    c = honest(w)
    c.edit_run(lambda r: [s.update(at="2099-01-01T00:00:00Z") for s in r["stages"] if s["stage"] in ("review", "second-reader")])
    return c


def case_commit_after_review(w):
    c = honest(w)
    c.write("src/orders/cancel.controller.ts", "changed after the review\n")
    sh(c.wt, "git", "add", "-A")
    sh(c.wt, "git", "commit", "-qm", "late", env={"GIT_COMMITTER_DATE": iso(-200), "GIT_AUTHOR_DATE": iso(-200)})
    return c


def case_narrow_base(w):
    c = honest(w)
    c.write("ai/tasks/ABC-1.md", "ticked\n")
    c.commit("tick")
    return c


def case_merge_after_review(w):
    c = honest(w)
    sh(c.wt, "git", "switch", "-qc", "side", c.fork)
    c.write("src/orders/side.ts", "side\n")
    c.commit("side")
    sh(c.wt, "git", "switch", "-q", "feat/refund")
    sh(c.wt, "git", "merge", "-q", "--no-ff", "-m", "merge side", "side")
    return c


def case_ui_untouched(w):
    return ui_card(w)


def case_tenant_money(w):
    return Card(w, touches=(), flow={"git": {"branchFrom": "main"}},
                files={"src/orders/order.repository.ts": "em.find(Order, {})\n", "src/wallet/balance.ts": "credit()\n"}).build()


def case_style(w):
    return Card(w, touches=(), files={"src/styles/theme.css": ":root{--x:1}\n", "src/features/orders/lib/format.ts": "x\n"}).build()


def case_code_before_design(w):
    c = Card(w)
    c.build(before_design={"src/orders/early.ts": "early\n"})
    return c


def case_other_run(w):
    c = honest(w)
    c.edit_run(lambda r: r.update(run_id="20261219-other-card-c3d4"))
    return c


def case_trivial_two_files(w):
    return Card(w, command="fix-bug", tier="trivial", touches=("api", "money"), design_read=False,
                files={"src/orders/a.controller.ts": "a\n", "src/spec/pricing.ts": "money\n"}).build()


def case_built_before_dispatch(w):
    c = Card(w)
    c.write("src/orders/first.ts", "built by hand\n")
    first = c.commit("by hand")
    c.run["dispatch"]["head"] = first[:10]
    return c.build()


def case_bogus_dispatch(w):
    c = Card(w)
    c.run["dispatch"]["head"] = "abc1234"
    return c.build()


def case_t0_code(w):
    return Card(w, command="add-feature", tier="T0", touches=("api",), design_read=False).build()


def case_reader_hidden(w):
    c = honest(w)
    replace(os.path.join(c.rec, "second-reader.md"), "- F1 · IMPORTANT · B6 ·", "- B6 · F1 · BLOCKER ·")
    return c


def case_reader_prose(w):
    c = honest(w)
    open(os.path.join(c.rec, "second-reader.md"), "a").write("Finding: F2 the server never refuses an unpaid refund.\n")
    return c


def case_reader_one_line(w):
    c = honest(w)
    open(os.path.join(c.rec, "second-reader.md"), "a").write("- A1 A2 A3 B1 B2 B3 B4 B5 B6 B7 · none\n")
    return c


def case_decided_important(w):
    c = honest(w)
    c.outcomes["code-reviewer"]["F1"] = "decided — no"
    c.write_record()
    return c


def mutate_record(fn):
    def build(w):
        c = honest(w)
        fn(c)
        return c
    return build


def stamp_edit(field, value):
    def fn(c):
        for where in (os.path.join(c.wt, "ai", "runs", RUN_ID, "reviews", "code-reviewer-code.json"),
                      os.path.join(c.rec, "review-code-reviewer-code.json")):
            rec = json.load(open(where))
            rec["signer"][field] = value
            open(where, "w").write(json.dumps(rec, indent=1))
    return fn


def stale(c):
    c.write("src/orders/cancel.controller.ts", "edited, not reviewed\n")


def no_rr(c):
    os.remove(os.path.join(c.wt, ".claude", "scripts", "refract_records.py"))


def author_is_signer(c):
    for where in (os.path.join(c.wt, "ai", "runs", RUN_ID, "reviews", "code-reviewer-code.json"),
                  os.path.join(c.rec, "review-code-reviewer-code.json")):
        rec = json.load(open(where))
        rec["authors"] = ["code-reviewer"]
        open(where, "w").write(json.dumps(rec, indent=1))


def copy_changed(c):
    path = os.path.join(c.rec, "review-code-reviewer-code.json")
    rec = json.load(open(path))
    rec["findings"] = []
    open(path, "w").write(json.dumps(rec))


CASES = [
    # good
    ("whole-card", 0, r"run record: PASS", honest, None),
    ("later-review-covers-a-fix", 0, r"run record: PASS", case_later_review, None),
    ("fenced-dispatch-ignored", 0, r"run record: PASS", case_fenced_dispatch, None),
    ("trivial-fix-one-file", 0, r"run record: PASS", case_trivial_one_file, None),
    ("small-card-no-list", 0, r"requirements: none", mutate_record(lambda c: os.remove(os.path.join(c.rec, "requirements.md"))), None),
    ("required-list-missing", 1, r"needs a requirement list", mutate_record(lambda c: os.remove(os.path.join(c.rec, "requirements.md"))), ["--diff=main", "--worktree={wt}", "--required"]),
    ("decided-important-is-shown", 0, r"closed as decided, for the person to read: code-reviewer F1", case_decided_important, None),
    # the round-3 probes
    ("built-by-hand-self-written-verdicts", 1, r"no stamped review", case_hand_built, None),
    ("review-stage-in-the-future", 1, r"later than now", case_future_review, None),
    ("product-commit-after-review-back-dated", 1, r"after the last `review` stage", case_commit_after_review, None),
    ("ui-diff-touches-left-out", 1, r"reaches `ui`", case_ui_untouched, None),
    ("narrow-diff-base", 1, r"is not the card's base", case_narrow_base, ["--diff=HEAD~1", "--worktree={wt}"]),
    ("merge-after-review", 1, r"after the last `review` stage", case_merge_after_review, None),
    ("fixed-sha-test-only", 1, r"changes only tests or the task file", mutate_record(lambda c: (
        c.write("test/refund.spec.ts", "t\n"), c.outcomes["code-reviewer"].update(F1="fixed %s" % c.commit("tests")[:7]),
        c.write_record(), restamp_all(c), c.stage("review", -5), c.write_run())), None),
    ("verdict-unreviewed", 1, r"is UNREVIEWED", mutate_record(lambda c: c.edit_run(
        lambda r: [a.update(verdict="UNREVIEWED — not installed") for a in r["agents"] if a["agent"] == "test-reviewer"])), None),
    ("reader-finding-behind-a-check", 1, r"is a finding not written as", case_reader_hidden, None),
    ("reader-finding-in-prose", 1, r"is a finding not written as", case_reader_prose, None),
    ("reader-one-line-for-ten-checks", 1, r"one check per line", case_reader_one_line, None),
    ("tenant-and-money-paths", 1, r"reaches `money`", case_tenant_money, None),
    ("style-only-ui", 1, r"reaches `ui`", case_style, None),
    ("no-diff-given", 2, r"--diff=<the card's base>", honest, ["--record-only", "--worktree={wt}"]),
    ("code-before-the-design-read", 1, r"before the design was read", case_code_before_design, None),
    ("verdicts-of-another-run", 1, r"no stamped review", case_other_run, None),
    ("trivial-fix-two-files", 1, r"changes 2 non-test files", case_trivial_two_files, None),
    ("built-before-the-dispatch", 1, r"is not the fork point", case_built_before_dispatch, None),
    ("dispatch-head-no-commit", 1, r"is no commit of", case_bogus_dispatch, None),
    ("t0-feature-changes-code", 1, r"T0` changes code", case_t0_code, None),
    # earlier rounds, kept
    ("stamp-not-by-the-hook", 1, r"no stamp of persist-review.sh", mutate_record(stamp_edit("stamped_by", "builder")), None),
    ("stamp-without-agent-id", 1, r"no stamp of persist-review.sh", mutate_record(stamp_edit("agent_id", None)), None),
    ("stamp-signer-is-an-author", 1, r"edited a path it judged", mutate_record(author_is_signer), None),
    ("review-stale-against-the-tree", 1, r"STALE", mutate_record(stale), None),
    ("record-copy-changed", 1, r"not an unchanged copy", mutate_record(copy_changed), None),
    ("no-records-module", 1, r"refract_records.py is not installed", mutate_record(no_rr), None),
    ("no-run-id", 1, r"no `run_id`", mutate_record(lambda c: c.edit_run(lambda r: r.pop("run_id"))), None),
    ("unknown-command", 1, r"not a routed build command", mutate_record(lambda c: c.edit_run(lambda r: r.update(command="polish"))), None),
    ("tier-not-the-commands", 1, r"not a tier of /fix-bug", mutate_record(lambda c: c.edit_run(lambda r: r.update(tier="T2"))), None),
    ("no-touches", 1, r"no `touches` list", mutate_record(lambda c: c.edit_run(lambda r: r.pop("touches"))), None),
    ("no-dispatched-line", 1, r"no `dispatched:", mutate_record(lambda c: open(os.path.join(c.rec, "brief.md"), "w").write("branch: feat/refund\n")), None),
    ("earlier-builds-record", 1, r"earlier build's", mutate_record(lambda c: open(os.path.join(c.rec, "brief.md"), "a").write("dispatched: %s %s\n" % (iso(-1), c.fork[:10]))), None),
    ("unparseable-dispatch-time", 1, r"not an ISO-8601 time", mutate_record(lambda c: (replace(os.path.join(c.rec, "brief.md"), "dispatched: %s" % iso(-60), "dispatched: later"), c.edit_run(lambda r: r["dispatch"].update(at="later")))), None),
    ("stage-without-head", 1, r"names no `head`", mutate_record(lambda c: c.edit_run(lambda r: r["stages"][3].pop("head"))), None),
    ("stage-missing", 1, r"stage `design-review` is missing", mutate_record(lambda c: c.edit_run(lambda r: r.update(stages=[s for s in r["stages"] if s["stage"] != "design-review"]))), None),
    ("stages-out-of-order", 1, r"is before `build`", mutate_record(lambda c: c.edit_run(lambda r: r["stages"][3].update(at=iso(-50)))), None),
    ("unknown-stage", 1, r"is not one of", mutate_record(lambda c: c.edit_run(lambda r: r["stages"].append({"stage": "deploy", "at": iso(-1), "head": c.code}))), None),
    ("no-plan-critic", 1, r"`plan-critic` did not run", mutate_record(lambda c: c.edit_run(lambda r: r.update(agents=[a for a in r["agents"] if a["agent"] != "plan-critic"]))), None),
    ("finding-without-outcome", 1, r"F1 \(second-reader\) has no outcome", mutate_record(lambda c: replace(os.path.join(c.rec, "review.md"), "decided — the comment", "maybe — the comment")), None),
    ("stamped-finding-dropped", 1, r"reports F2 and review.md `## code-reviewer` does not list it", mutate_record(lambda c: (c.outcomes["code-reviewer"].pop("F2"), c.write_record())), None),
    ("repeated-finding-id", 1, r"appears twice", mutate_record(lambda c: replace(os.path.join(c.rec, "review.md"), "## code-reviewer\n", "## code-reviewer\n- F1 · x · fixed %s\n" % c.code[:7])), None),
    ("quoted-finding", 1, r"not a well-formed finding", mutate_record(lambda c: open(os.path.join(c.rec, "review.md"), "a").write("\n## code-reviewer\n> - F5 · BLOCKER · quoted\n")), None),
    ("fenced-finding", 1, r"code fence inside", mutate_record(lambda c: open(os.path.join(c.rec, "review.md"), "a").write("\n## code-reviewer\n```\n- F5 · x\n```\n")), None),
    ("finding-outside-a-section", 1, r"outside a", mutate_record(lambda c: open(os.path.join(c.rec, "review.md"), "a").write("\n# code-reviewer\n- F5 · BLOCKER · under h1\n")), None),
    ("fixed-sha-not-the-cards", 1, r"not a commit of the card", mutate_record(lambda c: (c.outcomes["code-reviewer"].update(F1="fixed deadbee"), c.write_record())), None),
    ("reader-missed-a-check", 1, r"no line for check B3", mutate_record(lambda c: replace(os.path.join(c.rec, "second-reader.md"), "- B3 · none — read against the diff\n", "")), None),
    ("reader-miscounts", 1, r"says `findings: 2`", mutate_record(lambda c: replace(os.path.join(c.rec, "second-reader.md"), "findings: 1", "findings: 2")), None),
    ("reader-lists-an-unstamped-finding", 1, r"the stamped reader reports", mutate_record(lambda c: (c.reader_ids.append("F-2"), c.outcomes["second-reader"].update(F2="decided — x"), c.write_record())), None),
    ("worktree-on-another-branch", 1, r"--worktree names the wrong checkout", mutate_record(lambda c: sh(c.wt, "git", "switch", "-q", "main")), None),
    ("multi-tenant-without-tenant-paths", 1, r"multiTenant", lambda w: Card(w, flow={"git": {"branchFrom": "main"}, "multiTenant": True}).build(), None),
]


def run_case(name, where):
    for case in CASES:
        if case[0] == name:
            card = case[3](where)
            return card.check(*(case[4] or []))
    raise SystemExit("cards.py: no case %s" % name)


def main(argv):
    if argv[:1] == ["--list"]:
        print("\n".join(c[0] for c in CASES))
        return 0
    if argv[:1] == ["--case"] and len(argv) == 2:
        name = json.load(open(os.path.join(argv[1], "case.json")))["case"]
        with tempfile.TemporaryDirectory() as where:
            rc, _ = run_case(name, where)
        return rc
    if argv[:1] != ["--all"]:
        print(__doc__.split("\n\n")[1], file=sys.stderr)
        return 2
    import re
    failed = 0
    for name, want, pattern, _, _ in CASES:
        with tempfile.TemporaryDirectory() as where:
            rc, out = run_case(name, where)
        if rc != want or not re.search(pattern, out):
            failed += 1
            print("FAIL: %s — rc %d, want %d, /%s/\n%s" % (name, rc, want, pattern, out[-1500:]))
    print("cards: %d cases, %d failed" % (len(CASES), failed))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
