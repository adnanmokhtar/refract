#!/usr/bin/env python3
"""merge-decide.py — the automatic merge decision engine for /setup-project.

WHAT THE OWNER ASKED FOR, VERBATIM: "that what setup do add new files and for existing
update it it compare and adjust it the setup must decide what to do enhance change or
override and the setup for the knowledge and other it keep mind the current but adjust it
if replace is safe do it and not loose any thing important".

Unpacked: a file the project does not have -> ADD. A file it has -> COMPARE, then DECIDE
automatically between ENHANCE / CHANGE / OVERRIDE. Keep project knowledge. If replacing is
SAFE, replace without asking. Never lose anything important.

WHY THIS EXISTS. A live run against two real repos produced 235 `MERGE` rows and handed
every one of them to "human review": 166 in the reference monorepo (its report's own Summary line says
"Files with action needed: 166", all MERGE) and 69 in the sibling repo. Nothing in the framework
could close a MERGE row except a person, so in practice those files stay stale forever. That
is not a merge policy; it is the absence of one.

THE MEASUREMENT THIS IMPLEMENTS. "Different" is not the useful question, and neither is "does
it contain project identifiers" — every classifier built on either produced false negatives in
the direction that deletes the owner's work. The useful question is DID THE PACKS WRITE THIS
LINE? A corpus of every distinct line that ever appeared in any *.md at any commit of
claude-config (345 commits -> 5,367 historical blobs -> 139,716 canonical lines) answers it per
line. Of the 7,003 target-side lines those 235 rows put at risk, 4,212 (60.1%) are verbatim
historical pack text. A row where that figure is 100% can be replaced with a PROOF that nothing
is lost rather than a heuristic. Run against the two live reports, this engine decides:

    NO-OP        1 row    0.4%   identical once the anchor is set aside
    ENHANCE     12 rows   5.1%   target is a strict SUBSEQUENCE of the pack — zero deletions
    OVERRIDE   163 rows  69.4%   every deleted line is verbatim historical pack text
    ADJUST      28 rows  11.9%   project sections kept byte-for-byte, pack takes the rest
    DEFER       30 rows  12.8%   project content inside a section the pack also changed
    SKIP         1 row    0.4%   two packs, one installed path (M41 collision)

204 of 235 close automatically. DEFER is 12.8%, not the default. Audited independently
afterwards: 1,225 markdown files compared across the two repos, 203 changed, 0 lost project
knowledge.

TWO RULES THAT ARE LOAD-BEARING, both learned by watching a detector destroy real files:

 1. BURDEN OF PROOF SITS ON THE ENGINE. A line whose origin the corpus cannot prove is
    PRESUMED to be the owner's. An earlier classifier that presumed the opposite reached
    B=174 and destroyed two real files on the way.

 2. DETECTION RUNS ON RAW LINES. `pack_substantive_sha8` in study-existing.sh strips
    `[*_`]` before hashing. That is correct for a hash and catastrophic for detection: it
    turns `E2E_EMAIL` into `E2EEMAIL` and eats `.env.tenant`, which silently un-protected
    two files that carry exactly those tokens. Never reuse that normalization here.

THE HARD INVARIANT is enforced mechanically, on the bytes — once on the composed result before
anything touches disk, and again on the file read back after the write. Three legs, chosen so
they do not share a failure mode (§ fingerprint):

    LINES    every non-trivial line of the ORIGINAL whose origin the corpus cannot prove
    TOKENS   every path token that RESOLVES on disk and is absent from the current pack text
    REGIONS  every anchor block and every bare `## Project-specific` section, verbatim

A file that fails is refused, or rolled back from its backup, and downgraded to DEFER; the run
exits 3 so a rollback can never be reported as success. That layering is not decorative — the
first version of the rollback fixture in scripts/test-merge-decide.sh did not fire at all,
because every leg was derived from the same corpus the decision was, so a corpus that lied made
the decision and its own audit wrong together. The token and region legs exist because of that
failed fixture.

Usage:
    merge-decide.py <target-repo> [--apply] [--report=<path>] [--json=<path>]
                                  [--verbs=OVERRIDE,ENHANCE,ADJUST] [--only=<substr>]
                                  [--conservative] [--additive-only] [--no-ledger] [--quiet]
    merge-decide.py --self-test            # fixture suite, writes nothing outside its tmpdir
    merge-decide.py --verify-pairs=<tsv> --target=<repo>
                                           # audit-setup.sh C2n: which (backup, live) pairs lost
                                           # a line whose origin the corpus cannot prove

Exit: 0 ok / 1 target or report missing / 2 usage / 3 a write failed its invariant check
      (the file was rolled back; the run is reported red so nobody mistakes it for success)
"""

import os
import re
import sys
import json
import shutil
import difflib
import hashlib
import subprocess
import datetime
import time

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(os.path.realpath(__file__))))

# ---------------------------------------------------------------------------------------
# § Canonicalization
# ---------------------------------------------------------------------------------------
# The deploy pipeline emits a snippet/governance reference in at least four spellings, and
# apply-study-decisions.sh rewrites only one of them. Every un-canonicalized spelling
# manufactures a phantom conflict: measured, one spelling class alone forced 5 rows from
# OVERRIDE to DEFER, purely because
#     pack     [`templates/snippets/review-action-plan.md`](../../../snippets/review-action-plan.md).
#     deployed `~/.claude/templates/snippets/review-action-plan.md`.
# are the same reference. Collapse every spelling to one token BEFORE asking the corpus.
#
# NOTE THE ABSENCE of any emphasis/backtick stripping here. See rule 2 in the header.
#
# TWO MORE SPELLINGS ONCE SKILLS WERE REWRITTEN, and both are depth, not content. A pack skill
# writes `../../../../snippets/x.md`; deployed it is `../../templates/snippets/x.md` (folder
# shape) or `../templates/snippets/x.md` (legacy flat). A fixed list of prefixes folded some of
# those to `](«REF»)` and some to `](../«REF»)`, so the flat-shape line read as one the pack never
# wrote. Any run of `../` folds now. And snippets grew SUBDIRECTORIES (`snippets/precedents/
# data.md`), which the old one-segment path never matched at all — the reference stayed raw and
# its two spellings never met. The path after `snippets/` is kept whole, so two `data.md` in two
# subdirectories stay two references.
_SNIPREF = re.compile(r"\[`?([^\]`]*?(?:snippets|governance)/[A-Za-z0-9._/-]+)`?\]\([^)]*\)")
_SNIPREF_TAIL = re.compile(r"(?:snippets|governance)/")
_BAREREF = re.compile(
    r"(?:~/\.claude/templates/|(?:\.\./)*templates/|(?:\.\./)+)?"
    r"(snippets|governance)/((?:[A-Za-z0-9._-]+/)*[A-Za-z0-9._-]+\.md)"
)
# Bump when canon() changes what a line folds to: the provenance corpus is cached on disk by
# HEAD and pack fingerprint, neither of which moves when only this file does.
_CANON_VERSION = "2"
_REFBACKTICK = re.compile(r"`(«REF:[^»]+»)`")

# THE SAME PROBLEM AS _SNIPREF, ONE KIND WIDER — and it appeared the moment the deploy rewriter
# learned more kinds. A pack writes `](../skills/x.md)`; `--migrate-skill-shape` makes the
# installed file `skills/x/SKILL.md` and the rewriter retargets the link; a pack writes
# `](../../performance/ai-patterns/y.md)` and the rewriter drops the pack namespace and points at
# `ai/patterns/`. Every one of those is the framework rewriting its OWN reference, and without a
# canonical spelling C2n reads the rewritten line as a line the merge deleted. MEASURED on a
# turborepo: 4 KNOWLEDGE_LOSS lines in `.claude/commands/refactor.md`, all four of them link
# repairs, nothing lost.
#
# A skill collapses to its NAME, not to its basename: `skills/x.md` and `skills/x/SKILL.md` share
# no basename, and collapsing on `SKILL.md` would make every skill in the tree the same reference.
_PATHPFX = r"(?:~/)?(?:\.\./)*(?:[A-Za-z0-9_.-]+/)*"
# NOTE the name: `_SKILLREF` is already taken further down (a different, narrower regex),
# and defining this one at module level under that name was silently overwritten by it.
_DEPLOY_SKILLREF = re.compile(_PATHPFX + r"skills/([A-Za-z0-9_-]+)(?:/SKILL\.md|\.md)")
# Only Refract's OWN commands — `](../../../../commands/x.md)` from a pack overlay, rewritten to
# `~/.claude/commands/x.md` on deploy. A pack-sibling `../commands/x.md` is NOT this: it names a
# command that really does deploy into `.claude/commands/`, and folding it would hide a project
# citation from the two-condition test.
_FRAMEWORK_CMDREF = re.compile(r"(?:~/\.claude/|(?:\.\./){4})commands/([A-Za-z0-9._-]+\.md)")

# ai-patterns folds to the DEPLOYED SPELLING, not to a basename, and only when a `../` chain says
# the reference is a relative one the rewriter retargets. `](../ai-patterns/x.md)` and
# `](../../performance/ai-patterns/x.md)` (pack forms) and `](../../ai/patterns/x.md)` (what the
# rewriter produces) all name one file and all become `ai/patterns/x.md`.
#
# A BARE `ai/patterns/x.md` — the way an owner writes a citation in prose — is left exactly as it
# is. That distinction is the whole point: collapsing it to `x.md` let the pack corpus account for
# a project citation and opened an OVERRIDE that test-merge-decide.sh § fallback refuses.
_DEPLOY_PATTERNREF = re.compile(
    r"(?:\.\./)+(?:(?!ai-patterns/|ai/patterns/)[A-Za-z0-9_.-]+/)?(?:ai-patterns|ai/patterns)/([A-Za-z0-9._-]+\.md)")


def canon(line):
    """One canonical spelling of a line, for provenance lookup only."""
    line = _SNIPREF.sub(lambda m: "«REF:" + _SNIPREF_TAIL.split(m.group(1))[-1] + "»", line)
    line = _DEPLOY_SKILLREF.sub(lambda m: "«REF:skill:" + m.group(1) + "»", line)
    line = _FRAMEWORK_CMDREF.sub(lambda m: "«REF:cmd:" + m.group(1) + "»", line)
    line = _DEPLOY_PATTERNREF.sub(lambda m: "ai/patterns/" + m.group(1), line)
    line = _BAREREF.sub(lambda m: "«REF:" + m.group(2) + "»", line)
    line = _REFBACKTICK.sub(r"\1", line)
    return line.rstrip()


def canon_token(tok):
    """One canonical spelling of a PATH TOKEN, for pack-membership lookup.

    Same reason canon() exists for lines, and it bit in the same place twice. The packs write
    `../../../snippets/x.md`; the deploy rewrite turns that into `../templates/snippets/x.md`;
    the link TEXT beside it says `templates/snippets/x.md`. Three spellings, one file. Without
    this the "absent from the pack corpus" half of the token test is true for the deployed
    spelling of a framework file, and the invariant refuses to replace a file over a reference
    the framework itself wrote and then rewrote. MEASURED: 3 rows in the reference monorepo
    (backend/commands/refactor.md, observability add-metrics.md and add-tracing.md) were
    refused on exactly this, and the run stopped being idempotent because of it.
    """
    m = _BAREREF.search(tok)
    if m:
        return m.group(1) + "/" + m.group(2)
    # The same three-spellings problem the docstring describes, for the kinds the deploy rewriter
    # learned later. `](../../../../commands/refactor.md)` becomes `~/.claude/commands/…`;
    # `](../skills/x.md)` becomes `skills/x/SKILL.md` after --migrate-skill-shape;
    # `](../../performance/ai-patterns/y.md)` becomes `ai/patterns/y.md`. Each is the framework
    # rewriting its OWN reference, so each needs one canonical spelling or the "absent from the
    # pack corpus" half is true of the deployed one and the invariant refuses a clean replace.
    # DELIBERATELY NARROWER THAN canon()'s line pass, and the fixture is why. A project line
    # citing `ai/patterns/event-bus.md` must stay project-specific: "it RESOLVES here and the
    # packs do not account for it" is the two-condition test, and collapsing that token to its
    # basename lets the pack corpus account for it — which let an OVERRIDE through that
    # test-merge-decide.sh § fallback exists to refuse. So only the spellings that name the SAME
    # file on both sides of a deploy rewrite are folded here:
    #   `skills/x.md` <-> `skills/x/SKILL.md`         (--migrate-skill-shape moved it)
    #   `../../../../commands/x.md` <-> `~/.claude/commands/x.md`  (Refract's own command)
    m = _DEPLOY_SKILLREF.search(tok)
    if m:
        return "skill:" + m.group(1)
    m = _FRAMEWORK_CMDREF.search(tok)
    if m:
        return "framework-command:" + m.group(1)
    m = _DEPLOY_PATTERNREF.search(tok)
    if m:
        return "ai/patterns/" + m.group(1)
    return tok.lstrip("./")


def lhash(line):
    return hashlib.sha1(canon(line).encode("utf-8", "replace")).hexdigest()[:12]


# Lines that carry no evidence either way, so their absence from the corpus proves nothing.
TRIVIAL = re.compile(r"^[\s\-*#>|=+.:,;()\[\]0-9]*$")
_DIGIT_RUN = re.compile(r"\d+")
FENCE = re.compile(r"^\s*```")
# A fence line carries evidence when its INFO STRING says something beyond the language.
# ```ts is structure; ```ts title="src/lib/http.ts" is a claim about this repo. Anything with
# whitespace, `=` or `/` after the backticks is the second kind.
FENCE_INFO = re.compile(r"^\s*```+[A-Za-z0-9_+-]*[\s=/].*\S")
# Markers this engine and apply-study-decisions.sh write themselves. They are framework
# output, so they must never count as unknown-origin project content — otherwise the SECOND
# run reads its own seam markers as owner knowledge and the row flips to DEFER forever.
ENGINE_MARKER = re.compile(r"^\s*<!--\s*setup-project:(merged-from-pack|kept|adjusted)")
ANCHOR_START = re.compile(r"^<!-- project-specific:start -->\s*$")
ANCHOR_END = re.compile(r"^<!-- project-specific:end -->\s*$")

# --- Lines apply-anchors.sh REGENERATES on every run -------------------------------------
#
# THE DEFECT THIS CLOSES, measured on the reference monorepo. Phase 4.6 (apply-anchors.sh, hard contract
# M25) rewrites the `> Cite-able sources:` line of every anchor block from the values the
# CURRENT run resolved. On that repo the old value was `top-level: src/.` and `src/` does not
# exist — the real dirs are apps/, libs/, chrome-extension/ — so the repair was correct and
# 176 artifacts carried a false citation before it. Phase 5 C2n then called each of those 227
# repairs a KNOWLEDGE_LOSS, because the REGIONS leg protects an anchor block verbatim, and
# ordered the file restored from the backup: 227 of the audit's 255 failures, 89%, and the
# printed remedy would have re-installed the lie. Phase 4.6 and Phase 5 were in mechanical
# opposition and /setup-project could not exit 0 on that repo no matter how well it worked.
#
# THE RULE. An anchor line whose shape apply-anchors.sh emits is MACHINE OUTPUT with a value
# slot. It is protected by SHAPE, not by VALUE: the line must still be there, and its value
# may differ, because the phase whose job is to write it ran between the backup and the live
# file. Anything else inside the block — a hand-added bullet, a note the owner wrote — has no
# generated shape, is not matched here, and stays protected verbatim as before.
#
# WHY THIS CANNOT GO BLIND. The excuse is conditional on the shape being PRESENT in the
# result. Drop the anchor block wholesale and every key disappears with it, so every line
# reads as lost and the REGION violation fires exactly as it did before. Fixture:
# scripts/test-merge-decide.sh § 6.
ANCHOR_GEN_RE = re.compile(
    r"^>\s*Cite-able sources:"
    r"|^>\s*Auto-populated by\b"
    r"|^>\s*-\s*\*\*(?:Architecture|Naming|Testing|Data access|Error handling|"
    r"Detected load-bearing idioms|Stack placeholders pending|"
    r"Where this applies here|Relevance UNCONFIRMED|Project facts)\*\*"
    r"|^##\s+Project-specific \(auto-generated"
)
# The short block: one pointer to codebase-profile.md in place of the facets, the idioms, the header
# and the source list. A result that carries it was rewritten by apply-anchors.sh, which keeps every
# line it did not write, so the generated lines of the long form are not owed to that result. With
# no pointer in the result they still are, by shape.
ANCHOR_POINTER = re.compile(r"^>\s*-\s*\*\*Project facts\*\*")
QUOTE_BLANK = re.compile(r"^>\s*$")


def anchor_gen_key(line):
    """The shape-key of a line apply-anchors.sh regenerates, or None for everything else."""
    m = ANCHOR_GEN_RE.match(line)
    if not m:
        return None
    return "\u00abanchor-gen\u00bb" + re.sub(r"\s+", " ", m.group(0)).strip().lower()


def gcanon(line):
    """canon(), except a regenerated anchor line collapses to its shape-key.

    Every comparison in verify_invariant runs in this space, so the excuse is applied once,
    consistently, to the multiset test, the region test, the contiguity test and the order
    test at the same time — rather than four times with four chances to disagree.
    """
    k = anchor_gen_key(line)
    return k if k else canon(line)


def is_trivial(line):
    """True when a line is pure markdown structure and carries no measurable content.

    `---`, `|---|---|`, `1.`, `> ` — their absence from the corpus proves nothing, so treating
    them as evidence would defer every row.

    BUT A ROW OF NUMBERS IS DATA, NOT STRUCTURE. The character class alone matched
    `| 41 | 220 | 1800 |` — a markdown table row of pure numbers — which made it invisible to
    ALL THREE legs of the invariant at once: not a line (not evidence), no path token, no
    identifier, no region. DEMONSTRATED: three real-shaped capacity rows injected into an
    OVERRIDE target were silently deleted, no violation was raised, and `_merge-decisions.md`
    recorded "all 34 target line(s) this replaces are verbatim historical pack text" — false
    for exactly those three, which were never examined. Latency, cost, capacity, throughput
    and date tables are all this shape. Two or more numbers, or one number of two digits or
    more, is content; a single digit is a list marker.
    """
    if not TRIVIAL.match(line):
        return False
    runs = _DIGIT_RUN.findall(line)
    if len(runs) >= 2 or any(len(r) >= 2 for r in runs):
        return False
    return True


def is_evidence(line):
    """True when a line's absence from the corpus is meaningful."""
    if ENGINE_MARKER.match(line):
        return False
    if FENCE.match(line):
        return bool(FENCE_INFO.match(line))
    return not is_trivial(line)


# ---------------------------------------------------------------------------------------
# § Token vocabulary — kept in sync with study-existing.sh KNOW_* and audit-setup.sh C2n
# ---------------------------------------------------------------------------------------
SRC_EXT = (
    "ts|tsx|js|jsx|mjs|cjs|vue|svelte|py|go|rb|php|java|kt|kts|swift|scala|rs|cs|"
    "cpp|hpp|ex|exs|dart|sql|prisma|graphql|proto|tf|yaml|yml|json|toml|env|sh|md|css|scss|html"
)
PATH_RE = re.compile(r"[A-Za-z0-9_@.*-]+(?:/[A-Za-z0-9_@.*-]+)+\.(?:%s)\b" % SRC_EXT)
DOTFILE_RE = re.compile(r"(?<![\w./])\.[a-z][a-z0-9]*(?:\.[a-z0-9]+)+")
FILE_RE = re.compile(r"(?<![\w/.])[A-Za-z0-9_.-]+\.(?:%s)\b" % SRC_EXT)
IDENT_RE = re.compile(
    r"[A-Z][a-z0-9]+[A-Z][A-Za-z0-9]*|[A-Z][A-Z0-9]*_[A-Z0-9_]+|"
    r"[a-z][a-z0-9]*_[a-z0-9_]+|[A-Z][A-Za-z0-9]*(?:-[A-Z][A-Za-z0-9]*)+"
)
URL_RE = re.compile(r"https?://[^\s`)\]>,]+|localhost:\d+|127\.0\.0\.1:\d+|:\d{4,5}\b")
MARKER_RE = re.compile(
    r"project-specific:start|_refresh-decisions\.md|^##+\s*Project-specific|"
    r"\bADR-\d+|docs/adr/\d|ai/decisions/\d",
    re.I | re.M,
)
DEICTIC_RE = re.compile(
    r"\bthis (repo|repository|app|project|codebase|service|product)\b|"
    r"\bour (repo|app|project|codebase|stack|convention)\b|"
    r"\bin v[12]\b|\bv[12]'s\b|\bdon'?t exist in v[12]\b",
    re.I,
)
REPO_SHAPED = re.compile(
    r"^(apps|libs|src|packages|app|lib|components|modules|services|server|"
    r"client|pages|routes|prisma|migrations|config|scripts|test|tests)/"
)


# ---------------------------------------------------------------------------------------
# § Provenance corpus
# ---------------------------------------------------------------------------------------
# Built from claude-config's own git history: every distinct line that ever appeared in any
# *.md blob at any commit. A target line found here was written by the framework, so deleting
# it loses nothing the framework cannot put back. A line NOT found here is presumed to be the
# owner's.
#
# KNOWN LIMITATION, stated out loud rather than discovered later: the packs were authored
# partly by mining these very repos, so the corpus contains some of the owner's real
# identifiers -- `libs/database/src/repository/data-access.ts` ships in a historical pack as
# an "e.g.". A line with pack provenance therefore proves "the framework wrote this", not
# "this is not about your project". For a REPLACE decision that is the correct semantics: the
# framework may put back what the framework wrote.

class Corpus:
    def __init__(self, hashes, pack_paths, pack_idents, source, commits=0, blobs=0, lines=0,
                 pack_paths_current=None):
        self.hashes = hashes
        self.pack_paths = pack_paths
        self.pack_idents = pack_idents
        # Built from the pack files ON DISK, never from git history. The invariant check
        # leans on this one so that a corrupt, stale or absent history cannot widen what the
        # engine is willing to delete. See § verify_invariant.
        self.pack_paths_current = pack_paths_current if pack_paths_current is not None else set()
        self.source = source            # "git" | "packs-only" | "cache"
        self.commits, self.blobs, self.lines = commits, blobs, lines

    def wrote(self, line):
        return lhash(line) in self.hashes

    @property
    def degraded(self):
        return self.source == "packs-only"


def _git_root_for_packs(packs_root):
    """Find the real claude-config checkout even when invoked through ~/.claude symlinks.

    ~/.claude/scripts is a directory of per-file symlinks and ~/.claude/templates/packs is a
    symlink into the repo, so `dirname $0/..` lands on ~/.claude, which has no git history.
    Resolving the packs symlink is what gets us back to the checkout.
    """
    for cand in (REPO_ROOT, os.path.realpath(packs_root)):
        d = cand
        for _ in range(8):
            # `.git` is a FILE in a linked worktree (`gitdir: …`), and `git -C` reads it the same
            # way. Testing for a directory alone degraded every run from a worktree to packs-only
            # provenance — silently more DEFERs, and project blocks judged against less history.
            if os.path.exists(os.path.join(d, ".git")):
                return d
            nd = os.path.dirname(d)
            if nd == d:
                break
            d = nd
    return None


def _packs_fingerprint(packs_root):
    """A digest of the pack set ON DISK: which files, how big, when last written.

    THE CACHE USED TO BE KEYED ON claude-config's HEAD SHA ALONE, and that is wrong in two
    directions at once. `--packs-root=<some other dir>` reported "Provenance: git — 139716
    canonical line(s)" and decided against the WRONG PACK SET — reproduced with an empty
    directory, which should have degraded the run to almost nothing and instead reused a full
    corpus. And uncommitted edits to the packs were invisible to `pack_paths_current`, which
    is the set the invariant's TOKEN leg leans on, so editing a pack and re-running graded
    against the committed text. Path, size and mtime are enough to notice both.
    """
    h = hashlib.sha1()
    h.update(os.path.realpath(packs_root).encode("utf-8", "replace"))
    try:
        for dirpath, dirnames, filenames in sorted(os.walk(packs_root, followlinks=True)):
            dirnames[:] = sorted(d for d in dirnames if not d.startswith("."))
            for fn in sorted(filenames):
                if not fn.endswith(".md"):
                    continue
                fp = os.path.join(dirpath, fn)
                try:
                    st = os.stat(fp)
                except OSError:
                    continue
                h.update(("%s|%d|%d\n" % (os.path.relpath(fp, packs_root).replace(os.sep, "/"), st.st_size,
                                          st.st_mtime_ns)).encode("utf-8", "replace"))
    except OSError:
        pass
    return h.hexdigest()[:12]


def _cache_dir(git_root):
    env = os.environ.get("REFRACT_PROVENANCE_CACHE")
    if env:
        return env
    base = git_root or REPO_ROOT
    return os.path.join(base, "tmp", "provenance")


def build_corpus(packs_root, use_git=True, quiet=False, rebuild=False):
    git_root = _git_root_for_packs(packs_root) if use_git else None
    head = None
    if git_root:
        try:
            head = subprocess.run(
                ["git", "-C", git_root, "rev-parse", "HEAD"],
                capture_output=True, text=True, check=True, timeout=30,
            ).stdout.strip()[:12]
        except Exception:
            git_root = None

    cdir = _cache_dir(git_root)
    cpath = os.path.join(cdir, "corpus-%s-%s-c%s.json" % (head or "none", _packs_fingerprint(packs_root),
                                                        _CANON_VERSION))
    if head and not rebuild and os.path.isfile(cpath):
        try:
            with open(cpath, encoding="utf-8") as f:
                d = json.load(f)
            return Corpus(set(d["h"]), set(d["p"]), set(d["i"]), "git",
                          d.get("commits", 0), d.get("blobs", 0), d.get("lines", 0),
                          set(d.get("pc", ())))
        except Exception:
            pass

    lines = set()
    commits = blobs = 0
    if git_root:
        if not quiet:
            sys.stderr.write("  building provenance corpus from %s git history (one-off, cached)...\n" % os.path.basename(git_root))
        try:
            revs = subprocess.run(["git", "-C", git_root, "rev-list", "HEAD"],
                                  capture_output=True, text=True, check=True, timeout=120).stdout.split()
            commits = len(revs)
            shas = set()
            # One `ls-tree` per commit is the honest enumeration; it is also the slow part,
            # which is exactly why the result is cached by HEAD sha.
            for c in revs:
                out = subprocess.run(["git", "-C", git_root, "ls-tree", "-r", c],
                                     capture_output=True, text=True, timeout=60).stdout
                for ln in out.splitlines():
                    parts = ln.split("\t", 1)
                    if len(parts) != 2 or not parts[1].endswith(".md"):
                        continue
                    f = parts[0].split()
                    if len(f) >= 3:
                        shas.add(f[2])
            blobs = len(shas)
            batch = subprocess.run(["git", "-C", git_root, "cat-file", "--batch"],
                                   input="\n".join(sorted(shas)), capture_output=True,
                                   text=True, timeout=300).stdout
            # `--batch` output is `<sha> blob <size>\n<contents>\n` repeated; splitting on the
            # header shape is enough because a header line can never be markdown content.
            for ln in batch.splitlines():
                if re.match(r"^[0-9a-f]{40} (blob|tree|commit|tag) \d+$", ln):
                    continue
                lines.add(canon(ln))
        except Exception as e:
            if not quiet:
                sys.stderr.write("  WARN provenance corpus from git failed (%s) — degrading to packs-only\n" % e)
            git_root = None

    # Current pack text always joins the corpus. Under --no-git it IS the corpus, which makes
    # the engine strictly more conservative (fewer proven lines -> fewer OVERRIDEs, more
    # DEFERs). Degrading toward caution is the only safe direction for this failure.
    pack_text_lines = []
    for dirpath, dirnames, filenames in os.walk(packs_root, followlinks=True):
        dirnames[:] = [d for d in dirnames if not d.startswith(".")]
        for fn in filenames:
            if not fn.endswith(".md"):
                continue
            try:
                with open(os.path.join(dirpath, fn), encoding="utf-8", errors="replace") as f:
                    for ln in f:
                        c = canon(ln.rstrip("\n"))
                        lines.add(c)
                        pack_text_lines.append(c)
            except OSError:
                continue

    lines.discard("")
    hashes = {hashlib.sha1(l.encode("utf-8", "replace")).hexdigest()[:12] for l in lines}

    # The pack-corpus token sets. These are what stop a fingerprint rule firing on a path or
    # identifier the framework itself shipped -- the defect that produced 2/20 false positives
    # on the first validation panel (`ai/patterns/api-contract.md` resolves on disk only
    # because the framework installed it). Built from the FULL historical corpus, not just the
    # current packs, because a path can ship as an "e.g." in one release and be dropped in the
    # next while the deployed file still carries it.
    blob = "\n".join(lines)
    pack_paths = set(PATH_RE.findall(blob)) | set(DOTFILE_RE.findall(blob)) | set(FILE_RE.findall(blob))
    pack_paths = {canon_token(p) for p in pack_paths}
    pack_idents = set(IDENT_RE.findall(blob))

    cur_blob = "\n".join(pack_text_lines)
    pack_paths_current = {canon_token(p) for p in
                          (set(PATH_RE.findall(cur_blob)) | set(DOTFILE_RE.findall(cur_blob))
                           | set(FILE_RE.findall(cur_blob)))}
    corpus = Corpus(hashes, pack_paths, pack_idents, "git" if git_root else "packs-only",
                    commits, blobs, len(lines), pack_paths_current)
    if git_root and head:
        try:
            os.makedirs(cdir, exist_ok=True)
            tmp = cpath + ".tmp"
            with open(tmp, "w", encoding="utf-8") as f:
                json.dump({"h": sorted(hashes), "p": sorted(pack_paths), "i": sorted(pack_idents),
                           "pc": sorted(pack_paths_current),
                           "commits": commits, "blobs": blobs, "lines": len(lines)}, f)
            os.replace(tmp, cpath)
        except OSError:
            pass
    return corpus


# ---------------------------------------------------------------------------------------
# § File model — anchors, sections
# ---------------------------------------------------------------------------------------
H2 = re.compile(r"^##\s+(.*?)\s*$")
FENCE_LINE = re.compile(r"^\s*```")
PROJECT_HEADING = re.compile(r"^##\s+project-specific\b", re.I)


def sec_key(heading_text):
    return re.sub(r"[*_`]", "", heading_text).strip().lower()


def split_anchors(text):
    """Return (body_without_anchor_blocks, [anchor_block_texts]).

    Mirrors stripped_target() in study-existing.sh, including its swallow of the single
    blank line the injection appends, so the two agree on what "the pack-derived content"
    of a deployed file is.
    """
    body, anchors, cur = [], [], None
    drop_blank = fence = False
    for ln in text.split("\n"):
        if cur is None and FENCE_LINE.match(ln):
            fence = not fence        # a marker inside a fence documents the convention
        if cur is not None:
            cur.append(ln)
            if ANCHOR_END.match(ln):
                anchors.append("\n".join(cur))
                cur = None
                drop_blank = True
            continue
        if not fence and ANCHOR_START.match(ln):
            cur = [ln]
            continue
        if drop_blank and not ln.strip():
            drop_blank = False
            continue
        drop_blank = False
        body.append(ln)
    if cur is not None:               # unterminated marker — keep the bytes, protect them
        anchors.append("\n".join(cur))
    return "\n".join(body), anchors


def section_spans(lines):
    """[(key, heading_line_or_None, start, end)] over a line list; preamble first."""
    spans, cur_key, cur_head, start = [], "«preamble»", None, 0
    for i, ln in enumerate(lines):
        m = H2.match(ln)
        if m:
            spans.append((cur_key, cur_head, start, i))
            cur_key, cur_head, start = sec_key(m.group(1)), ln, i
    spans.append((cur_key, cur_head, start, len(lines)))
    return [s for s in spans if s[2] < s[3] or s[1] is not None]


def project_regions(text):
    """Every region of a file that is protected WITHOUT asking the corpus anything.

    Two kinds, and the second exists because the first is not enough:
      * the `<!-- project-specific:start --> ... :end -->` block apply-anchors.sh writes;
      * a bare `## Project-specific ...` heading section with no markers around it.
    MEASURED: the reference monorepo carries the heading in 274 artifacts and the markers in only 254.
    Twenty files hold hand-extended blocks that the anchor strip walks straight past and an
    override would delete — one of them documents the repo's entire tenant-resolution chain.
    """
    body, anchors = split_anchors(text)
    regions = [("anchor", "«anchor»", a) for a in anchors]
    lines = body.split("\n")
    for k, head, a, b in section_spans(lines):
        if head and PROJECT_HEADING.match(head):
            chunk = lines[a:b]
            # A REGION ENDS WHERE A NEW H1 BEGINS. section_spans splits on `## ` alone, so a
            # project block written ABOVE the pack's own document title swallows that title
            # and everything under it: ai/patterns/structured-logging.md's
            # `## Project-specific (<Project> V1)` ran from line 17 to line 73 and the last
            # three lines of it were `# Pattern: Structured Logging` and the pack's own
            # one-line summary. Protecting those as OWNER content is wrong twice over — they
            # are pack text, and it forces any composer that de-duplicates the title into a
            # false "region shredded" violation. The owner's block is what precedes the title.
            for i in range(1, len(chunk)):
                if chunk[i].startswith("# "):
                    chunk = chunk[:i]
                    break
            while chunk and (not chunk[-1].strip() or chunk[-1].strip() == "---"):
                chunk.pop()
            regions.append(("heading", k, "\n".join(chunk)))
    return regions


def project_heading_sections(lines):
    """Keys of `## Project-specific ...` sections that are NOT inside an anchor block.

    MEASURED: the reference monorepo has 274 artifacts carrying a `## Project-specific` heading but only
    254 carrying `<!-- project-specific:start -->`. Twenty files hold hand-extended blocks the
    anchor strip does not protect, and an override would delete them. The heading is therefore
    treated as a protected region in its own right.
    """
    return {k for (k, h, s, e) in section_spans(lines) if h and PROJECT_HEADING.match(h)}


# ---------------------------------------------------------------------------------------
# § Deploy-time rewrites — MUST stay in step with apply-study-decisions.sh
# ---------------------------------------------------------------------------------------
# CONTRACT (ratcheted by scripts/lint-setup-contracts.sh Rule 7): pack sources link to
# ../../../snippets/ and ../../../governance/, which resolve under templates/packs/*/commands/
# but not under a target's .claude/commands/ — and pack SKILLS to ../../../../snippets/, one
# level deeper. Any writer of pack content into a target must apply the same rewrites, or the
# file it just wrote re-flags as MERGE on the next run forever.
_DEPLOY_SNIP = [
    (re.compile(r"\]\(\.\./\.\./\.\./snippets/"), "](../templates/snippets/"),
    (re.compile(r"\]\(\.\./\.\./\.\./governance/"), "](../templates/governance/"),
    # A command/agent's link to REFRACT'S OWN command — the file never deploys; apply-study-decisions.sh
    # rewrite_deployed_command_links sends it to ~/.claude/commands/, so this writer must too (Rule 7).
    (re.compile(r"\]\(\.\./\.\./\.\./\.\./commands/"), "](~/.claude/commands/"),
]
# SKILLS SIT ONE LEVEL DEEPER. A pack skill is templates/packs/<p>/skills/<name>/SKILL.md, so it
# links the snippets with FOUR `../`, and the three-level rule above never matched it — 59 links
# shipped dead, every security detector's verification contract and every database skill's
# precedents among them. Where the deployed copy lives depends on the shape the PROJECT carries:
# `../../templates/` from `.claude/skills/<name>/SKILL.md`, `../templates/` from the legacy flat
# `.claude/skills/<name>.md`. Same literal as apply-study-decisions.sh rewrite_skill_snippet_links.
# `](../../../../../commands/x.md)` is the skill-depth spelling of a link to Refract's OWN command,
# which never deploys; apply-study-decisions.sh sends it where the command really lives.
_DEPLOY_SKILL_SNIP = re.compile(r"\]\((?:\.\./){4}(snippets|governance)/")
_DEPLOY_SKILL_FWCMD = re.compile(r"\]\((?:\.\./){5}commands/")
_SKILLREF = re.compile(r"skills/([A-Za-z0-9_-]+)/SKILL\.md")


def skill_templates_prefix(tgt_path):
    """`../../templates` for the folder shape (and when the path is unknown), `../templates` flat."""
    if tgt_path and not tgt_path.replace(os.sep, "/").endswith("/SKILL.md"):
        return "../templates"
    return "../../templates"


def rewrite_deployed(text, kind, target_root, tgt_path=None):
    """Apply the deploy rewrites: snippet/governance links, and skill cross-references.

    `tgt_path` is the installed file the text is for. Only skills need it — a skill has two
    legal shapes at two depths — and without it the canonical folder shape is assumed.

    The skill rewrite only ever points a reference at a file that EXISTS: canonical form is
    left alone whenever it resolves, and the flat form is used only when the flat twin is the
    one on disk. It never invents a link.
    """
    # Rules and lenses sit at the same depth as commands (`.claude/<kind>/x.md`) and link the
    # snippets the same three levels up; leaving them out wrote a merged lens's links dead and made
    # every later refresh re-merge it (measured: `.claude/lenses/review-backend.md` OVERRIDDEN again
    # on the second run).
    if kind in ("commands", "agents", "rules", "lenses"):
        for rx, rep in _DEPLOY_SNIP:
            text = rx.sub(rep, text)
    elif kind == "skills":
        pfx = skill_templates_prefix(tgt_path)
        text = _DEPLOY_SKILL_SNIP.sub(lambda m: "](%s/%s/" % (pfx, m.group(1)), text)
        text = _DEPLOY_SKILL_FWCMD.sub("](~/.claude/commands/", text)

    def fix(m):
        name = m.group(1)
        if os.path.isfile(os.path.join(target_root, ".claude", "skills", name, "SKILL.md")):
            return m.group(0)
        if os.path.isfile(os.path.join(target_root, ".claude", "skills", name + ".md")):
            return "skills/%s.md" % name
        return m.group(0)

    return _SKILLREF.sub(fix, text)


# ---------------------------------------------------------------------------------------
# § Target resolution — by IDENTITY, not by path (M40)
# ---------------------------------------------------------------------------------------
def artifact_identity(base):
    return (os.path.basename(os.path.dirname(base)) + ".md") if base.endswith("/SKILL.md") else os.path.basename(base)


def target_dir_for_kind(target, kind):
    return {
        "commands": os.path.join(target, ".claude", "commands"),
        "agents": os.path.join(target, ".claude", "agents"),
        "skills": os.path.join(target, ".claude", "skills"),
        "rules": os.path.join(target, ".claude", "rules"),
        "ai-patterns": os.path.join(target, "ai", "patterns"),
    }.get(kind, os.path.join(target, ".claude", kind))


# ---------------------------------------------------------------------------------------
# § Restructured procedures — lane presets and the files they superseded
# ---------------------------------------------------------------------------------------
# A stack pack's command carrying this heading is a LANE PRESET: a thin entry point onto the
# orchestrator that owns the bare name (delivery's /add-feature). Its old procedure was cut into
# the lane skill the section names, and the preset installs as `<name>.<pack>.md`
# (phase-4.2-apply.md § Track order). study-existing.sh and apply-study-decisions.sh read the
# same heading.
MOVED_PROCEDURE_HEADING = "## Where the procedure that lived here went"
_LANE_DEST_RE = re.compile(r"`(\.claude/skills/[A-Za-z0-9._-]+/SKILL\.md)`")


def lane_preset_destination(path):
    """None when `path` is not a lane preset; else the installed path its procedure moved to
    ("" when the section names none)."""
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            lines = f.read().split("\n")
    except OSError:
        return None
    if MOVED_PROCEDURE_HEADING not in lines:
        return None
    for l in lines[lines.index(MOVED_PROCEDURE_HEADING) + 1:]:
        if l.startswith("## "):
            break
        m = _LANE_DEST_RE.search(l)
        if m:
            return m.group(1)
    return ""


def install_base(kind, base, pack=None, packs_root=None):
    """The installed name of a pack artifact: `<name>.<pack>.md` for a lane preset."""
    if kind == "commands" and pack and packs_root and base.endswith(".md") and \
            lane_preset_destination(os.path.join(packs_root, pack, kind, base)) is not None:
        return base[:-3] + "." + pack + ".md"
    return base


def resolve_target(target, kind, base, pack=None, packs_root=None):
    base = install_base(kind, base, pack, packs_root)
    d = target_dir_for_kind(target, kind)
    if kind != "skills":
        p = os.path.join(d, base)
        return p if os.path.isfile(p) else None
    name = artifact_identity(base)[:-3]
    for p in (os.path.join(d, name, "SKILL.md"), os.path.join(d, name + ".md")):
        if os.path.isfile(p):
            return p
    return None


_FM_DESC = re.compile(r"^description:\s*(.+?)\s*$")


def _frontmatter_desc(text):
    lines = text.split("\n")
    if not lines or lines[0].strip() != "---":
        return None
    for l in lines[1:]:
        if l.strip() == "---":
            return None
        m = _FM_DESC.match(l)
        if m:
            return m.group(1)
    return None


_FM_FIELD = re.compile(r"^([A-Za-z][A-Za-z0-9_-]*):\s*(.*)$")


def frontmatter_fields(text):
    """The frontmatter block as {field: value}. Empty when there is no frontmatter."""
    lines = text.split("\n")
    if not lines or lines[0].strip() != "---":
        return {}
    out = {}
    for l in lines[1:]:
        if l.strip() == "---":
            break
        m = _FM_FIELD.match(l)
        if m:
            out[m.group(1)] = m.group(2).strip()
    return out


def carry_target_only_frontmatter(result_text, tgt_raw):
    """Put back any frontmatter key the TARGET had and the composed result does not.

    🔴 EVERY COMPOSE STARTS FROM THE PACK, SO IT INHERITS THE PACK'S KEY SET — AND SILENTLY
    DROPS WHATEVER THE PROJECT ADDED.

    The body is protected: unknown-origin lines are preserved byte-for-byte and the invariant
    refuses a write that loses one. Frontmatter had no such protection, and it is where the
    load-bearing per-project keys live.

    📏 Reproduced on two repos on 2026-09-06. A `paths:` block scoping a rule to this project's
    source root — a key the pack does not carry — was stripped by the apply. Claude Code delivers
    an unimported rule only on a `paths:` match, so the rule went from loading on the right files
    to loading on NO turn. Both times a human had just repaired it; both times the next apply
    undid the repair, and nothing in the run said so.

    Pack wins on shared keys (that is the merge contract). Target-only keys are additive and are
    carried back in the order the target had them.
    """
    if not result_text.startswith("---\n") or not tgt_raw.startswith("---\n"):
        return result_text
    res_keys = set(frontmatter_fields(result_text))
    tgt_lines = tgt_raw.split("\n")
    try:
        tgt_end = tgt_lines.index("---", 1)
    except ValueError:
        return result_text

    carried, i = [], 1
    while i < tgt_end:
        m = _FM_FIELD.match(tgt_lines[i])
        if m and m.group(1) not in res_keys:
            carried.append(tgt_lines[i])
            i += 1
            # a block value keeps its continuation lines (`paths:` + its list items)
            while i < tgt_end and (tgt_lines[i].startswith((" ", "\t"))
                                   or tgt_lines[i].lstrip().startswith("- ")):
                carried.append(tgt_lines[i]); i += 1
            continue
        i += 1
    if not carried:
        return result_text

    res_lines = result_text.split("\n")
    try:
        res_end = res_lines.index("---", 1)
    except ValueError:
        return result_text
    return "\n".join(res_lines[:res_end] + carried + res_lines[res_end:])


_PATHS_ORIGIN = re.compile(r"^paths-origin:[ \t]*pack-default-([0-9a-f]+)[ \t]*$")


def _is_pack_default_scope(lines, ent):
    """True when the `paths:` entry in `lines` is the pack's source default, unedited.

    Same contract as scope-rules.sh is_pack_default: a `paths-origin: pack-default-<sha8>` line
    whose <sha8> is sha1 over the block's globs (one per line, newline-terminated)."""
    span = next(((a, b) for k, a, b in ent if k == "paths"), None)
    mark = next((lines[a] for k, a, b in ent if k == "paths-origin"), "")
    m = _PATHS_ORIGIN.match(mark.strip())
    if not span or not m:
        return False
    globs = [l.strip()[1:].strip().strip("\"'") for l in lines[span[0] + 1:span[1]]
             if l.strip().startswith("-")]
    return bool(globs) and hashlib.sha1(
        ("\n".join(globs) + "\n").encode()).hexdigest()[:8] == m.group(1)


def keep_owner_scope(result_text, tgt_raw):
    """A `paths:` block the TARGET carries wins over the pack's — unless it is the pack's default.

    🔴 PACK RULES NOW SHIP A `paths:` AT SOURCE, SO "PACK WINS ON SHARED KEYS" WOULD RE-WIDEN EVERY
    SCOPED RULE ON THE NEXT MERGE.

    The source default is deliberately broad (source + config file shapes) and is marked
    `paths-origin: pack-default-<sha8>` so the install-time scopers may narrow it to this
    project's tree. Once narrowed — or written by the owner — the block is project knowledge.
    carry_target_only_frontmatter carries a key back only when the pack lacks it, which was true
    of `paths:` until the packs got one; without this, a merge would overwrite the project's
    `apps/api/src/**` with the pack's default and re-attach the marker, and the next scoping pass
    would then narrow a block the owner wrote. The target's block is kept whenever it is NOT the
    pack's unedited default; the result's marker goes with the pack's block.
    """
    t_lines = tgt_raw.split("\n")
    t_ent = _frontmatter_entries(t_lines)
    if not t_ent or not any(k == "paths" for k, _a, _b in t_ent):
        return result_text
    if _is_pack_default_scope(t_lines, t_ent):
        return result_text
    r_lines = result_text.split("\n")
    r_ent = _frontmatter_entries(r_lines)
    if not r_ent:
        return result_text
    t_span = next((a, b) for k, a, b in t_ent if k == "paths")
    t_block = t_lines[t_span[0]:t_span[1]]
    out, placed = [], False
    drop = {i for k, a, b in r_ent if k in ("paths", "paths-origin") for i in range(a, b)}
    first_paths = next((a for k, a, b in r_ent if k == "paths"), None)
    for i, l in enumerate(r_lines):
        if i == first_paths and not placed:
            out.extend(t_block); placed = True
        if i in drop:
            continue
        out.append(l)
    if not placed:      # the result had no `paths:` (carry_target_only_frontmatter adds it)
        return result_text
    return "\n".join(out)


def keep_rule_loading(result_text, tgt_raw, kind):
    """A rule the project loads on every turn (no `paths:`) is never made path-scoped by a merge.

    🔴 THE PACK RULES NOW SHIP A DEFAULT `paths:`. Composing from the pack hands that block to an
    installed rule that had none, and the rule silently stops loading on every turn — it loads only
    when a matching file is read. MEASURED on a real refresh dry run: `ui-principles.md`, one of the
    project's always-loaded rules, would have been re-scoped this way. When the loading changes it is
    the person's decision, not the merge's: the block is left out and returned so the record lists it.

    Returns (result_text, [the pack's globs that were left out]).
    """
    if kind != "rules":
        return result_text, []
    t_ent = _frontmatter_entries(tgt_raw.split("\n")) or []
    if any(k in ("paths", "globs") for k, _a, _b in t_ent):
        return result_text, []
    r_lines = result_text.split("\n")
    r_ent = _frontmatter_entries(r_lines) or []
    span = next(((a, b) for k, a, b in r_ent if k in ("paths", "globs")), None)
    if not span:
        return result_text, []
    globs = [l.strip()[1:].strip().strip("\"'") for l in r_lines[span[0] + 1:span[1]]
             if l.strip().startswith("-")]
    drop = {i for k, a, b in r_ent if k in ("paths", "globs", "paths-origin") for i in range(a, b)}
    return "\n".join(l for i, l in enumerate(r_lines) if i not in drop), globs or ["(inline)"]


class _WithBase(object):
    """A corpus that also knows the base version's lines (pack text by definition)."""
    def __init__(self, corpus, base_text):
        self._c = corpus
        self._b = {lhash(l) for l in base_text.split("\n") if l.strip()}
        self.pack_paths, self.pack_idents = corpus.pack_paths, corpus.pack_idents
        self.pack_paths_current = corpus.pack_paths_current

    def wrote(self, line):
        return self._c.wrote(line) or lhash(line) in self._b

    def in_base(self, line):
        """In the exact base: pack text this copy was made from (MARKER-shaped or not)."""
        return lhash(line) in self._b

    def __getattr__(self, k):
        return getattr(self._c, k)


def merge3_note(rec):
    """The ledger's half of a three-way merge: what a person should look at, so it outlives the
    run's record (R3: a pack line that asks the person is listed, never silent)."""
    bits = []
    if rec.get("merge_conflicts"):
        bits.append("%d conflict(s) kept the project's side" % len(rec["merge_conflicts"]))
    if rec.get("ask_lines_added"):
        bits.append("pack lines that ask or wait for the person arrived: %s"
                    % " | ".join(rec["ask_lines_added"][:3]))
    if rec.get("must_changed"):
        bits.append("a MUST the pack changed: %s" % " | ".join(rec["must_changed"][:2]))
    return ("; DECISIONS FOR THE PERSON: " + "; ".join(bits)) if bits else ""


def scope_note(rec):
    """The ledger's half of a declined rescoping (see keep_rule_loading)."""
    g = rec.get("scope_decision")
    if not g:
        return ""
    return ("; DECISION FOR THE PERSON: the pack scopes this rule to %s — left out, it loads on "
            "every turn here; copy the pack's paths: block into the rule to adopt it" % ", ".join(g[:6]))


def finish_frontmatter(result, pack_norm, kind, target, tgt, tgt_raw, rec):
    """Every compose path ends here, so none of them can lose a key the project wrote.

    The ADJUST fallback once skipped this step: an OVERRIDE refused by the invariant was
    recomposed as ADJUST and written WITHOUT the target-only frontmatter, so a rule's own
    `paths:` was dropped on exactly the rows the fallback rescued."""
    result = drop_shadowed_frontmatter(result, rewrite_deployed(pack_norm, kind, target, tgt))
    result = carry_target_only_frontmatter(result, tgt_raw)
    result = keep_owner_scope(result, tgt_raw)
    result, left_out = keep_rule_loading(result, tgt_raw, kind)
    if left_out:
        rec["scope_decision"] = left_out
    if not result.endswith("\n"):
        result += "\n"
    return result


def _frontmatter_entries(lines):
    """[(key, start, end)] for each top-level key in lines[1:closing `---`], continuation
    lines included in its span. None when there is no closed frontmatter."""
    if not lines or lines[0].strip() != "---":
        return None
    try:
        end = next(i for i in range(1, len(lines)) if lines[i].strip() == "---")
    except StopIteration:
        return None
    out, i = [], 1
    while i < end:
        m = _FM_FIELD.match(lines[i])
        if not m:
            i += 1
            continue
        j = i + 1
        while j < end and (lines[j].startswith((" ", "\t")) or lines[j].lstrip().startswith("- ")):
            j += 1
        out.append((m.group(1), i, j))
        i = j
    return out


def drop_shadowed_frontmatter(result_text, pack_norm):
    """Keep ONE copy of every frontmatter key the pack carries — the pack's.

    🔴 compose_adjust WEAVES THE PREAMBLE, AND THE FRONTMATTER IS PART OF THE PREAMBLE. A
    target `description:` the corpus cannot attribute — an older pack wording, re-quoted —
    reads to weave_section as the owner's line and is carried in next to the pack's own
    `description:`. Every line survives; YAML refuses the file ("duplicated mapping key"),
    and Claude Code drops the skill. MEASURED on a live refresh: api-consistency-audit
    shipped with two `description:` keys, the old quoted one above the pack's.

    Pack wins on shared keys (the merge contract, and frontmatter_delta already reports the
    change). A key the pack does not carry is left alone — carry_target_only_frontmatter
    owns those.
    """
    p_ent = _frontmatter_entries(pack_norm.split("\n"))
    lines = result_text.split("\n")
    r_ent = _frontmatter_entries(lines)
    if not p_ent or not r_ent:
        return result_text
    p_lines = pack_norm.split("\n")
    pack_block = {k: p_lines[a:b] for k, a, b in p_ent}
    drop = set()
    for key in pack_block:
        spans = [(a, b) for k, a, b in r_ent if k == key]
        if len(spans) < 2:
            continue
        keep = next(((a, b) for a, b in spans if lines[a:b] == pack_block[key]), spans[-1])
        for a, b in spans:
            if (a, b) != keep:
                drop.update(range(a, b))
    if not drop:
        return result_text
    return "\n".join(l for i, l in enumerate(lines) if i not in drop)


def frontmatter_delta(tgt_raw, pack_norm):
    """[(field, old, new)] for every frontmatter field the merge would change.

    THESE ARE POLICY, NOT PROSE, and they changed silently. Measured on one run: 18 files
    changed frontmatter — `model: sonnet -> opus` on two agents and absent -> opus on two more,
    which is a COST change nobody approved; and `.claude/rules/migration-backend.md` went from
    `applies-to: every-code-writing-task-in-backend` to `v1-to-v2-ports` with
    `severity: must` -> `must (when a migration layout is detected)`, which NARROWS a MUST rule
    to a subset of the work it used to govern. The `why` column counted lines and said nothing
    about any of it.
    """
    a, b = frontmatter_fields(tgt_raw), frontmatter_fields(pack_norm)
    keys = sorted(set(a) | set(b))
    return [(k, a.get(k), b.get(k)) for k in keys if a.get(k) != b.get(k)]


def collision_score(pack_path, tgt_path, kind, target_root):
    """How well does THIS pack's text account for the file that is actually installed?

    M41 picks a winner among packs that ship the same command name. The winner used to be
    "whichever row the study report listed first", which is not a decision — it is an
    accident of section order. MEASURED on the reference monorepo: `.claude/commands/refactor.md` was
    installed from code-quality (`description: Language-agnostic targeted refactor …`), and
    `backend/commands/refactor.md` claimed the path first and OVERRODE it with the backend
    variant. `/refactor` changed what it does and nobody was told. Reordering the report's
    pack sections flipped the winner between a 56-line and an 83-line overlay.

    The right question is which pack's text the installed file MATCHES. Two signals, in
    order: the frontmatter `description:` (a near-unique fingerprint of the variant), then
    the fraction of the installed body the pack accounts for line-for-line. Pack name breaks
    a remaining tie so the answer never depends on report order.
    """
    with open(pack_path, encoding="utf-8", errors="replace") as f:
        pack_raw = f.read()
    with open(tgt_path, encoding="utf-8", errors="replace") as f:
        tgt_raw = f.read()
    pack_norm = rewrite_deployed(pack_raw, kind, target_root, tgt_path)
    S = {canon(l) for l in nonblank(pack_norm)}
    tgt_body, _anch = split_anchors(tgt_raw)
    T = nonblank(tgt_body)
    ratio = (sum(1 for l in T if canon(l) in S) / float(len(T))) if T else 0.0
    pd, td = _frontmatter_desc(pack_norm), _frontmatter_desc(tgt_raw)
    desc = 1 if (pd and td and pd == td) else 0
    return desc, ratio


# ---------------------------------------------------------------------------------------
# § Fingerprint detector — a REPORTED second opinion, and one promoted rule
# ---------------------------------------------------------------------------------------
# WHAT THIS IS, STATED CORRECTLY. It used to be documented as "the SECOND, independent net",
# and it was not one: `detector_positive` was written onto the record and read NOWHERE in
# scripts/ or templates/. It never blocked a write and never changed a verb. On the five
# injected-knowledge probes that flipped rows OVERRIDE -> DEFER, the LINES leg caught 5 of 5
# and this detector fired on 1. The safety was real; the mechanism was not the one the comment
# claimed. So:
#
#   * R3 (project decision markers — `ADR-\d+`, `ai/decisions/\d`, `docs/adr/\d`, a
#     `## Project-specific` heading, a `project-specific:start` marker) IS a gate now. It
#     lives in verify_invariant as the MARKER violation class, it overrules provenance, and it
#     refuses 0 of the 235 real rows — which is what a precise rule costs.
#   * R1, R2, R4-R8 stay REPORTED, not enforced, and are printed per row and written into
#     `_merge-decisions.md`. Promoting them would buy false DEFERs and no safety the LINES leg
#     does not already provide. They are a second reader's opinion for a human, and they are
#     now actually shown to that human.
#
# Runs on unknown-origin lines only, and on RAW lines. Its rules are the ones that survived
# hand-validation on a 20-row seed-fixed panel (TP 2 / FP 0 / FN 0 / TN 18) plus a
# 3,145-line recall stress over every provenance-safe row (0 true false negatives).
#
# R1 and R2 carry a mandatory pack-corpus filter. Without it, R1 fires on framework files that
# resolve on disk only because the framework installed them -- `ai/patterns/api-contract.md`,
# `ai/conventions.md` -- which cost 2 false positives out of 20 on the first panel. The same
# two-condition form ("resolves on disk" AND "absent from the pack corpus") is what
# audit-setup.sh C2n needs and now has.
class RepoIndex:
    """Lazy, capped index of what actually exists in the target repo."""

    SKIP_DIRS = {".git", "node_modules", "dist", "build", "vendor", ".next", ".nuxt",
                 "coverage", "__pycache__", ".venv", "venv", "target", ".turbo", ".cache"}

    def __init__(self, root, max_files=40000):
        self.root = root
        self.paths = set()
        self.byname = {}
        n = 0
        for dirpath, dirnames, filenames in os.walk(root):
            dirnames[:] = [d for d in dirnames if d not in self.SKIP_DIRS]
            rel = os.path.relpath(dirpath, root).replace(os.sep, "/")
            for fn in filenames:
                p = fn if rel == "." else os.path.join(rel, fn)
                self.paths.add(p)
                self.byname.setdefault(fn, []).append(p)
                n += 1
                if n >= max_files:
                    return

    def resolves(self, tok):
        t = tok.lstrip("./")
        if t in self.paths or os.path.exists(os.path.join(self.root, t)):
            return True
        for p in self.byname.get(os.path.basename(t), ()):
            if p.endswith(t):
                return True
        return False


def detect(lines, pack_text, corpus, ridx, projrx):
    """R1..R8 over raw unknown-origin lines. Returns (fired_any, evidence)."""
    blob = "\n".join(lines)
    pk_paths = {canon_token(p) for p in
                (set(PATH_RE.findall(pack_text)) | set(DOTFILE_RE.findall(pack_text))
                 | set(FILE_RE.findall(pack_text)))}
    pk_idents = set(IDENT_RE.findall(pack_text))
    pk_urls = set(URL_RE.findall(pack_text))

    paths = sorted({canon_token(t) for t in PATH_RE.findall(blob)} - pk_paths)
    dotf = sorted(set(DOTFILE_RE.findall(blob)) - pk_paths)
    bare = sorted(set(FILE_RE.findall(blob)) - pk_paths)
    idents = sorted(set(IDENT_RE.findall(blob)) - pk_idents)
    urls = sorted(set(URL_RE.findall(blob)) - pk_urls)

    def unknown_to_packs(t):
        return canon_token(t) not in corpus.pack_paths

    r1 = [t for t in paths if unknown_to_packs(t) and (ridx is None or ridx.resolves(t))]
    r1 += [t for t in bare if unknown_to_packs(t) and (ridx is None or ridx.resolves(t))]
    r1 += [t for t in dotf if unknown_to_packs(t) and (ridx is None or ridx.resolves(t) or ridx.resolves(t.lstrip(".")))]
    r2 = [t for t in idents if t not in corpus.pack_idents]
    r3 = [l for l in lines if MARKER_RE.search(l)]
    r5 = [t for t in paths if REPO_SHAPED.match(t) and unknown_to_packs(t)]
    r6 = [l for l in lines if projrx and projrx.search(l)]
    r7 = [u for u in urls if u not in corpus.pack_paths]
    r8 = [l for l in lines if DEICTIC_RE.search(l)]

    fired = []
    for name, hits in (("R1", r1), ("R2", r2), ("R3", r3), ("R5", r5),
                       ("R6", r6), ("R7", r7), ("R8", r8)):
        if hits:
            fired.append(name)
    if len(idents) >= 3:
        fired.append("R4")
    return bool(fired), {
        "fired": fired, "R1": r1[:8], "R2": r2[:8], "R3": r3[:3], "R4": len(idents),
        "R5": r5[:8], "R6": r6[:3], "R7": r7[:6], "R8": r8[:3],
    }


# ---------------------------------------------------------------------------------------
# § The classifier
# ---------------------------------------------------------------------------------------
# ⭐ BUCKET E IS A MERGE, NOT A SURRENDER.
#
# E means "the owner's own lines sit inside a section the pack also changed". It
# used to map to DEFER, and on the owner's two live repos that abandoned 27 files
# — `ai/patterns/multi-tenancy.md` over ONE line, `audit-knowledge.md` over one,
# `learn-from-task.md` over two. Their instruction was the opposite of asking:
# "if the new is best take it, if you need to take from the old do it — the
# purpose is merge or take the best".
#
# So E takes the same verb as D and [weave_section] resolves the overlap at LINE
# level: the pack's wording wins, every line the corpus cannot attribute to the
# framework is carried into it, and nothing is dropped. If the weave is ever
# wrong, `verify_invariant` catches it independently and rolls that file — and
# only that file — back to DEFER. The escape hatch still exists; it is just no
# longer the first answer.
VERB_OF_BUCKET = {"A": "NO-OP", "C": "ENHANCE", "B": "OVERRIDE", "D": "ADJUST", "E": "ADJUST"}


def nonblank(text):
    return [l.rstrip() for l in text.split("\n") if l.strip()]


def classify(pack_path, tgt_path, kind, corpus, target_root, ridx=None, projrx=None):
    with open(pack_path, encoding="utf-8", errors="replace") as f:
        pack_raw = f.read()
    with open(tgt_path, encoding="utf-8", errors="replace") as f:
        tgt_raw = f.read()

    # Compare against the DEPLOYED shape of the pack source, exactly as study-existing.sh
    # does, or every applied command re-flags as MERGE forever. `target_root` is passed in
    # rather than derived from `tgt_path`: three dirnames gets the root for
    # `.claude/commands/x.md` and lands on `.claude/skills` for `.claude/skills/x/SKILL.md`,
    # so the skill-shape rewrite silently never fired for exactly the artifact kind that has
    # two legal shapes — and the write path, which does have the real root, then produced a
    # file different from the one the classifier had judged.
    pack_norm = rewrite_deployed(pack_raw, kind, target_root, tgt_path)
    tgt_body, anchors = split_anchors(tgt_raw)

    S, T = nonblank(pack_norm), nonblank(tgt_body)
    sm = difflib.SequenceMatcher(None, S, T, autojunk=False)
    loss_idx, gain = [], 0
    for op, i1, i2, j1, j2 in sm.get_opcodes():
        if op in ("replace", "delete"):
            gain += i2 - i1
        if op in ("replace", "insert"):
            loss_idx.extend(range(j1, j2))

    t_spans = section_spans(T)
    s_spans = section_spans(S)
    t_key_of = {}
    for k, h, a, b in t_spans:
        for i in range(a, b):
            t_key_of[i] = k
    s_keys = {k for (k, h, a, b) in s_spans}
    t_keys = {k for (k, h, a, b) in t_spans}
    proj_keys = project_heading_sections(T)

    unknown_idx = [j for j in loss_idx if is_evidence(T[j]) and not corpus.wrote(T[j])]
    unknown = [T[j] for j in unknown_idx]
    # A `## Project-specific` heading section is protected in its own right, so unknown lines
    # inside one are not "shared-section" conflicts even when the pack has a section by that
    # name -- the ADJUST composer keeps the whole block verbatim.
    unknown_shared = [T[j] for j in unknown_idx
                      if t_key_of.get(j) in s_keys and t_key_of.get(j) not in proj_keys]
    unknown_tonly = [l for l in unknown if l not in unknown_shared]

    if not loss_idx and not gain:
        bucket = "A"
    elif not loss_idx:
        bucket = "C"
    elif not unknown:
        bucket = "B"
    elif not unknown_shared:
        bucket = "D"
    else:
        bucket = "E"

    # HOW MANY OF THE DELETED LINES DOES THE CURRENT PACK ACTUALLY CARRY BACK?
    # "verbatim historical pack text" is true and is NOT the same claim as "the pack will
    # restore it". Measured across one run: OVERRIDE deleted 2,119 substantive lines that the
    # CURRENT packs do not contain, across 138 of 149 written files — e.g.
    # `.claude/rules/engineering-principles.md` lost its entire "Applies when" clause
    # machinery and its module-boundary hard rule. The files grew overall (net +3,013), so
    # this is a trade and not a loss, but the record has to state the trade rather than a
    # comfortable half of it.
    pack_now_lines = {canon(l) for l in S}
    lost_all = [T[j] for j in loss_idx if is_evidence(T[j])]
    lost_not_in_current = [l for l in lost_all if canon(l) not in pack_now_lines]

    rec = {
        "pack_lines": len(S), "tgt_lines": len(T),
        "loss_substantive": len(lost_all),
        "loss_absent_from_current_packs": len(lost_not_in_current),
        "loss_absent_sample": lost_not_in_current[:6],
        "frontmatter_changes": [{"field": f, "from": a, "to": b}
                                for (f, a, b) in frontmatter_delta(tgt_raw, pack_norm)],
        "loss_lines": len(loss_idx), "gain_lines": gain,
        "changed_lines": len(loss_idx) + gain,
        "loss_proven_pack": len(loss_idx) - len(unknown),
        "loss_unknown": len(unknown),
        "unknown_shared": len(unknown_shared),
        "unknown_target_only": len(unknown_tonly),
        "had_anchor": bool(anchors),
        "anchor_blocks": len(anchors),
        "project_heading_sections": sorted(proj_keys),
        "target_only_sections": [k for (k, h, a, b) in t_spans if k not in s_keys],
        "pack_only_sections": [k for (k, h, a, b) in s_spans if k not in t_keys],
        "unknown_sample": unknown[:10],
        "bucket": bucket,
        "verb": VERB_OF_BUCKET[bucket],
    }
    if unknown:
        fired, ev = detect(unknown, pack_norm, corpus, ridx, projrx)
        rec["detector_positive"], rec["detector"] = fired, ev
    else:
        rec["detector_positive"], rec["detector"] = False, {"fired": []}
    return rec, pack_norm, tgt_raw, tgt_body, anchors, S, T, s_spans, t_spans, s_keys, proj_keys


# ---------------------------------------------------------------------------------------
# § The composers — one per write verb
# ---------------------------------------------------------------------------------------
def _insertion_index(lines):
    """Where apply-anchors.sh would inject: after frontmatter + H1, before the first H2.

    Reproduced from find_insertion_line() in apply-anchors.sh so an OVERRIDE puts the block
    back exactly where the anchoring pass would have put it, and Phase 4.6 then finds it
    present and skips.
    """
    i, n = 0, len(lines)
    if n and lines[0].strip() == "---":
        i = 1
        while i < n and lines[i].strip() != "---":
            i += 1
        i = min(i + 1, n)
    h1, fence = None, False
    for j in range(i, n):
        if FENCE_LINE.match(lines[j]):
            fence = not fence
        elif not fence and lines[j].startswith("## "):
            return j
        elif not fence and lines[j].startswith("# ") and h1 is None:
            h1 = j
    if h1 is None:
        return i
    return h1 + (2 if h1 + 1 < n and not lines[h1 + 1].strip() else 1)


def compose_override(pack_norm, anchors, heading_blocks=()):
    """Pack text, with every project-specific anchor block carried forward verbatim.

    OVERRIDE is licensed only when the corpus proves every deleted line is framework text.
    The anchor block is NOT part of that proof -- study-existing.sh strips it before comparing
    -- so it is never examined and must never be discarded. Carrying it is what makes the
    difference between "replace the pack-derived body" and "replace the file".
    """
    lines = pack_norm.split("\n")
    while lines and not lines[-1].strip():
        lines.pop()
    # A bare `## Project-specific` section carries no markers, so nothing upstream protects
    # it. It is appended rather than spliced because that is where the owner wrote it in every
    # observed case, and because appending cannot disturb the pack's own section order.
    for hb in heading_blocks:
        lines.append("")
        lines.extend([l for l in hb.split("\n") if not ENGINE_MARKER.match(l)])
    lines.append("")
    if not anchors:
        return "\n".join(lines)
    at = _insertion_index(lines)
    block = []
    for a in anchors:
        block.extend(a.split("\n"))
        block.append("")
    return "\n".join(lines[:at] + block + lines[at:])


def _strip_pack_tail(chunk, pack_line_set):
    """Drop a trailing block a kept chunk carries only because the pack's own H1 lives there.

    `section_spans` splits on `## ` alone, so a target whose owner wrote a `## <Project> V1 —
    primary guidance lives elsewhere` note ABOVE the pack's `# Pattern: Saga` title has that
    H1, and the pack paragraph under it, sitting inside the kept section's span. Re-emitting
    the chunk verbatim then puts a SECOND copy of the document title into the file: verified
    on disk, ai/patterns/saga.md carried `# Pattern: Saga` at line 8 and again at line 149.
    Same defect in ai/patterns/structured-logging.md.

    This drops that tail ONLY when every non-blank line in it is already pack text that the
    result carries at the top, so the lines are not lost — they are de-duplicated. Anything
    the pack does not account for keeps the tail intact and the chunk is emitted whole.
    """
    last = None
    for i, l in enumerate(chunk):
        if l.startswith("# ") and canon(l) in pack_line_set:
            last = i
    if last is None:
        return chunk
    tail = chunk[last:]
    if not all(canon(l) in pack_line_set for l in tail if l.strip()):
        return chunk
    kept = chunk[:last]
    while kept and (not kept[-1].strip() or kept[-1].strip() == "---"):
        kept.pop()
    return kept


def replaced_pack_lines(pack_chunk, tgt_chunk, corpus, base=None):
    """Indexes into `pack_chunk` of the pack lines this project REPLACED or DELETED in a section
    it rewrote. A rewritten section must not get the generic line back beside the project's own.

    MEASURED on a real refresh of `.claude/rules/ui-principles.md`: the project had replaced the
    pack's "type DELETE to confirm or a 5-second undo", "320 / 768 / 1280 breakpoints" and "page
    lists over 50 items" with its own rules, and the weave returned each generic line next to the
    project's — two answers to one question in one always-loaded rule.

      * `base` known (the version of this pack file the installed copy was made from, from
        history): a pack line in `base` that the target no longer has was taken out by the project
        — replaced or deleted. A pack line not in `base` is new and arrives.
      * `base` unknown (no history: a shallow clone, --no-git): a pack line the diff pairs with
        the project's own line(s) at the same place (a `replace` op) is the one it rewrote.
        Positional, so a new pack line landing exactly where the project wrote its own is held
        back too — the project's version wins the place, the safe side for a rule.
    """
    def owner(l):
        return bool(l.strip()) and not corpus.wrote(l)
    p_idx = [i for i, l in enumerate(pack_chunk) if l.strip()]
    t_nb = [l for l in tgt_chunk if l.strip()]
    if not any(owner(l) and canon(l) not in {canon(pack_chunk[i]) for i in p_idx} for l in t_nb):
        return set()
    t_canon = {canon(l) for l in t_nb}
    sm = difflib.SequenceMatcher(None, [canon(pack_chunk[i]) for i in p_idx],
                                 [canon(l) for l in t_nb], autojunk=False)
    drop = set()
    for op, i1, i2, j1, j2 in sm.get_opcodes():
        if op == "equal":
            continue
        for pi in p_idx[i1:i2]:
            line = pack_chunk[pi]
            if line.lstrip().startswith("#") or canon(line) in t_canon:
                continue
            if base is not None:
                if canon(line) in base:
                    drop.add(pi)
            elif op == "replace" and any(owner(l) for l in t_nb[j1:j2]):
                drop.add(pi)
    return drop


# ---------------------------------------------------------------------------------------
# § The base — EXACT, from the two histories, never a guess
# ---------------------------------------------------------------------------------------
# A three-way merge is only as right as its base. Two guesses were tried and both were wrong:
#   * the version sharing the most lines with the copy — MEASURED wrong when the pack had MINED a
#     project line into a later version: that version "shares more", reads as the base, the
#     project's own line reads as pack text it left alone, and the next pack wording replaces it
#     with no conflict at all;
#   * the ledger's RESOLVED stamp — MEASURED wrong when a two-way merge that day stamped a version
#     it had not written: 25 untouched old pack lines were then kept as if the project had chosen
#     them (a dead link, agents that do not exist, a retry rule the pack had since fixed).
# The base is the pack version a version of the PROJECT'S file was copied from: walk the file's
# own git history newest first, and take the first version whose text equals a pack version
# that already existed at that commit (pack commit time <= target commit time). Equal means
# equal once the setup's own transforms are set aside: the anchor block, deployed link spellings,
# a rule's `paths:` scope, a probe root the installer retargeted (`src/` → `apps/`). The time
# test is what excludes a pack version that mined the project's line: it was written after the
# line. No such version → no base: a file the project edited is listed, not woven.
_BASE_SRC_ROOT = re.compile(r"(?<![\w.*/-])(?:apps/\*/src|[\w-]+/\*/src|src|apps|app|libs|lib|packages|services)/")
_BASE_ONE_ROOT = re.compile(r"(?<![\w/.-])[\w.-]+/(?=[\s|`\"')\]]|$)")


def _norm_line(l):
    """One line as the base match reads it: canonical, probe roots folded."""
    return _BASE_ONE_ROOT.sub("ROOT/", _BASE_SRC_ROOT.sub("SRC/", canon(l.rstrip())))


def _base_norm(text):
    body, _a = split_anchors(text)
    lines = body.split("\n")
    drop = {i for k, a, b in (_frontmatter_entries(lines) or []) if k in ("paths", "globs", "paths-origin")
            for i in range(a, b)}
    out = []
    for i, l in enumerate(lines):
        if i in drop or not l.strip():
            continue
        x = _norm_line(l)
        if not out or out[-1] != x:          # a retargeted probe can be written once per root
            out.append(x)
    return tuple(out)


_GIT_VERSIONS = {}


def _git_versions(top, rel):
    """[(commit_time, text)] of one path in a repo, newest first, following renames."""
    key = (top, rel)
    if key in _GIT_VERSIONS:
        return _GIT_VERSIONS[key]
    _GIT_VERSIONS[key] = []
    try:
        log = subprocess.run(["git", "-C", top, "log", "--follow", "--format=@@%H %ct", "--name-only",
                              "--", rel], capture_output=True, text=True, timeout=120).stdout
    except Exception:
        return []
    pairs, cur = [], None
    for ln in log.split("\n"):
        if ln.startswith("@@"):
            sha, ct = ln[2:].split()
            cur = [sha, int(ct), None]
            pairs.append(cur)
        elif ln.strip() and cur is not None and cur[2] is None:
            cur[2] = ln.strip()
    pairs = [p_ for p_ in pairs if p_[2]]
    if not pairs:
        return []
    try:
        raw = subprocess.run(["git", "-C", top, "cat-file", "--batch"],
                             input="".join("%s:%s\n" % (p_[0], p_[2]) for p_ in pairs).encode(),
                             capture_output=True, timeout=300).stdout
    except Exception:
        return []
    out, pos, i = [], 0, 0
    while pos < len(raw) and i < len(pairs):
        nl = raw.find(b"\n", pos)
        if nl < 0:
            break
        head = raw[pos:nl].split()
        if len(head) >= 2 and head[1] == b"missing":
            pos, i = nl + 1, i + 1
            continue
        if len(head) < 3 or head[1] != b"blob":
            pos = nl + 1
            continue
        size = int(head[2])
        out.append((pairs[i][1], raw[nl + 1:nl + 1 + size].decode("utf-8", "replace")))
        pos, i = nl + 1 + size + 1, i + 1
    _GIT_VERSIONS[key] = out
    return out


def _repo_of(path):
    try:
        top = subprocess.run(["git", "-C", os.path.dirname(os.path.realpath(path)), "rev-parse",
                              "--show-toplevel"], capture_output=True, text=True, timeout=30).stdout.strip()
    except Exception:
        return None, None
    if not top:
        return None, None
    return top, os.path.relpath(os.path.realpath(path), top).replace(os.sep, "/")


def _history_blobs(src):
    """Every version of pack file `src` in git history, newest first ([] without history)."""
    top, rel = _repo_of(src)
    return [t for _ct, t in _git_versions(top, rel)] if top else []


_EXACT_BASE = {}
# The version of the project's file that matched the base: the text as it was installed. A line
# still spelled as it was then is the installer's spelling, not a choice the project made.
INSTALLED_TEXT = {}


def exact_base(src, kind, target_root, tgt_path, base_root=None, rel_key=None):
    """(base_text, how) or (None, why-not). See § The base."""
    key = (src, kind, target_root, tgt_path, base_root, rel_key, lhash(_read_text(tgt_path)))
    if key not in _EXACT_BASE:
        _EXACT_BASE[key] = _exact_base(src, kind, target_root, tgt_path, base_root, rel_key)
    return _EXACT_BASE[key]


def _exact_base(src, kind, target_root, tgt_path, base_root=None, rel_key=None):
    if base_root and rel_key:
        bp = os.path.join(base_root, rel_key)
        if os.path.isfile(bp):
            return _read_text(bp), "named by --base-root"
    ptop, prel = _repo_of(src)
    pack_versions = _git_versions(ptop, prel) if ptop else []
    current_pack = _read_text(src)
    cands = {}
    for ct, txt in pack_versions:
        k = _base_norm(rewrite_deployed(txt, kind, target_root, tgt_path))
        if k not in cands or ct < cands[k][0]:
            cands[k] = (ct, txt)                 # the EARLIEST commit that had this text
    k_now = _base_norm(rewrite_deployed(current_pack, kind, target_root, tgt_path))
    if k_now not in cands:
        cands[k_now] = (0 if not pack_versions else time.time(), current_pack)
    ttop, trel = _repo_of(tgt_path)
    tv = _git_versions(ttop, trel) if ttop else []
    # A version with no commit has no date, and the time test is what keeps a pack version that
    # later absorbed the project's line from posing as its base. So a file with no history, or
    # with an edit not committed yet, has no exact base: DEFER, listed (commit, then refresh).
    if not tv:
        return None, "the file has no git history in the project, so no version of it can be dated"
    if tv[0][1] != _read_text(tgt_path):
        return None, "the file has an edit that is not committed yet — commit it, then refresh"
    for t_ct, t_txt in tv:
        hit = cands.get(_base_norm(t_txt))
        if hit and hit[0] <= t_ct:
            INSTALLED_TEXT[tgt_path] = t_txt
            return hit[1], "a version of this file equals a pack version that existed at the time"
    return None, ("no version of this file in its own history equals a pack version that existed "
                  "at the time (the project, or the installer, edited it from the first commit)")


def pack_history_base(src, tgt_body, use_git=True, kind=None, target_root=None, tgt_path=None):
    """The canonical line set of the exact base (see exact_base), or None."""
    if not (kind and target_root and tgt_path):
        return None
    txt, _how = exact_base(src, kind, target_root, tgt_path)
    return {canon(l) for l in txt.split("\n") if l.strip()} if txt else None


# ---------------------------------------------------------------------------------------
# § Three-way merge — the refresh's merge when the base is known
# ---------------------------------------------------------------------------------------
# A REFRESH IS A THREE-WAY MERGE. Ours is the installed file, theirs the current pack, and the
# base the pack version ours was made from. MEASURED on a project's refresh, the two-way weave
# (pack body + the owner's lines carried into it) put back 2,848 lines in 58 files — among them
# the pack's REWORDED successors of rules the project had rewritten or removed ("dated TODO",
# "or ask before editing", "Boy Scout", "wait for the OK"), each beside the project's own answer.
# A two-way merge cannot see that a pack line is the successor of a line the project removed;
# a three-way merge sees it as a change both sides made to one line — a conflict.
#
# So: only what changed in the pack between base and now is offered. A line the project deleted
# or rewrote stays as the project has it, whatever the pack later did to it. A pack change that
# touches a line the project changed is a conflict: the project's side wins and the pair is listed
# for a person. The body goes through `git merge-file` (diff3); the frontmatter is merged key by
# key, never line by line, so a YAML block value is never split.
MERGE3_VERB = "MERGE3"
_ASK_RE = re.compile(r"\b(ask(?:s|ed|ing)?|wait(?:s|ing)? for|confirm|question back|halt)\b", re.I)


def _split_fm(text):
    lines = text.split("\n")
    if lines and lines[0].strip() == "---":
        for i in range(1, len(lines)):
            if lines[i].strip() == "---":
                return lines[1:i], "\n".join(lines[i + 1:])
    return None, text


def _fm_blocks(fm):
    out, order = {}, []
    for k, a, b in (_frontmatter_entries(["---"] + fm + ["---"]) or []):
        out[k] = fm[a - 1:b - 1]
        order.append(k)
    return out, order


def merge_frontmatter3(ours, base, theirs):
    """Key-wise three-way merge of three frontmatter line lists. Returns (lines, conflicts)."""
    o, o_order = _fm_blocks(ours)
    b, _ = _fm_blocks(base or [])
    t, t_order = _fm_blocks(theirs or [])
    out, conflicts = [], []
    for k in o_order:
        ov, bv, tv = o[k], b.get(k), t.get(k)
        if bv is not None and tv is not None:
            if ov == bv:
                out += tv
            elif tv == bv or tv == ov:
                out += ov
            else:
                out += ov
                conflicts.append(("\n".join(tv), "\n".join(ov)))
        elif bv is None and tv is not None:
            out += ov
            if tv != ov:
                conflicts.append(("\n".join(tv), "\n".join(ov)))
        elif bv is not None and tv is None:
            if ov != bv:
                out += ov                      # the pack dropped a key the project changed: kept
                conflicts.append(("(key `%s` removed by the pack)" % k, "\n".join(ov)))
        else:
            out += ov                          # the project's own key
    for k in t_order:
        if k not in o and k not in b:
            out += t[k]                        # a key the pack added
        elif k not in o and k in b and t[k] != b[k]:
            conflicts.append(("\n".join(t[k]), "(key `%s` removed by the project)" % k))
    return out, conflicts


def _hold_anchors(body):
    """(body without its anchor blocks, [(line before, line after, block lines)]).

    The project-specific block is apply-anchors' to own, and it is in no pack version, so left in
    it reads to `git merge-file` as the project's insertion: a section the pack added at the same
    place became a conflict and the project's side, the block, won, dropping the pack's section
    whole (endpoint-tester's and ui-architect's routing notes, MEASURED on a months-old install).
    Held out, the pack's insertion is a clean change and the block goes back beside its line."""
    lines, out, held, i = body.split("\n"), [], [], 0
    while i < len(lines):
        if ANCHOR_START.match(lines[i]):
            j = i
            while j < len(lines) and not ANCHOR_END.match(lines[j]):
                j += 1
            block = lines[i:j + 1]
            j += 1
            if j < len(lines) and not lines[j].strip():
                j += 1
            prev = next((x for x in reversed(out) if x.strip()), None)
            nxt = next((x for x in lines[j:] if x.strip()), None)
            # Which occurrence of `prev` it follows: a closing fence "```" is also the opening
            # one, and the first match put the block INSIDE a code block (MEASURED: /eval).
            nth = sum(1 for x in out if x == prev) - 1 if prev is not None else 0
            held.append((prev, nxt, nth, block))
            i = j
            continue
        out.append(lines[i])
        i += 1
    return "\n".join(out), held


def _restore_anchors(body, held):
    lines = body.split("\n")

    def after(i):
        k = i + 1
        while k < len(lines) and not lines[k].strip():
            k += 1
        return k

    for prev, nxt, nth, block in held:
        at = None
        if prev is not None and prev in lines:
            hits = [i for i, x in enumerate(lines) if x == prev]
            # Prefer the occurrence still followed by the line the block preceded; then the same
            # occurrence count; then the first.
            same_next = [i for i in hits if after(i) < len(lines) and lines[after(i)] == nxt]
            pick = (same_next[0] if len(same_next) == 1 else
                    hits[nth] if nth < len(hits) else hits[0])
            if len(same_next) > 1:
                pick = min(same_next, key=lambda i: abs(hits.index(i) - nth))
            at = after(pick)
        elif prev is None:
            at = next((k for k, x in enumerate(lines) if x.strip()), 0)
        elif nxt is not None and nxt in lines:
            at = lines.index(nxt)
        if at is None:
            # Neither neighbour survived the merge: the block goes where apply-anchors.sh puts
            # one (before the first `## `), never at the end. MEASURED (bundle-perf): at the end
            # it sat after an odd fence count, apply-anchors read the file as unanchored and
            # injected a second block.
            lines = _insert_block("\n".join(lines), "\n".join(block)).split("\n")
            continue
        lines[at:at] = block + ([""] if at < len(lines) and lines[at].strip() else [])
    return "\n".join(lines)


_SECTION_HEAD = re.compile(r"^(#{2,4})\s+(.*\S)\s*$")
_TOPIC_STOP = set("""about after also before carried check checks code does each first from here into
last more note notes only other pack phase project rule rules section specific step steps that
then this what when where which with your their them they must should never always""".split())


def _topic_words(heading):
    return {w for w in re.findall(r"[a-z][a-z0-9-]{3,}", sec_key(heading)) if w not in _TOPIC_STOP}


def _hold_covered_sections(result, ours, base, theirs):
    """(result, conflicts): a section the pack ADDED whose topic a section the PROJECT wrote already
    covers is not merged in beside it — two procedures for one step both instruct (fix-bug ended
    with the pack's "Then the brief (before any code)" under the project's own "The study and the
    brief"). It is held out and listed, the project's kept; a person takes it or not."""
    def heads(text):
        return [(len(m.group(1)), m.group(2), ln) for ln in text.split("\n")
                for m in [_SECTION_HEAD.match(ln)] if m]
    base_keys = {sec_key(h) for _n, h, _l in heads(base)}
    ours_new = [(n, h) for n, h, _l in heads(ours) if sec_key(h) not in base_keys]
    ours_lines = set(ours.split("\n"))
    t_lines = theirs.split("\n")
    conflicts = []
    lines = result.split("\n")
    for n, h, ln in heads(theirs):
        if sec_key(h) in base_keys or ln in ours_lines:
            continue
        words = _topic_words(h)
        mate = next((o for k, o in ours_new if k == n and words & _topic_words(o)), None)
        if not mate or ln not in lines:
            continue
        # The pack's section as the PACK has it (to its next heading of the same or a higher
        # level); only the run of the result that matches it line for line is held out. A section
        # end read off the RESULT swallowed the project's own lines a conflict had kept below it.
        ta = t_lines.index(ln)
        tb = ta + 1
        while tb < len(t_lines):
            m = _SECTION_HEAD.match(t_lines[tb])
            if m and len(m.group(1)) <= n:
                break
            tb += 1
        sect = t_lines[ta:tb]
        while sect and not sect[-1].strip():
            sect.pop()
        a = lines.index(ln)
        k = 0
        while k < len(sect) and a + k < len(lines) and lines[a + k] == sect[k] \
                and (not sect[k].strip() or k == 0 or sect[k] not in ours_lines):
            k += 1
        chunk = lines[a:a + k]
        conflicts.append(("\n".join(chunk), "the project's own section «%s» covers this topic" % mate))
        del lines[a:a + len(chunk)]
        while a < len(lines) and a > 0 and not lines[a].strip() and not lines[a - 1].strip():
            del lines[a]
    return "\n".join(lines), conflicts


# (base line, the project's spelling of it) for each installer-spelled line this merge read as
# the base's; merge3 writes the project's spelling back where the pack left the line alone, and
# the invariant excuses one the pack changed (its words are the base's).
RESPELLED = []
_LINK_TARGET = re.compile(r"\]\(([^)\s]+)\)")


def _link_resolves(target, from_dir):
    t = target.split("#", 1)[0]
    if not t or re.match(r"^[a-z]+://", t):
        return None
    p = os.path.expanduser(t) if t.startswith("~") else os.path.join(from_dir, t)
    return os.path.realpath(p) if os.path.exists(p) else None


def _base_spelling_wins(o_line, b_line, from_dir):
    """True when the base's spelling of a canonically equal line may be written instead of the
    project's: the two differ only in link targets, and each differing pair points at the SAME
    file from the installed file's folder, or the project's points nowhere and the base's does
    (a dead link the installer wrote at a depth since fixed). A home-folder target and a target
    in the repository are two files: the project moved the citation, and its spelling stays."""
    if from_dir is None:
        return False
    ol, bl = _LINK_TARGET.findall(o_line), _LINK_TARGET.findall(b_line)
    if not ol or len(ol) != len(bl) or _LINK_TARGET.sub("]()", o_line) != _LINK_TARGET.sub("]()", b_line):
        return False
    for ot, bt in zip(ol, bl):
        if ot == bt:
            continue
        o_r, b_r = _link_resolves(ot, from_dir), _link_resolves(bt, from_dir)
        if not ((o_r and o_r == b_r) or (o_r is None and b_r is not None)):
            return False
    return True


def _as_base_spells(ours_body, base_body, from_dir=None, installed_lines=None):
    """A project line canonically equal to its aligned base line is read as the base's line when
    the two spell the SAME thing (_base_spelling_wins), so the pack's later change to that line is
    a clean update and not a clash: dlq-replay kept a dead `../../../../snippets/` link the pack
    had long fixed, listed as the project's choice. A line still spelled exactly as the matched
    installed version had it is the installer's spelling (a link depth, a retargeted probe root),
    so it is read as the base's too. Every other canonically equal line — one the project
    re-spelled after the install — keeps the project's spelling — compared normalised, written as the project wrote it — so a citation the
    project moved from the home folder into its repository never reverts, whether or not the pack
    changed the line (it is then a conflict, the project's side kept)."""
    import difflib
    o, b = ours_body.split("\n"), base_body.split("\n")
    key = _norm_line if installed_lines is not None else canon
    sm = difflib.SequenceMatcher(None, [key(x) for x in o], [key(x) for x in b], autojunk=False)
    out = []
    for tag, i1, i2, j1, j2 in sm.get_opcodes():
        if tag != "equal" and not any(x.strip() for x in o[i1:i2]) and not any(x.strip() for x in b[j1:j2]):
            # Blank lines only, on both sides (the blank the anchor injection left): the base's
            # layout, or a pack change next to it clashes with nothing the project wrote.
            out += b[j1:j2]
            continue
        if tag != "equal":
            out += o[i1:i2]
            continue
        if tag == "equal":
            for k in range(i2 - i1):
                if o[i1 + k] != b[j1 + k] and installed_lines is not None and o[i1 + k] in installed_lines \
                        and not _base_spelling_wins(o[i1 + k], b[j1 + k], from_dir):
                    # The installer's spelling: merged as the base's line, written back as it
                    # is spelled here when the pack left the line alone (merge3).
                    RESPELLED.append((b[j1 + k], o[i1 + k]))
                    out.append(b[j1 + k])
                elif o[i1 + k] != b[j1 + k] and _base_spelling_wins(o[i1 + k], b[j1 + k], from_dir):
                    out.append(b[j1 + k])
                else:
                    out.append(o[i1 + k])
    return "\n".join(out)


_ROOT_TOKEN = re.compile(r"(?<![\w./-])([\w.-]+/)")


def _root_moves(pairs, tgt_path):
    """{placeholder root: the project's root} learned from installer-spelled lines: a base token
    `src/x/` the installed line spells `apps/x/` moves `src/` to `apps/` — only when the
    placeholder is not a folder of this project and the project's root is."""
    if not tgt_path:
        return {}
    top = _repo_of(tgt_path)[0]
    if not top:
        return {}
    votes = {}
    for b_l, o_l in pairs:
        for bt, ot in zip(b_l.split(), o_l.split()):
            if bt == ot:
                continue
            mb, mo = _ROOT_TOKEN.match(bt.strip("`\"'(")), _ROOT_TOKEN.match(ot.strip("`\"'("))
            if not (mb and mo) or bt.strip("`\"'(")[len(mb.group(1)):] != ot.strip("`\"'(")[len(mo.group(1)):]:
                continue
            votes[(mb.group(1), mo.group(1))] = votes.get((mb.group(1), mo.group(1)), 0) + 1
    moves = {}
    for (a, b), _n in sorted(votes.items(), key=lambda kv: -kv[1]):
        if a not in moves and not os.path.isdir(os.path.join(top, a)) and os.path.isdir(os.path.join(top, b)):
            moves[a] = b
    return moves


_CODE_LINE = re.compile(r"`|^\s*(?:rg|grep|find|ls|git grep|fd|ast-grep)\b")


def _apply_root_moves(line, moves):
    """Code only (a backtick span or a search command), as retarget-probes.sh: "src/" in prose is
    a word, not a search root."""
    if not _CODE_LINE.search(line):
        return line
    return _ROOT_TOKEN.sub(lambda m: moves.get(m.group(1), m.group(1)), line)


def merge3(ours, base, theirs, tgt_path=None, installed=None):
    """(result, conflicts, error). conflicts: [(theirs_text, ours_text)] — the project's side was
    kept for each. error is set (and result None) when git merge-file is unavailable."""
    o_fm, o_body = _split_fm(ours)
    b_fm, b_body = _split_fm(base)
    t_fm, t_body = _split_fm(theirs)
    o_body, held = _hold_anchors(o_body)
    b_body = split_anchors(b_body)[0]
    t_body = split_anchors(t_body)[0]
    del RESPELLED[:]
    o_body = _as_base_spells(o_body, b_body, os.path.dirname(tgt_path) if tgt_path else None,
                             set(installed.split("\n")) if installed else None)
    import tempfile
    d = tempfile.mkdtemp(prefix="merge3.", dir=os.environ.get("TMPDIR") or None)
    try:
        paths = []
        for name, body in (("ours", o_body), ("base", b_body), ("theirs", t_body)):
            pth = os.path.join(d, name)
            with open(pth, "w", encoding="utf-8") as f:
                f.write(body if body.endswith("\n") else body + "\n")
            paths.append(pth)
        r_ = subprocess.run(["git", "merge-file", "-p", "--diff3", "-L", "ours", "-L", "base",
                             "-L", "theirs"] + paths, capture_output=True, text=True, timeout=60)
        if r_.returncode < 0 or r_.returncode > 127:
            return None, [], "git merge-file failed: %s" % r_.stderr.strip()[:200]
        merged = r_.stdout
    except Exception as e:
        return None, [], "git merge-file unavailable: %s" % e
    finally:
        shutil.rmtree(d, ignore_errors=True)
    out, conflicts, state, cur_o, cur_b, cur_t = [], [], None, [], [], []
    for l in merged.split("\n"):
        if state is None and l.startswith("<<<<<<< ours"):
            state, cur_o, cur_b, cur_t = "o", [], [], []
            continue
        if state == "o" and l.startswith("||||||| base"):
            state = "b"
            continue
        if state in ("o", "b") and l.startswith("======="):
            state = "t"
            continue
        if state == "t" and l.startswith(">>>>>>> theirs"):
            if not any(x.strip() for x in cur_b):
                # Both sides ADDED at one place and no base line is touched: nothing conflicts and
                # both arrive. A side that opens a new section goes second, so the other side's
                # lines stay under the heading they continue.
                o_set = {canon(x) for x in cur_o if x.strip()}
                t_set = {canon(x) for x in cur_t if x.strip()}
                if t_set <= o_set:            # the pack's addition is already there (a re-run)
                    out += cur_o
                    state = None
                    continue
                if o_set <= t_set:
                    out += cur_t
                    state = None
                    continue
                first, second = cur_o, cur_t
                o_head = next((x for x in cur_o if x.strip()), "").startswith("#")
                t_head = next((x for x in cur_t if x.strip()), "").startswith("#")
                if o_head and not t_head:
                    first, second = cur_t, cur_o
                out += first
                if (first and first[-1].strip() and second and second[0].strip()
                        and second[0].startswith("#")):
                    out.append("")
                out += second
            else:
                out += cur_o                   # both changed a base line: the project wins
                conflicts.append(("\n".join(cur_t), "\n".join(cur_o)))
            state = None
            continue
        if state == "o":
            cur_o.append(l)
        elif state == "b":
            cur_b.append(l)
        elif state == "t":
            cur_t.append(l)
        elif state is None:
            out.append(l)
    if RESPELLED:
        back = {}
        for b_l, o_l in RESPELLED:
            back.setdefault(b_l, []).append(o_l)
        t_set = set(t_body.split("\n"))
        for i, l in enumerate(out):
            # The base's line is in the result because the pack left it alone or because a
            # conflict kept the project's side: either way it is the project's line, spelled
            # as the project has it (MEASURED: ui-reviewer's conflict-kept probes came back as
            # the pack's `src/`).
            if back.get(l):
                out[i] = back[l].pop(0)
        spelled = dict(reversed(RESPELLED))
        conflicts = [(t_side, "\n".join(spelled.get(x, x) for x in o_side.split("\n")))
                     for t_side, o_side in conflicts]
        # A line the pack CHANGED arrives in the pack's spelling; where the installer had moved
        # a probe's placeholder root onto this project's real one (`src/` → `apps/`), the new
        # line gets the same move, so it does not search a folder the project lacks (MEASURED:
        # ui-reviewer's five probes went back to `src/` on a repo without one).
        moves = _root_moves(RESPELLED, tgt_path)
        if moves:
            o_set = set(o_body.split("\n"))
            for i, l in enumerate(out):
                if l in t_set and l not in o_set:
                    out[i] = _apply_root_moves(l, moves)
    body, covered = _hold_covered_sections("\n".join(out), o_body, b_body, t_body)
    conflicts += covered
    body = _restore_anchors(body, held)
    if o_fm is None:
        return body, conflicts, None
    fm, fm_conf = merge_frontmatter3(o_fm, b_fm, t_fm)
    return "\n".join(["---"] + fm + ["---"]) + "\n" + body, fm_conf + conflicts, None


def weave_section(pack_chunk, tgt_chunk, corpus, base=None):
    """⭐ ONE SECTION, BOTH SIDES CHANGED. The pack's body is the structure; the
    owner's own lines are carried INTO it, each after the line it followed.

    This is the case that used to be bucket E and used to DEFER the whole file.
    Measured on the owner's two repos, that meant skipping
    `ai/patterns/multi-tenancy.md` over ONE line, `audit-knowledge.md` over one,
    `learn-from-task.md` over two — 27 files abandoned to protect 4 lines on
    average. The owner's instruction was never "ask me": it was "if the new is
    best take it, if you need to take from the old do it — the purpose is merge
    or take the best".

    The engine already knows, per LINE, who wrote it. So the section is resolved
    at line level rather than being surrendered at section level:

      * a target line the pack ALSO has  → an anchor. It is not emitted here; the
        pack's own copy carries it, which is how the pack's rewording wins.
      * a target line the CORPUS wrote   → framework text the pack has moved on
        from. Dropped: the pack body is its replacement.
      * a target line nobody can account for → the owner's. KEPT, and placed
        immediately after the last anchor above it, which is what "in its real
        context" means — the neighbour it was written next to.

    Lines above the first anchor go directly under the heading, in order. Lines
    whose anchor the pack removed go at the end of the section rather than being
    dropped — losing one is the only outcome this function may never produce, and
    `verify_invariant` re-checks that independently and rolls the file back to
    DEFER if this function is ever wrong.
    """
    pack_canon = {canon(l) for l in pack_chunk if l.strip()}

    # 🔴 A PROTECTED REGION IS INDIVISIBLE, and this is what the first draft got
    # wrong. `verify_invariant` requires regions to survive CONTIGUOUSLY, not
    # merely to survive. A region — an anchor block, a `## Project-specific`
    # block — routinely contains a line the pack ALSO has; treating that line as
    # an anchor split the block around the pack's copy of it, and the invariant
    # correctly refused all 13 the sibling repo writes and 6 of the reference monorepo's.
    #
    # So inside a region every line is carried and none is an anchor: the block
    # travels whole, attached to the last anchor ABOVE it.
    guarded = set()
    for _kind, _k, body in project_regions("\n".join(tgt_chunk)):
        for bl in body.split("\n"):
            if bl.strip():
                guarded.add(canon(bl))

    _drop = replaced_pack_lines(pack_chunk, tgt_chunk, corpus, base)
    if _drop:
        pack_chunk = [l for i, l in enumerate(pack_chunk) if i not in _drop]
        pack_canon = {canon(l) for l in pack_chunk if l.strip()}

    carried, anchor, pending, prev_blank = [], None, [], False
    for line in tgt_chunk:
        if not line.strip():
            if pending:
                pending.append(line)
            prev_blank = True
            continue
        c = canon(line)
        was_blank, prev_blank = prev_blank, False
        if c in guarded:
            if not pending and was_blank:
                pending.append("")
            pending.append(line)
            continue
        if c in pack_canon:
            if pending:
                carried.append((anchor, pending))
                pending = []
            anchor = c
            continue
        if corpus.wrote(line):
            continue
        # A run the owner opened with a blank line keeps it: a paragraph stays a paragraph and
        # a note after a list is not glued onto the list's last bullet.
        if not pending and was_blank:
            pending.append("")
        pending.append(line)
    if pending:
        carried.append((anchor, pending))
    if not carried:
        return list(pack_chunk)

    def trimmed(chunk):
        c = list(chunk)
        while c and not c[-1].strip():
            c.pop()
        return c

    top, by_anchor = [], {}
    for a, lines in carried:
        if a is None:
            top.extend(lines)
        else:
            by_anchor.setdefault(a, []).extend(lines)

    def anchored():
        out, heading_done, left, hold = [], False, dict(by_anchor), None
        for line in pack_chunk:
            if hold is not None and line.strip():
                out.extend(hold)
                hold = None
            out.append(line)
            if not heading_done and line.lstrip().startswith("#"):
                heading_done = True
                if top:
                    out.append("")
                    out.extend(trimmed(top))
                # A run the owner wrote first under the heading is anchored ON the heading.
                # Skipping that anchor here sent every such run to the end of its section. It
                # goes where it stood: after the blank line under the heading, before the body.
                if canon(line) in left:
                    hold = trimmed(left.pop(canon(line)))
                    while hold and not hold[0].strip():
                        hold.pop(0)
                continue
            if line.strip():
                c = canon(line)
                if c in left:
                    out.extend(trimmed(left.pop(c)))
        if hold:
            out.extend(hold)
        # An anchor the pack deleted. The line still ships — at the end of its
        # own section, the nearest true thing left to say about where it went.
        for lines in left.values():
            out.extend(trimmed(lines))
        return out

    def appended():
        out, heading_done = [], False
        tail = list(top)
        for _a, lines in carried:
            if _a is not None:
                tail.extend(lines)
        for line in pack_chunk:
            out.append(line)
            if not heading_done and line.lstrip().startswith("#"):
                heading_done = True
        if tail:
            out.append("")
            out.extend(trimmed(tail))
        return out

    # 🔴 ORDER IS PART OF THE CONTENT, and the anchored placement can break it.
    # Anchoring each run to the pack's copy of the line it followed puts the runs
    # in PACK order — and when the pack has reordered that material, the owner's
    # notes come out shuffled. `verify_invariant`'s ORDER leg caught this on all
    # 12 the sibling repo rows, and it was right to: a document whose sentences
    # moved reads differently even though every line survived.
    #
    # So the anchored result is CHECKED, not trusted. If the owner's lines would
    # come out in a different relative order than they went in, the whole set is
    # emitted contiguously at the end of the section in the order they were
    # written. That trades some adjacency for order, which is the right way round
    # — a note in the wrong neighbourhood is still readable; a paragraph whose
    # sentences swapped is not.
    want = [canon(l) for _a, lines in carried for l in lines if l.strip()]
    got = [c for c in (canon(l) for l in anchored() if l.strip()) if c in set(want)]
    seq, i = [], 0
    for c in got:
        if i < len(want) and c == want[i]:
            seq.append(c)
            i += 1
    woven = anchored() if i == len(want) else appended()
    # Placing a run can leave two blank lines where one was (its own and the pack's): keep one.
    return [l for n, l in enumerate(woven) if l.strip() or n == 0 or woven[n - 1].strip()]


def compose_adjust(pack_norm, tgt_body, anchors, s_keys, proj_keys, corpus=None, base=None):
    """Pack body for every shared section; the target's own sections kept byte-for-byte AND
    IN THE PLACE THE OWNER PUT THEM.

    ADJUST is the verb for a file where the owner added sections the pack does not have. Every
    line it deletes is a line the corpus proved the framework wrote; every line the corpus
    could not account for lives in a section this composer copies verbatim.

    PLACEMENT IS TARGET ORDER. This used to append every kept section at end-of-file, and
    compose_enhance's own docstring already called that a correctness defect rather than a
    cosmetic one — the same reasoning applies here and harder. MEASURED on the reference monorepo: 43
    kept sections across 23 of 28 ADJUST rows moved more than a quarter of the file downward.
    ai/patterns/migrations.md sent `## Project-specific (<Project> V1)` from the second heading
    to the LAST, under sixteen sections of generic guidance, while the pack's EMPTY
    `## Project-specific (auto-generated…)` placeholder took the top. ai/patterns/saga.md sent
    `## <Project> V1 — primary guidance lives elsewhere` — a note whose entire purpose is to be
    read before the generic advice — to the bottom of the generic advice.

    verify_invariant could not see any of it, because its LINES leg is set membership over
    canon(line) and a set has no order. That is not knowledge loss in the byte sense; it is
    knowledge loss in the operational sense, because an agent reading top-down now meets the
    generic pack body first and an empty placeholder where the project block used to be.

    So the target's section ORDER is the skeleton. Each target section is emitted in place:
    a section the pack also owns is emitted with the PACK's body (that is what makes this a
    merge and not a keep), and a section only the target has is emitted verbatim, marked.
    Pack-only sections are spliced after the nearest preceding pack section the target
    actually has — the same rule compose_enhance uses, and the reason both are idempotent.
    """
    t_lines = tgt_body.split("\n")
    p_lines = pack_norm.split("\n")
    pack_line_set = {canon(l) for l in p_lines}

    def trim(chunk):
        c = list(chunk)
        while c and not c[-1].strip():
            c.pop()
        return c

    def keep_block(key, chunk):
        name = re.sub(r"\s+", "-", key)
        return (["<!-- setup-project:kept-project-section name=%s -->" % name]
                + chunk + ["<!-- setup-project:kept-project-section end -->"])

    # --- the pack, as an ORDERED LIST of sections, not a dict ----------------------------
    # SECTION KEYS REPEAT, and a dict silently swallows the repeats. ai/patterns/adr-template.md
    # ships `## Context` three times, `## Decision`, `## Consequences` and `## Alternatives
    # considered` twice each — once as the blank template, once inside the worked ADR example,
    # with different bodies. Keying by name collapsed 43 line-instances out of that one file in
    # the first draft of this composer. Occurrences are matched positionally: the n-th `##
    # Context` in the target takes the n-th `## Context` in the pack.
    p_pre, p_secs = [], []
    for k, head, a, b in section_spans(p_lines):
        if head is None:
            p_pre = p_lines[a:b]
            continue
        p_secs.append((k, trim(p_lines[a:b])))
    p_pre = trim(p_pre)
    p_by_key = {}
    for i, (k, _c) in enumerate(p_secs):
        p_by_key.setdefault(k, []).append(i)

    # --- walk the TARGET in its own order -------------------------------------------------
    # A block's key is the PACK INDEX it came from (an int) or None for a kept target section.
    # ⭐ THE PREAMBLE IS WOVEN TOO, not simply surrendered to the pack.
    #
    # "The pack owns the preamble by definition" holds when everything above the
    # first heading is framework boilerplate — and for most files it is. It is
    # false for a file whose H1 the owner rewrote: `ai/patterns/multi-tenancy.md`
    # deferred on exactly one violation, `LINE # Multi-Tenancy Pattern`, its own
    # title, because this branch dropped it before any section logic ran. Weaving
    # it costs nothing when the preamble is boilerplate (nothing is unattributed,
    # so the pack's copy is returned unchanged) and saves the file when it is not.
    t_pre = []
    for k, head, a, b in section_spans(t_lines):
        if head is None:
            t_pre = trim([l for l in t_lines[a:b] if not ENGINE_MARKER.match(l)])
            break
    blocks = [(None, weave_section(p_pre, t_pre, corpus, base)
               if (corpus is not None and t_pre) else p_pre)]
    consumed = set()
    seen = {}
    for k, head, a, b in section_spans(t_lines):
        if head is None:
            continue                               # handled above
        # The target's own section. Drop this engine's OWN seam markers before re-wrapping:
        # without it the second run reads the `end -->` line it wrote as part of the section
        # body, wraps it again, and the file grows one marker per run — measured, 28 of 28
        # ADJUST rows drifted on run 2.
        own = trim([l for l in t_lines[a:b] if not ENGINE_MARKER.match(l)])
        own = _strip_pack_tail(own, pack_line_set)
        if k in s_keys and k not in proj_keys:
            n = seen.get(k, 0)
            seen[k] = n + 1
            idxs = p_by_key.get(k, ())
            if n < len(idxs):
                pi = idxs[n]
                consumed.add(pi)
                chunk = p_secs[pi][1]
                # ⭐ With a corpus, a shared section is WOVEN rather than replaced:
                # the pack's body wins the wording, the owner's own lines are
                # carried into it. Without one the old behaviour stands, so a
                # degraded corpus can never silently start dropping lines.
                if corpus is not None:
                    chunk = weave_section(chunk, own, corpus, base)
                blocks.append((pi, chunk))
            elif own:
                # The target repeats a heading more times than the pack does. The extra copy
                # has no pack counterpart, so it is the target's own and is kept verbatim.
                blocks.append((None, keep_block(k, own)))
            continue
        if own:
            blocks.append((None, keep_block(k, own)))

    # --- splice the pack sections the target does not have, in pack order ------------------
    # Each goes next to its pack NEIGHBOUR: after the nearest preceding pack section already
    # in the result, or failing that before the nearest following one. Sections placed earlier
    # in this loop join `blocks`, so a run of consecutive pack-only sections chains off one
    # another and keeps pack order without any special case.
    #
    # THE FALLBACK IS END-OF-FILE, NOT TOP-OF-FILE, and that is the whole point. When the two
    # documents share NO section names at all — ai/patterns/tenant-isolation.md, where the
    # pack is a security lens and the installed file is the project's own row-level isolation
    # contract — there is no neighbour to anchor to, and inserting after the preamble would
    # push every one of the owner's sections below the entire generic body. That is the
    # defect, restated: `## <Project> V1 — primary guidance lives elsewhere` is a note whose
    # only job is to be read BEFORE the generic advice. Target order wins; the pack body
    # follows it.
    for pi, (k, chunk) in enumerate(p_secs):
        if pi in consumed:
            continue
        at = None
        for prev in range(pi - 1, -1, -1):
            pos = next((n for n, (bk, _l) in enumerate(blocks) if bk == prev), None)
            if pos is not None:
                at = pos + 1
                break
        if at is None:
            for nxt in range(pi + 1, len(p_secs)):
                pos = next((n for n, (bk, _l) in enumerate(blocks) if bk == nxt), None)
                if pos is not None:
                    at = pos
                    break
        if at is None:
            at = len(blocks)
        blocks.insert(at, (pi, chunk))
        consumed.add(pi)

    out = []
    for _k, lines in blocks:
        if out:
            out.append("")
        out.extend(lines)
    while out and not out[-1].strip():
        out.pop()
    out.append("")

    if anchors:
        at = _insertion_index(out)
        block = []
        for a in anchors:
            block.extend(a.split("\n"))
            block.append("")
        out = out[:at] + block + out[at:]
    return "\n".join(out)


def compose_enhance(pack_norm, tgt_raw):
    """Splice in the pack's `## ` sections that the target does not have. Deletes nothing.

    This is the single implementation of the additive merge. `--include=merge-additive` in
    apply-study-decisions.sh routes here; the bash copy that used to live there was removed
    rather than left to drift, and lint-setup-contracts.sh Rule 7 keeps it removed.

    PLACEMENT IS PACK ORDER, not end-of-file, and that is a correctness property rather than a
    cosmetic one. Appending at the end -- what the bash version did -- leaves the new block out
    of sequence, so the NEXT diff sees the same text as both a target-only loss and a pack-side
    gain and re-classifies the row. Measured: `.claude/agents/performance-optimizer.md` was
    ENHANCE on run 1 (loss 0, gain 13) and OVERRIDE on run 2 (loss 13, gain 13). It converged
    on run 3 and lost nothing on the way, but "converges eventually" is not idempotent. Each
    pack-only section is therefore spliced directly after the nearest preceding pack section
    the target actually has, which leaves every existing target section exactly where it was.
    """
    src_lines = pack_norm.split("\n")
    tgt_lines = tgt_raw.split("\n")
    while tgt_lines and not tgt_lines[-1].strip():
        tgt_lines.pop()
    tgt_spans = section_spans(tgt_lines)
    tgt_end_of = {}
    for k, head, a, b in tgt_spans:
        tgt_end_of[k] = b

    inserts = {}          # target line index -> [lines to splice in there]
    added = []
    last_shared_key = None
    for k, head, a, b in section_spans(src_lines):
        if head is None:
            last_shared_key = "«preamble»"
            continue
        text = head[3:].strip()
        if text and text in tgt_raw:
            last_shared_key = k
            continue
        chunk = src_lines[a:b]
        while chunk and not chunk[-1].strip():
            chunk.pop()
        at = tgt_end_of.get(last_shared_key, len(tgt_lines))
        block = ["", "<!-- setup-project:merged-from-pack section=%s -->" % re.sub(r"\s+", "-", text)]
        block += [l for l in chunk if not ENGINE_MARKER.match(l)]
        block.append("<!-- setup-project:merged-from-pack end -->")
        inserts.setdefault(at, []).extend(block)
        added.append(text)

    out = []
    for i, l in enumerate(tgt_lines):
        for x in inserts.get(i, ()):
            out.append(x)
        out.append(l)
    for x in inserts.get(len(tgt_lines), ()):
        out.append(x)
    out.append("")
    return "\n".join(out), added


# ---------------------------------------------------------------------------------------
# § The hard invariant — checked on the bytes actually written
# ---------------------------------------------------------------------------------------
def fingerprint(original_text, corpus, target_root):
    """(protected_lines, protected_tokens, protected_regions) — what must survive any write.

    THREE LEGS, DELIBERATELY NOT SHARING A FAILURE MODE. This matters more than it looks:
    the first draft derived all of them from the provenance corpus, so a corpus that was
    wrong made the classifier AND its own safety net wrong in the same direction. The fixture
    in scripts/test-merge-decide.sh proved it — fed a corpus that declared the owner's lines
    to be pack text, the engine reached OVERRIDE, found nothing to protect, and wrote. A net
    that fails whenever the thing it is checking fails is not a net.

      LINES (corpus-dependent). Every non-trivial line of the ORIGINAL whose origin the
        corpus cannot prove. Strictly stronger than any token rule, and the only leg that
        catches NEGATIVE knowledge — "BaseModal, FormField, useCrud ... don't exist in v1" is
        expressed about identifiers that are ABSENT from the repo, so no presence test sees it.

      TOKENS (independent of git history). Path tokens anywhere in the ORIGINAL that RESOLVE
        on disk AND are absent from the CURRENT pack text. Both conditions are required:
        resolution alone fires on framework files that exist only because the framework
        installed them (`ai/patterns/api-contract.md`), which cost 2 false positives out of 20
        on the first validation panel.

      REGIONS (independent of everything). Anchor blocks and bare `## Project-specific`
        sections, verbatim. No corpus, no disk, no heuristic — if it was in the original it is
        in the result.
    """
    lines = [l.rstrip() for l in original_text.split("\n")]
    prot_lines = [l for l in lines if l.strip() and is_evidence(l) and not corpus.wrote(l)]

    # THE CURRENT PACKS, NOT THE HISTORICAL ONES. This is the one place the provenance thesis
    # has to be overruled, and the reason is the limitation stated in § Provenance corpus: the
    # packs were authored partly by MINING THESE REPOS, so the history contains the owner's own
    # identifiers as pack "e.g." text. `libs/database/src/repository/data-access.ts` is the
    # owner's DataAccess base class; it ships in a HISTORICAL pack as an example and in no
    # current one. Excluding it because a 2026-04 pack once mentioned it means the framework
    # gets to delete a reference to the project's own file on the strength of having once
    # copied it — which is exactly backwards.
    #
    # A path that the CURRENT packs still ship is framework text and stays excluded; the
    # framework can put back what the framework currently writes. A path that only the history
    # knows, and that RESOLVES in this repo, is about this project today.
    #
    # MEASURED cost of the change, on the real rows: 3 of 164 OVERRIDE rows across the two
    # repos stop being replaceable outright — `.claude/skills/extract-base-class-idiom.md`
    # (data-access.ts, a true protection), `.claude/commands/design-system.md`
    # (ai/patterns/event-bus.md, the project's own pattern doc — a true protection), and
    # `.claude/commands/refactor.md` (../skills/refactoring-sweep.md, a framework file — a
    # false positive in the safe direction). None of them is deferred: see the ADJUST fallback
    # in § main, which recomposes and re-verifies before giving up on a row.
    pack_now = corpus.pack_paths_current or corpus.pack_paths
    toks = set()
    # With an exact base, a path only the base's lines carry is the pack's own text, which the
    # pack has since removed (data-flow-auditor's `ai/patterns/realtime-client.md` example): not
    # a project reference a merge destroys. A line the project wrote still protects its paths.
    in_base = getattr(corpus, "in_base", None)
    whole = "\n".join(l for l in lines if not (in_base and in_base(l)))
    for t in set(PATH_RE.findall(whole)) | set(FILE_RE.findall(whole)) | set(DOTFILE_RE.findall(whole)):
        tt = canon_token(t)
        if tt in pack_now:
            continue
        if (os.path.exists(os.path.join(target_root, tt))
                or os.path.exists(os.path.join(target_root, ".claude", tt))):
            toks.add(t)
    # Identifiers are harvested from the lines the OWNER wrote. A regenerated anchor line
    # (ANCHOR_GEN_RE) carries whatever the profile said this run — `Vitest`, `PascalCase`,
    # a base-class name — and Phase 4.6 rewrites it from the profile every time, so an
    # identifier that only ever appeared there is not a fact the write destroyed.
    for t in set(IDENT_RE.findall("\n".join(l for l in prot_lines if anchor_gen_key(l) is None))):
        if t not in corpus.pack_idents:
            toks.add(t)
    return prot_lines, toks, project_regions(original_text)


def _significant(lines):
    """The lines a reader would actually see: no blanks, no seam markers this engine writes.

    Compared in gcanon() space so a regenerated anchor line (see ANCHOR_GEN_RE) matches by
    shape. Without that, the region test reports every re-cited anchor block as SCATTERED.
    """
    return [gcanon(l) for l in lines if l.strip() and not ENGINE_MARKER.match(l)]


RULE_IMPORT_RE = re.compile(r'^\s*@(\.claude/rules/[A-Za-z0-9._-]+\.md)\s*$')


def _budget_evicted_rule(line, target_root):
    """⭐ A rule import that vanished while its rule FILE is still on disk was EVICTED,
    not lost — and the difference decides whether the advice we print is right or wrong.

    `wire-rule-imports.sh` imports the foundational rules unconditionally and then buys
    as many pack rules as a 12,000-token budget affords, smallest first. What does not
    fit is dropped from `CLAUDE.md` ON PURPOSE, and the script says so in full: it names
    every dropped rule, prices it, and points at `scope-rules.sh` to make it free.

    📏 On the sibling repo it dropped four — `i18n.md` (~2,986 tok) among them — and C2n
    reported the missing `@.claude/rules/i18n.md` as KNOWLEDGE_LOSS with the standing
    remedy: "Restore it from the backup." Following that would re-import ~2,986 tokens on
    every turn and undo a refusal the framework had just made deliberately. Two parts of
    the same tool, giving opposite instructions about the same line.

    So the test is whether the KNOWLEDGE is gone or only the IMPORT. The rule file still
    on disk means nothing was destroyed and `scope-rules.sh` will load it on match; the
    file gone too means the pack was removed under the owner's feet, which is real loss
    and stays an ERR.
    """
    if target_root is None:
        return None
    m = RULE_IMPORT_RE.match(line)
    if not m:
        return None
    return m.group(1) if os.path.exists(os.path.join(target_root, m.group(1))) else None


def _subsequence(hay, needle):
    """Does `needle` appear inside `hay` in order, insertions allowed? Canonical lines."""
    it = iter(hay)
    return all(any(h == n for h in it) for n in needle)


def _intact_in_one_region(res_regions, needle):
    """⭐ Is `needle` still whole, in order, INSIDE A SINGLE region of the result?

    This is the question the SHREDDED check should have been asking, and for a long
    time was not. It asked `_contiguous(whole_result, needle)` — is the block an
    UNBROKEN run in the finished file — which makes any line INSERTED into a
    project-specific block read as destruction of that block.

    📏 Measured on the sibling repo: **94 KNOWLEDGE_LOSS errors**, one per agent file,
    all of them this. The insertion in every case was
    `> - **Where this applies here** (`baseline`): …` — a citation
    `apply-anchors.sh` adds to the anchor block on purpose. The diff against the
    run's own backup is a single `+` line and nothing else. So the audit was
    reporting the framework's own designed behaviour as knowledge destroyed, on
    every file it touched, on a healthy project.

    Shredding is a real failure and still needs catching: it is the owner's block
    being SCATTERED — lines pushed out of the region into the body, or split across
    two regions — which is what happens when a writer replaces a block wholesale and
    sprays the survivors. That is `not in one region`, not `not adjacent`.

    So: every significant line of the original block must still sit inside ONE
    region of the result, in its original order. Insertions between them are the
    merge working. A line that escaped the block, or a block torn in half, still
    fails — and the ORDER leg still catches reordering within it.
    """
    return any(_subsequence(r, needle) for r in res_regions)


def _in_order(hay, needle):
    """Is `needle` a subsequence of `hay`, in order? Returns the first line that is not."""
    it = iter(hay)
    for x in needle:
        for y in it:
            if y == x:
                break
        else:
            return x
    return None


def new_dangling_refs(original_text, result_text, target_root, ridx=None):
    """Repo-relative paths the RESULT names, the ORIGINAL did not, and that do not resolve.

    THE INVARIANT CONSTRAINS LOSS AND NOTHING CONSTRAINS GAIN. Measured against a post-run
    tree: 19 files gained 29 in-repo path references that do not resolve —
    `.claude/agents/api-contract-sentry.md` began citing src/lib/http.ts and
    src/composables/usePaymentMethods.ts; `.claude/commands/rollback-deploy.md` began citing
    ai/runbooks/2026-08-22-prod-rollback.md. Every one sampled was pack EXAMPLE output or a
    forward reference to a ledger a sibling command creates on first use, so none was a defect
    — but "none of the ones I sampled" is not a measurement, and the class was unbounded.

    This does not block a write. A pack example that names a plausible path is legitimate and
    a rule that refused it would refuse most of the packs. It is counted and recorded, so the
    class has a number attached to it and a regression would show up as that number moving.
    """
    before = set(PATH_RE.findall(original_text))
    after = set(PATH_RE.findall(result_text))
    out = []
    for t in sorted(after - before):
        tt = canon_token(t)
        if not (REPO_SHAPED.match(tt) or tt.startswith("ai/") or tt.startswith(".claude/")):
            continue
        if os.path.exists(os.path.join(target_root, tt)):
            continue
        if ridx is not None and ridx.resolves(tt):
            continue
        out.append(t)
    return out


_FM_KEY_RE = re.compile(r"^[A-Za-z_][\w.-]*:")


def _frontmatter_broken(text):
    """Why this text's YAML frontmatter will not parse, or None when it is fine.

    Structural, not a YAML parse — this repo cannot assume PyYAML is installed, and the one
    defect class that needs catching here is coarse enough to see without a parser: a compose
    that re-emits the target's own `description:` line and the prose under it ABOVE the pack's
    frontmatter, so the opening `---` is never closed and the whole body is swallowed into the
    frontmatter. Measured on a live ADJUST row (`.claude/commands/redesign.md`): the engine knew
    both descriptions — it logged the field delta — and still wrote a file whose frontmatter no
    tool can read, because every preservation leg passed. Every line WAS present; the document
    was not.
    """
    if not text.startswith("---\n"):
        return None                      # no frontmatter at all — nothing to break
    lines = text.split("\n")
    for i in range(1, len(lines)):
        if lines[i].strip() == "---":
            body_start = i
            break
    else:
        return "the opening `---` is never closed"
    seen = set()
    open_block = False          # the last key had no inline value, so list/indented lines belong to it
    for l in lines[1:body_start]:
        if not l.strip() or l.lstrip().startswith("#"):
            continue
        if _FM_KEY_RE.match(l):
            key = l.split(":", 1)[0]
            if key in seen:
                return "duplicated key `%s`" % key
            seen.add(key)
            val = l.split(":", 1)[1].strip()
            open_block = val in ("", "|", ">", "|-", ">-") or val.startswith(("[", "{")) and not val.endswith(("]", "}"))
            continue
        if l.startswith((" ", "\t")) or l.lstrip().startswith("- "):
            # MEASURED: a merge that dropped `paths:` but kept its items left `  - "apps/api/src/**"`
            # as the first lines of the frontmatter — a YAML list, not a mapping; the rule's scope
            # was gone and every reader refused the file. A value line needs a key that opened it.
            if not open_block:
                return "a value line sits under no key that takes one (not a mapping): %s" % l.strip()[:120]
            continue
        return "a non-key line sits inside the frontmatter: %s" % l.strip()[:120]
    return None


def frontmatter_keys(text):
    """Top-level frontmatter keys, or None when there is no frontmatter."""
    fm, _b = _split_fm(text)
    if fm is None:
        return None
    return {l.split(":", 1)[0] for l in fm if _FM_KEY_RE.match(l)}


def check_frontmatter_tree(target, against=None):
    """The post-refresh gate: every rule, command, agent, lens and skill file's frontmatter parses as
    a mapping, and (with `against`, a git ref of the target) still has every key it had there.
    Returns a list of problems, empty when clean. A file already broken at `against` is reported
    once as pre-existing, never charged to the refresh."""
    problems = []
    roots = [os.path.join(target, ".claude", d) for d in ("rules", "commands", "agents", "lenses", "skills")]
    for root in roots:
        for dirpath, _dirs, files in os.walk(root):
            if os.sep + "backups" in dirpath:
                continue
            for fn in files:
                if not fn.endswith(".md"):
                    continue
                path = os.path.join(dirpath, fn)
                rel = os.path.relpath(path, target).replace(os.sep, "/")
                if rel.startswith(os.path.join(".claude", "skills")) and fn != "SKILL.md" \
                        and os.path.dirname(rel) != os.path.join(".claude", "skills"):
                    continue                    # a skill's sidecar, not an artifact
                text = _read_text(path)
                before = None
                if against:
                    r_ = subprocess.run(["git", "-C", target, "show", "%s:%s" % (against, rel)],
                                        capture_output=True, text=True)
                    before = r_.stdout if r_.returncode == 0 else None
                why = _frontmatter_broken(text)
                if why:
                    if before is not None and _frontmatter_broken(before):
                        problems.append("pre-existing  %s — %s" % (rel, why))
                    else:
                        problems.append("BROKEN  %s — %s" % (rel, why))
                    continue
                if before is not None and _frontmatter_broken(before) is None:
                    kb, ka = frontmatter_keys(before) or set(), frontmatter_keys(text) or set()
                    lost = sorted(kb - ka)
                    if lost:
                        problems.append("KEYS-LOST  %s — %s" % (rel, ", ".join(lost)))
    return problems


def verify_invariant(original_text, result_text, corpus, target_root, fm_may_drop=()):
    """Return (ok, [violations]). Runs on the RESULT, never on the intent.

    FIVE CHECKS OVER THE THREE LEGS. The first draft compared SETS of canonical lines, which
    left three blind spots, two of them measured biting:

      * MULTISET, not set. A file that says the same protected line twice and comes back
        saying it once has lost an instance, and a set cannot see that.
      * REGIONS must survive CONTIGUOUSLY. Line-by-line membership passes a region that has
        been shredded across the file — every line present, the block gone.
      * ORDER. This is the one that bit. compose_adjust relocated 43 kept sections across 23
        of 28 ADJUST rows to end-of-file, moving `## Project-specific (<Project> V1)` from the
        second heading to the last and `## <Project> V1 — primary guidance lives elsewhere`
        below the generic guidance it exists to precede. Every line was still present, so a
        set-membership check returned True on all 23. Order is not decoration in a file an
        agent reads top-down.
    """
    if any(ANCHOR_POINTER.match(l) for l in result_text.split("\n")):
        kept, inside = [], False
        for l in original_text.split("\n"):
            inside = bool(ANCHOR_START.match(l)) or (inside and not ANCHOR_END.match(l))
            if not (inside and (anchor_gen_key(l) or QUOTE_BLANK.match(l))):
                kept.append(l)
        original_text = "\n".join(kept)
    prot_lines, prot_toks, prot_regions = fingerprint(original_text, corpus, target_root)
    # A frontmatter key the RESULT still carries had its value replaced, not lost: pack wins on
    # shared keys, and frontmatter_delta reports the change. Without this, the old value of a
    # shared key is "protected" and the only result that passes is one with the key twice.
    o_lines = [l.rstrip() for l in original_text.split("\n")]
    o_ent = _frontmatter_entries(o_lines) or []
    r_keys = {k for k, _a, _b in (_frontmatter_entries(result_text.split("\n")) or [])}
    replaced = {o_lines[i] for k, a, b in o_ent if k in r_keys for i in range(a, b)}
    if replaced:
        prot_lines = [l for l in prot_lines if l not in replaced]
    res_lines = result_text.split("\n")
    # gcanon(), not canon(): a line apply-anchors.sh regenerates is compared by SHAPE, so the
    # mandatory Phase 4.6 citation repair is not scored as a Phase 5 loss. See ANCHOR_GEN_RE.
    res_canon = [gcanon(l) for l in res_lines]

    have = {}
    for c in res_canon:
        have[c] = have.get(c, 0) + 1
    need = {}
    for l in prot_lines:
        c = gcanon(l)
        need[c] = need.get(c, 0) + 1

    lost_lines, lost_dupes, evicted_rules = [], [], []
    seen = set()
    for l in prot_lines:
        c = gcanon(l)
        if c in seen:
            continue
        seen.add(c)
        short = have.get(c, 0)
        if short == 0:
            ev = _budget_evicted_rule(l, target_root)
            (evicted_rules if ev else lost_lines).append(ev or l)
        elif short < need[c]:
            lost_dupes.append((l, need[c], short))

    lost_toks = sorted(t for t in prot_toks if t not in result_text)

    # MARKERS — the R3 rule from the fingerprint detector, promoted from a reported opinion to
    # a gate. A line citing this project's own decision record — `ADR-007`, `ai/decisions/7-…`,
    # `docs/adr/…`, a `## Project-specific` heading, a `project-specific:start` marker — is
    # about THIS repo whatever the corpus says about its wording, because the corpus contains
    # pack EXAMPLES of the same shape. Provenance is the wrong question for these; presence is
    # the right one. Kept as a separate violation class so its cost is separately visible:
    # measured over both repos' 235 rows, it refuses NOTHING, which is what a precise rule
    # costs. R1/R2 were deliberately NOT promoted — on the five injected-knowledge probes the
    # LINES leg caught 5 of 5 and the detector 1 of 5, so promoting the noisy rules would buy
    # false DEFERs and no safety the LINES leg does not already provide.
    lost_markers = []
    for l in original_text.split("\n"):
        if not l.strip() or not MARKER_RE.search(l):
            continue
        # A decision-record-shaped line the exact base already had is the pack's example text
        # (`ai/decisions/0007-*.md (new ADR)`), which the pack has since removed; the project's
        # own citations are not in any pack version.
        if getattr(corpus, "in_base", None) and corpus.in_base(l):
            continue
        if have.get(gcanon(l), 0) == 0:
            lost_markers.append(l)

    # The result's OWN regions, so "is the block still whole" is asked inside the block
    # rather than across the whole file. See _intact_in_one_region for why.
    res_regions = [_significant(rbody.split("\n"))
                   for _rk, _rkey, rbody in project_regions(result_text)]
    lost_regions, shredded = [], []
    for kind, _k, body in prot_regions:
        blines = body.split("\n")
        missing = [l for l in blines if l.strip() and gcanon(l) not in have]
        if missing:
            lost_regions.append((kind, len(missing), missing[0].strip()[:100]))
        elif not _intact_in_one_region(res_regions, _significant(blines)):
            shredded.append((kind, _significant(blines)[0][:100]))

    # ORDER runs only over the INSTANCES that are actually present, so it reports reordering
    # and never double-reports a loss the multiset check already named.
    present, used = [], {}
    for l in prot_lines:
        c = gcanon(l)
        n = used.get(c, 0)
        if n < have.get(c, 0):
            present.append(c)
            used[c] = n + 1
    out_of_order = _in_order(res_canon, present) if present else None

    # FRONTMATTER — a preserved-every-line result can still be an unreadable DOCUMENT.
    # Blamed only when the ORIGINAL parsed and the RESULT does not, so a file that arrived
    # broken is not charged to this merge.
    fm_broken = None
    if _frontmatter_broken(original_text) is None:
        fm_broken = _frontmatter_broken(result_text)
        if fm_broken is None:
            kb, ka = frontmatter_keys(original_text) or set(), frontmatter_keys(result_text) or set()
            # `paths` / `globs` may only go where keep_rule_loading declined a pack default, and
            # then the original had none; a key the original had is never silently dropped.
            gone = sorted(kb - ka - set(fm_may_drop))
            if gone:
                fm_broken = "frontmatter key(s) the file had are gone: %s" % ", ".join(gone)

    v = []
    if fm_broken:
        v.append("FRONTMATTER the composed result no longer has readable frontmatter — %s. "
                 "Every protected line survived; the document did not." % fm_broken)
    for l in lost_markers[:8]:
        v.append("MARKER a line citing this project's own decision record was dropped: %s"
                 % l.strip()[:150])
    for kind, n, first in lost_regions:
        v.append("REGION %s block lost %d line(s), first: %s" % (kind, n, first))
    for kind, first in shredded:
        v.append("REGION %s block was SCATTERED — every line survives, but they no longer sit "
                 "together inside one project-specific region, first: %s" % (kind, first))
    if out_of_order is not None:
        v.append("ORDER protected content was REORDERED — the result no longer reads in the "
                 "original's order; first line out of place: %s" % out_of_order.strip()[:140])
    for l in lost_lines[:12]:
        v.append("LINE %s" % l.strip()[:160])
    if len(lost_lines) > 12:
        v.append("LINE ... and %d more" % (len(lost_lines) - 12))
    for l, want, got in lost_dupes[:6]:
        v.append("LINE (x%d in the original, x%d in the result) %s" % (want, got, l.strip()[:130]))
    for t in lost_toks[:12]:
        v.append("TOKEN %s" % t)
    if len(lost_toks) > 12:
        v.append("TOKEN ... and %d more" % (len(lost_toks) - 12))
    # Reported, never failing. An eviction is the budget doing its job, and the caller
    # prints this so the owner learns which rule stopped loading and what to do about it —
    # which is `scope-rules.sh`, NOT "restore it from the backup". See _budget_evicted_rule.
    if evicted_rules:
        v.append("BUDGET %d rule import(s) dropped by the 12k always-tier budget, files "
                 "still on disk: %s — make them free with scripts/scope-rules.sh rather "
                 "than restoring the import" % (len(evicted_rules), ", ".join(evicted_rules[:6])))

    ok = not (lost_lines or lost_dupes or lost_toks or lost_regions or shredded
              or lost_markers or out_of_order is not None or fm_broken)
    return ok, v


# ---------------------------------------------------------------------------------------
# § Report parsing — same convention apply-study-decisions.sh uses
# ---------------------------------------------------------------------------------------
ROW_RE = re.compile(r"^[ \t]+-[ \t]+`([^`]+)`[ \t]+—[ \t](.*)$")
PACK_RE = re.compile(r"^## ([a-z0-9-]+)$")
KIND_RE = re.compile(r"^### ([a-z-]+)$")
DEC_RE = re.compile(r"\*\*([A-Z-]+)\*\*")


def parse_report(path):
    rows, pack, kind, in_orphans = [], None, None, False
    with open(path, encoding="utf-8", errors="replace") as f:
        for line in f:
            line = line.rstrip("\n")
            if line.startswith("## Project-only files"):
                in_orphans = True
                continue
            m = PACK_RE.match(line)
            if m:
                pack, in_orphans = m.group(1), False
                continue
            m = KIND_RE.match(line)
            if m:
                kind = m.group(1)
                continue
            if in_orphans or not pack or not kind:
                continue
            m = ROW_RE.match(line)
            if not m:
                continue
            d = DEC_RE.findall(m.group(2))
            if not d:
                continue
            rows.append({"pack": pack, "kind": kind, "base": m.group(1),
                         "decision": d[-1], "rest": m.group(2)})
    return rows


# ---------------------------------------------------------------------------------------
# § Ledger — so a resolved row stops being re-proposed and C2k can close
# ---------------------------------------------------------------------------------------
LEDGER_HDR = """# Refresh decisions ledger (M35)

Durable per-file decisions from /setup-project refresh runs. study-existing.sh
reconciles rows recorded here instead of re-proposing them every run.
KEEP-OURS / RESOLVED entries re-open automatically when the pack source changes
(pack@sha8 mismatch). REJECTED / KEEP are permanent until a human deletes the line.

Append via: apply-study-decisions.sh <target> --reject='pack/kind/file.md:rationale'
(or --keep-ours= / --resolve= / --keep=). Manual edits are fine — keep the line shape.

---
"""


def pack_substantive_sha8(path):
    """Byte-compatible with study-existing.sh's function of the same name.

    That normalization strips `[*_`]`, which is correct for a stability hash and would be
    catastrophic anywhere else in this file (see header rule 2). It is used here for exactly
    one purpose: producing the pack@sha8 stamp study-existing.sh will compare against.
    """
    out, fm, anc = [], False, False
    with open(path, encoding="utf-8", errors="replace") as f:
        for i, ln in enumerate(f):
            ln = ln.rstrip("\n")
            if i == 0 and ln.strip() == "---":
                fm = True
                continue
            if fm:
                if ln.strip() == "---":
                    fm = False
                continue
            if ANCHOR_START.match(ln):
                anc = True
                continue
            if anc:
                if ANCHOR_END.match(ln):
                    anc = False
                continue
            out.append(ln)
    body = "\n".join(out) + "\n"
    body = re.sub(r"[ \t]+$", "", body, flags=re.M)
    body = re.sub(r"[*_`]", "", body)
    body = "\n".join(l for l in body.split("\n") if l.strip()) + "\n"
    # `shasum` hashes the byte stream it is fed; the pipeline above feeds it exactly this.
    return hashlib.sha1(body.encode("utf-8", "replace")).hexdigest()[:8]


# ---------------------------------------------------------------------------------------
# § Contract sections — they arrive even where the body does not
# ---------------------------------------------------------------------------------------
# A few paragraphs of a pack file are not prose a project may disagree with: they are the
# file's half of a contract another component checks. The findings clause in each reviewer is
# the one /task depends on: under a run record the reviewer ends with a `refract/findings/v1`
# object, `persist-review.sh` stamps only that object, and the card's closure check refuses a
# review without it. MEASURED on a months-old install: seven reviewers kept their old body
# (longer than the pack, or no exact base), none carried the clause, and every card touching an
# API, a screen, tenant data, a schema or money would have been refused after its whole build.
# So a contract paragraph the installed file lacks is INSERTED, whatever the row's verdict
# (merged, conflict kept, deferred, no-op): added under the same `## ` heading the pack has it
# in (appended under that heading when the file has none), and no line of the file is touched.
# A pack marks a paragraph as a contract by the line `<!-- refract:required-contract -->` right
# above it; the findings clause is recognised by its lead, as every reviewer already carries it.
CONTRACT_MARK = "<!-- refract:required-contract -->"
CONTRACT_LEADS = (("**Under a run record (`/task`).**", "refract/findings/v1"),)


def contract_paragraphs(pack_text):
    """[(heading_line_or_None, [paragraph lines], key)] — key is the text whose presence in a file
    means it carries the contract."""
    lines, out, head, fence, i = pack_text.split("\n"), [], None, False, 0
    while i < len(lines):
        l = lines[i]
        if l.lstrip().startswith(("```", "~~~")):
            fence = not fence
        elif not fence and H2.match(l):
            head = l
        lead = None if fence else next(((ld, k) for ld, k in CONTRACT_LEADS if l.startswith(ld)), None)
        marked = not fence and l.strip() == CONTRACT_MARK
        if lead or marked:
            a = i + 1 if marked else i
            j = a
            while j < len(lines) and lines[j].strip():
                j += 1
            para = lines[a:j]
            if para:
                out.append((head, para, lead[1] if lead else para[0].strip()))
            i = j
            continue
        i += 1
    return out


_SECTION_SYNONYMS = {"output": ("output", "return", "returns", "report", "report format", "deliverable")}


def _same_section(have, want):
    """The project's heading for the pack's section: the same words, a longer form of them
    (`Output format` for `Output`), or a synonym (`Return`). MEASURED: api-reviewer's clause was
    appended in a new `## Output` after `## Related` because the project's heading is
    `## Output format`, and its "the block below" then named nothing."""
    if have == want or have.startswith(want + " ") or want.startswith(have + " "):
        return True
    return any(have == x or have.startswith(x + " ") for x in _SECTION_SYNONYMS.get(want, ()))


def add_missing_contracts(text, pack_text):
    """(text, [keys added]). Inserts each contract paragraph of `pack_text` that `text` lacks."""
    added = []
    for head, para, key in contract_paragraphs(pack_text):
        if key in text:
            continue
        lines = text.split("\n")
        at, fence, related = None, False, None
        want = sec_key(H2.match(head).group(1)) if head is not None else None
        for k, l in enumerate(lines):
            if l.lstrip().startswith(("```", "~~~")):
                fence = not fence
                continue
            m_ = None if fence else H2.match(l)
            if not m_:
                continue
            have = sec_key(m_.group(1))
            if related is None and have.startswith("related"):
                related = k
            if at is None and want is not None and _same_section(have, want):
                at = k + 1
                if at < len(lines) and not lines[at].strip():
                    at += 1
        if at is not None:
            lines[at:at] = para + [""]       # first under the heading, before the block it names
        elif related is not None:
            lines[related:related] = ([head, ""] if head else []) + para + [""]
        else:
            while lines and not lines[-1].strip():
                lines.pop()
            lines += [""] + ([head, ""] if head else []) + para + [""]
        text = "\n".join(lines)
        added.append(key)
    return text, added


_LEDGER_ROW = re.compile(r"\s*- `([^`]+)` →")


def record_ledger(ledger_path, entries, bak_dir=None):
    """entries: [(key, verb, sha8_or_None, why)] — one line per key, last write wins.

    THE LEDGER IS BACKED UP LIKE ANY OTHER FILE THIS RUN REWRITES. It was the one file a run
    mutated with no restore path: the merge backup directory held 149 artifact copies and no
    copy of `_refresh-decisions.md`, the durable record of the OWNER'S OWN decisions. The
    carry-forward of prior rationales below is what protects the content, and it was verified
    to carry 22/22 on a live run — but a carry-forward that ever regresses would be
    unrecoverable, and "verified once" is not a restore path.
    """
    if not entries:
        return 0
    os.makedirs(os.path.dirname(ledger_path), exist_ok=True)
    if not os.path.isfile(ledger_path):
        with open(ledger_path, "w", encoding="utf-8") as f:
            f.write(LEDGER_HDR)
    with open(ledger_path, encoding="utf-8") as f:
        existing = f.read().split("\n")
    keys = {k for (k, _v, _s, _w) in entries}
    # The prior line for a key is REPLACED (one line per key, last write wins — the ledger's
    # own contract). But a prior line a HUMAN wrote carries a rationale, and dropping it is
    # knowledge loss of exactly the kind this engine exists to prevent: measured on
    # the reference monorepo, 22 lines were rewritten and 8 of them were hand-written KEEP-OURS entries
    # explaining WHY the project's version won. The verb is superseded; the reasoning is not,
    # so it is carried into the new line rather than deleted with it.
    # A row's key is the one in ITS OWN prefix (`- `<key>` → …`), never a key its text mentions:
    # a collision row names the winning file in backticks, and a substring search read it as the
    # winner's row (its hand-written reason lost on the next re-merge) and, over a set of keys,
    # chose between the two by Python's hash seed.
    def row_key(l):
        m_ = _LEDGER_ROW.match(l)
        return m_.group(1) if m_ and m_.group(1) in keys else None
    prior, prior_line = {}, {}
    for l in existing:
        k = row_key(l)
        if k is not None:
            prior[k] = l.split("→", 1)[1].strip()
            prior_line[k] = l
    today = datetime.date.today().isoformat()
    line_for = {}
    for k, verb, sha, why in entries:
        stamp = "(%s, pack@%s)" % (today, sha) if sha else "(%s)" % today
        # The SAME decision again (a DEFER re-listed on every run) keeps its line as it is: a
        # re-dated, re-wrapped "[supersedes: …]" line every run made a second refresh dirty.
        m_ = re.match(r"\s*(\S+) \((?:[0-9-]+)(?:, pack@([0-9a-f]+))?\) — (.*)$", prior.get(k, ""))
        if m_ and m_.group(1) == verb and (m_.group(2) or None) == (sha or None) \
                and m_.group(3).split(" [supersedes: ", 1)[0] == why:
            line_for[k] = prior_line[k]
            continue
        if k in prior:
            why = "%s [supersedes: %s]" % (why, prior[k])
        line_for[k] = "- `%s` → %s %s — %s" % (k, verb, stamp, why)
    # A key's line is replaced WHERE IT STANDS; only a key the ledger never had is appended.
    # Moving every touched line to the end made the order depend on which writer ran last, so
    # a second refresh rewrote (and backed up) a ledger whose decisions had not changed.
    kept, placed = [], set()
    for l in existing:
        k = row_key(l)
        if k is None:
            kept.append(l)
        elif k not in placed:
            kept.append(line_for[k])
            placed.add(k)
    while kept and not kept[-1].strip():
        kept.pop()
    kept += [line_for[k] for k, _v, _s, _w in entries if k not in placed and not placed.add(k)]
    new_text = "\n".join(kept) + "\n"
    if new_text == "\n".join(existing):
        return len(entries)        # the same decisions again: no write, no backup
    if bak_dir:
        try:
            # SAME RELATIVE PATH AS EVERY OTHER BACKED-UP FILE. Putting it at the backup
            # root instead made `cp -R <backup>/. <repo>/` restore it to the wrong place,
            # which is the one operation a backup exists for.
            lb = os.path.join(bak_dir, os.path.relpath(ledger_path, os.path.dirname(os.path.dirname(ledger_path))).replace(os.sep, "/"))
            os.makedirs(os.path.dirname(lb), exist_ok=True)
            shutil.copy2(ledger_path, lb)
        except OSError as e:
            sys.stderr.write("WARN could not back up the decisions ledger (%s) — refusing to "
                             "rewrite it without a restore path\n" % e)
            return 0
    with open(ledger_path, "w", encoding="utf-8") as f:
        f.write(new_text)
    return len(entries)


# ---------------------------------------------------------------------------------------
# § Main
# ---------------------------------------------------------------------------------------
WRITE_VERBS = ("OVERRIDE", "ENHANCE", "ADJUST", "MERGE3")
# REPLACE-OR-ENHANCE and ADOPT-PACK-TRIM are handled here TOO, and that is a fix, not a
# widening. apply-study-decisions.sh's blind-replace path has no invariant: it backs the file
# up and copies the pack over it. When the installed file carries a project-specific block the
# pack source lacks, that path now declines and hands the row here instead — but the engine has
# to be willing to take it. A row apply-study-decisions.sh already replaced arrives here as
# NO-OP (target == pack source), so accepting the decision costs nothing on the rows it did
# write.
HANDLED_DECISIONS = ("MERGE", "KEEP-OURS-PLUS-INJECT", "REPLACE-OR-ENHANCE", "ADOPT-PACK-TRIM",
                     "REPLACE-SUPERSEDED")
# REPLACE-SUPERSEDED is the one verb that writes TWO files: the installed command becomes the pack
# file, and what the project wrote in it moves to the lane skill the preset names. See § supersede.
SUPERSEDE_VERB = "SUPERSEDE"


_MANAGED_BLOCK_RE = re.compile(r"(?ms)^<!-- setup-project:managed start[^\n]*-->\n.*?^<!-- setup-project:managed end -->[ \t]*\n?")


def _strip_managed(text):
    """Drop every `setup-project:managed` block. Its own header says everything outside the markers
    is the owner's; inside is written and rewritten by the scripts (wire-rule-imports.sh), whose
    text is not in the markdown corpus. MEASURED: rewording that block's comment made C2n report
    `KNOWLEDGE_LOSS: CLAUDE.md lost 2 line(s)` on every existing install — two lines no owner
    wrote. And a rule import leaving the block loses nothing: the rule file still loads."""
    return _MANAGED_BLOCK_RE.sub("", text)


def _native(path):
    """A path Git Bash wrote, as Windows opens it; one that is not from the root stays."""
    if not path.startswith("/"):
        return path
    return subprocess.run(["cygpath", "-m", path], capture_output=True, text=True).stdout.strip() or path


def verify_pairs(tsv_path, target, packs_root, use_git=True, quiet=False):
    """audit-setup.sh C2n, answered by the same mechanism the engine uses to decide.

    Input: one `rel<TAB>backup<TAB>live` per line. Output on stdout: one line per pair that
    LOST something, as `rel<TAB>lines<TAB>tokens<TAB>regions<TAB>first violation`.

    WHY C2n ASKS THIS QUESTION AND NOT ITS OWN. C2n's loss test was a set difference over
    tokens: path-shaped ones with a resolve check, identifier-shaped ones with no check at all.
    Both halves misfire in the direction that deadlocks a run, because a merge that rewords a
    paragraph drops CamelCase and snake_case words by the dozen. Measured on a real target
    after a clean engine run that lost nothing: 43 KNOWLEDGE_LOSS errors, then 13 after adding
    the two-condition token filter — and all 13 named old pack EXAMPLE text (`race_id`,
    `orders.place_order`, `RelationOptions`) or framework files under their deployed spelling
    (`../templates/snippets/instrumentation-parity.md`, `ai/patterns/event-bus.md`).

    AND WHY NOT JUST WIDEN C2n's TOKEN CORPUS TO THIS ONE. Because that would BLIND it. The
    packs were authored partly by mining these repos, so the historical corpus contains
    `DomainMiddleware` and `X-Product-Id` as pack example tokens — the very identifiers whose
    disappearance (9 -> 0) is how the 2026-08-22 destruction of ai/patterns/multi-tenancy.md was
    detected. A token-level test over this corpus would shrug at that file being overwritten.

    A LINE-level test does not have that failure mode: `"`DomainMiddleware` (NOT a generic
    `TenantContext.set()`) resolves tenant in this order"` is a sentence the owner wrote, and no
    pack ever wrote it, so its deletion is caught even though every token in it is "known".
    """
    corpus = build_corpus(packs_root, use_git=use_git, quiet=quiet)
    if not quiet:
        sys.stderr.write("C2n provenance: %s corpus, %d canonical line(s) from %d blob(s) over %d commit(s)\n"
                         % (corpus.source, corpus.lines, corpus.blobs, corpus.commits))
    with open(tsv_path, encoding="utf-8") as f:
        pairs = f.read()
    if os.name == "nt":  # the shell that wrote the list says /c/x and /tmp/x, which Windows does not open
        pairs = "\n".join("\t".join(_native(c) for c in line.split("\t")) for line in pairs.split("\n"))
    unread = 0
    for line in pairs.split("\n"):
        parts = line.split("\t")
        if len(parts) != 3:
            continue
        rel, bak, live = parts
        try:
            with open(bak, encoding="utf-8", errors="replace") as a:
                before = a.read()
            with open(live, encoding="utf-8", errors="replace") as b:
                after = b.read()
        except OSError as e:
            sys.stderr.write("ERR: %s: not compared: %s\n" % (rel, e))
            unread += 1
            continue
        ok, viol = verify_invariant(_strip_managed(before), _strip_managed(after), corpus, target)
        if ok:
            # A clean file can still have something worth SAYING. Budget evictions are
            # reported, never failed: nl/nt/nr are all 0 and the caller branches on the
            # BUDGET prefix to print a warn instead of an err. Without this row the note
            # would be built and then dropped on the floor — a check that dispatches into
            # empty space, which is the failure mode this repo keeps finding in itself.
            for b in (x for x in viol if x.startswith("BUDGET ")):
                sys.stdout.write("%s\t0\t0\t0\t%s\n" % (rel, b.replace("\t", " ")[:220]))
            continue
        nl = sum(1 for v in viol if v.startswith("LINE "))
        nt = sum(1 for v in viol if v.startswith("TOKEN "))
        nr = sum(1 for v in viol if v.startswith("REGION "))
        first = viol[0].replace("\t", " ")[:220]
        sys.stdout.write("%s\t%d\t%d\t%d\t%s\n" % (rel, nl, nt, nr, first))
    return 1 if unread else 0  # a pair nobody compared is no pass


def main(argv):
    if "--self-test" in argv:
        return self_test()
    for a in argv:
        if a.startswith("--check-frontmatter="):
            against = next((b[len("--against="):] for b in argv if b.startswith("--against=")), None)
            probs = check_frontmatter_tree(a[len("--check-frontmatter="):], against)
            for pr in probs:
                print(pr)
            bad = [pr for pr in probs if not pr.startswith("pre-existing")]
            print("frontmatter: %d problem(s) from this change, %d pre-existing"
                  % (len(bad), len(probs) - len(bad)))
            return 1 if bad else 0
    for a in argv:
        if a.startswith("--verify-pairs="):
            pr = os.path.join(REPO_ROOT, "templates", "packs")
            tgt = None
            for b in argv:
                if b.startswith("--packs-root="):
                    pr = b[len("--packs-root="):]
                elif b.startswith("--target="):
                    tgt = b[len("--target="):]
            if not tgt:
                sys.stderr.write("ERR: --verify-pairs needs --target=<repo>\n")
                return 2
            return verify_pairs(a[len("--verify-pairs="):], tgt, pr,
                                use_git="--no-git" not in argv, quiet="--quiet" in argv)
    if not argv or argv[0].startswith("-"):
        doc = __doc__ or ""
        sys.stderr.write(doc.split("Usage:")[1] if "Usage:" in doc else
                         "usage: merge-decide.py <target-repo> [--apply] [--dry-run] "
                         "[--conservative] [--json=<path>]\n")
        return 2

    target = os.path.abspath(argv[0])
    opts = argv[1:]
    apply_ = "--apply" in opts
    quiet = "--quiet" in opts
    no_ledger = "--no-ledger" in opts
    conservative = "--conservative" in opts
    additive_only = "--additive-only" in opts
    rebuild = "--rebuild-corpus" in opts
    use_git = "--no-git" not in opts
    report = os.path.join(target, ".claude", "_study-existing-report.md")
    jsonout = None
    only = None
    verbs = set(WRITE_VERBS) | {SUPERSEDE_VERB}
    packs_root = os.path.join(REPO_ROOT, "templates", "packs")
    base_root = None
    for o in opts:
        if o.startswith("--report="):
            report = o[len("--report="):]
        elif o.startswith("--json="):
            jsonout = o[len("--json="):]
        elif o.startswith("--only="):
            only = o[len("--only="):]
        elif o.startswith("--verbs="):
            verbs = {v.strip().upper() for v in o[len("--verbs="):].split(",") if v.strip()}
        elif o.startswith("--packs-root="):
            packs_root = o[len("--packs-root="):]
        elif o.startswith("--base-root="):
            base_root = o[len("--base-root="):]
        elif o.startswith("--record="):
            pass
        elif o not in ("--apply", "--dry-run", "--quiet", "--no-ledger", "--conservative",
                       "--additive-only", "--no-git", "--rebuild-corpus", "--self-test"):
            sys.stderr.write("unknown arg: %s\n" % o)
            return 2
    if conservative:
        verbs = set()

    if not os.path.isdir(target):
        sys.stderr.write("ERR: target not found: %s\n" % target)
        return 1
    if not os.path.isfile(report):
        sys.stderr.write("ERR: study report not found at %s — run scripts/study-existing.sh first\n" % report)
        return 1

    rows = [r for r in parse_report(report) if r["decision"] in HANDLED_DECISIONS]
    if only:
        rows = [r for r in rows if only in "%s/%s/%s" % (r["pack"], r["kind"], r["base"])]

    corpus = build_corpus(packs_root, use_git=use_git, quiet=quiet, rebuild=rebuild)
    ridx = None
    projrx = None
    bn = os.path.basename(target)
    if bn:
        projrx = re.compile(re.escape(bn.split("-")[0]), re.I)

    out = []
    # ---- M41 pre-pass: cross-pack collisions are decided BEFORE the loop, by CONTENT ------
    # Doing it here rather than first-come inside the loop is what makes the answer
    # order-independent: reordering the study report's pack sections cannot change which pack
    # owns an installed path any more.
    by_target = {}
    for _r in rows:
        if _r["decision"] == "REPLACE-SUPERSEDED":
            continue      # decided by § supersede, which owns its own target
        _src = os.path.join(packs_root, _r["pack"], _r["kind"], _r["base"])
        _tgt = resolve_target(target, _r["kind"], _r["base"], _r["pack"], packs_root)
        if _tgt and os.path.isfile(_src):
            by_target.setdefault(_tgt, []).append(_r)
    claimed = {}      # target path -> the key that owns it this run
    collision_note = {}
    for _tgt, _rs in by_target.items():
        _key0 = "%s/%s/%s" % (_rs[0]["pack"], _rs[0]["kind"], _rs[0]["base"])
        # The OWNER of an installed command is not always a row this run. MEASURED on a real
        # repo: run 1 had backend + frontend `add-feature.md` rows, backend won, frontend was
        # SKIPped — and, not being ledgered, came back alone in run 2, where a single row meant no
        # collision, so the frontend body OVERRODE 361 lines of the installed backend command.
        # So for a command, every pack that ships the name is a candidate, row or not.
        _cands = [(_r["pack"], _r["kind"], _r["base"]) for _r in _rs]
        if _rs[0]["kind"] == "commands" and os.path.isdir(packs_root):
            for _p in sorted(os.listdir(packs_root)):
                _alt = os.path.join(packs_root, _p, "commands", _rs[0]["base"])
                # A lane preset installs as `<name>.<pack>.md`; it never contends for the bare name.
                if lane_preset_destination(_alt) is not None:
                    continue
                if os.path.isfile(_alt) and _p not in {c[0] for c in _cands}:
                    _cands.append((_p, "commands", _rs[0]["base"]))
        if len(_cands) < 2:
            claimed[_tgt] = _key0
            continue
        _scored = []
        for _pk, _kd, _bs in _cands:
            _src = os.path.join(packs_root, _pk, _kd, _bs)
            _d, _ratio = collision_score(_src, _tgt, _kd, target)
            _scored.append((-_d, -_ratio, _pk, "%s/%s/%s" % (_pk, _kd, _bs), _d, _ratio))
        _scored.sort()
        claimed[_tgt] = _scored[0][3]
        collision_note[_tgt] = {
            "winner": _scored[0][3],
            "why": ("the installed file matches this pack's text best: frontmatter "
                    "description %s, %.0f%% of the installed body accounted for"
                    % ("MATCHES" if _scored[0][4] else "differs", 100.0 * _scored[0][5])),
            "candidates": [{"key": c[3], "description_match": bool(c[4]),
                            "body_match": round(c[5], 4)} for c in _scored],
        }
    ts = datetime.datetime.now().strftime("%Y%m%d-%H%M%S")
    bak_dir = os.path.join(target, ".claude", "backups", "merge-decide-%s" % ts)
    try:
        ledger_lines = _read_text(os.path.join(target, ".claude", "_refresh-decisions.md")).split("\n")
    except OSError:
        ledger_lines = []
    counts = {}
    written = rolled_back = 0
    ledger_entries = []

    # EVERY row is written inside this try. A row that raises — an unwritable target, a
    # read-only mount, a full disk — must not abort the run before the durable record is
    # produced. MEASURED (2026-08-23): `chmod 444` on one target raised an uncaught
    # PermissionError, the wrapper printed its summary and exited 0, and the run left a
    # partially rewritten tree with NO `_merge-decisions.md` and no ledger stamp — a
    # green run over a half-applied merge. The record now runs in every exit path and the
    # run reports 3.
    aborted = None
    try:
        for r in rows:
            key = "%s/%s/%s" % (r["pack"], r["kind"], r["base"])
            src = os.path.join(packs_root, r["pack"], r["kind"], r["base"])
            tgt = resolve_target(target, r["kind"], r["base"], r["pack"], packs_root)
            # M36 — study-existing.sh's own project-knowledge alarm, which the engine used to
            # parse into rows[]['rest'] and never read. Eight the reference monorepo rows carry it. Two
            # of them reached OVERRIDE and both happened to be correct; an engine that reaches
            # the right answer while ignoring the upstream alarm is luck, not design. It is now
            # read, recorded, printed, and it changes the composition (see § M36 below).
            m36 = "project-knowledge protected" in (r.get("rest") or "")
            rec = {"key": key, "pack": r["pack"], "kind": r["kind"], "base": r["base"],
                   "study_decision": r["decision"], "src": src, "target": tgt,
                   "study_alarm_m36": m36}
            if not os.path.isfile(src) or not tgt:
                rec.update(verb="SKIP", bucket="X",
                           why="pack source or installed target could not be resolved")
                out.append(rec)
                counts["SKIP"] = counts.get("SKIP", 0) + 1
                continue

            # M41 — cross-pack command-name collisions. `refactor.md` ships in backend,
            # code-quality, frontend and mobile; `add-feature.md` in three packs. They are
            # DIFFERENT commands that resolve to ONE installed path, so the study report emits
            # two MERGE rows for one file. Letting both write makes the run non-idempotent and
            # non-deterministic in what survives: measured on the reference monorepo, backend and
            # code-quality both wrote `.claude/commands/refactor.md`, and run 2 produced a
            # different file from run 1 because each row re-classified against the other's
            # output. First row to claim the path owns it; the loser is reported, never written.
            # Installing the loser as `<name>.<pack>.md` is an ADD, which is
            # apply-study-decisions.sh's variant path (§ resolve_variant_path), not a merge.
            if r["decision"] == "REPLACE-SUPERSEDED":
                if conservative or SUPERSEDE_VERB not in verbs:
                    rec.update(verb="DEFER" if conservative else "SKIP", rel=os.path.relpath(tgt, target).replace(os.sep, "/"),
                               why=("--conservative: the superseded procedure is listed, not replaced"
                                    if conservative else "SUPERSEDE is not in --verbs"))
                    counts[rec["verb"]] = counts.get(rec["verb"], 0) + 1
                    out.append(rec)
                    continue
                _entries = supersede(r, src, tgt, rec, packs_root, target, corpus, apply_, bak_dir)
                if _entries:
                    written += len(rec.get("backups", []))
                    ledger_entries.extend(_entries)
                elif rec.get("own_version"):
                    rec.pop("own_version", None)
                    rec.pop("lineage", None)
                    r = dict(r, decision="MERGE")      # an older copy of the orchestrator: merge it
                if r["decision"] == "REPLACE-SUPERSEDED":
                    if rec.get("downgraded_from") == SUPERSEDE_VERB and rec["verb"] == "DEFER":
                        rolled_back += 1
                    counts[rec["verb"]] = counts.get(rec["verb"], 0) + 1
                    out.append(rec)
                    continue

            if claimed.get(tgt, key) != key:
                note = collision_note.get(tgt, {})
                cands = note.get("candidates", [])
                mine = next((c for c in cands if c["key"] == key), None)
                rec.update(
                    verb="SKIP", bucket="X", rel=os.path.relpath(tgt, target).replace(os.sep, "/"),
                    collision_winner=note.get("winner"), collision_candidates=cands,
                    why=("CROSS-PACK NAME COLLISION (M41): two packs ship this command name and "
                         "the project has ONE installed file. `%s` owns it — %s. This pack's "
                         "version accounts for %s of the installed body and its frontmatter "
                         "description %s, so adopting it would silently change what the command "
                         "does. Install it alongside as a variant with "
                         "`apply-study-decisions.sh <target> --include=add`, then re-run."
                         % (note.get("winner", "?"), note.get("why", "content match"),
                            ("%.0f%%" % (100.0 * mine["body_match"])) if mine else "?",
                            "differs" if (mine and not mine["description_match"]) else "matches"))
                )
                counts["SKIP"] = counts.get("SKIP", 0) + 1
                out.append(rec)
                continue

            if ridx is None and not conservative:
                ridx = RepoIndex(target)

            (c, pack_norm, tgt_raw, tgt_body, anchors, S, T,
             s_spans, t_spans, s_keys, proj_keys) = classify(src, tgt, r["kind"], corpus, target, ridx, projrx)
            rec.update(c)
            rec["rel"] = os.path.relpath(tgt, target).replace(os.sep, "/")

            verb = rec["verb"]
            if verb == "NO-OP":
                rec["why"] = "identical to the pack source once the project-specific anchor is set aside"
            elif verb == "OVERRIDE":
                # `gain_lines` IS A GROSS COUNT — lines ADDED — and it used to be printed in
                # the grammar of a net trade ("the file gains N line(s) in exchange"), directly
                # after the sentence saying what was deleted. MEASURED against `git diff
                # --numstat` on both live repos: wrong in 113 of 119 the reference monorepo rows and 29 of 29
                # the sibling repo rows, and in 22 of those the file actually SHRANK while the row
                # advertised a gain — `.claude/agents/websocket-engineer.md` claimed "+79" on a
                # net of −40 (+83/−123); `.claude/agents/ui-architect.md` claimed "+119" on a net
                # of −33. The gross number is not wrong, the WORD "gains" is. It is now labelled
                # as gross here, and the true net is appended from the composed result below
                # (see rec["net_lines"]), which is the number `git diff` will show.
                rec["why"] = ("all %d target line(s) this replaces are verbatim historical pack "
                              "text (provenance corpus: %d lines from %d blobs over %d commits); "
                              "%d of them are NOT in the current pack, so the pack will not put "
                              "them back — this write ADDS %d line(s) of pack text (gross, not net); "
                              "%d anchor block(s) carried forward verbatim"
                              % (rec["loss_lines"], corpus.lines, corpus.blobs, corpus.commits,
                                 rec["loss_absent_from_current_packs"], rec["gain_lines"],
                                 rec["anchor_blocks"]))
            elif verb == "ENHANCE":
                # THE STRONGEST FORM OF THE PROOF, and it is stronger than OVERRIDE's. loss == 0
                # means every line of the target already has a counterpart in the pack -- the
                # target is a strict SUBSEQUENCE of the pack source. Adopting the pack body
                # therefore deletes literally nothing, whatever the corpus does or does not know.
                #
                # WHY THIS IS NOT "append the pack-only `## ` sections". That was the shape the
                # additive merge already shipped in, and it is incomplete in two measured ways:
                # it cannot see a pack addition below H2 (`### Sibling agents in performance pack`
                # in performance-optimizer.md) and it cannot see one made INSIDE a section both
                # files have (the `Closure verbs` paragraph in seo-audit/SKILL.md). Both were left
                # behind by the append, so the row stayed dirty and the NEXT run re-classified it
                # as OVERRIDE and rewrote the file -- 4 rows across the two repos, converging only
                # on run 3. Adopting the whole body closes the row in one pass and is idempotent.
                # `--additive-only` (and `--include=merge-additive`) keeps the append-only shape
                # for callers who have contracted for it.
                rec["why"] = ("the target is a strict subsequence of the pack — adopting the pack body "
                              "deletes ZERO target lines and adds %d (gross)" % rec["gain_lines"])
            elif verb == "ADJUST":
                rec["why"] = ("%d unknown-origin line(s) all live in section(s) the pack does not have "
                              "(%s) — those are kept byte-for-byte, the shared sections take the pack version"
                              % (rec["loss_unknown"], ", ".join(rec["target_only_sections"][:4]) or "project-specific"))
            else:
                rec["why"] = ("%d unknown-origin line(s) sit INSIDE a section the pack also changed — "
                              "a real merge, not a mechanical one" % rec["unknown_shared"])

            # § Three-way — with the base known, EVERY write (and the bucket-E DEFER) is a
            # three-way merge; without it, a file the project edited is not woven at all.
            merged3 = None
            if verb != "NO-OP":
                base_text, base_how = exact_base(src, r["kind"], target, tgt, base_root,
                                                 "%s/%s/%s" % (r["pack"], r["kind"], r["base"]))
                rec["base"] = base_how
                if base_text is not None:
                    base_norm = rewrite_deployed(base_text, r["kind"], target, tgt)
                    m_res, m_conf, m_err = merge3(tgt_raw, base_norm, pack_norm, tgt,
                                                  INSTALLED_TEXT.get(tgt) if not base_root else None)
                    if m_err is None and _marker_pairs_ok(tgt_raw) and not _marker_pairs_ok(m_res):
                        m_err = "the merge would leave more than one project-specific pair"
                    if m_err is None:
                        merged3 = m_res
                        rec["merge_conflicts"] = m_conf
                        rec["base_known"] = True
                        b_canon = {canon(l) for l in base_norm.split("\n") if l.strip()}
                        o_canon = {canon(l) for l in tgt_raw.split("\n") if l.strip()}
                        added = [l for l in m_res.split("\n") if l.strip() and canon(l) not in o_canon]
                        rec["pack_added_lines"] = len(added)
                        rec["ask_lines_added"] = [l.strip()[:200] for l in added if _ASK_RE.search(l)]
                        # N5 — a MUST the project had verbatim and the pack changed or dropped.
                        t_canon = {canon(l) for l in pack_norm.split("\n") if l.strip()}
                        rec["must_changed"] = [l.strip()[:200] for l in base_norm.split("\n")
                                               if re.search(r"\bMUST\b", l) and canon(l) in o_canon
                                               and canon(l) not in t_canon and canon(l) in b_canon]
                        _o_fm, _b_fm, _t_fm = (frontmatter_keys(tgt_raw) or set(),
                                               frontmatter_keys(base_norm) or set(),
                                               frontmatter_keys(pack_norm) or set())
                        rec["fm_dropped_by_pack"] = sorted((_o_fm & _b_fm) - _t_fm)
                        rec["verb"] = verb = MERGE3_VERB
                        rec["why"] = ("three-way merge against the pack version this copy was made "
                                      "from: %d pack line(s) arrive, every line the project changed "
                                      "or removed stays as the project has it, %d conflict(s) kept "
                                      "the project's side" % (len(added), len(m_conf)))
                    else:
                        rec.update(verb="DEFER", downgraded_from=verb,
                                   why="three-way merge not written: %s — listed for a person" % m_err)
                        verb = "DEFER"
                elif rec.get("loss_unknown", 0) > 0:
                    o_canon = {canon(l) for l in tgt_raw.split("\n") if l.strip()}
                    offered = [l.strip()[:200] for l in pack_norm.split("\n")
                               if l.strip() and canon(l) not in o_canon]
                    rec.update(verb="DEFER", downgraded_from=verb, pack_lines_offered=offered[:60],
                               why=("no exact base (%s), and the project edited this file (%d line(s) "
                                    "no pack wrote): nothing is woven into it. The pack's %d line(s) "
                                    "it does not have are listed for a person in _merge-decisions.md"
                                    % (base_how, rec["loss_unknown"], len(offered))))
                    verb = "DEFER"

            if conservative and verb in WRITE_VERBS:
                rec["verb"], rec["downgraded_from"] = "DEFER", verb
                rec["why"] = "--conservative: automatic merges disabled, listed for human review"
                verb = "DEFER"

            if verb in WRITE_VERBS and verb in verbs:
                if verb == MERGE3_VERB:
                    result = merged3
                    rec["added"] = "%d pack line(s) the pack changed since this copy was made" % rec["pack_added_lines"]
                elif verb == "ADJUST":
                    result = compose_adjust(pack_norm, tgt_body, anchors, s_keys, proj_keys, corpus,
                                            pack_history_base(src, tgt_body, use_git, r["kind"], target, tgt))
                    rec["added"] = "pack body for %d shared section(s)" % len(s_keys)
                elif verb == "ENHANCE" and additive_only:
                    result, added = compose_enhance(pack_norm, tgt_raw)
                    rec["added"] = "%d pack-only section(s): %s" % (len(added), ", ".join(added[:6]))
                elif m36 and verb == "OVERRIDE" and any(
                        k not in s_keys for (k, _h, _a, _b) in t_spans if _h is not None):
                    # § M36 — the alarm is ANSWERED, not ignored. study-existing.sh flagged this
                    # file as carrying project knowledge no pack can regenerate. The engine's own
                    # three legs are strictly stronger than that flag, and they cleared the row —
                    # but when the target has a section the pack does not own, ADJUST keeps that
                    # section byte-for-byte and is available at no cost. Taking the weaker
                    # composition when the stronger one is free is the definition of ignoring a
                    # warning. OVERRIDE is still used when the target has nothing of its own.
                    result = compose_adjust(pack_norm, tgt_body, anchors, s_keys, proj_keys, corpus,
                                            pack_history_base(src, tgt_body, use_git, r["kind"], target, tgt))
                    rec["verb"] = verb = "ADJUST"
                    rec["m36_honoured"] = True
                    rec["why"] = ("study-existing.sh flagged this file as project-knowledge "
                                  "protected (M36). Every deleted line is provably framework "
                                  "text, so OVERRIDE was licensed — but the target has "
                                  "section(s) the pack does not own, so ADJUST is used instead "
                                  "and keeps them byte-for-byte.")
                    rec["added"] = "pack body for %d shared section(s)" % len(s_keys)
                else:
                    # ENHANCE and OVERRIDE share one composer and differ only in the strength of
                    # the proof that licenses it. See § the C-is-a-subsequence note.
                    # A `## Project-specific ...` heading is only the OWNER's when the pack does
                    # not ship a section by that name. Two ai-patterns packs ship a literal
                    # `## Project-specific anchors` section, and treating the pack's own heading as
                    # owner content made the composer append a second copy of it on every run.
                    heading_blocks = [b for (kd, k, b) in project_regions(tgt_raw)
                                      if kd == "heading" and k not in s_keys]
                    result = compose_override(pack_norm, anchors, heading_blocks)
                    rec["added"] = "pack body (%d line(s) the target lacked)" % rec["gain_lines"]
                if verb == MERGE3_VERB:
                    # The frontmatter was merged key by key: only the loading guard applies.
                    result, left_out = keep_rule_loading(result, tgt_raw, r["kind"])
                    if left_out:
                        rec["scope_decision"] = left_out
                    if not result.endswith("\n"):
                        result += "\n"
                else:
                    result = rewrite_deployed(result, r["kind"], target, tgt)
                    result = finish_frontmatter(result, pack_norm, r["kind"], target, tgt, tgt_raw, rec)

                if result == tgt_raw:
                    # Idempotency: a second run recomposes the same bytes and must not churn the
                    # ledger, the backup dir or the file's mtime.
                    rec.update(verb="NO-OP", bucket="A",
                               why="already converged — recomposing produced byte-identical output")
                    counts["NO-OP"] = counts.get("NO-OP", 0) + 1
                    # …but it MUST get the RESOLVED stamp, for the same reason ENHANCE and ADJUST do.
                    # Converged does not mean byte-equal to the pack — a file with project-only
                    # sections stays different by design, so the next study run re-classifies it
                    # MERGE and re-proposes it. Without a stamp that repeats every run and C2k can
                    # never reach zero. MEASURED: a target that the engine had already merged
                    # correctly reported "Closed automatically: 4 / Files written: 0 / Ledger
                    # RESOLVED rows: 0", and the very next study re-opened the same four rows.
                    if apply_:
                        ledger_entries.append((key, "RESOLVED", pack_substantive_sha8(src),
                                               "auto-no-op by merge-decide.py (already converged; "
                                               "differs from pack by design)%s%s" % (scope_note(rec),
                                                                                    merge3_note(rec))))
                    out.append(rec)
                    continue

                rec["new_dangling_refs"] = new_dangling_refs(tgt_raw, result, target, ridx)
                # A three-way merge may drop a line the BASE had and the pack removed: that line is
                # pack text by definition, even when no corpus is reachable to say so.
                v_corpus = corpus
                if verb == MERGE3_VERB:
                    v_corpus = _WithBase(corpus, base_norm + "\n" + "\n".join(o for _b, o in RESPELLED))
                ok, viol = verify_invariant(tgt_raw, result, v_corpus, target,
                                            rec.get("fm_dropped_by_pack", ()))
                rec["invariant_checked"] = True
                _pl, _pt, _pr = fingerprint(tgt_raw, corpus, target)
                rec["preserved_lines"], rec["preserved_tokens"], rec["preserved_regions"] = len(_pl), len(_pt), len(_pr)

                # THE FALLBACK LADDER. A refused OVERRIDE does not have to become a human's
                # problem. OVERRIDE takes the pack body whole; ADJUST takes the pack body for
                # the sections the pack owns and keeps the target's own sections byte-for-byte.
                # When the only thing OVERRIDE would have dropped lives in a section the pack
                # does not own, ADJUST keeps it and the SAME invariant then passes — a row that
                # would have been deferred closes automatically, with a stronger composition
                # rather than a weaker check. MEASURED: this is what saves
                # `.claude/commands/design-system.md` after the TOKEN leg was tightened to the
                # current packs; without it the tightening would have cost a row of automation.
                # The invariant is never relaxed to make this work — the fallback result is
                # verified from scratch and refused on the same terms.
                if not ok and verb in ("OVERRIDE", "ENHANCE"):
                    alt = finish_frontmatter(rewrite_deployed(
                        compose_adjust(pack_norm, tgt_body, anchors, s_keys, proj_keys, corpus,
                                       pack_history_base(src, tgt_body, use_git, r["kind"], target, tgt)),
                        r["kind"], target, tgt), pack_norm, r["kind"], target, tgt, tgt_raw, rec)
                    ok2a, viol2a = verify_invariant(tgt_raw, alt, corpus, target)
                    if ok2a:
                        rec["fallback_from"] = verb
                        rec["fallback_reason"] = viol[0] if viol else ""
                        rec["why"] = ("%s was REFUSED by the invariant (%s) — recomposed as "
                                      "ADJUST, which keeps the target's own section(s) "
                                      "byte-for-byte, and that result passes"
                                      % (verb, (viol[0] if viol else "?")[:120]))
                        rec["verb"] = verb = "ADJUST"
                        rec["added"] = "pack body for %d shared section(s)" % len(s_keys)
                        result, ok, viol = alt, True, []
                        if result == tgt_raw:
                            rec.update(verb="NO-OP", bucket="A",
                                       why="already converged — recomposing produced byte-identical output")
                            counts["NO-OP"] = counts.get("NO-OP", 0) + 1
                            if apply_:   # same reason as the other NO-OP arm — see the note there
                                ledger_entries.append((key, "RESOLVED", pack_substantive_sha8(src),
                                                       "auto-no-op by merge-decide.py (already "
                                                       "converged; differs from pack by design)"))
                            out.append(rec)
                            continue
                if not ok:
                    # The engine never writes a file that fails its own check. This is the last
                    # line of defence and it is deliberately blunt.
                    rec.update(verb="DEFER", downgraded_from=verb, invariant_violations=viol,
                               why="INVARIANT FAILED before write (%d violation(s)) — refused and deferred" % len(viol))
                    if viol and all(v.startswith("ORDER") for v in viol):
                        # The cheapest refusal to read: nothing is lost and nothing conflicts.
                        rec["why"] = ("a project line would move; nothing conflicts — take the pack body "
                                      "and put the project's line back where it stood: %s"
                                      % viol[0].split(":", 1)[-1].strip()[:160])
                    counts["DEFER"] = counts.get("DEFER", 0) + 1
                    rolled_back += 1
                    out.append(rec)
                    continue

                if apply_:
                    # THE WRITE IS A REFUSABLE OPERATION, not an assumption. Three things can
                    # go wrong before a byte lands and all three used to raise: the target is
                    # read-only (chmod 444, root-owned, read-only mount), the backup cannot be
                    # taken, or the write itself fails part-way. The first two are checked
                    # before anything is touched; the third cannot happen because the bytes go
                    # to a sibling temp file and arrive by os.replace, which is atomic — a
                    # failed write leaves the ORIGINAL intact rather than a truncated file.
                    rel = os.path.relpath(tgt, target).replace(os.sep, "/")
                    bpath = os.path.join(bak_dir, rel)
                    tmp = tgt + ".merge-decide.tmp"
                    try:
                        if not os.access(tgt, os.W_OK):
                            raise PermissionError("target file is not writable")
                        if not os.access(os.path.dirname(tgt) or ".", os.W_OK):
                            raise PermissionError("target directory is not writable")
                        os.makedirs(os.path.dirname(bpath), exist_ok=True)
                        shutil.copy2(tgt, bpath)
                        with open(tmp, "w", encoding="utf-8") as f:
                            f.write(result)
                        shutil.copystat(tgt, tmp)
                        os.replace(tmp, tgt)
                    except OSError as e:
                        try:
                            if os.path.exists(tmp):
                                os.unlink(tmp)
                        except OSError:
                            pass
                        # The original is untouched (nothing was truncated), so this is a
                        # refusal, not a rollback — but it is counted with the rollbacks so the
                        # run exits 3 and no caller can read it as success.
                        rec.update(verb="DEFER", downgraded_from=verb, write_error=str(e),
                                   why="WRITE REFUSED (%s: %s) — the file on disk is unchanged"
                                       % (type(e).__name__, e))
                        counts["DEFER"] = counts.get("DEFER", 0) + 1
                        rolled_back += 1
                        out.append(rec)
                        continue
                    # Re-verify against what is ON DISK, not against the string we intended.
                    with open(tgt, encoding="utf-8", errors="replace") as f:
                        ondisk = f.read()
                    ok2, viol2 = verify_invariant(tgt_raw, ondisk, v_corpus, target,
                                                 rec.get("fm_dropped_by_pack", ()))
                    if not ok2:
                        shutil.copy2(bpath, tgt)
                        rec.update(verb="DEFER", downgraded_from=verb, invariant_violations=viol2,
                                   why="INVARIANT FAILED after write — file ROLLED BACK from %s" % os.path.relpath(bpath, target).replace(os.sep, "/"))
                        counts["DEFER"] = counts.get("DEFER", 0) + 1
                        rolled_back += 1
                        out.append(rec)
                        continue
                    rec["backup"] = os.path.relpath(bpath, target).replace(os.sep, "/")
                    written += 1
                # THE NET, measured on the bytes that actually landed. This is the number
                # `git diff --numstat` will print for the file, so the record and the diff agree.
                _before_n = tgt_raw.count("\n")
                _after_n = result.count("\n")
                rec["net_lines"] = _after_n - _before_n
                rec["why"] = "%s; NET file length %+d line(s)" % (rec["why"], rec["net_lines"])
                rec["applied"] = apply_
                if apply_ and (verb in ("ENHANCE", "ADJUST", MERGE3_VERB) or rec.get("scope_decision")):
                    # A declined rescoping is a decision for the person, and it must outlive this
                    # run's record: the file now reads IDENTICAL to the pack (study-existing drops
                    # `paths:` before comparing), so without a ledger row it vanished on run 2.
                    # OVERRIDE needs no ledger row: the file becomes byte-equal to the pack, so the
                    # next study run calls it IDENTICAL-NO-OP by itself. ENHANCE and ADJUST leave a
                    # file that still differs by design, so without a RESOLVED stamp the row would
                    # be re-proposed forever and C2k could never reach zero.
                    ledger_entries.append((key, "RESOLVED", pack_substantive_sha8(src),
                                           "auto-%s by merge-decide.py (%s)%s%s" % (
                                               verb.lower(), rec["why"], scope_note(rec), merge3_note(rec))))
            elif verb in WRITE_VERBS:
                rec["verb"], rec["skipped_by_verbs_filter"] = "SKIP", True

            counts[rec["verb"]] = counts.get(rec["verb"], 0) + 1
            out.append(rec)

        # ---- contracts, and an honest ledger row for what was not merged ----------------------
        for rec in out:
            src_, tgt_ = rec.get("src"), rec.get("target")
            if apply_ and rec.get("collision_winner") and rec.get("key") and src_:
                # Which pack owns a file two packs ship is decided once and kept: without a row,
                # the next run saw only the loser (the winner's row was settled by the ledger),
                # found the file to be all pack text and wrote the other pack's version over it
                # (MEASURED: ai/patterns/sharding-partitioning.md flipped from database to
                # distributed-systems on a second refresh).
                ledger_entries.append((rec["key"], "KEEP-OURS", pack_substantive_sha8(src_),
                                       "cross-pack name collision: `%s` owns the installed file; "
                                       "this pack's version is not written over it"
                                       % rec["collision_winner"]))
            if rec.get("verb") == "SKIP" or not (src_ and tgt_ and os.path.isfile(src_) and os.path.isfile(tgt_)):
                continue
            cur = _read_text(tgt_)
            new, keys = add_missing_contracts(cur, rewrite_deployed(_read_text(src_), rec["kind"], target, tgt_))
            if keys:
                rec["contracts_added"] = keys
                if apply_:
                    bpath = os.path.join(bak_dir, os.path.relpath(tgt_, target).replace(os.sep, "/"))
                    if not os.path.exists(bpath):
                        os.makedirs(os.path.dirname(bpath), exist_ok=True)
                        shutil.copy2(tgt_, bpath)
                    tmp = tgt_ + ".merge-decide.tmp"
                    with open(tmp, "w", encoding="utf-8") as f:
                        f.write(new)
                    shutil.copystat(tgt_, tmp)
                    os.replace(tmp, tgt_)
                    if rec.get("verb") not in WRITE_VERBS:
                        written += 1
            if apply_ and rec.get("verb") == "DEFER" and rec.get("key"):
                # The September RESOLVED stamp must not read as current for a file this run did
                # not merge: the row says what happened, and re-opens on every study.
                # Counts are spelled N: they move as the file does (a contract paragraph added),
                # and a row that changes on every run would dirty a second refresh.
                ledger_entries.append((rec["key"], "DEFER", None, "not merged by merge-decide.py — %s; "
                                       "listed for a person in _merge-decisions.md" % re.sub(
                                           r"\d+", "N", re.sub(r"\s+", " ", rec.get("why", "")))[:300]))
    except Exception as _e:
        import traceback
        aborted = "%s: %s" % (type(_e).__name__, _e)
        sys.stderr.write("ERR merge-decide aborted mid-run: %s\n" % aborted)
        traceback.print_exc(file=sys.stderr)
    # ---- the durable record, on EVERY exit path ------------------------------------------
    # Each of these is independently guarded. A failure to write the record must not swallow
    # the reason the run is already failing, and must not stop the other two from being
    # produced; the run is reported red either way.
    ledgered = 0
    if apply_ and not no_ledger and ledger_entries:
        try:
            ledgered = record_ledger(os.path.join(target, ".claude", "_refresh-decisions.md"),
                                     ledger_entries, bak_dir=bak_dir)
        except Exception as _e:
            aborted = aborted or ("ledger write failed: %s" % _e)
            sys.stderr.write("ERR could not write the decisions ledger: %s\n" % _e)

    if apply_:
        try:
            write_record(target, out, corpus, bak_dir, ts, aborted=aborted)
        except Exception as _e:
            aborted = aborted or ("record write failed: %s" % _e)
            sys.stderr.write("ERR could not write _merge-decisions.md: %s\n" % _e)

    if jsonout:
        try:
            with open(jsonout, "w", encoding="utf-8") as f:
                json.dump(out, f, indent=1)
        except Exception as _e:
            sys.stderr.write("ERR could not write %s: %s\n" % (jsonout, _e))

    if not quiet:
        print_table(out, counts, corpus, apply_, conservative, written, rolled_back, ledgered,
                    bak_dir, target, aborted=aborted)
    if aborted:
        return 3
    return 3 if rolled_back and apply_ else 0

# ---------------------------------------------------------------------------------------
# § Supersede — a procedure the packs restructured away
# ---------------------------------------------------------------------------------------
# MEASURED on a project installed before the delivery split: its `.claude/commands/add-feature.md`
# was the backend pack's 556-line procedure with the project's block in it. The current packs cut
# that procedure into `lane-backend/SKILL.md` and gave the bare name to delivery's orchestrator.
# The ratio ladder read "ours is deeper" and kept the old file (KEEP-OURS-ANCHORED), so a refresh
# installed the delivery agents beside a command that never calls them — the cycle never ran.
#
# The decision is REPLACE, and "never lose anything" is kept by MOVING, not by keeping: the
# command becomes the pack file, and every block the project wrote in it — its anchor block, every
# section holding a line no pack ever wrote, every resolving project path, every decision-record
# citation — is carried verbatim, in its original order, into the lane skill the preset names.
# The same invariant every other write meets is checked over the two files together, and over the
# lane skill alone (nothing of it is lost either). Anything less is DEFER.
#
# WHICH lane: the one whose text the installed body is made of. Lineage is the share of the
# installed file's substantive lines found in the preset and its lane skill ("cut, not rewritten"
# keeps the section text). MEASURED on that project: lane-backend 0.50, lane-frontend 0.01,
# lane-mobile 0.01, the orchestrator itself 0.01. A lineage below the floor, or not clearly ahead
# of the runner-up, is DEFER — a guess about whose procedure it was is not made.
SUPERSEDE_MIN_LINEAGE = 0.20
SUPERSEDE_MARGIN = 3.0


def _read_text(path):
    with open(path, encoding="utf-8", errors="replace") as f:
        return f.read()


def _skill_source(packs_root, dest):
    """The pack source of an installed `.claude/skills/<name>/SKILL.md`, or None."""
    name = dest.replace(os.sep, "/").split("/")[-2]
    for pk in sorted(os.listdir(packs_root)):
        c = os.path.join(packs_root, pk, "skills", name, "SKILL.md")
        if os.path.isfile(c):
            return c
    return None


def _lineage(target_lines, paths):
    have = set()
    for pth in paths:
        if pth and os.path.isfile(pth):
            have |= {canon(l) for l in _read_text(pth).split("\n")}
    if not target_lines:
        return 0.0
    return sum(1 for l in target_lines if l in have) / float(len(target_lines))


def supersede_lane(r, src, tgt, packs_root):
    """Which lane the installed file's procedure moved to.

    Returns a dict: lane (pack, dest, lane_src, score) or None; scores; own (the orchestrator's
    own lineage, when the row is the orchestrator's); why (set when there is no answer)."""
    body, _a = split_anchors(_read_text(tgt))
    tl = [canon(l) for l in nonblank(body) if is_evidence(l)]
    cands, owner = [], None
    own_dest = lane_preset_destination(src)
    if own_dest is not None:
        cands.append((r["pack"], own_dest, src))
    else:
        owner = src
        for pk in sorted(os.listdir(packs_root)):
            if pk == r["pack"]:
                continue
            ps = os.path.join(packs_root, pk, "commands", r["base"])
            d = lane_preset_destination(ps)
            if d is not None:
                cands.append((pk, d, ps))
    scored = []
    for pk, d, ps in cands:
        ls = _skill_source(packs_root, d) if d else None
        scored.append((_lineage(tl, [ps, ls]), pk, d, ls))
    scored.sort(key=lambda x: (-x[0], x[1]))
    own = _lineage(tl, [owner]) if owner else 0.0
    out = {"scores": [{"pack": x[1], "lane": x[2], "lineage": round(x[0], 3)} for x in scored],
           "own": round(own, 3), "lane": None, "why": None,
           "family": [{"pack": x[1], "dest": x[2], "lane_src": x[3]} for x in scored if x[2] and x[3]]}
    if not scored:
        out["why"] = "no pack ships this command as a lane preset"
        return out
    best = scored[0]
    if not best[2] or not best[3]:
        out["why"] = ("the %s preset names no lane skill this framework ships (%s)"
                      % (best[1], best[2] or "no `.claude/skills/<x>/SKILL.md` in its section"))
        return out
    rival = max([x[0] for x in scored[1:]] + [own])
    if best[0] < SUPERSEDE_MIN_LINEAGE or best[0] < SUPERSEDE_MARGIN * rival:
        out["why"] = ("whose procedure the installed file holds is not proven: best lineage %s %.2f "
                      "(floor %.2f), next %.2f — a person decides"
                      % (best[1], best[0], SUPERSEDE_MIN_LINEAGE, rival))
        if owner and own >= best[0] and own >= SUPERSEDE_MIN_LINEAGE:
            out["why"] = None
            out["own_version"] = True     # an older copy of the orchestrator itself: a normal merge
        return out
    out["lane"] = {"pack": best[1], "dest": best[2], "lane_src": best[3], "score": round(best[0], 3)}
    return out


CARRY_HEADING = "## Project-specific — carried from `%s`"
CARRY_INTRO = ("Carried when `/setup-project --refresh` replaced `%s` with the pack's file: each "
               "line below is one this project wrote there, under the section it stood in. Where "
               "such a line and the text above disagree, the project's line wins.")
# Sections of a superseded procedure that the orchestrator runs for EVERY lane, even when a lane
# skill happens to carry a section of the same name (its lane-specific part). MEASURED: the old
# `Phase 1 — Understand` rule "the spec is the contract for what it states…" went to lane-frontend
# only — lane-backend calls its Phase 1 `Signals (…)` — and a T0 change, which opens no lane, lost
# it. It is the orchestrator's P1 (Requirement); P1 is run-wide.
_RUN_WIDE_SECTIONS = {"phase 1", "understand", "the premise", "output", "hard rules", "invariants",
                      "when to use / not to use", "related"}


def _norm_heading(h):
    """`## Phase 5 — Update (run P6b)` → `phase 5`; `## Hard rules (lane)` → `hard rules`."""
    h = re.sub(r"^#+\s*", "", h or "")
    h = re.sub(r"\(.*?\)", "", h)
    return sec_key(re.split(r"\s+[—–:-]\s+|:", h)[0])


_H23 = re.compile(r"^#{2,3}\s+(.*?)\s*$")


def _headings(text):
    """Section names at `##` AND `###`: lane-frontend's prior-art gate is an `###`."""
    return {_norm_heading(l) for l in text.split("\n") if _H23.match(l)}


def _marker_pairs_ok(text):
    """One clean project-specific pair or none, counted outside fences — the same reading
    apply-anchors.sh marker_corruption uses. A second pair makes every later anchoring pass
    report MARKER-CORRUPT and write nothing, forever."""
    s_, e_, fence, open_, bad = 0, 0, False, False, False
    for l in text.split("\n"):
        if l.lstrip().startswith("```"):
            fence = not fence
            continue
        if fence:
            continue
        if ANCHOR_START.match(l):
            s_ += 1
            bad = bad or open_
            open_ = True
        elif ANCHOR_END.match(l):
            e_ += 1
            bad = bad or not open_
            open_ = False
    return not (s_ > 1 or e_ > 1 or bad or open_)


def carried_routes(tgt_raw, corpus, target_root, cmd_keys, lanes):
    """What the project wrote in a superseded file, routed by WHO READS IT.

    MEASURED on the first version of this function: every carried line went into one lane skill
    (lane-backend). The orchestrator reads a lane skill only for the lanes a run uses, and a T0
    change opens no run at all — so a frontend-only or a T0 change lost the project's close-out,
    brief-first, decided-not-asked and output rules. So:
      * the preamble, the hand-written lines of the old project block, and every section the
        orchestrator also has (its Premise, Output, Hard rules…) or that no lane has → the
        command's own carried section: it loads on every /add-feature, every tier;
      * a section a lane has (Phase 1–6, Sibling-shape halt, Prior-art gate…) → EVERY installed
        lane skill with that section, so no stack's run misses it.
    Only the project's words move, never the old procedure around them: a protected line (no pack
    ever wrote it, it holds a resolving project path, or cites a decision record) moves alone under
    a `From § <heading>:` label, with the blank line it opened with; a protected line inside a code
    fence moves with its fence; a project-written section (its heading is the project's) moves
    whole. Lines the anchor generator owns (`ANCHOR_GEN_RE`) are not carried: apply-anchors.sh
    writes them again into the new file's single block.

    Returns ({dest: [lines in original order]}, [project-written sections as line lists, by dest],
    generator-owned lines dropped)."""
    prot_lines, prot_toks, _r = fingerprint(tgt_raw, corpus, target_root)
    prot = {gcanon(l) for l in prot_lines}
    lines = tgt_raw.split("\n")
    start = 0
    if lines and lines[0].strip() == "---":
        for i in range(1, len(lines)):
            if lines[i].strip() == "---":
                start = i + 1
                break

    def protected(l):
        return bool(l.strip()) and (gcanon(l) in prot or any(t in l for t in prot_toks)
                                    or bool(MARKER_RE.search(l)))

    # items in order: (idx, line, section_no, heading, fence_no, in_anchor)
    items, sec, head, fence, fence_n, in_anchor = [], 0, None, None, 0, False
    for idx in range(start, len(lines)):
        ln = lines[idx]
        if fence is None and ANCHOR_START.match(ln):
            in_anchor = True
            continue
        if fence is None and in_anchor and ANCHOR_END.match(ln):
            in_anchor = False
            continue
        is_fence = ln.lstrip().startswith(("```", "~~~"))
        if fence is None and not in_anchor and H2.match(ln):
            sec, head = sec + 1, ln
        if is_fence and fence is None:
            fence_n += 1
            fence = fence_n
            items.append((idx, ln, sec, head, fence, in_anchor))
            continue
        items.append((idx, ln, sec, head, fence, in_anchor))
        if is_fence and fence is not None:
            fence = None

    known = set(cmd_keys).union(_RUN_WIDE_SECTIONS, *[keys for _n, keys in lanes])
    whole = set()
    for idx, l, sc, hd, fc, ia in items:
        # A heading the pack never wrote is the project's own section — unless it names a section
        # the orchestrator or a lane has (`Phase 5 — Update (persist changes)` is the lane's
        # `Phase 5 — Update`, reworded by an older pack), which is routed line by line instead.
        if sc and l == hd and not ia and (PROJECT_HEADING.match(l)
                                          or (protected(l) and _norm_heading(l) not in known)):
            whole.add(sc)

    def dests_for(sc, hd, ia):
        if ia or not sc or sc in whole:
            return ["cmd"]
        k = _norm_heading(hd)
        if k in cmd_keys or k in _RUN_WIDE_SECTIONS:
            return ["cmd"]
        hit = [name for name, keys in lanes if k in keys]
        return hit or ["cmd"]

    routed, sections, dropped, last_idx, labelled = {}, {}, [], {}, set()
    for idx, l, sc, hd, fc, ia in items:
        ds = dests_for(sc, hd, ia)
        if sc in whole and not ia:
            for d in ds:
                sections.setdefault(d, {}).setdefault(sc, []).append(l)
            continue
        if ia and anchor_gen_key(l) is not None:
            dropped.append(l)
            continue
        if sc and l == hd and not ia:
            continue            # the heading is carried as its `From § <heading>:` label
        # Inside a fence only the project's own lines move: the fence around them is the OLD
        # procedure's template (MEASURED: the whole 7-phase output block came along for one
        # project line, and the carried section then told the reader the old format wins).
        if fc is not None and (l.lstrip().startswith(("```", "~~~")) or not protected(l)):
            continue
        take = protected(l) if not ia else bool(l.strip())
        if not take:
            continue
        for d in ds:
            out = routed.setdefault(d, [])
            label = ("«anchor»" if ia else sc)
            if (d, label) not in labelled:
                labelled.add((d, label))
                if out:
                    out.append("")
                out.append("From the project block:" if ia else
                           ("From § %s:" % re.sub(r"^##\s+", "", hd).strip() if hd else
                            "From the top of the file:"))
                out.append("")
            elif last_idx.get(d) is not None and idx - last_idx[d] > 1 and out and out[-1].strip() \
                    and not lines[idx - 1].strip():
                out.append("")          # the blank line this run opened with in the original
            out.append(l)
            last_idx[d] = idx
    return routed, {d: [v for _k, v in sorted(secs.items())] for d, secs in sections.items()}, dropped


def carried_section(src_rel, lines, whole_sections, skill_depth=False):
    """The text appended to a destination: one `## Project-specific — carried …` section (a
    protected region by its heading; no marker pair — apply-anchors.sh owns the one block), then
    any project-written section verbatim. A skill sits one level deeper than a command, so a
    deployed snippet link is re-rooted for it."""
    out = [CARRY_HEADING % src_rel, "", CARRY_INTRO % src_rel, ""] + list(lines)
    for sec in whole_sections:
        out += [""] + list(sec)
    while out and not out[-1].strip():
        out.pop()
    text = "\n".join(out)
    if skill_depth:
        text = re.sub(r"\]\(\.\./templates/(snippets|governance)/", r"](../../templates/\1/", text)
    return text


def _append_section(raw, section):
    raw = raw.rstrip("\n")
    return raw + "\n\n" + section + "\n"


def _atomic_write(path, text, like=None):
    tmp = path + ".merge-decide.tmp"
    try:
        with open(tmp, "w", encoding="utf-8") as f:
            f.write(text)
        if like and os.path.exists(like):
            shutil.copystat(like, tmp)
        os.replace(tmp, path)
    finally:
        if os.path.exists(tmp):
            os.unlink(tmp)


def _pack_line_conflicts(carried, dest_pack_text, tgt_canon):
    """R1 — pairs (pack line, project line) where the destination's pack text says something the
    project had REPLACED: the pack line is absent from the old file and the project's line stood
    in the same section. Listed as decisions; the carried section's intro already gives the
    project's line precedence for the reader."""
    pairs = []
    p_lines = [l for l in dest_pack_text.split("\n") if l.strip() and not H2.match(l)]
    for y in carried:
        if not y.strip() or y.startswith("From ") or anchor_gen_key(y):
            continue
        best, br = None, 0.0
        for l in p_lines:
            if canon(l) in tgt_canon:
                continue
            r_ = difflib.SequenceMatcher(None, l.lower(), y.lower()).ratio()
            if r_ > br:
                best, br = l, r_
        if best is not None and br >= 0.45:
            pairs.append((best.strip()[:200], y.strip()[:200]))
    return pairs


_PREREQ_RE = re.compile(r"(\.claude/(?:scripts|templates|agents)/[A-Za-z0-9._/-]+\.(?:py|sh|md|json))")
_PREREQ_LINK_RE = re.compile(r"\]\((\.\./templates/[A-Za-z0-9._/-]+\.(?:md|json))\)")


def missing_prerequisites(new_cmd, target, cmd_path):
    """Files the orchestrator names that the target does not have yet (repo-baseline files that
    Phase 4.1, apply-baseline-sync.sh, installs): `.claude/scripts/…`, `.claude/templates/…`,
    `.claude/agents/…` and relative template links."""
    want = set(_PREREQ_RE.findall(new_cmd))
    for ln in _PREREQ_LINK_RE.findall(new_cmd):
        want.add(os.path.normpath(os.path.join(os.path.relpath(os.path.dirname(cmd_path), target).replace(os.sep, "/"), ln)))
    return sorted(w for w in want if "<" not in w and not os.path.exists(os.path.join(target, w)))


def _insert_block(text, block):
    """`block` placed where apply-anchors.sh injects one: after the frontmatter and the H1, before
    the first `## ` (find_insertion_line); at the end when the file has no H2."""
    lines = text.split("\n")
    i, fence = 0, False
    if lines and lines[0].strip() == "---":
        i = next((k + 1 for k in range(1, len(lines)) if lines[k].strip() == "---"), 0)
    at = None
    for k in range(i, len(lines)):
        if lines[k].lstrip().startswith(("```", "~~~")):
            fence = not fence
        elif not fence and H2.match(lines[k]):
            at = k
            break
    blk = block.split("\n")
    if at is None:
        while lines and not lines[-1].strip():
            lines.pop()
        return "\n".join(lines + [""] + blk) + "\n"
    pre = lines[:at]
    if pre and pre[-1].strip():
        pre.append("")
    return "\n".join(pre + blk + [""] + lines[at:])


def supersede(r, src, tgt, rec, packs_root, target, corpus, apply_, bak_dir):
    """Decide and (with --apply) perform one REPLACE-SUPERSEDED row. Fills `rec`; returns the
    ledger entries to record (empty when nothing was written). Never writes a file that fails the
    invariant, never writes a second project-specific marker pair."""
    plan = supersede_lane(r, src, tgt, packs_root)
    rec["lineage"] = plan["scores"]
    rec["rel"] = os.path.relpath(tgt, target).replace(os.sep, "/")
    if plan.get("own_version"):
        rec["own_version"] = True
        return []
    if plan["why"]:
        rec.update(verb="DEFER", why="REPLACE-SUPERSEDED not performed: " + plan["why"])
        return []
    tgt_raw = _read_text(tgt)
    tgt_canon = {canon(l) for l in tgt_raw.split("\n") if l.strip()}
    # The pack wins on every key it carries; a key only the project set (`model:`, a hint) stays.
    new_cmd = carry_target_only_frontmatter(rewrite_deployed(_read_text(src), r["kind"], target, tgt),
                                            tgt_raw)
    # A procedure is not replaced by an orchestrator that cannot run here. MEASURED: after a
    # refresh that skipped Phase 4.1, the new /add-feature named risk-tier.py, gate-check.py,
    # tiers.json, the run-ledger snippets and the verifier agent — none installed — so its P0
    # failed on the first feature while the old procedure was gone.
    missing = missing_prerequisites(new_cmd, target, tgt)
    if missing:
        rec["missing_prerequisites"] = missing
        if apply_:
            rec.update(verb="DEFER",
                       why=("REPLACE-SUPERSEDED not performed: the orchestrator needs %d file(s) this "
                            "project does not have yet (%s) — they ship with the repo baseline; run "
                            "apply-baseline-sync.sh (Phase 4.1) first, then this row closes"
                            % (len(missing), ", ".join(missing[:5]))))
            return []
    # Every lane of the family that is installed (in a dry run: that this run would install).
    lanes, lane_raw = [], {}
    for fam in plan["family"]:
        path = os.path.join(target, fam["dest"])
        if os.path.isfile(path):
            lane_raw[fam["dest"]] = _read_text(path)
        elif not apply_:
            lane_raw[fam["dest"]] = rewrite_deployed(_read_text(fam["lane_src"]), "skills", target, path)
        else:
            continue
        lanes.append((fam["dest"], _headings(lane_raw[fam["dest"]])))
    # The old command's project block moves into the new command WHOLE, its hand-written facets
    # with it. Routed line by line, its generator-owned lines were dropped for apply-anchors.sh to
    # write again from the profile, and a facet the project had rewritten by hand came back as the
    # profile's stale text (MEASURED: add-feature.md's testing facet said "testcontainers" again
    # and lost scripts/test-branch.sh). In the new file apply-anchors.sh finds the block, keeps the
    # hand-written facets (HAND-KEPT) and refreshes only the ones it wrote.
    old_blocks = split_anchors(tgt_raw)[1]
    carry_block = (old_blocks[0] if len(old_blocks) == 1 and not split_anchors(new_cmd)[1]
                   and ANCHOR_END.match(old_blocks[0].split("\n")[-1]) else None)
    route_src = split_anchors(tgt_raw)[0] if carry_block else tgt_raw
    routed, whole, dropped = carried_routes(route_src, corpus, target, _headings(new_cmd), lanes)
    rec["destinations"] = sorted(set(routed) | set(whole))
    new_text = {}
    cmd_lines = routed.get("cmd", [])
    if cmd_lines or whole.get("cmd"):
        new_text[tgt] = _append_section(new_cmd, carried_section(rec["rel"], cmd_lines, whole.get("cmd", [])))
    else:
        new_text[tgt] = new_cmd if new_cmd.endswith("\n") else new_cmd + "\n"
    if carry_block:
        new_text[tgt] = _insert_block(new_text[tgt], carry_block)
        rec["project_block_carried"] = True
    conflicts = []
    for dest, _k in lanes:
        if not (routed.get(dest) or whole.get(dest)):
            continue
        path = os.path.join(target, dest)
        new_text[path] = _append_section(lane_raw[dest], carried_section(
            rec["rel"], routed.get(dest, []), whole.get(dest, []), skill_depth=True))
        conflicts += [(dest, a, b) for a, b in _pack_line_conflicts(routed.get(dest, []), lane_raw[dest], tgt_canon)]
    conflicts += [(rec["rel"], a, b) for a, b in _pack_line_conflicts(cmd_lines, new_cmd, tgt_canon)]
    rec["pack_line_conflicts"] = conflicts

    # ---- the invariant, over the files the old one's content now lives in ----------------------
    # Generator-owned anchor lines are regenerated by apply-anchors.sh into the new file's single
    # block, so they are set aside before the check (the same excuse gcanon() makes everywhere).
    # A frontmatter key the new command also carries had its value REPLACED by the pack's (the
    # merge contract; frontmatter_delta reports it), so its old line is not owed to the result.
    t_lines = tgt_raw.split("\n")
    new_keys = {k for k, _a, _b in (_frontmatter_entries(new_cmd.split("\n")) or [])}
    replaced_fm = {i for k, a, b in (_frontmatter_entries(t_lines) or []) if k in new_keys
                   for i in range(a, b)}
    orig_eff = "\n".join(l for i, l in enumerate(t_lines)
                         if i not in replaced_fm and not (ANCHOR_START.match(l) or ANCHOR_END.match(l))
                         and anchor_gen_key(l) is None)
    prot_lines, prot_toks, _rg = fingerprint(orig_eff, corpus, target)
    union = "\n".join(new_text.values())
    have = {}
    for l in union.split("\n"):
        have[gcanon(l)] = have.get(gcanon(l), 0) + 1
    viol = []
    need = {}
    for l in prot_lines:
        need[gcanon(l)] = need.get(gcanon(l), 0) + 1
    heading_text = {gcanon(l): re.sub(r"^##\s+", "", l).strip() for l in prot_lines if H2.match(l)}
    for c, n in need.items():
        if have.get(c, 0) >= 1:
            continue
        if c in heading_text and ("From § %s:" % heading_text[c]) in union:
            continue            # a routed section's heading lives on as its label
        viol.append("LINE %s" % c[:150])
    union_toks = {canon_token(t) for t in set(PATH_RE.findall(union)) | set(FILE_RE.findall(union))
                  | set(DOTFILE_RE.findall(union))}
    for t in sorted(prot_toks):
        if t not in union and canon_token(t) not in union_toks:
            viol.append("TOKEN %s" % t)
    for path, text in new_text.items():
        if path != tgt:
            ok_d, v_d = verify_invariant(lane_raw[os.path.relpath(path, target).replace(os.sep, "/")], text, corpus, target)
            viol += v_d if not ok_d else []
        if not _marker_pairs_ok(text):
            viol.append("MARKERS %s would carry more than one project-specific pair"
                        % os.path.relpath(path, target).replace(os.sep, "/"))
    rec["invariant_checked"] = True
    rec["preserved_lines"], rec["preserved_tokens"] = len(prot_lines), len(prot_toks)
    rec["generator_lines_left_to_apply_anchors"] = len(dropped)
    if viol:
        rec.update(verb="DEFER", downgraded_from=SUPERSEDE_VERB, invariant_violations=viol,
                   why="INVARIANT FAILED before write (%d violation(s)) — refused and deferred" % len(viol))
        return []
    where = ", ".join("`%s`" % (os.path.relpath(p_, target).replace(os.sep, "/")) for p_ in new_text if p_ != tgt) or "none"
    rec.update(verb=SUPERSEDE_VERB,
               why=("the installed file is the %s procedure the packs moved to its lane (lineage %.2f); "
                    "replaced by the pack file. The project's own lines moved by who reads them: "
                    "%d into the command's carried section (every run, every tier), lane lines into %s"
                    % (plan["lane"]["pack"], plan["lane"]["score"], len(cmd_lines), where)),
               added="pack file at `%s`; carried sections in %d file(s)" % (rec["rel"], len(new_text)))
    if not apply_:
        return []
    paths = list(new_text)
    baks = []
    try:
        for path in paths:
            if not os.access(path, os.W_OK) or not os.access(os.path.dirname(path) or ".", os.W_OK):
                raise PermissionError("%s is not writable" % os.path.relpath(path, target).replace(os.sep, "/"))
        for path in paths:
            b = os.path.join(bak_dir, os.path.relpath(path, target).replace(os.sep, "/"))
            os.makedirs(os.path.dirname(b), exist_ok=True)
            shutil.copy2(path, b)
            baks.append((path, b))
        for path in paths:
            _atomic_write(path, new_text[path], like=path)
    except OSError as e:
        for path, b in baks:
            shutil.copy2(b, path)
        rec.update(verb="DEFER", downgraded_from=SUPERSEDE_VERB, write_error=str(e),
                   why="WRITE REFUSED (%s: %s) — every file is as it was" % (type(e).__name__, e))
        return []
    bad = [p_ for p_ in paths if _read_text(p_) != new_text[p_]]
    if bad:
        for path, b in baks:
            shutil.copy2(b, path)
        rec.update(verb="DEFER", downgraded_from=SUPERSEDE_VERB,
                   why="READ-BACK differed after write — every file ROLLED BACK from %s"
                       % os.path.relpath(bak_dir, target).replace(os.sep, "/"))
        return []
    rec["backups"] = [os.path.relpath(b, target).replace(os.sep, "/") for _p, b in baks]
    rec["backup"] = rec["backups"][0]
    rec["applied"] = True
    # R2 — durable: the decision is in the ledger, so the next study shows it and does not reopen it.
    entries = [(r["key"] if "key" in r else "%s/%s/%s" % (r["pack"], r["kind"], r["base"]),
                "RESOLVED", pack_substantive_sha8(src),
                "superseded by merge-decide.py: replaced by the pack file; the project's own lines "
                "carried to %s; backups: %s%s" % (
                    ", ".join(os.path.relpath(p_, target).replace(os.sep, "/") for p_ in paths), ", ".join(rec["backups"]),
                    ("; %d pack line(s) the project had replaced stand beside its own — the carried "
                     "section gives the project's line precedence; the pairs are in this run's "
                     "_merge-decisions.md" % len(conflicts)) if conflicts else ""))]
    for fam in plan["family"]:
        path = os.path.join(target, fam["dest"])
        if path in new_text:
            lane_key = os.path.relpath(fam["lane_src"], packs_root).replace(os.sep, "/")
            entries.append((lane_key, "RESOLVED", pack_substantive_sha8(fam["lane_src"]),
                            "carries the project's lines from %s (superseded); backup: %s"
                            % (rec["rel"], os.path.relpath(os.path.join(bak_dir, fam["dest"]), target).replace(os.sep, "/"))))
    return entries


def print_table(out, counts, corpus, apply_, conservative, written, rolled_back, ledgered,
                bak_dir, target, aborted=None):
    print("=== merge-decide ===")
    if aborted:
        print("!! RUN ABORTED: %s" % aborted)
        print("!! The rows below are the ones that completed. The run reports exit 3.")
    print("Target:    %s" % target)
    print("Mode:      %s%s" % ("APPLY" if apply_ else "dry-run",
                               "  (--conservative: no automatic merges)" if conservative else ""))
    print("Provenance: %s — %d canonical line(s) from %d historical blob(s) over %d commit(s)%s"
          % (corpus.source, corpus.lines, corpus.blobs, corpus.commits,
             "  [DEGRADED: no git history reachable; every decision is more conservative]" if corpus.degraded else ""))
    print("Rows:      %d" % len(out))
    print("")
    order = ["NO-OP", "OVERRIDE", "ENHANCE", "ADJUST", MERGE3_VERB, SUPERSEDE_VERB, "DEFER", "SKIP"]
    for v in order:
        if counts.get(v):
            print("  %-9s %4d" % (v, counts[v]))
    print("")
    for rec in out:
        v = rec["verb"]
        if v == "NO-OP":
            continue
        # A SKIP USED TO BE INVISIBLE HERE, and that is how a command silently changed packs.
        # `.claude/commands/refactor.md` was contested by backend and code-quality; the loser
        # was SKIPped and the only trace on stdout was the count line `SKIP 1`. It was absent
        # from `_merge-decisions.md` too — 165 rows recorded out of 166. The one row that
        # needed a human's attention was the one row nobody could see.
        mark = "  " if not apply_ else ("~ " if v in ("DEFER", "SKIP") else "* ")
        print("%s%-9s %s" % (mark, v, rec.get("rel", rec["key"])))
        print("           why: %s" % rec.get("why", ""))
        if rec.get("preserved_lines") is not None and v != "DEFER":
            print("           preserved: %d unknown-origin line(s), %d project token(s)%s"
                  % (rec.get("preserved_lines", 0), rec.get("preserved_tokens", 0),
                     ("; anchor blocks: %d" % rec["anchor_blocks"]) if rec.get("anchor_blocks") else ""))
        if rec.get("added"):
            print("           added: %s" % rec["added"])
        if rec.get("study_alarm_m36"):
            print("           M36: study-existing.sh flagged this file as project-knowledge "
                  "protected%s" % ("; honoured by composing ADJUST" if rec.get("m36_honoured")
                                   else "; every protected line, token and region checked and preserved"))
        for f in rec.get("frontmatter_changes", []):
            print("           frontmatter: %s  %s -> %s" % (f["field"], f["from"], f["to"]))
        if rec.get("pack_only_sections"):
            print("           reintroduced %d pack section(s) the file did not have: %s"
                  % (len(rec["pack_only_sections"]), ", ".join(rec["pack_only_sections"][:5])))
        if rec.get("loss_absent_from_current_packs"):
            print("           NOTE %d deleted line(s) are historical pack text the CURRENT pack "
                  "does not carry back" % rec["loss_absent_from_current_packs"])
        if rec.get("new_dangling_refs"):
            print("           new unresolved in-repo reference(s): %s"
                  % ", ".join(rec["new_dangling_refs"][:4]))
        if rec.get("detector", {}).get("fired"):
            print("           fingerprint detector: %s" % ", ".join(rec["detector"]["fired"]))
        if rec.get("scope_decision"):
            print("           DECISION FOR YOU: the pack now scopes this rule to %s; it loads on every "
                  "turn here, so the merge left `paths:` out" % ", ".join(rec["scope_decision"][:4]))
        if rec.get("backup"):
            print("           backup: %s" % rec["backup"])
        for b in rec.get("backups", [])[1:]:
            print("           backup: %s" % b)
        if rec.get("pack_line_conflicts"):
            print("           DECISIONS FOR YOU: %d pack line(s) the project had replaced sit beside the "
                  "project's (listed in _merge-decisions.md)" % len(rec["pack_line_conflicts"]))
        for x in rec.get("invariant_violations", [])[:4]:
            print("           !! %s" % x)
    print("")
    print("=== summary ===")
    n_auto = sum(counts.get(v, 0) for v in ("OVERRIDE", "ENHANCE", "ADJUST", MERGE3_VERB, SUPERSEDE_VERB))
    n_all = sum(counts.get(v, 0) for v in ("NO-OP", "OVERRIDE", "ENHANCE", "ADJUST", MERGE3_VERB,
                                           SUPERSEDE_VERB, "DEFER"))
    print("Closed automatically:      %d" % (n_auto + counts.get("NO-OP", 0)))
    print("Left for a human (DEFER):  %d%s" % (counts.get("DEFER", 0),
          "  (%.1f%% of %d)" % (100.0 * counts.get("DEFER", 0) / n_all, n_all) if n_all else ""))
    if apply_:
        print("Files written:             %d" % written)
        # Refusals and rollbacks are counted together because they are the same event caught
        # at two different moments: the composed bytes would have lost project knowledge.
        print("Refused or rolled back:    %d" % rolled_back)
        print("Ledger RESOLVED rows:      %d" % ledgered)
        if written:
            print("Backups:                   %s/" % os.path.relpath(bak_dir, target).replace(os.sep, "/"))
    else:
        print("Dry run — pass --apply to execute.")
    if aborted:
        print("")
        print("RUN ABORTED — %s" % aborted)
        print("This run is INCOMPLETE. `.claude/_merge-decisions.md` records what did complete;")
        print("every file it names as written was verified after its write. Exit code 3.")


def write_record(target, out, corpus, bak_dir, ts, aborted=None):
    """The per-file record the owner asked for: decision, why, preserved, added, backup."""
    p = os.path.join(target, ".claude", "_merge-decisions.md")
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "w", encoding="utf-8") as f:
        f.write("# Automatic merge decisions — %s\n\n"
                % datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"))
        f.write("Generated by `scripts/merge-decide.py`. Every row was decided mechanically and "
                "every write was verified against the file it produced.\n\n")
        f.write("Provenance corpus: **%s** — %d canonical lines from %d historical `*.md` blobs "
                "over %d commits.\n\n" % (corpus.source, corpus.lines, corpus.blobs, corpus.commits))
        if corpus.degraded:
            f.write("> **DEGRADED RUN.** No git history was reachable, so provenance was proved "
                    "against the current pack text alone. Fewer lines are provable, so more rows "
                    "were deferred than a full run would defer. Nothing was lost by it.\n\n")
        if aborted:
            f.write("> **THIS RUN ABORTED — %s.** The table below is what completed before the\n"
                    "> abort, not the whole report. Every file it names as written was verified\n"
                    "> after its write and backed up first. Re-run once the cause is fixed.\n\n"
                    % aborted.replace("|", "\\|"))
        f.write("| verb | file | why | preserved | backup / where to look |\n|---|---|---|---|---|\n")
        for r in out:
            # A DEFER ROW'S TWO MOST USEFUL COLUMNS WERE BOTH EM-DASHES. Every OVERRIDE row
            # carries a real backup path; a DEFER row carried `—` for both preserved and
            # backup, because nothing was written and nothing was backed up — which is true and
            # useless. The reader of a DEFER row needs to know where to look, and the answer is
            # 170 lines further down the file under a different heading. Point at it.
            rel_ = r.get("rel", r["key"])
            if r.get("backup"):
                where = "`%s`" % r["backup"]
            elif r["verb"] == "DEFER":
                where = ("file UNCHANGED on disk — see § Deferred rows below for the "
                         "verbatim at-risk line(s)")
            else:
                where = "—"
            f.write("| %s | `%s` | %s | %s | %s |\n" % (
                r["verb"], rel_,
                r.get("why", "").replace("|", "\\|"),
                ("%d line(s), %d token(s)" % (r.get("preserved_lines", 0), r.get("preserved_tokens", 0)))
                if r.get("invariant_checked") else
                ("nothing written — the file is byte-identical to before this run"
                 if r["verb"] == "DEFER" else "—"),
                where))
        fm = [r for r in out if r.get("frontmatter_changes") and r["verb"] in WRITE_VERBS]
        if fm:
            f.write("\n## Frontmatter and policy fields that changed\n\n")
            f.write("These are not prose. `model:` is a cost decision and `applies-to:` / "
                    "`severity:` decide when a rule binds.\n\n")
            f.write("| file | field | from | to |\n|---|---|---|---|\n")
            for r in fm:
                for c in r["frontmatter_changes"]:
                    f.write("| `%s` | `%s` | %s | %s |\n"
                            % (r.get("rel", r["key"]), c["field"],
                               ("`%s`" % c["from"].replace("|", "\\|")) if c["from"] else "_(absent)_",
                               ("`%s`" % c["to"].replace("|", "\\|")) if c["to"] else "_(absent)_"))

        tr = [r for r in out if r["verb"] in WRITE_VERBS and r.get("loss_absent_from_current_packs")]
        if tr:
            n = sum(r["loss_absent_from_current_packs"] for r in tr)
            g = sum(r.get("gain_lines", 0) for r in tr)
            f.write("\n## The trade this run made\n\n")
            f.write("%d line(s) across %d file(s) were deleted as verbatim HISTORICAL pack text "
                    "that the CURRENT pack does not carry back, in exchange for %d line(s) of "
                    "current pack depth. Every one was proved to be framework-written; none was "
                    "project knowledge. Listed so \"the pack wrote it\" is never mistaken for "
                    "\"the pack will restore it\".\n\n" % (n, len(tr), g))
            f.write("| file | deleted & not in the current pack | gained |\n|---|---|---|\n")
            for r in sorted(tr, key=lambda x: -x["loss_absent_from_current_packs"])[:25]:
                f.write("| `%s` | %d | %d |\n" % (r.get("rel", r["key"]),
                                                  r["loss_absent_from_current_packs"],
                                                  r.get("gain_lines", 0)))

        sd = [r for r in out if r.get("scope_decision")]
        if sd:
            f.write("\n## Decisions for you — rules whose loading the pack would change\n\n")
            f.write("These rules load on every turn in this project. The pack now ships them with a "
                    "`paths:` scope, which would make them load only when a matching file is read. "
                    "The merge left `paths:` out, so nothing changed; adopt the scope by copying the "
                    "pack's `paths:` block into the rule if you want it.\n\n")
            for r in sd:
                f.write("- `%s` — pack scope: %s\n" % (r.get("rel", r["key"]), ", ".join(
                    "`%s`" % g for g in r["scope_decision"][:8])))

        mc = [r for r in out if r.get("merge_conflicts") and r["verb"] in (MERGE3_VERB, "NO-OP")]
        if mc:
            f.write("\n## Decisions for you — pack changes to lines the project changed (the project's kept)\n\n")
            f.write("A three-way merge against the pack version each file was made from. Where the pack "
                    "changed a line the project had changed or removed, the project's side was kept; the "
                    "pack's side is below, so you can take it by hand if it is better.\n\n")
            for r in mc:
                f.write("- `%s`\n" % r.get("rel", r["key"]))
                for theirs, ours in r["merge_conflicts"][:12]:
                    f.write("  - pack: `%s` | kept: `%s`\n" % (
                        (theirs.strip() or "(removed)").replace("\n", " ⏎ ")[:220].replace("`", "'"),
                        (ours.strip() or "(removed by the project)").replace("\n", " ⏎ ")[:220].replace("`", "'")))
        ak = [r for r in out if r.get("ask_lines_added") and r["verb"] == MERGE3_VERB]
        if ak:
            f.write("\n## Decisions for you — new pack lines that ask or wait for the person\n\n")
            f.write("They are new in the pack (not a line the project changed), so they arrived. If this "
                    "project decides such things itself, delete them.\n\n")
            for r in ak:
                for l in r["ask_lines_added"][:8]:
                    f.write("- `%s` — %s\n" % (r.get("rel", r["key"]), l.replace("|", "\\|")))
        mu = [r for r in out if r.get("must_changed") and r["verb"] == MERGE3_VERB]
        if mu:
            f.write("\n## Decisions for you — a MUST the pack changed or dropped\n\n")
            for r in mu:
                for l in r["must_changed"][:6]:
                    f.write("- `%s` — was: %s\n" % (r.get("rel", r["key"]), l.replace("|", "\\|")))
        po = [r for r in out if r.get("pack_lines_offered")]
        if po:
            f.write("\n## Decisions for you — no exact base to merge against (nothing was woven)\n\n")
            f.write("The project edited these files and the pack version they were made from is not "
                    "known, so nothing was woven into them. The pack's lines they do not have:\n\n")
            for r in po:
                f.write("- `%s` — %d line(s), first: %s\n" % (
                    r.get("rel", r["key"]), len(r["pack_lines_offered"]),
                    " | ".join(x.replace("|", "\\|") for x in r["pack_lines_offered"][:3])))

        ca = [r for r in out if r.get("contracts_added")]
        if ca:
            f.write("\n## Contract sections added (the file's body was not otherwise changed for them)\n\n")
            f.write("A paragraph another component checks (the reviewers' `refract/findings/v1` clause "
                    "/task's closure check needs) was missing and was inserted, whatever the row's "
                    "verdict; no line of the file was touched.\n\n")
            for r in ca:
                f.write("- `%s` (%s): %s\n" % (r.get("rel", r["key"]), r["verb"], ", ".join(r["contracts_added"])))

        sp = [r for r in out if r["verb"] == SUPERSEDE_VERB]
        if sp:
            f.write("\n## Superseded procedures (replaced; the project's own lines moved)\n\n")
            for r in sp:
                f.write("- `%s` → now the pack file. The project's lines are in a `## Project-specific "
                        "— carried …` section of: %s. Backups: %s\n"
                        % (r.get("rel", r["key"]),
                           ", ".join("`%s`" % d for d in r.get("destinations", [])) or "—",
                           ", ".join("`%s`" % b for b in r.get("backups", [])) or "—"))
        pc = [(r.get("rel", r["key"]), c) for r in out for c in r.get("pack_line_conflicts", [])]
        if pc:
            f.write("\n## Decisions for you — pack lines the project had replaced\n\n")
            f.write("Each pair: a line of the new pack text, and the project's own line that stood in "
                    "its place. The carried section tells the reader the project's line wins; delete "
                    "the pack line if it should not be read at all.\n\n")
            for rel_, (dest, pack_l, proj_l) in pc:
                f.write("- `%s` — pack: \"%s\" | project: \"%s\"\n"
                        % (dest, pack_l.replace("|", "\\|"), proj_l.replace("|", "\\|")))

        nd = [r for r in out if r.get("new_dangling_refs")]
        if nd:
            f.write("\n## References the incoming pack text adds that do not resolve here\n\n")
            f.write("Pack example output and forward references to files a sibling command "
                    "creates on first use both look like this. Counted, not blocked.\n\n")
            for r in nd:
                f.write("- `%s` — %s\n" % (r.get("rel", r["key"]),
                                            ", ".join("`%s`" % x for x in r["new_dangling_refs"][:8])))

        sk = [r for r in out if r["verb"] == "SKIP"]
        if sk:
            f.write("\n## Skipped rows (nothing was written for these)\n\n")
            for r in sk:
                f.write("- `%s` (from `%s`) — %s\n"
                        % (r.get("rel", r["key"]), r["key"], r.get("why", "")))
                for c in r.get("collision_candidates", []):
                    f.write("  - candidate `%s`: description %s, %.0f%% of the installed body\n"
                            % (c["key"], "matches" if c["description_match"] else "differs",
                               100.0 * c["body_match"]))
        f.write("\n## Deferred rows (a human must merge these)\n\n")
        d = [r for r in out if r["verb"] == "DEFER"]
        if not d:
            f.write("None.\n")
        for r in d:
            f.write("- `%s` — %s\n" % (r.get("rel", r["key"]), r.get("why", "")))
            if r.get("study_alarm_m36"):
                f.write("  - study-existing.sh (M36) flagged this file as project-knowledge protected\n")
            if r.get("detector", {}).get("fired"):
                f.write("  - fingerprint detector (reported, not a gate): %s\n"
                        % ", ".join(r["detector"]["fired"]))
            for x in r.get("unknown_sample", [])[:5]:
                f.write("  - at risk: `%s`\n" % x.strip()[:200])
    return p


# ---------------------------------------------------------------------------------------
# § Self-test — fixtures for every rule, run by scripts/test-merge-decide.sh
# ---------------------------------------------------------------------------------------
def self_test():
    import tempfile
    fails = []

    def chk(name, cond, detail=""):
        print("  %s %s%s" % ("ok  " if cond else "FAIL", name, ("  — " + detail) if detail and not cond else ""))
        if not cond:
            fails.append(name)

    corpus = Corpus({lhash(l) for l in ["# Title", "Pack prose line.", "## Shared", "shared body",
                                        "## PackOnly", "pack only body", "old pack line"]},
                    set(), set(), "packs-only")

    chk("canon collapses the four snippet spellings",
        canon("Canonical contract: [`templates/snippets/x.md`](../../../snippets/x.md).")
        == canon("Canonical contract: `~/.claude/templates/snippets/x.md`."))
    # A pack skill's four-level link and both of its deployed depths are one reference — and so
    # are the three spellings of a snippet in a SUBDIRECTORY, which stay distinct from a
    # same-named file elsewhere.
    _sk = "Verify via [`refute.md`](%ssnippets/refute.md) and [`precedents/data.md`](%ssnippets/precedents/data.md)."
    _skc = [canon(_sk % (p, p)) for p in ("../../../../", "../../templates/", "../templates/")]
    chk("canon folds a skill's snippet link at every deployed depth",
        _skc[0] == _skc[1] == _skc[2], " / ".join(_skc))
    chk("canon keeps a snippet subdirectory in the reference",
        canon("[x](../templates/snippets/precedents/data.md)")
        != canon("[x](../templates/governance/engineering-baseline/data.md)"))
    chk("canon_token folds a subdirectory snippet's pack and deployed spellings",
        canon_token("../../../../snippets/precedents/data.md")
        == canon_token("../../templates/snippets/precedents/data.md")
        == canon_token("../templates/snippets/precedents/data.md") == "snippets/precedents/data.md")
    # The deploy rewrite itself: skills by installed shape, commands and agents as before.
    _skl = "[a](../../../../snippets/a.md) [b](../../../../governance/b.md) [p](../../../../snippets/precedents/data.md) [c](../../../../../commands/refactor.md)"
    chk("rewrite_deployed: folder-shape skill → ../../templates/",
        rewrite_deployed(_skl, "skills", "/t", "/t/.claude/skills/x/SKILL.md")
        == "[a](../../templates/snippets/a.md) [b](../../templates/governance/b.md) [p](../../templates/snippets/precedents/data.md) [c](~/.claude/commands/refactor.md)",
        rewrite_deployed(_skl, "skills", "/t", "/t/.claude/skills/x/SKILL.md"))
    chk("rewrite_deployed: flat-shape skill → ../templates/",
        rewrite_deployed(_skl, "skills", "/t", "/t/.claude/skills/x.md")
        == "[a](../templates/snippets/a.md) [b](../templates/governance/b.md) [p](../templates/snippets/precedents/data.md) [c](~/.claude/commands/refactor.md)",
        rewrite_deployed(_skl, "skills", "/t", "/t/.claude/skills/x.md"))
    chk("rewrite_deployed: a skill with no target path assumes the folder shape",
        "](../../templates/snippets/a.md)" in rewrite_deployed(_skl, "skills", "/t"))
    chk("rewrite_deployed: a skill rewrite is idempotent",
        rewrite_deployed(rewrite_deployed(_skl, "skills", "/t"), "skills", "/t")
        == rewrite_deployed(_skl, "skills", "/t"))
    _cmd = "[a](../../../snippets/a.md) [b](../../../governance/b.md) [p](../../../snippets/precedents/data.md)"
    for _k in ("commands", "agents"):
        chk("rewrite_deployed: %s are unchanged (three-level → ../templates/)" % _k,
            rewrite_deployed(_cmd, _k, "/t")
            == "[a](../templates/snippets/a.md) [b](../templates/governance/b.md) [p](../templates/snippets/precedents/data.md)",
            rewrite_deployed(_cmd, _k, "/t"))
    chk("rewrite_deployed: a skill's four-level link is not touched for a command",
        rewrite_deployed(_skl, "commands", "/t") == _skl)
    chk("canon does NOT strip emphasis or underscores",
        "E2E_EMAIL" in canon("logs in with `E2E_EMAIL` / `E2E_PASSWORD`"))
    chk("canon does NOT eat dotted filenames", ".env.tenant" in canon("diff `.env.tenant` vs example"))

    body, anchors = split_anchors("a\n<!-- project-specific:start -->\nP\n<!-- project-specific:end -->\n\nb\n")
    chk("split_anchors extracts the block and swallows the trailing blank",
        anchors and "P" in anchors[0] and body.split("\n")[:2] == ["a", "b"], repr(body))

    lines = ["---", "name: x", "---", "# H1", "intro", "## First", "body"]
    chk("insertion index matches apply-anchors.sh (before first H2)", _insertion_index(lines) == 5,
        str(_insertion_index(lines)))
    lines = ["# H1", "", "```", "## not a heading", "```", "text"]
    chk("a heading inside a fence is not an insertion point", _insertion_index(lines) == 2,
        str(_insertion_index(lines)))
    _f = "```\n<!-- project-specific:start -->\nP\n<!-- project-specific:end -->\n```\n"
    chk("split_anchors leaves a fenced marker in the body", split_anchors(_f) == (_f, []), repr(split_anchors(_f)))

    with tempfile.TemporaryDirectory() as td:
        tgt_root = os.path.join(td, "proj")
        os.makedirs(os.path.join(tgt_root, ".claude", "commands"))
        pack = "# Title\nPack prose line.\n\n## Shared\nshared body\n\n## PackOnly\npack only body\n"

        # OVERRIDE keeps the anchor block even though the classifier never inspects it.
        t = "# Title\nold pack line\n<!-- project-specific:start -->\n## Project-specific\n> DomainMiddleware resolves tenant\n<!-- project-specific:end -->\n\n## Shared\nshared body\n"
        b, anc = split_anchors(t)
        res = compose_override(pack, anc)
        ok, viol = verify_invariant(t, res, corpus, tgt_root)
        chk("OVERRIDE carries the anchor block forward", "DomainMiddleware resolves tenant" in res)
        chk("OVERRIDE passes its own invariant", ok, "; ".join(viol))

        # ADJUST keeps a target-only section byte-for-byte.
        t2 = "# Title\nPack prose line.\n\n## Shared\nold pack line\n\n## Ours\nX-Product-Id header chain\n"
        b2, anc2 = split_anchors(t2)
        res2 = compose_adjust(pack, b2, anc2, {"shared", "packonly", "«preamble»"}, set())
        ok2, viol2 = verify_invariant(t2, res2, corpus, tgt_root)
        chk("ADJUST keeps the target-only section verbatim", "X-Product-Id header chain" in res2)
        chk("ADJUST takes the pack's version of the shared section", "shared body" in res2)
        chk("ADJUST passes its own invariant", ok2, "; ".join(viol2))
        chk("ADJUST marks the seam", "setup-project:kept-project-section" in res2)

        # Seam markers must not be read as owner content on the next run.
        chk("engine markers are not evidence",
            not is_evidence("<!-- setup-project:kept-project-section name=ours -->"))

        # ENHANCE appends and deletes nothing.
        t3 = "# Title\nPack prose line.\n\n## Shared\nshared body\n"
        res3, added = compose_enhance(pack, t3)
        chk("ENHANCE appends the pack-only section", "pack only body" in res3 and added == ["PackOnly"])
        chk("ENHANCE deletes nothing", all(l in res3 for l in t3.split("\n") if l.strip()))

        # The invariant catches a real loss.
        ok4, viol4 = verify_invariant("keep me: TenantContext.set()\n", "generic pack text\n", corpus, tgt_root)
        chk("invariant FAILS on a real loss", not ok4 and any("TenantContext" in v for v in viol4))

        # Negative knowledge — the class no identifier-presence rule can see.
        neg = "Do not recommend BaseModal, FormField or useCrud; they do not exist in v1.\n"
        ok5, _ = verify_invariant(neg, "generic pack text\n", corpus, tgt_root)
        chk("invariant catches NEGATIVE knowledge about absent identifiers", not ok5)

        # ── the evidence predicate ──────────────────────────────────────────────────────
        chk("a markdown table row of pure numbers IS evidence", is_evidence("| 41 | 220 | 1800 |"))
        chk("a table SEPARATOR row is not", not is_evidence("|---|---|---|"))
        chk("a bare list marker is not", not is_evidence("1."))
        chk("a horizontal rule is not", not is_evidence("---"))
        chk("a fence with a project info string IS evidence",
            is_evidence('```ts title="src/lib/http.ts"'))
        chk("a bare language fence is not", not is_evidence("```ts"))

        # ── the invariant's five checks ─────────────────────────────────────────────────
        okm, vm = verify_invariant("x\npack prose line\nx\n", "x\npack prose line\n", corpus, tgt_root)
        chk("MULTISET: losing one instance of a duplicated protected line is caught",
            not okm and any("x2 in the original" in v for v in vm), "; ".join(vm))

        o_ord = "# Title\n\n## A\n\nDomainMiddleware resolves tenant.\n\n## B\n\nTenantContext.set() is forbidden.\n"
        r_ord = "# Title\n\n## B\n\nTenantContext.set() is forbidden.\n\n## A\n\nDomainMiddleware resolves tenant.\n"
        oko, vo = verify_invariant(o_ord, r_ord, corpus, tgt_root)
        chk("ORDER: protected content that swaps places is caught",
            not oko and any(v.startswith("ORDER") for v in vo), "; ".join(vo))

        o_sh = ("# Title\n\n## Project-specific (V1)\n\n- DomainMiddleware resolves tenant.\n"
                "- Repos extend DataAccess<E, T, D>.\n\n## Generic\n\npack prose line\n")
        r_sh = ("# Title\n\n## Project-specific (V1)\n\n- DomainMiddleware resolves tenant.\n"
                "\n## Generic\n\npack prose line\n\n## Other\n\n- Repos extend DataAccess<E, T, D>.\n")
        oks, vs_ = verify_invariant(o_sh, r_sh, corpus, tgt_root)
        chk("REGION: a block whose lines all survive but scattered is caught",
            not oks and any("SCATTERED" in v for v in vs_), "; ".join(vs_))

        adr = "Tenant order is fixed by ADR-007; do not short-circuit it."
        c_adr = Corpus({lhash(l) for l in ["# T", "pack prose line", adr]}, set(), set(), "packs-only")
        oka, va = verify_invariant("# T\n%s\n" % adr, "# T\npack prose line\n", c_adr, tgt_root)
        chk("MARKER: an ADR citation cannot be deleted even when the corpus proves it",
            not oka and any(v.startswith("MARKER") for v in va), "; ".join(va))
        okc, _ = verify_invariant("# T\n%s\n" % adr, "# T\n%s\npack prose line\n" % adr, c_adr, tgt_root)
        chk("MARKER: control — keeping the ADR citation passes", okc)

        # ── compose_adjust keeps target order and de-duplicates the pack's own title ─────
        pack_t = "---\nname: p\n---\n\n# Doc Title\n\nintro line\n\n## Shared\n\nshared body\n"
        tgt_t = ("## Ours first — read before the generic body\n\nX-Product-Id header chain\n\n"
                 "---\n\n# Doc Title\n\nintro line\n\n## Shared\n\nold pack line\n")
        res_t = compose_adjust(pack_t, tgt_t, [], {"shared", "«preamble»"}, set())
        rl = res_t.split("\n")
        i_ours = next(i for i, l in enumerate(rl) if l.startswith("## Ours first"))
        i_shared = next(i for i, l in enumerate(rl) if l.startswith("## Shared"))
        chk("ADJUST keeps the owner's section ABOVE the generic body", i_ours < i_shared,
            "ours@%d shared@%d" % (i_ours, i_shared))
        chk("ADJUST emits the document title exactly once",
            sum(1 for l in rl if l.strip() == "# Doc Title") == 1,
            "found %d" % sum(1 for l in rl if l.strip() == "# Doc Title"))
        chk("ADJUST still takes the pack's version of the shared section", "shared body" in res_t)

        # Repeated section keys must map by OCCURRENCE, not collapse by name.
        pack_r = "# T\n\n## Context\n\nfirst context\n\n## Context\n\nsecond context\n"
        tgt_r = "# T\n\n## Context\n\nold one\n\n## Context\n\nold two\n"
        res_r = compose_adjust(pack_r, tgt_r, [], {"context", "«preamble»"}, set())
        chk("ADJUST maps repeated headings positionally, not by name",
            "first context" in res_r and "second context" in res_r, res_r)

    print("")
    if fails:
        print("SELF-TEST FAILED: %s" % ", ".join(fails))
        return 1
    print("SELF-TEST PASSED")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
