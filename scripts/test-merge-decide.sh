#!/usr/bin/env bash
# test-merge-decide.sh — fixture suite for the automatic merge decision engine.
#
# WHY THIS SUITE IS SHAPED THE WAY IT IS. The engine decides, on its own, whether to replace a
# project's file. What makes that safe is not the classifier — a classifier can be wrong — it
# is the pair of checks that read the composed bytes and then the written bytes and refuse or
# roll back if a single unknown-origin line went missing. A safety net nobody has watched
# catch anything is not a safety net, so this suite makes both of them catch something:
#
#   § 5a feeds the engine a corpus that LIES (declares the owner's lines to be pack text),
#        lets the classifier reach OVERRIDE on a file it must never overwrite, and asserts the
#        run refused before touching disk.
#   § 5b lies about the corpus AND stubs the pre-write check to approve, so the bad bytes
#        actually land — then asserts the post-write read-back restored the file byte-for-byte
#        from its backup.
#
# The first draft of this suite failed to fire at all, and that failure was the useful result:
# every leg of the check was derived from the same corpus the classifier used, so a corpus
# that was wrong made the decision and its own audit wrong together. The token and region legs
# exist because of that fixture.
#
# Everything runs in a temp dir. Nothing is written outside it.
#
# Usage: test-merge-decide.sh [--quiet]
# Exit:  0 all fixtures pass / 1 a fixture failed
set -uo pipefail
# Windows (Git Bash): a python3 that runs, and reads, writes and names paths as elsewhere.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || PATH="$(cd -P "$(dirname "${BASH_SOURCE[0]}")/../templates/repo-baseline/.claude/scripts/windows" && pwd):$PATH"
command -v shasum >/dev/null 2>&1 || shasum() { sha1sum "$@"; }  # Git Bash may have no shasum
export LC_ALL=C

# Symlink-resolved: ~/.claude/scripts/<name> links into this repo (see CONTRIBUTING
# § "Scripts run from two places"). Gate: lint-setup-contracts.sh Rule 10.
_ss="${BASH_SOURCE[0]}"
while [ -L "$_ss" ]; do _sd="$(cd -P "$(dirname "$_ss")" && pwd)"; _ss="$(readlink "$_ss")"; case "$_ss" in /*) ;; *) _ss="$_sd/$_ss" ;; esac; done
REPO_ROOT="$(cd -P "$(dirname "$_ss")/.." && pwd)"; unset _ss _sd
ENGINE="${ENGINE_OVERRIDE:-$REPO_ROOT/scripts/merge-decide.py}"
QUIET=0
for a in "$@"; do [ "$a" = "--quiet" ] && QUIET=1; done
say() { [ $QUIET -eq 1 ] || printf '%s\n' "$*"; }

pass=0; fail=0
ok()  { pass=$((pass+1)); say "  ok   $1"; return 0; }
bad() { fail=$((fail+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '       %s\n' "$2"; return 0; }

command -v python3 >/dev/null 2>&1 || { echo "SKIP: python3 not available"; exit 0; }

TD=$(mktemp -d "${TMPDIR:-/tmp}/test-merge-decide.XXXXXX")
trap 'rm -rf "$TD"' EXIT

# ── 1. the engine's own fixture suite ────────────────────────────────────────────────────
say "merge-decide --self-test"
if out=$(python3 "$ENGINE" --self-test 2>&1); then
  ok "self-test ($(printf '%s' "$out" | grep -c '^  ok') assertions)"
else
  bad "self-test" "$(printf '%s' "$out" | tail -8)"
fi

# ── 2. a fixture project + a fixture pack ────────────────────────────────────────────────
PK="$TD/packs/fixture"
mkdir -p "$PK/commands" "$TD/proj/.claude/commands" "$TD/proj/src/services"
: > "$TD/proj/src/services/context.service.ts"
: > "$TD/proj/src/services/tenant.resolver.ts"

cat > "$PK/commands/thing.md" <<'PACK'
---
name: thing
description: Generic pack description.
---

# Thing

Generic pack preamble that the framework wrote.

## Steps

1. Do the generic first step.
2. Do the generic second step.

## Output

A generic report.
PACK

# The installed file: the pack's own text one release behind, plus a hand-written project
# section the pack knows nothing about, plus the generated anchor block.
cat > "$TD/proj/.claude/commands/thing.md" <<'TGT'
---
name: thing
description: Generic pack description.
---

# Thing

<!-- project-specific:start -->
## Project-specific (auto-generated, regenerate with `/setup-project --refine`)

> - **Data access**: DataAccess base at src/services/context.service.ts
<!-- project-specific:end -->

Generic pack preamble that the framework wrote.

## Steps

1. Do the generic first step.

## Our tenant rules

DomainMiddleware resolves tenant from the X-Product-Id header — see src/services/tenant.resolver.ts.
Do NOT short-circuit the chain.
TGT

cp -R "$TD/proj" "$TD/proj.orig"

# The pack version the installed copy was made from (the three-way merge's base): the installed
# file minus what the project added. `--base-root` names it, as history would on a real refresh.
mkdir -p "$TD/base/fixture/commands"
cat > "$TD/base/fixture/commands/thing.md" <<'BASE'
---
name: thing
description: Generic pack description.
---

# Thing

Generic pack preamble that the framework wrote.

## Steps

1. Do the generic first step.
BASE

cat > "$TD/proj/.claude/_study-existing-report.md" <<'RPT'
# Study-existing report

## fixture

### commands
  - `thing.md` — target 20 / pack 17 lines → **MERGE**

## Summary
RPT

# ── 3. the honest run — a three-way merge against the base ───────────────────────────────
say ""
say "fixture: the three-way merge keeps the project section and takes the pack's changes"
out=$(python3 "$ENGINE" "$TD/proj" --packs-root="$TD/packs" --base-root="$TD/base" --apply --no-git --quiet 2>&1); rc=$?
[ $rc -eq 0 ] && ok "engine exited 0" || bad "engine exit code" "rc=$rc: $out"

R="$TD/proj/.claude/commands/thing.md"
grep -qF 'DomainMiddleware resolves tenant from the X-Product-Id header' "$R" \
  && ok "hand-written project line preserved byte-for-byte" || bad "project line preserved" "$(cat "$R")"
grep -qF 'Do NOT short-circuit the chain.' "$R" \
  && ok "second project line preserved" || bad "second project line preserved"
grep -qF '<!-- project-specific:start -->' "$R" \
  && ok "anchor block carried forward" || bad "anchor block carried forward"
grep -qF 'src/services/tenant.resolver.ts' "$R" \
  && ok "resolving project path token preserved" || bad "project path token preserved"
grep -qF 'Do the generic second step.' "$R" \
  && ok "pack depth was actually brought in" || bad "pack depth brought in"
grep -qF 'A generic report.' "$R" \
  && ok "the pack-only section was adopted" || bad "pack-only section adopted"
grep -q '^| MERGE3 | `.claude/commands/thing.md`' "$TD/proj/.claude/_merge-decisions.md" \
  && ok "the record names it a three-way merge" || bad "MERGE3 recorded" "$(grep thing.md "$TD/proj/.claude/_merge-decisions.md" | head -2)"

# ── 4. idempotency ───────────────────────────────────────────────────────────────────────
before=$(shasum "$R" | cut -d' ' -f1)
out2=$(python3 "$ENGINE" "$TD/proj" --packs-root="$TD/packs" --base-root="$TD/base" --apply --no-git 2>&1)
after=$(shasum "$R" | cut -d' ' -f1)
[ "$before" = "$after" ] && ok "second run is a byte-for-byte no-op" || bad "idempotent" "$out2"
grep -q 'Files written:             0' <<<"$out2" \
  && ok "second run reports 0 files written" || bad "second run writes nothing" "$(printf '%s' "$out2" | grep 'Files written')"

# ── 5a. pre-write refusal, on a corpus that lies ─────────────────────────────────────────
say ""
say "fixture: a lied-to classifier is refused before it can write"
rm -rf "$TD/proj2"; cp -R "$TD/proj.orig" "$TD/proj2"
cp "$TD/proj/.claude/_study-existing-report.md" "$TD/proj2/.claude/_study-existing-report.md"

python3 - "$ENGINE" "$TD/packs" "$TD/proj2" > "$TD/out3.txt" 2>&1 <<'DRIVER'
import importlib.util, sys
engine, packs, proj = sys.argv[1], sys.argv[2], sys.argv[3]
spec = importlib.util.spec_from_file_location("md", engine)
md = importlib.util.module_from_spec(spec); spec.loader.exec_module(md)

real = md.build_corpus
def lying_corpus(packs_root, **kw):
    c = real(packs_root, use_git=False, quiet=True)
    # The lie: every line of the installed file is declared framework-written — exactly the
    # failure a stale, truncated or over-broad corpus would produce.
    with open(proj + "/.claude/commands/thing.md", encoding="utf-8") as f:
        for ln in f:
            c.hashes.add(md.lhash(ln.rstrip("\n")))
    return c
md.build_corpus = lying_corpus
sys.exit(md.main([proj, "--packs-root=" + packs, "--apply", "--no-git"]))
DRIVER
rc3=$?; out3=$(cat "$TD/out3.txt")

# The lie makes the classifier reach OVERRIDE. The invariant catches it, and because the
# project content lives in a section the pack does not own, the engine recomposes as ADJUST
# and re-verifies from scratch rather than handing the row to a human. The check FIRING is
# the assertion; recovering from it is the improvement.
grep -q 'REFUSED by the invariant' <<<"$out3" \
  && ok "the pre-write check FIRED on a corpus that lied" || bad "pre-write check fired" "$out3"
grep -q 'recomposed as ADJUST' <<<"$out3" \
  && ok "the engine recomposed instead of writing the bad bytes" || bad "recomposed" "$out3"
grep -qF 'DomainMiddleware resolves tenant from the X-Product-Id header' "$TD/proj2/.claude/commands/thing.md" \
  && ok "the owner's line survived the lie byte-for-byte" || bad "owner line survived" "$(cat "$TD/proj2/.claude/commands/thing.md")"
grep -qF 'src/services/tenant.resolver.ts' "$TD/proj2/.claude/commands/thing.md" \
  && ok "the resolving project path survived the lie" || bad "project path survived"
grep -qF '<!-- project-specific:start -->' "$TD/proj2/.claude/commands/thing.md" \
  && ok "the anchor block survived the lie" || bad "anchor survived"

# ── 5a2. no safe recomposition exists → refuse, defer, exit 3, file untouched ────────────
# Same lie, but the project line sits INSIDE a section the pack owns, so ADJUST cannot keep
# it either. There is no safe composition, and the only correct answer is to write nothing.
say ""
say "fixture: when no safe recomposition exists the run refuses and exits 3"
rm -rf "$TD/proj2b"; cp -R "$TD/proj.orig" "$TD/proj2b"
cp "$TD/proj/.claude/_study-existing-report.md" "$TD/proj2b/.claude/_study-existing-report.md"
python3 - "$TD/proj2b/.claude/commands/thing.md" <<'MOVE'
import sys
p = sys.argv[1]
t = open(p, encoding="utf-8").read()
# move the project knowledge OUT of its own section and INTO the pack's `## Steps`
t = t.replace("## Our tenant rules\n\n", "")
t = t.replace("1. Do the generic first step.\n",
              "1. Do the generic first step, honouring src/services/tenant.resolver.ts.\n")
open(p, "w", encoding="utf-8").write(t)
MOVE
cp "$TD/proj2b/.claude/commands/thing.md" "$TD/proj2b.before"
python3 - "$ENGINE" "$TD/packs" "$TD/proj2b" > "$TD/out3b.txt" 2>&1 <<'DRIVER'
import importlib.util, sys
engine, packs, proj = sys.argv[1], sys.argv[2], sys.argv[3]
spec = importlib.util.spec_from_file_location("md", engine)
md = importlib.util.module_from_spec(spec); spec.loader.exec_module(md)
real = md.build_corpus
def lying_corpus(packs_root, **kw):
    c = real(packs_root, use_git=False, quiet=True)
    with open(proj + "/.claude/commands/thing.md", encoding="utf-8") as f:
        for ln in f:
            c.hashes.add(md.lhash(ln.rstrip("\n")))
    return c
md.build_corpus = lying_corpus
sys.exit(md.main([proj, "--packs-root=" + packs, "--apply", "--no-git"]))
DRIVER
rc3b=$?; out3b=$(cat "$TD/out3b.txt")
grep -qi 'INVARIANT FAILED before write' <<<"$out3b" \
  && ok "the pre-write check refused with no fallback available" || bad "no-fallback refusal" "$out3b"
grep -qE 'Refused or rolled back: +1' <<<"$out3b" \
  && ok "the run counts the refusal" || bad "refusal counted" "$(printf '%s' "$out3b" | grep -i refused)"
[ "$rc3b" -eq 3 ] && ok "the run exits 3 — a refusal is never reported as success" || bad "exit 3 on refusal" "rc=$rc3b"
cmp -s "$TD/proj2b.before" "$TD/proj2b/.claude/commands/thing.md" \
  && ok "the file on disk was never touched" \
  || bad "file untouched" "$(diff "$TD/proj2b.before" "$TD/proj2b/.claude/commands/thing.md" | head -8)"
grep -q 'DEFER' <<<"$out3b" && ok "the row was downgraded to DEFER" || bad "downgraded to DEFER"

# ── 5b. post-write rollback, with the pre-write check ALSO fooled ─────────────────────────
say ""
say "fixture: the post-write read-back rolls a bad write back"
rm -rf "$TD/proj5"; cp -R "$TD/proj.orig" "$TD/proj5"
cp "$TD/proj/.claude/_study-existing-report.md" "$TD/proj5/.claude/_study-existing-report.md"

python3 - "$ENGINE" "$TD/packs" "$TD/proj5" > "$TD/out5.txt" 2>&1 <<'DRIVER'
import importlib.util, sys
engine, packs, proj = sys.argv[1], sys.argv[2], sys.argv[3]
spec = importlib.util.spec_from_file_location("md", engine)
md = importlib.util.module_from_spec(spec); spec.loader.exec_module(md)

real = md.build_corpus
def lying_corpus(packs_root, **kw):
    c = real(packs_root, use_git=False, quiet=True)
    with open(proj + "/.claude/commands/thing.md", encoding="utf-8") as f:
        for ln in f:
            c.hashes.add(md.lhash(ln.rstrip("\n")))
    return c
md.build_corpus = lying_corpus

real_verify = md.verify_invariant
state = {"n": 0}
def fooled_verify(*a, **kw):
    state["n"] += 1
    if state["n"] == 1:
        return True, []            # the pre-write check is fooled; the bytes reach disk
    return real_verify(*a, **kw)   # the post-write read-back is not
md.verify_invariant = fooled_verify
sys.exit(md.main([proj, "--packs-root=" + packs, "--apply", "--no-git"]))
DRIVER
rc5=$?; out5=$(cat "$TD/out5.txt")

grep -q 'ROLLED BACK' <<<"$out5" \
  && ok "the post-write read-back caught the loss" || bad "post-write read-back" "$out5"
grep -qE 'Refused or rolled back: +1' <<<"$out5" \
  && ok "the run counts the rollback" || bad "rollback counted" "$(printf '%s' "$out5" | grep -i refused)"
[ "$rc5" -eq 3 ] && ok "the run exits 3 after a rollback" || bad "exit 3 on rollback" "rc=$rc5"
cmp -s "$TD/proj.orig/.claude/commands/thing.md" "$TD/proj5/.claude/commands/thing.md" \
  && ok "the file was restored byte-for-byte from its backup" \
  || bad "restored byte-for-byte" "$(diff "$TD/proj.orig/.claude/commands/thing.md" "$TD/proj5/.claude/commands/thing.md" | head -8)"
ls "$TD/proj5"/.claude/backups/merge-decide-*/.claude/commands/thing.md >/dev/null 2>&1 \
  && ok "the backup that made the rollback possible is on disk" || bad "backup exists"

# ── 6. --conservative restores the old behaviour ─────────────────────────────────────────
say ""
say "fixture: --conservative writes nothing"
rm -rf "$TD/proj3"; cp -R "$TD/proj.orig" "$TD/proj3"
cp "$TD/proj/.claude/_study-existing-report.md" "$TD/proj3/.claude/_study-existing-report.md"
out4=$(python3 "$ENGINE" "$TD/proj3" --packs-root="$TD/packs" --base-root="$TD/base" --apply --no-git --conservative 2>&1)
cmp -s "$TD/proj.orig/.claude/commands/thing.md" "$TD/proj3/.claude/commands/thing.md" \
  && ok "--conservative left the file untouched" || bad "--conservative is read-only on artifacts"
grep -q 'DEFER' <<<"$out4" && ok "--conservative reports the row as DEFER" || bad "--conservative defers"

# ── 7. dry-run writes nothing at all ─────────────────────────────────────────────────────
say ""
say "fixture: --dry-run writes nothing"
rm -rf "$TD/proj4"; cp -R "$TD/proj.orig" "$TD/proj4"
cp "$TD/proj/.claude/_study-existing-report.md" "$TD/proj4/.claude/_study-existing-report.md"
b4=$(find "$TD/proj4" -type f | sort | xargs cksum 2>/dev/null | shasum)
python3 "$ENGINE" "$TD/proj4" --packs-root="$TD/packs" --no-git --quiet >/dev/null 2>&1
a4=$(find "$TD/proj4" -type f | sort | xargs cksum 2>/dev/null | shasum)
[ "$b4" = "$a4" ] && ok "dry run left every byte of the target alone" || bad "dry run is read-only"

# ── 8. a degraded corpus is announced, never silent ──────────────────────────────────────
python3 "$ENGINE" "$TD/proj4" --packs-root="$TD/packs" --no-git 2>&1 | grep -q 'DEGRADED' \
  && ok "a corpus-less run announces that it is degraded" || bad "degraded run announces itself"

# ── 9. the two deploy rewrites match apply-study-decisions.sh ────────────────────────────
# Contract, ratcheted by lint-setup-contracts.sh Rule 7. A writer of pack content that skips
# the rewrite leaves a link that resolves under templates/packs/ and nowhere else, and the
# file it just wrote re-flags as MERGE on the next run forever.
mkdir -p "$PK/commands"
printf -- '---\nname: linky\n---\n\n# Linky\n\nSee [x](../../../snippets/x.md) and [y](../../../governance/y.md).\n' > "$PK/commands/linky.md"
mkdir -p "$TD/proj6/.claude/commands"
printf -- '---\nname: linky\n---\n\n# Linky\n' > "$TD/proj6/.claude/commands/linky.md"
cat > "$TD/proj6/.claude/_study-existing-report.md" <<'RPT2'
## fixture

### commands
  - `linky.md` — target 5 / pack 7 lines → **MERGE**
RPT2
python3 "$ENGINE" "$TD/proj6" --packs-root="$TD/packs" --base-root="$TD/base" --apply --no-git --quiet >/dev/null 2>&1
if grep -q '\.\./templates/snippets/x\.md' "$TD/proj6/.claude/commands/linky.md" \
   && grep -q '\.\./templates/governance/y\.md' "$TD/proj6/.claude/commands/linky.md" \
   && ! grep -q '\.\./\.\./\.\./' "$TD/proj6/.claude/commands/linky.md"; then
  ok "snippet + governance links rewritten to the deployed shape"
else
  bad "deploy link rewrite" "$(cat "$TD/proj6/.claude/commands/linky.md")"
fi

# ── 9b. SKILLS — one `../` deeper, rewritten at the depth of the shape installed ──────────
# A pack skill links `](../../../../snippets/…)`. The rewrite above matched three `../` and ran
# for commands and agents only, so every skill the engine wrote kept a link that resolves above
# the repo root. The proof is not "the string changed" but "the link RESOLVES": each fixture
# target carries the deployed snippets, and every relative link in the written file must land
# on one of them — for the folder shape and for the legacy flat shape.
#
# unresolved_links <file>: every relative `](…)` target in <file> that is not on disk.
unresolved_links() {
  local f="$1" d l
  d=$(dirname "$f")
  { grep -oE '\]\([^)#[:space:]]+' "$f" 2>/dev/null || true; } | sed 's/^](//' | sort -u | while IFS= read -r l; do
    case "$l" in http*|mailto:*|/*|"~"*) continue ;; esac
    [ -e "$d/$l" ] || printf '%s ' "$l"
  done
}
seed_deployed_templates() {   # $1 = project root
  mkdir -p "$1/.claude/templates/snippets/precedents" "$1/.claude/templates/governance"
  printf 'x\n' > "$1/.claude/templates/snippets/x.md"
  printf 'data\n' > "$1/.claude/templates/snippets/precedents/data.md"
  printf 'y\n' > "$1/.claude/templates/governance/y.md"
}
mkdir -p "$PK/skills/linkskill" "$PK/agents"
cat > "$PK/skills/linkskill/SKILL.md" <<'SK'
---
name: linkskill
description: Fixture skill.
---

# Linkskill

See [x](../../../../snippets/x.md), [p](../../../../snippets/precedents/data.md) and [y](../../../../governance/y.md).

Canonical orchestration: [`commands/refactor.md`](../../../../../commands/refactor.md).
SK
printf -- '---\nname: linkagent\ndescription: Fixture agent.\n---\n\n# Linkagent\n\nSee [x](../../../snippets/x.md) and [p](../../../snippets/precedents/data.md).\n' > "$PK/agents/linkagent.md"
for shape in folder flat; do
  P="$TD/proj9-$shape"
  if [ "$shape" = folder ]; then SKF="$P/.claude/skills/linkskill/SKILL.md"; else SKF="$P/.claude/skills/linkskill.md"; fi
  mkdir -p "$(dirname "$SKF")" "$P/.claude/agents"
  seed_deployed_templates "$P"
  printf -- '---\nname: linkskill\ndescription: Fixture skill.\n---\n\n# Linkskill\n' > "$SKF"
  printf -- '---\nname: linkagent\ndescription: Fixture agent.\n---\n\n# Linkagent\n' > "$P/.claude/agents/linkagent.md"
  cat > "$P/.claude/_study-existing-report.md" <<'RPT9'
## fixture

### skills
  - `linkskill/SKILL.md` — target 5 / pack 10 lines → **MERGE**

### agents
  - `linkagent.md` — target 5 / pack 7 lines → **MERGE**
RPT9
  python3 "$ENGINE" "$P" --packs-root="$TD/packs" --base-root="$TD/base" --apply --no-git --quiet >/dev/null 2>&1
  [ -f "$P/.claude/skills/linkskill/SKILL.md" ] && [ -f "$P/.claude/skills/linkskill.md" ] \
    && bad "9b ($shape) the engine wrote a SECOND shape of the skill"
  if grep -q 'snippets/x\.md' "$SKF" && grep -q 'precedents/data\.md' "$SKF" && grep -q 'governance/y\.md' "$SKF"; then
    ul=$(unresolved_links "$SKF")
    [ -z "$ul" ] && ok "9b ($shape shape) every snippet/governance link the engine wrote into the skill resolves — subdirectory included" \
                 || bad "9b ($shape shape) skill links resolve" "unresolved: $ul | $(grep -o '\](.*)' "$SKF" | tr '\n' ' ')"
  else
    bad "9b ($shape shape) the engine wrote the skill's links" "$(cat "$SKF")"
  fi
  grep -qF '](~/.claude/commands/refactor.md)' "$SKF" \
    && ok "9b ($shape shape) the skill-depth link to Refract's own command points where it lives" \
    || bad "9b ($shape shape) framework-command link" "$(grep -n 'refactor' "$SKF")"
  # Commands and agents keep exactly the rewrite they had: ONE `../`, never the skill depth.
  if grep -qF '](../templates/snippets/x.md)' "$P/.claude/agents/linkagent.md" \
     && grep -qF '](../templates/snippets/precedents/data.md)' "$P/.claude/agents/linkagent.md" \
     && [ -z "$(unresolved_links "$P/.claude/agents/linkagent.md")" ]; then
    ok "9b ($shape) an agent is rewritten exactly as before, and resolves"
  else
    bad "9b ($shape) agent rewrite unchanged" "$(cat "$P/.claude/agents/linkagent.md")"
  fi
  # And the next run is a no-op: the file it wrote is the deployed shape it compares against.
  cp "$SKF" "$TD/skf.before"
  python3 "$ENGINE" "$P" --packs-root="$TD/packs" --base-root="$TD/base" --apply --no-git --quiet >/dev/null 2>&1
  cmp -s "$SKF" "$TD/skf.before" && ok "9b ($shape shape) a second run leaves the skill byte-identical" \
                                 || bad "9b ($shape shape) second run churned the skill" "$(diff "$TD/skf.before" "$SKF" | head -6)"
done

# ── 9c. the ratchet that keeps 9b true fires when a writer or comparer drops the rewrite ──
# lint-setup-contracts.sh Rule 7 used to pass both writers on the string 'templates/snippets/'
# alone — which each carried, for commands — while neither rewrote a single skill. Prove the
# extended rule fires on each way of losing it, against copies, never the real scripts.
LINT="$REPO_ROOT/scripts/lint-setup-contracts.sh"
if [ -f "$LINT" ]; then
  R7="$TD/r7"; rm -rf "$R7"; mkdir -p "$R7/scripts"
  for f in apply-study-decisions.sh merge-decide.py study-existing.sh pack-coverage-scan.sh; do
    cp "$REPO_ROOT/scripts/$f" "$R7/scripts/" 2>/dev/null
  done
  r7_clean=$(bash "$LINT" --repo-root="$R7" 2>&1 | grep 'R7-deploy-rewrite-parity' || true)
  [ -z "$r7_clean" ] && ok "9c Rule 7 passes the four scripts as they are" \
                     || bad "9c Rule 7 passes the four scripts as they are" "$(printf '%s' "$r7_clean" | head -2 | tr '\n' ' ')"
  perl -i -pe 's/_DEPLOY_SKILL_SNIP\.sub/_GONE.sub/' "$R7/scripts/merge-decide.py"
  # the REPLACE arm's call only — the ADD arm keeps its own, so this is "one site", not "none"
  perl -i -pe 'if (/^\s*rewrite_deployed_skill_links "\$tgt"\s*$/) { $n++; s/rewrite_deployed_skill_links "\$tgt"/: dropped/ if $n == 2 }' "$R7/scripts/apply-study-decisions.sh"
  perl -i -ne 'print unless /\{4\}\(snippets\|governance\)/' "$R7/scripts/study-existing.sh"
  r7_out=$(bash "$LINT" --repo-root="$R7" 2>&1 | grep 'R7-deploy-rewrite-parity' || true)
  for w in merge-decide.py apply-study-decisions.sh study-existing.sh; do
    grep -qF "scripts/$w" <<<"$r7_out" \
      && ok "9c Rule 7 fires when scripts/$w loses the skill rewrite" \
      || bad "9c Rule 7 fires when scripts/$w loses the skill rewrite" "$(printf '%s' "$r7_out" | head -3 | tr '\n' ' ')"
  done
fi

# ── 10. an UNWRITABLE target is refused, recorded, and reported red ──────────────────────
# HISTORY: `chmod 444` on one target raised an uncaught PermissionError, apply-study-decisions.sh
# printed its summary and exited 0, and the tree was left partially rewritten with NO
# _merge-decisions.md and no ledger stamp. A green run over a half-applied merge is the one
# outcome nobody investigates.
say ""
say "fixture: an unwritable target is refused, not crashed through"
rm -rf "$TD/proj7"; cp -R "$TD/proj.orig" "$TD/proj7"
cp "$TD/proj/.claude/_study-existing-report.md" "$TD/proj7/.claude/_study-existing-report.md"
chmod 444 "$TD/proj7/.claude/commands/thing.md"
out7=$(python3 "$ENGINE" "$TD/proj7" --packs-root="$TD/packs" --base-root="$TD/base" --apply --no-git 2>&1); rc7=$?
chmod 644 "$TD/proj7/.claude/commands/thing.md"
[ "$rc7" -eq 3 ] && ok "an unwritable target exits 3, never 0" || bad "exit 3 on unwritable target" "rc=$rc7"
grep -q 'WRITE REFUSED' <<<"$out7" \
  && ok "the refusal is named on stdout" || bad "refusal named" "$out7"
grep -qi 'Traceback' <<<"$out7" \
  && bad "engine traced back instead of refusing" "$out7" || ok "no traceback — the write is a refusable operation"
[ -f "$TD/proj7/.claude/_merge-decisions.md" ] \
  && ok "the durable record was written anyway" || bad "record written on a refused run"
grep -q 'WRITE REFUSED' "$TD/proj7/.claude/_merge-decisions.md" \
  && ok "the record names the refused row" || bad "record names the refused row"
cmp -s "$TD/proj.orig/.claude/commands/thing.md" "$TD/proj7/.claude/commands/thing.md" \
  && ok "the unwritable file is byte-identical to what it was" || bad "unwritable file untouched"

# ── 11. a mid-run crash still leaves a record and reports red ────────────────────────────
say ""
say "fixture: a crash mid-run still produces the durable record"
rm -rf "$TD/proj8"; cp -R "$TD/proj.orig" "$TD/proj8"
cp "$TD/proj/.claude/_study-existing-report.md" "$TD/proj8/.claude/_study-existing-report.md"
python3 - "$ENGINE" "$TD/packs" "$TD/proj8" > "$TD/out8.txt" 2>&1 <<'DRIVER'
import importlib.util, sys
engine, packs, proj = sys.argv[1], sys.argv[2], sys.argv[3]
spec = importlib.util.spec_from_file_location("md", engine)
md = importlib.util.module_from_spec(spec); spec.loader.exec_module(md)
real = md.compose_adjust
def boom(*a, **kw):
    raise RuntimeError("simulated mid-run engine crash")
md.compose_adjust = boom
md.compose_override = boom
md.merge3 = boom
import os
sys.exit(md.main([proj, "--packs-root=" + packs, "--base-root=" + os.path.join(os.path.dirname(packs), "base"),
                  "--apply", "--no-git"]))
DRIVER
rc8=$?
[ "$rc8" -eq 3 ] && ok "a mid-run crash exits 3" || bad "exit 3 on crash" "rc=$rc8 $(tail -4 "$TD/out8.txt")"
grep -q 'RUN ABORTED' "$TD/out8.txt" && ok "the abort is announced on stdout" || bad "abort announced"
[ -f "$TD/proj8/.claude/_merge-decisions.md" ] \
  && ok "the record exists after a crash" || bad "record after crash"
grep -q 'THIS RUN ABORTED' "$TD/proj8/.claude/_merge-decisions.md" \
  && ok "the record says it is incomplete" || bad "record says incomplete"

# ── 12. the ADJUST fallback ladder ───────────────────────────────────────────────────────
# A refused OVERRIDE is recomposed as ADJUST and re-verified from scratch before the row is
# handed to a human. The invariant is never relaxed to make this work.
say ""
say "fixture: a refused OVERRIDE is recomposed as ADJUST rather than deferred"
rm -rf "$TD/proj9"; mkdir -p "$TD/proj9/.claude/commands" "$TD/proj9/ai/patterns"
printf 'broker topology\n' > "$TD/proj9/ai/patterns/event-bus.md"
printf -- '---\nname: thing\n---\n\n# Thing\n\npreamble the framework wrote.\n\n## Steps\n\n1. generic first.\n2. generic second.\n' > "$PK/commands/thing2.md"
printf -- '---\nname: thing\n---\n\n# Thing\n\npreamble the framework wrote.\n\n## Steps\n\n1. generic first.\n\n## Related\n\nSee ai/patterns/event-bus.md for the broker topology.\n' > "$TD/proj9/.claude/commands/thing2.md"
cat > "$TD/proj9/.claude/_study-existing-report.md" <<'RPT9'
## fixture

### commands
  - `thing2.md` — target 13 / pack 12 lines → **MERGE**
RPT9
python3 - "$ENGINE" "$TD/packs" "$TD/proj9" > "$TD/out9.txt" 2>&1 <<'DRIVER'
import importlib.util, sys
engine, packs, proj = sys.argv[1], sys.argv[2], sys.argv[3]
spec = importlib.util.spec_from_file_location("md", engine)
md = importlib.util.module_from_spec(spec); spec.loader.exec_module(md)
real = md.build_corpus
def lying_corpus(packs_root, **kw):
    # Prove EVERY line of the target — so the classifier reaches OVERRIDE and only the
    # TOKEN leg stands between the pack body and the project's own citation.
    c = real(packs_root, use_git=False, quiet=True)
    for ln in open(proj + "/.claude/commands/thing2.md", encoding="utf-8"):
        c.hashes.add(md.lhash(ln.rstrip("\n")))
    return c
md.build_corpus = lying_corpus
sys.exit(md.main([proj, "--packs-root=" + packs, "--apply", "--no-git"]))
DRIVER
rc9=$?
grep -q 'REFUSED by the invariant' "$TD/out9.txt" \
  && ok "OVERRIDE was refused on the project citation" || bad "fallback: OVERRIDE refused" "$(cat "$TD/out9.txt")"
grep -q '^\* ADJUST' "$TD/out9.txt" \
  && ok "the row was recomposed as ADJUST, not deferred" || bad "fallback: recomposed" "$(cat "$TD/out9.txt")"
grep -qF 'ai/patterns/event-bus.md' "$TD/proj9/.claude/commands/thing2.md" \
  && ok "the project citation survived" || bad "fallback: citation survived"
grep -qF 'generic second.' "$TD/proj9/.claude/commands/thing2.md" \
  && ok "the pack depth still arrived" || bad "fallback: pack depth"
[ "$rc9" -eq 0 ] && ok "the fallback closes the row (exit 0)" || bad "fallback exit 0" "rc=$rc9"

# ── 13. M41 collisions are decided by CONTENT and are order-independent ──────────────────
say ""
say "fixture: a cross-pack collision picks the pack the installed file matches"
rm -rf "$TD/proj10"; mkdir -p "$TD/proj10/.claude/commands" "$TD/packs/alpha/commands" "$TD/packs/zeta/commands"
printf -- '---\nname: dup\ndescription: ALPHA variant.\n---\n\n# Dup\n\nalpha body line one.\nalpha body line two.\n' > "$TD/packs/alpha/commands/dup.md"
printf -- '---\nname: dup\ndescription: ZETA variant.\n---\n\n# Dup\n\nzeta body line one.\nzeta body line two.\n' > "$TD/packs/zeta/commands/dup.md"
# The installed file is ZETA's, one line behind.
printf -- '---\nname: dup\ndescription: ZETA variant.\n---\n\n# Dup\n\nzeta body line one.\n' > "$TD/proj10/.claude/commands/dup.md"
cat > "$TD/proj10/.claude/_study-existing-report.md" <<'RPT10'
## alpha

### commands
  - `dup.md` — target 7 / pack 9 lines → **MERGE**

## zeta

### commands
  - `dup.md` — target 7 / pack 9 lines → **MERGE**
RPT10
# alpha is listed FIRST — first-come would hand it the file.
out10=$(python3 "$ENGINE" "$TD/proj10" --packs-root="$TD/packs" --no-git --json="$TD/c1.json" 2>&1)
w1=$(python3 -c "import json,sys;print([r['key'] for r in json.load(open(sys.argv[1])) if r['verb']!='SKIP'][0])" "$TD/c1.json")
# reversed report — zeta first
cat > "$TD/reversed-report.md" <<'RPT11'
## zeta

### commands
  - `dup.md` — target 7 / pack 9 lines → **MERGE**

## alpha

### commands
  - `dup.md` — target 7 / pack 9 lines → **MERGE**
RPT11
python3 "$ENGINE" "$TD/proj10" --packs-root="$TD/packs" --no-git --quiet --report="$TD/reversed-report.md" --json="$TD/c2.json" >/dev/null 2>&1
w2=$(python3 -c "import json,sys;print([r['key'] for r in json.load(open(sys.argv[1])) if r['verb']!='SKIP'][0])" "$TD/c2.json")
[ "$w1" = "zeta/commands/dup.md" ] \
  && ok "the winner is the pack the installed file matches, not the first listed" || bad "collision winner" "got $w1"
[ "$w1" = "$w2" ] \
  && ok "reversing the report does not change the winner" || bad "collision order-independence" "$w1 vs $w2"
grep -q 'CROSS-PACK NAME COLLISION' <<<"$out10" \
  && ok "the SKIP is NAMED on stdout, not just counted" || bad "collision SKIP named" "$out10"
python3 "$ENGINE" "$TD/proj10" --packs-root="$TD/packs" --no-git --quiet --apply >/dev/null 2>&1
grep -q 'CROSS-PACK NAME COLLISION' "$TD/proj10/.claude/_merge-decisions.md" \
  && ok "the SKIP is in the durable record" || bad "collision SKIP recorded"
grep -q '`alpha/commands/dup.md` → KEEP-OURS (.*pack@[0-9a-f]\{8\}) — cross-pack name collision: `zeta/commands/dup.md` owns' "$TD/proj10/.claude/_refresh-decisions.md" \
  && ok "the losing pack's row is settled in the ledger, so a later run cannot write it over the winner" \
  || bad "collision ledger row" "$(cat "$TD/proj10/.claude/_refresh-decisions.md" 2>/dev/null)"

# ── 13c. the owner need not be a row this run ────────────────────────────────────────────
# MEASURED on a real repo: backend + frontend `add-feature.md` both MERGE in run 1 → backend won,
# frontend SKIPped; run 2 had the frontend row ALONE, one row meant "no collision", and the
# frontend body overrode 361 lines of the installed backend command.
say ""
say "fixture: a lone row from another pack does not overwrite the installed variant"
rm -rf "$TD/proj10c"; mkdir -p "$TD/proj10c/.claude/commands"
printf -- '---\nname: dup\ndescription: ZETA variant.\n---\n\n# Dup\n\nzeta body line one.\n' > "$TD/proj10c/.claude/commands/dup.md"
cp "$TD/proj10c/.claude/commands/dup.md" "$TD/dup-before.md"
cat > "$TD/proj10c/.claude/_study-existing-report.md" <<'RPT10C'
## alpha

### commands
  - `dup.md` — target 7 / pack 9 lines → **MERGE**
RPT10C
out10c=$(python3 "$ENGINE" "$TD/proj10c" --packs-root="$TD/packs" --no-git --apply 2>&1)
cmp -s "$TD/dup-before.md" "$TD/proj10c/.claude/commands/dup.md" \
  && ok "the installed zeta variant is untouched" || bad "lone foreign row overwrote the variant" "$(head -4 "$TD/proj10c/.claude/commands/dup.md" | tr '\n' ' ')"
grep -q 'CROSS-PACK NAME COLLISION' <<<"$out10c" \
  && ok "the lone foreign row is SKIPped as a collision" || bad "lone foreign row SKIP" "$(printf '%s' "$out10c" | head -6)"

# ── 13b. M36 — study-existing.sh's own alarm changes the composition ────────────────────
# The alarm is `(project-knowledge protected: … replacing it destroys knowledge no pack can
# regenerate)`. It used to be parsed into rows[]['rest'] and never read. It is read now: when
# the row would OVERRIDE and the target has a section the pack does not own, the engine
# composes ADJUST instead, which keeps that section byte-for-byte. On the two live repos the
# three M36 rows that reach OVERRIDE have NO target-only section, so the branch correctly
# declines there — which is exactly why it needs a fixture.
say ""
say "fixture: an M36 alarm downgrades OVERRIDE to ADJUST when there is something to keep"
rm -rf "$TD/proj12"; mkdir -p "$TD/proj12/.claude/commands"
printf -- '---\nname: m36\n---\n\n# M36\n\npack preamble.\n\n## Steps\n\n1. generic first.\n2. generic second.\n' > "$PK/commands/m36.md"
printf -- '---\nname: m36\n---\n\n# M36\n\npack preamble.\n\n## Steps\n\n1. generic first.\n\n## House rules\n\nkeep this paragraph.\n' > "$TD/proj12/.claude/commands/m36.md"
cat > "$TD/proj12/.claude/_study-existing-report.md" <<'RPT12'
## fixture

### commands
  - `m36.md` — target 13 / pack 12 lines → (project-knowledge protected: 1 project path(s) absent from pack — merge pack depth INTO this file; replacing it destroys knowledge no pack can regenerate) **MERGE**
RPT12
python3 - "$ENGINE" "$TD/packs" "$TD/proj12" > "$TD/out12.txt" 2>&1 <<'DRIVER'
import importlib.util, sys
engine, packs, proj = sys.argv[1], sys.argv[2], sys.argv[3]
spec = importlib.util.spec_from_file_location("md", engine)
md = importlib.util.module_from_spec(spec); spec.loader.exec_module(md)
real = md.build_corpus
def lying_corpus(packs_root, **kw):
    c = real(packs_root, use_git=False, quiet=True)
    for ln in open(proj + "/.claude/commands/m36.md", encoding="utf-8"):
        c.hashes.add(md.lhash(ln.rstrip("\n")))
    return c
md.build_corpus = lying_corpus
sys.exit(md.main([proj, "--packs-root=" + packs, "--apply", "--no-git"]))
DRIVER
grep -q 'M36: study-existing.sh flagged this file' "$TD/out12.txt" \
  && ok "the M36 alarm is reported, not swallowed" || bad "M36 reported" "$(cat "$TD/out12.txt")"
grep -q 'honoured by composing ADJUST' "$TD/out12.txt" \
  && ok "the M36 alarm changed the verb to ADJUST" || bad "M36 changed the verb" "$(cat "$TD/out12.txt")"
grep -qF 'keep this paragraph.' "$TD/proj12/.claude/commands/m36.md" \
  && ok "the section the pack does not own was kept" || bad "M36 kept the section"
grep -qF 'generic second.' "$TD/proj12/.claude/commands/m36.md" \
  && ok "the pack depth still arrived" || bad "M36 pack depth"

# ── 14. the ledger is backed up before it is rewritten ───────────────────────────────────
say ""
say "fixture: the decisions ledger is backed up before the run rewrites it"
rm -rf "$TD/proj11"; cp -R "$TD/proj.orig" "$TD/proj11"
cp "$TD/proj/.claude/_study-existing-report.md" "$TD/proj11/.claude/_study-existing-report.md"
printf '# Refresh decisions ledger (M35)\n\n---\n\n- `fixture/commands/thing.md` → KEEP-OURS (2026-01-01) — hand-written rationale the owner typed\n' \
  > "$TD/proj11/.claude/_refresh-decisions.md"
cp "$TD/proj11/.claude/_refresh-decisions.md" "$TD/ledger.before"
python3 "$ENGINE" "$TD/proj11" --packs-root="$TD/packs" --base-root="$TD/base" --apply --no-git --quiet >/dev/null 2>&1
lb=$(ls "$TD/proj11"/.claude/backups/merge-decide-*/.claude/_refresh-decisions.md 2>/dev/null | head -1)
[ -n "$lb" ] && ok "the ledger is backed up at its OWN relative path (so cp -R restores it)" || bad "ledger backed up"
[ -n "$lb" ] && cmp -s "$TD/ledger.before" "$lb" \
  && ok "the ledger backup is byte-identical to the pre-run ledger" || bad "ledger backup byte-identical"
grep -q 'hand-written rationale the owner typed' "$TD/proj11/.claude/_refresh-decisions.md" \
  && ok "the prior hand-written rationale is carried into the new line" || bad "rationale carried forward"

# ── 15. apply-study-decisions.sh — the wrapper's exit contract ───────────────────────────
# EXIT 4 MEANS NOTHING WAS WRITTEN. It used to mean "89 files were written and then a
# pre-existing skill-shape twin failed the run", which a phase runner reads as "nothing
# happened" and a `set -e` caller turns into an aborted pipeline over an already-rewritten
# repo. And a twin that blocks NO row this run would write is a warning, not a failure.
#
# The wrapper has no --packs-root, so these fixtures name REAL pack artifacts.
WRAP="$REPO_ROOT/scripts/apply-study-decisions.sh"
TWIN_SRC="$REPO_ROOT/templates/packs/code-quality/skills/change-brief/SKILL.md"
ADD_SRC="$REPO_ROOT/templates/packs/code-quality/commands/simplify.md"
if [ -f "$WRAP" ] && [ -f "$TWIN_SRC" ] && [ -f "$ADD_SRC" ]; then
  say ""
  say "fixture: apply-study-decisions.sh exit 4 means NOTHING was written"
  rm -rf "$TD/w1"; mkdir -p "$TD/w1/.claude/skills/change-brief" "$TD/w1/.claude/commands"
  printf -- '---\nname: change-brief\n---\n\ninstalled folder twin\n' > "$TD/w1/.claude/skills/change-brief/SKILL.md"
  printf -- '---\nname: change-brief\n---\n\ninstalled flat twin\n'   > "$TD/w1/.claude/skills/change-brief.md"
  cat > "$TD/w1/.claude/_study-existing-report.md" <<'RPTW'
## code-quality

### skills
  - `change-brief/SKILL.md` — target MISSING / pack 5 lines → **ADD**

### commands
  - `simplify.md` — target MISSING / pack 5 lines → **ADD**
RPTW
  outw=$(bash "$WRAP" "$TD/w1" --apply 2>&1); rcw=$?
  [ "$rcw" -eq 4 ] && ok "a twin that blocks a write exits 4" || bad "wrapper exit 4" "rc=$rcw: $outw"
  grep -q 'NOTHING HAS BEEN WRITTEN' <<<"$outw" \
    && ok "the halt says nothing was written" || bad "halt message" "$outw"
  [ ! -f "$TD/w1/.claude/commands/simplify.md" ] \
    && ok "and nothing WAS written — the unrelated ADD did not land" || bad "exit 4 wrote files anyway"

  say ""
  say "fixture: a twin that blocks no write is a WARN, and the run still succeeds"
  rm -rf "$TD/w2"; mkdir -p "$TD/w2/.claude/skills/change-brief" "$TD/w2/.claude/commands"
  printf -- '---\nname: change-brief\n---\n\ninstalled folder twin\n' > "$TD/w2/.claude/skills/change-brief/SKILL.md"
  printf -- '---\nname: change-brief\n---\n\ninstalled flat twin\n'   > "$TD/w2/.claude/skills/change-brief.md"
  cat > "$TD/w2/.claude/_study-existing-report.md" <<'RPTW2'
## code-quality

### skills
  - `change-brief/SKILL.md` — target 5 / pack 5 lines → **KEEP-OURS-DEEP**

### commands
  - `simplify.md` — target MISSING / pack 5 lines → **ADD**
RPTW2
  outw2=$(bash "$WRAP" "$TD/w2" --apply 2>&1); rcw2=$?
  [ "$rcw2" -eq 0 ] && ok "an idle twin does not fail the run" || bad "idle twin exit 0" "rc=$rcw2: $outw2"
  grep -q 'installed in BOTH shapes' <<<"$outw2" \
    && ok "the idle twin is still reported as a WARN" || bad "idle twin warned" "$outw2"
  [ -f "$TD/w2/.claude/commands/simplify.md" ] \
    && ok "the unrelated ADD landed" || bad "unrelated ADD landed" "$outw2"
  grep -q 'ADD .*→ \.claude/commands/simplify\.md' <<<"$outw2" \
    && ok "the ADD names its real destination, not basename(dir)/basename(file)" \
    || bad "ADD destination display" "$(printf '%s' "$outw2" | grep 'ADD ')"

  say ""
  say "fixture: a folder-form skill ADD prints its OWN destination, not skills/SKILL.md"
  rm -rf "$TD/w3"; mkdir -p "$TD/w3/.claude/skills" "$TD/w3/.claude/commands"
  cat > "$TD/w3/.claude/_study-existing-report.md" <<'RPTW3'
## code-quality

### skills
  - `change-brief/SKILL.md` — target MISSING / pack 5 lines → **ADD**
  - `dead-code-scan/SKILL.md` — target MISSING / pack 5 lines → **ADD**
  - `smoke-verify/SKILL.md` — target MISSING / pack 5 lines → **ADD**
RPTW3
  outw3=$(bash "$WRAP" "$TD/w3" 2>&1)
  n_rows=$(printf '%s' "$outw3" | grep -c 'would-ADD' || true)
  n_dest=$(printf '%s' "$outw3" | grep 'would-ADD' | sed 's/.*→ //' | sort -u | grep -c . || true)
  [ "$n_rows" = "3" ] && [ "$n_dest" = "3" ] \
    && ok "3 folder-form skill ADDs print 3 DISTINCT destinations" \
    || bad "ADD display collapses destinations" "$n_rows rows, $n_dest distinct: $(printf '%s' "$outw3" | grep 'would-ADD')"
else
  bad "SKIPPED — : apply-study-decisions.sh or its fixture pack sources not found (a renamed pack path silently drops these assertions; fix the path or delete the section)"
fi

# ── 15b. apply-study-decisions.sh — a deployed SKILL's snippet links resolve ─────────────
# Both copy sites (ADD and REPLACE) and both shapes, against REAL pack skills (the wrapper has
# no --packs-root), in a target whose `.claude/templates/` is what apply-baseline-sync.sh
# deploys. Then the two comparers must agree the written file IS the pack — study-existing.sh
# says IDENTICAL-NO-OP and pack-coverage-scan.sh says CURRENT — or every rewritten skill
# re-flags as drift on the next refresh. Then --migrate-skill-shape moves the flat one a level
# down, and its links must move with it.
#
# The skill is chosen, not named: prefer one linking a snippet SUBDIRECTORY, else any skill
# with a four-level link. A hard-coded path would silently stop testing on the next rename.
BASE_TPL="$REPO_ROOT/templates/repo-baseline/.claude/templates"
SK_SRC=$(grep -rlE '\]\((\.\./){4}snippets/[A-Za-z0-9_-]+/[A-Za-z0-9_.-]+\.md' "$REPO_ROOT"/templates/packs/*/skills/*/SKILL.md 2>/dev/null | sort | head -1 || true)
[ -n "$SK_SRC" ] || SK_SRC=$(grep -rlE '\]\((\.\./){4}(snippets|governance)/' "$REPO_ROOT"/templates/packs/*/skills/*/SKILL.md 2>/dev/null | sort | head -1 || true)
CMD_SRC=$(grep -rlE '\]\((\.\./){3}snippets/' "$REPO_ROOT"/templates/packs/code-quality/commands/*.md 2>/dev/null | sort | head -1 || true)
AG_SRC=$(grep -rlE '\]\((\.\./){3}snippets/' "$REPO_ROOT"/templates/packs/*/agents/*.md 2>/dev/null | sort | head -1 || true)
# A link from one of those files that names a deployed snippet/governance file. Other links (an
# ai-pattern, a sibling skill) depend on what else is installed and are not this fixture's claim.
templates_links_unresolved() {   # $1 = installed file → prints unresolved templates/ links; sets TL_N
  local f="$1" d l
  d=$(dirname "$f"); TL_N=0; TL_BAD=""
  while IFS= read -r l; do
    [ -z "$l" ] && continue
    TL_N=$((TL_N + 1))
    [ -e "$d/$l" ] || TL_BAD="$TL_BAD $l"
  done < <({ grep -oE '\]\([^)#[:space:]]*templates/(snippets|governance)/[^)#[:space:]]+' "$f" 2>/dev/null || true; } | sed 's/^](//' | sort -u)
}
if [ -f "$WRAP" ] && [ -n "$SK_SRC" ] && [ -n "$CMD_SRC" ] && [ -n "$AG_SRC" ] && [ -d "$BASE_TPL" ]; then
  SK_PACK=$(printf '%s' "$SK_SRC" | sed -E 's#.*/templates/packs/([^/]+)/skills/.*#\1#')
  SK_NAME=$(basename "$(dirname "$SK_SRC")")
  CMD_PACK=$(printf '%s' "$CMD_SRC" | sed -E 's#.*/templates/packs/([^/]+)/commands/.*#\1#'); CMD_BASE=$(basename "$CMD_SRC")
  AG_PACK=$(printf '%s' "$AG_SRC" | sed -E 's#.*/templates/packs/([^/]+)/agents/.*#\1#');   AG_BASE=$(basename "$AG_SRC")
  say ""
  say "fixture: apply-study-decisions.sh — $SK_PACK/$SK_NAME deployed in both shapes, links resolve"

  # (1) ADD → the canonical folder shape
  W="$TD/w15b-add"; rm -rf "$W"; mkdir -p "$W/.claude/skills" "$W/.claude/commands" "$W/.claude/agents"
  cp -R "$BASE_TPL" "$W/.claude/templates"
  {
    printf '## %s\n\n### skills\n  - `%s/SKILL.md` — target MISSING / pack 5 lines → **ADD**\n\n' "$SK_PACK" "$SK_NAME"
    printf '## %s\n\n### commands\n  - `%s` — target MISSING / pack 5 lines → **ADD**\n\n' "$CMD_PACK" "$CMD_BASE"
    printf '## %s\n\n### agents\n  - `%s` — target MISSING / pack 5 lines → **ADD**\n' "$AG_PACK" "$AG_BASE"
  } > "$W/.claude/_study-existing-report.md"
  outa=$(bash "$WRAP" "$W" --apply 2>&1); rca=$?
  SKF="$W/.claude/skills/$SK_NAME/SKILL.md"
  if [ "$rca" -eq 0 ] && [ -f "$SKF" ]; then
    templates_links_unresolved "$SKF"
    if [ "$TL_N" -gt 0 ] && [ -z "$TL_BAD" ] && ! grep -qE '\]\((\.\./){4}(snippets|governance)/' "$SKF"; then
      ok "ADD (folder shape): all $TL_N snippet/governance link(s) of $SK_NAME resolve via ../../templates/"
    else
      bad "ADD (folder shape) skill links resolve" "$TL_N link(s), unresolved:${TL_BAD:- none} | $(grep -oE '\]\([^)]*(snippets|governance)/[^)]*\)' "$SKF" | head -3 | tr '\n' ' ')"
    fi
    if grep -qE '\]\(\.\./\.\./templates/snippets/[A-Za-z0-9_-]+/' "$SKF" || ! grep -qE '\]\((\.\./){4}snippets/[A-Za-z0-9_-]+/' "$SK_SRC"; then
      ok "ADD (folder shape): a snippet SUBDIRECTORY link keeps its subdirectory"
    else
      bad "ADD subdirectory link kept" "$(grep -oE '\]\([^)]*snippets/[^)]*\)' "$SKF" | head -3 | tr '\n' ' ')"
    fi
  else
    bad "ADD of $SK_NAME" "rc=$rca: $(printf '%s' "$outa" | tail -5 | tr '\n' ' ')"
  fi
  # commands and agents: exactly the rewrite they always had
  for pair in "commands/$CMD_BASE|$CMD_SRC" "agents/$AG_BASE|$AG_SRC"; do
    rel="${pair%%|*}"; src="${pair#*|}"; f="$W/.claude/$rel"
    exp=$(perl -pe 's{\]\(\.\./\.\./\.\./snippets/}{](../templates/snippets/}g; s{\]\(\.\./\.\./\.\./governance/}{](../templates/governance/}g; s{\]\(\.\./\.\./\.\./\.\./commands/}{](~/.claude/commands/}g' "$src" \
          | grep -oE '\]\([^)]*templates/(snippets|governance)/[^)]*\)' | sort -u)
    got=$(grep -oE '\]\([^)]*templates/(snippets|governance)/[^)]*\)' "$f" 2>/dev/null | sort -u)
    templates_links_unresolved "$f"
    if [ -n "$exp" ] && [ "$exp" = "$got" ] && [ -z "$TL_BAD" ]; then
      ok "ADD $rel: snippet links exactly as the three-level rule writes them, and they resolve"
    else
      bad "ADD $rel unchanged" "expected [$(printf '%s' "$exp" | tr '\n' ' ')] got [$(printf '%s' "$got" | tr '\n' ' ')] unresolved:$TL_BAD"
    fi
  done
  # the comparers agree the written skill IS the pack
  st=$(bash "$REPO_ROOT/scripts/study-existing.sh" "$W" "$SK_PACK" --stdout 2>/dev/null | grep -F "\`$SK_NAME/SKILL.md\`" | head -1 || true)
  case "$st" in
    *IDENTICAL-NO-OP*) ok "study-existing.sh reads the freshly written skill as IDENTICAL-NO-OP, not drift" ;;
    *) bad "study-existing.sh agrees with the deploy rewrite" "${st:-no row for $SK_NAME}" ;;
  esac
  pc=$(bash "$REPO_ROOT/scripts/pack-coverage-scan.sh" "$W" "$SK_PACK" --stdout 2>/dev/null | grep -F "skills/$SK_NAME/SKILL.md" | head -1 || true)
  case "$pc" in
    *CURRENT*) ok "pack-coverage-scan.sh reads the freshly written skill as CURRENT, not STALE" ;;
    *) bad "pack-coverage-scan.sh agrees with the deploy rewrite" "${pc:-no row for $SK_NAME}" ;;
  esac

  # (2) REPLACE → the legacy flat shape, rewritten in place at ITS depth
  W="$TD/w15b-flat"; rm -rf "$W"; mkdir -p "$W/.claude/skills"
  cp -R "$BASE_TPL" "$W/.claude/templates"
  printf -- '---\nname: %s\n---\n\nold flat body\n' "$SK_NAME" > "$W/.claude/skills/$SK_NAME.md"
  printf '## %s\n\n### skills\n  - `%s/SKILL.md` — target 5 / pack 400 lines → **REPLACE-OR-ENHANCE**\n' "$SK_PACK" "$SK_NAME" \
    > "$W/.claude/_study-existing-report.md"
  outr=$(bash "$WRAP" "$W" --apply 2>&1); rcr=$?
  SKF="$W/.claude/skills/$SK_NAME.md"
  if [ "$rcr" -eq 0 ] && grep -q 'REPLACE ' <<<"$outr" && [ ! -e "$W/.claude/skills/$SK_NAME/SKILL.md" ]; then
    templates_links_unresolved "$SKF"
    if [ "$TL_N" -gt 0 ] && [ -z "$TL_BAD" ] && grep -qE '\]\(\.\./templates/(snippets|governance)/' "$SKF"; then
      ok "REPLACE (flat shape): all $TL_N snippet/governance link(s) resolve via ../templates/"
    else
      bad "REPLACE (flat shape) skill links resolve" "$TL_N link(s), unresolved:${TL_BAD:- none}"
    fi
  else
    bad "REPLACE of the flat $SK_NAME" "rc=$rcr: $(printf '%s' "$outr" | grep -E 'REPLACE|SKIP|ERR|REFUSED' | head -3 | tr '\n' ' ')"
  fi
  st=$(bash "$REPO_ROOT/scripts/study-existing.sh" "$W" "$SK_PACK" --stdout 2>/dev/null | grep -F "\`$SK_NAME/SKILL.md\`" | head -1 || true)
  case "$st" in
    *IDENTICAL-NO-OP*) ok "study-existing.sh reads the flat skill as IDENTICAL-NO-OP at the flat depth" ;;
    *) bad "study-existing.sh agrees at the flat depth" "${st:-no row for $SK_NAME}" ;;
  esac

  # (3) --migrate-skill-shape moves it a level down; the links must follow
  outm=$(bash "$WRAP" "$W" --migrate-skill-shape --apply 2>&1); rcm=$?
  SKF="$W/.claude/skills/$SK_NAME/SKILL.md"
  if [ "$rcm" -eq 0 ] && [ -f "$SKF" ]; then
    templates_links_unresolved "$SKF"
    [ "$TL_N" -gt 0 ] && [ -z "$TL_BAD" ] \
      && ok "migrate flat → folder: the moved skill's $TL_N snippet link(s) are re-rooted and resolve" \
      || bad "migrate re-roots skill links" "$TL_N link(s), unresolved:${TL_BAD:- none}"
  else
    bad "migrate of $SK_NAME" "rc=$rcm: $(printf '%s' "$outm" | tail -4 | tr '\n' ' ')"
  fi
  # and a run that has nothing to rewrite leaves the file alone — mtime included
  mtime_ns() { python3 -c 'import os,sys; print(os.stat(sys.argv[1]).st_mtime_ns)' "$1" 2>/dev/null; }
  touch -t 202001010000 "$SKF"; m0=$(mtime_ns "$SKF")
  bash "$WRAP" "$W" --migrate-skill-shape --apply >/dev/null 2>&1
  m1=$(mtime_ns "$SKF")
  [ "$m0" = "$m1" ] && ok "the end-of-run sweep does not touch an already-correct skill (mtime unchanged)" \
                    || bad "sweep rewrote a correct skill" "$m0 → $m1"
else
  bad "SKIPPED 15b — apply-study-decisions.sh, a pack skill with a four-level snippet link, a code-quality command or an agent with a snippet link, or the repo-baseline templates were not found"
fi

# ── 16. audit-setup.sh C2n fails CLOSED ─────────────────────────────────────────────────
# `command -v python3` succeeding used to set C2N_LINE_MODE=1 permanently, so an engine call
# that then FAILED skipped the token fallback and emitted a warn — and `warn` does not touch
# the exit code, so the audit printed "PASS — Phase 5 audit clean. Safe to report success."
# over a loss test that never executed.
AUDIT="$REPO_ROOT/scripts/audit-setup.sh"
if [ -f "$AUDIT" ]; then
  say ""
  say "fixture: C2n errs when its own mechanism fails, and still catches the loss"
  rm -rf "$TD/c2n"; mkdir -p "$TD/c2n/.claude/commands" "$TD/c2n/src/services" \
                             "$TD/c2n/.claude/backups/merge-decide-20260823-000000/.claude/commands"
  printf 'export class DomainMiddleware {}\n' > "$TD/c2n/src/services/tenant.resolver.ts"
  printf -- '---\nname: thing\n---\n\n# Thing\n\n## Our tenant rules\n\nDomainMiddleware resolves tenant from the X-Product-Id header — see src/services/tenant.resolver.ts.\nDo NOT short-circuit the chain.\n' \
    > "$TD/c2n/.claude/backups/merge-decide-20260823-000000/.claude/commands/thing.md"
  printf -- '---\nname: thing\n---\n\n# Thing\n\n## Steps\n\n1. Do the generic first step.\n' \
    > "$TD/c2n/.claude/commands/thing.md"
  a_ok=$(bash "$AUDIT" "$TD/c2n" --read-only 2>&1 | grep -c 'ERR  KNOWLEDGE_LOSS' || true)
  [ "$a_ok" -ge 1 ] && ok "C2n ERRs on a real loss with a working python3" || bad "C2n line mode errs"
  mkdir -p "$TD/stub"; printf '#!/bin/sh\nexit 1\n' > "$TD/stub/python3"; chmod +x "$TD/stub/python3"
  cp "$TD/stub/python3" "$TD/stub/python" # Windows looks for this name first
  a_bad=$(PATH="$TD/stub:$PATH" bash "$AUDIT" "$TD/c2n" --read-only 2>&1)
  grep -q 'ERR  C2n: the LINE-level provenance check FAILED TO RUN' <<<"$a_bad" \
    && ok "a failed engine call is an ERR, not a WARN" || bad "C2n fails closed" "$(printf '%s' "$a_bad" | grep -i 'c2n' | head -3)"
  grep -q 'ERR  KNOWLEDGE_LOSS' <<<"$a_bad" \
    && ok "and the token fallback still catches the same loss" || bad "C2n token fallback ran"
else
  bad "SKIPPED — : audit-setup.sh not found (a renamed pack path silently drops these assertions; fix the path or delete the section)"
fi

# ── 17. Phase 4.6 must not be scored as a Phase 5 loss ──────────────────────────────────
# THE SHOWSTOPPER THIS PINS. apply-anchors.sh (Phase 4.6, hard contract M25) rewrites the
# `> Cite-able sources:` line of every anchor block from the values the CURRENT run resolved.
# On the reference monorepo the old value cited `src/`, a directory that does not exist in that repo,
# and the repair was correct — 176 artifacts carried the false line before it. C2n then
# reported each of the 227 repairs as KNOWLEDGE_LOSS and ordered the file restored from the
# backup, which would have re-installed the lie: 227 of the audit's 255 failures, 89%, and
# no reachable state in which /setup-project could exit 0 on that repo.
#
# Three assertions, and the last two are the ones that stop the fix from being a suppression:
#   (a) a regenerated anchor line changing its VALUE is not a loss;
#   (b) the anchor block disappearing entirely still IS;
#   (c) a hand-added line inside the anchor block still IS.
say ""
say "fixture: a regenerated anchor citation is not knowledge loss — but dropping the block is"
A17="$TD/anchor-regen"
rm -rf "$A17"; mkdir -p "$A17/.claude/agents" "$A17/bak/.claude/agents" "$A17/apps/tenant"
printf '{"name":"mono"}\n' > "$A17/package.json"
printf 'export class T {}\n' > "$A17/apps/tenant/t.ts"
cat > "$A17/bak/.claude/agents/api-architect.md" <<'ART'
---
name: api-architect
---

# API Architect

<!-- project-specific:start -->
## Project-specific (auto-generated, regenerate with `/setup-project --refine`)

> Auto-populated by `scripts/apply-anchors.sh` from `.claude/codebase-profile.md` + `.claude/_codebase-scan.md`.
>
> - **Architecture** (`.claude/codebase-profile.md:12`): modular monolith
> - **Naming** (`.claude/codebase-profile.md:18`): kebab-case files
> Cite-able sources: `package.json`, `tsconfig.json`, top-level: src/.

<!-- project-specific:end -->

## Do the work

Generic pack guidance.
ART
# (a) exactly what apply-anchors.sh does: the citation line, and only it, is re-resolved.
sed 's|top-level: src/\.|top-level: `apps/`, `apps/tenant/`.|' \
  "$A17/bak/.claude/agents/api-architect.md" > "$A17/.claude/agents/api-architect.md"
printf '.claude/agents/api-architect.md\t%s\t%s\n' \
  "$A17/bak/.claude/agents/api-architect.md" "$A17/.claude/agents/api-architect.md" > "$A17/pairs.tsv"
n17=$(python3 "$ENGINE" --verify-pairs="$A17/pairs.tsv" --target="$A17" 2>/dev/null | grep -c . || true)
  # `${n17:-1}` defaulted to 1 on an unset variable but the surrounding capture suppressed
  # stderr, so a --verify-pairs that never RAN produced an empty n17, the default did not apply,
  # and this compared "" -eq 0 as a pass. Require the variable to have been set at all.
[ -n "${n17:-}" ] && [ "$n17" -eq 0 ] \
  && ok "a re-resolved Cite-able-sources line is NOT reported as loss" \
  || bad "a re-resolved Cite-able-sources line is NOT reported as loss" \
         "$(python3 "$ENGINE" --verify-pairs="$A17/pairs.tsv" --target="$A17" 2>/dev/null | head -1)"

# (b) the whole block gone — the excuse must not survive this.
python3 - "$A17/.claude/agents/api-architect.md" "$A17/dropped.md" <<'PYX'
import sys, re
src, dst = sys.argv[1], sys.argv[2]
t = open(src, encoding="utf-8").read()
open(dst, "w", encoding="utf-8").write(
    re.sub(r"<!-- project-specific:start -->.*?<!-- project-specific:end -->\n\n", "", t, flags=re.S))
PYX
printf '.claude/agents/api-architect.md\t%s\t%s\n' \
  "$A17/bak/.claude/agents/api-architect.md" "$A17/dropped.md" > "$A17/pairs-b.tsv"
n17b=$(python3 "$ENGINE" --verify-pairs="$A17/pairs-b.tsv" --target="$A17" 2>/dev/null | grep -c . || true)
[ "${n17b:-0}" -ge 1 ] \
  && ok "deleting the whole anchor block IS still reported" \
  || bad "deleting the whole anchor block IS still reported" "the shape-key excuse went blind"

# (c) a hand-added line inside the block — no generated shape, still protected verbatim.
sed 's|^> - \*\*Naming\*\*.*|&\n> - Owner note: DomainMiddleware resolves tenant before the guard runs.|' \
  "$A17/bak/.claude/agents/api-architect.md" > "$A17/bak-hand.md"
printf '.claude/agents/api-architect.md\t%s\t%s\n' \
  "$A17/bak-hand.md" "$A17/.claude/agents/api-architect.md" > "$A17/pairs-c.tsv"
n17c=$(python3 "$ENGINE" --verify-pairs="$A17/pairs-c.tsv" --target="$A17" 2>/dev/null | grep -c . || true)
[ "${n17c:-0}" -ge 1 ] \
  && ok "a hand-added line inside the anchor block IS still protected" \
  || bad "a hand-added line inside the anchor block IS still protected" \
         "the excuse is matching by position, not by generated shape"

# (c2) the long block rewritten to the short one is not a loss; the owner's line dropped on the way is.
for keep in 1 0; do
  python3 - "$A17/bak-hand.md" "$A17/short-$keep.md" "$keep" <<'PYX'
import sys, re
src, dst, keep = sys.argv[1:4]
t = open(src, encoding="utf-8").read()
own = [l for l in t.split("\n") if "Owner note:" in l] if keep == "1" else []
blk = ["<!-- project-specific:start -->", "## Project-specific (auto-generated)", "",
       "> - **Where this applies here** (`tenant`): `apps/tenant/t.ts:1`, 1 file(s) in apps",
       "> - **Project facts**: read § Architecture and § Naming in `.claude/codebase-profile.md` before you act; this block does not repeat them."
       ] + own + ["", "<!-- project-specific:end -->"]
open(dst, "w", encoding="utf-8").write(
    re.sub(r"<!-- project-specific:start -->.*?<!-- project-specific:end -->", lambda m: "\n".join(blk), t, flags=re.S))
PYX
  printf '.claude/agents/api-architect.md\t%s\t%s\n' "$A17/bak-hand.md" "$A17/short-$keep.md" > "$A17/pairs-c2.tsv"
  # stdout only: the engine names its corpus on stderr.
  o17s=$(python3 "$ENGINE" --verify-pairs="$A17/pairs-c2.tsv" --target="$A17" 2>/dev/null); r17s=$?
  if [ "$keep" = 1 ]; then
    [ "$r17s" -eq 0 ] && [ -z "$o17s" ] && ok "a long block shortened by apply-anchors.sh is NOT reported as loss" \
      || bad "a long block shortened by apply-anchors.sh is NOT reported as loss" "rc $r17s: $(printf '%s' "$o17s" | head -1)"
  else
    grep -q 'Owner note' <<<"$o17s" && ok "shortening that drops the owner's line IS reported" \
      || bad "shortening that drops the owner's line IS reported" "the pointer excused a hand-written line: $o17s"
  fi
done

# A pair whose backup cannot be read is a row of its own, and the pair after it is still compared.
printf 'CLAUDE.md\t%s\t%s\n.claude/agents/api-architect.md\t%s\t%s\n' "$A17/no-such-file" "$A17/bak-hand.md" "$A17/bak-hand.md" "$A17/short-0.md" > "$A17/pairs-u.tsv"
o17u=$(python3 "$ENGINE" --verify-pairs="$A17/pairs-u.tsv" --target="$A17" 2>/dev/null)
[ "$(cut -f1 <<<"$o17u" | tr '\n' ' ')" = "CLAUDE.md .claude/agents/api-architect.md " ] && grep -q 'UNREAD ' <<<"$o17u" \
  && ok "a pair nobody could read is reported, and hides no other" || bad "a pair nobody could read is reported, and hides no other" "$o17u"

# (d) a setup-project:managed block is the SCRIPTS' text, not the owner's. Rewording its comment
# made C2n report `CLAUDE.md lost 2 line(s)` on every existing install after an update.
cat > "$A17/claude-bak.md" <<'CMD'
# Project

The owner wrote this line about the payments flow.

<!-- setup-project:managed start id=rule-imports -->
<!-- Written by scripts/wire-rule-imports.sh. An older wording of this comment
     that no pack markdown file ever carried. -->

@.claude/rules/code-quality.md
@.claude/rules/retired-rule.md
<!-- setup-project:managed end -->
CMD
sed -e 's/An older wording of this comment/The current wording, rewritten by the script/' \
    -e '/retired-rule/d' "$A17/claude-bak.md" > "$A17/claude-live.md"
printf 'CLAUDE.md\t%s\t%s\n' "$A17/claude-bak.md" "$A17/claude-live.md" > "$A17/pairs-d.tsv"
n17d=$(python3 "$ENGINE" --verify-pairs="$A17/pairs-d.tsv" --target="$A17" 2>/dev/null | grep -c . || true)
[ -n "${n17d:-}" ] && [ "$n17d" -eq 0 ] \
  && ok "a rewritten managed block is NOT reported as knowledge loss" \
  || bad "a rewritten managed block is NOT reported as knowledge loss" \
         "$(python3 "$ENGINE" --verify-pairs="$A17/pairs-d.tsv" --target="$A17" 2>/dev/null | head -1)"
# (e) …and the owner's line OUTSIDE the block is still protected.
sed '/owner wrote this line/d' "$A17/claude-live.md" > "$A17/claude-live-e.md"
printf 'CLAUDE.md\t%s\t%s\n' "$A17/claude-bak.md" "$A17/claude-live-e.md" > "$A17/pairs-e.tsv"
n17e=$(python3 "$ENGINE" --verify-pairs="$A17/pairs-e.tsv" --target="$A17" 2>/dev/null | grep -c . || true)
[ "${n17e:-0}" -ge 1 ] \
  && ok "an owner line outside the managed block IS still reported" \
  || bad "an owner line outside the managed block IS still reported" "stripping the block went too wide"

# ── 18. a resolved skill-shape twin must not take a project FACT with it ────────────────
# MEASURED LOSS, the sibling repo. `visual-check` existed in both shapes. The flat twin scored 15
# on project knowledge and won; the folder twin scored 2 and was archived — and the folder twin
# was the one that said `Check dev server on :5173`. the sibling repo is a Vite app with no port
# override, so 5173 is the truth and the kept file now tells the reader 3000. twin_score could
# not see it: `5173` is neither a path token nor a CamelCase identifier. Archiving the bytes
# under .claude/backups/ is not preserving them — that directory is one rolled-up untracked
# line in git status and one `git clean -fd` from gone.
ASD="${ASD_OVERRIDE:-$REPO_ROOT/scripts/apply-study-decisions.sh}"
if [ -f "$ASD" ]; then
  say ""
  say "fixture: the archived twin's project facts are carried into the kept twin"
  T18="$TD/twin-facts"
  rm -rf "$T18"; mkdir -p "$T18/.claude/skills/visual-check" "$T18/src"
  printf '{"name":"tp","scripts":{"dev":"vite"}}\n' > "$T18/package.json"
  printf 'export const a = 1\n' > "$T18/src/main.ts"
  cat > "$T18/.claude/skills/visual-check.md" <<'FLAT'
---
name: visual-check
---
# visual-check

Uses `src/main.ts` and PageHeader and BaseModal and useCrud and FormField.
Look at src/main.ts for the entry point.

1. Confirm the dev server URL (default `http://localhost:3000`).
FLAT
  cat > "$T18/.claude/skills/visual-check/SKILL.md" <<'FOLD'
---
name: visual-check
---
# visual-check

1. Check dev server on :5173 (`curl -s http://localhost:5173`). If not up, ask user to `npm run dev`.
2. Generic pack sentence with nothing project-specific in it at all.
FOLD
  bash "$ASD" "$T18" --resolve-shape-conflicts --apply >/dev/null 2>&1 || true
  KEPT18="$T18/.claude/skills/visual-check/SKILL.md"
  if grep -q '5173' "$KEPT18" 2>/dev/null; then
    ok "the losing twin's port fact survives in the kept file"
  else
    bad "the losing twin's port fact survives in the kept file" \
        "5173 is only in .claude/backups/ — archiving is not preserving"
  fi
  # it must land under a heading the merge engine protects, or the next OVERRIDE deletes it
  if grep -qiE '^##[[:space:]]+Project-specific' "$KEPT18" 2>/dev/null; then
    ok "it lands under a \`## Project-specific\` heading (protected by compose_override)"
  else
    bad "it lands under a \`## Project-specific\` heading" "an unprotected append is deleted by the next OVERRIDE"
  fi
  # and it must NOT drag the loser's generic prose across
  if grep -q 'Generic pack sentence' "$KEPT18" 2>/dev/null; then
    bad "generic prose from the loser is NOT carried" "the winner is accreting the loser's boilerplate"
  else
    ok "generic prose from the loser is NOT carried"
  fi
  # end-to-end: the carried block survives a pack OVERRIDE
  if python3 - "$KEPT18" "$ENGINE" <<'PYX'
import sys, importlib.util
kept, eng = sys.argv[1], sys.argv[2]
spec = importlib.util.spec_from_file_location("md", eng)
m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
t = open(kept, encoding="utf-8").read()
hb = [b for k, _key, b in m.project_regions(t) if k == "heading"]
pack = "---\nname: visual-check\n---\n# visual-check\n\n1. Confirm the dev server URL (default 3000).\n"
sys.exit(0 if "5173" in m.compose_override(pack, [], hb) else 1)
PYX
  then ok "and it survives a subsequent pack OVERRIDE"
  else bad "and it survives a subsequent pack OVERRIDE" "compose_override dropped the recovered block"
  fi
else
  bad "SKIPPED — : apply-study-decisions.sh not found (a renamed pack path silently drops these assertions; fix the path or delete the section)"
fi

# ── 19. the record's line-delta claim must match the bytes on disk ──────────────────────
# `_merge-decisions.md` printed "the file gains N line(s) in exchange" from a GROSS added-line
# count, in the grammar of a NET trade, immediately after the sentence saying what was deleted.
# MEASURED against git diff --numstat on both live repos: wrong in 113 of 119 the reference monorepo rows and
# 29 of 29 the sibling repo rows, and in 22 of those the file SHRANK while the row advertised a
# gain -- .claude/agents/websocket-engineer.md claimed "+79" on a net of -40 (+83/-123). The
# engine's own comment states the guarantee the number failed to keep: "the record has to state
# the trade rather than a comfortable half of it."
say ""
say "fixture: the record's NET line claim equals the real before-to-after delta"
P19="$TD/netclaim"; K19="$TD/packs19/fixture"
rm -rf "$P19" "$TD/packs19"
mkdir -p "$K19/commands" "$P19/.claude/commands" "$P19/src"
: > "$P19/src/app.ts"
# The pack is SHORTER than the target: adopting it must report a NEGATIVE net, which is exactly
# the case the gross count reported as a gain.
cat > "$K19/commands/thing.md" <<'P19PACK'
---
name: thing
description: Generic pack description.
---

# Thing

## Steps

1. Only step.
P19PACK
{
  printf -- '---\nname: thing\ndescription: Generic pack description.\n---\n\n# Thing\n\n## Steps\n\n1. Only step.\n'
  i=0; while [ "$i" -lt 40 ]; do printf 'Generic pack line %s that the framework wrote.\n' "$i"; i=$((i+1)); done
} > "$P19/.claude/commands/thing.md"
printf '# Study\n\n## fixture\n\n### commands\n\n  - `thing.md` — target 50 / pack 11 lines → **MERGE**\n' \
  > "$P19/.claude/_study-existing-report.md"
before19=$(wc -l < "$P19/.claude/commands/thing.md" | tr -d ' ')
# A corpus that KNOWS the target's extra lines are historical pack text — the real situation
# OVERRIDE is licensed in, and the one where the pack no longer carries those lines back. The
# file therefore SHRINKS, which is precisely the case the gross count reported as a gain.
python3 - "$ENGINE" "$TD/packs19" "$P19" > "$TD/out19.txt" 2>&1 <<'D19'
import importlib.util, sys
engine, packs, proj = sys.argv[1], sys.argv[2], sys.argv[3]
spec = importlib.util.spec_from_file_location("md", engine)
md = importlib.util.module_from_spec(spec); spec.loader.exec_module(md)
real = md.build_corpus
def seeded(packs_root, **kw):
    c = real(packs_root, use_git=False, quiet=True)
    with open(proj + "/.claude/commands/thing.md", encoding="utf-8") as f:
        for ln in f:
            c.hashes.add(md.lhash(ln.rstrip("\n")))
    return c
md.build_corpus = seeded
sys.exit(md.main([proj, "--packs-root=" + packs, "--apply", "--no-git"]))
D19
out19=$(cat "$TD/out19.txt")
after19=$(wc -l < "$P19/.claude/commands/thing.md" | tr -d ' ')
MD19="$P19/.claude/_merge-decisions.md"
if [ ! -f "$MD19" ]; then
  bad "the engine produced its record" "no _merge-decisions.md: $(printf '%s' "$out19" | tail -3 | tr '\n' ' ')"
else
  if grep -q 'line(s) in exchange' "$MD19"; then
    bad "the gross count is no longer printed as a net trade" "$(grep -m1 -o 'gains [0-9]* line(s) in exchange' "$MD19")"
  else
    ok "the gross count is no longer printed as a net trade"
  fi
  claim19=$(grep -o 'NET file length [+-][0-9]*' "$MD19" | head -1 | sed 's/NET file length //')
  real19=$(( after19 - before19 ))
  if [ -z "$claim19" ]; then
    # a row that was NOT written (DEFER/NO-OP) legitimately has no net claim; say which happened
    if [ "$after19" -eq "$before19" ]; then
      bad "a written row states a measured NET file-length delta" "nothing was written: $(grep -m1 -oE '\*\*[A-Z-]+\*\*' "$MD19" || true)"
    else
      bad "a written row states a measured NET file-length delta" "file changed by $real19 line(s) and no NET claim was recorded"
    fi
  elif [ "$claim19" -eq "$real19" ] 2>/dev/null; then
    ok "the NET claim ($claim19) equals the real delta ($real19 line(s))"
  else
    bad "the NET claim equals the real delta" "record says $claim19, disk says $real19"
  fi
  # and the direction must be reportable at all: this fixture SHRINKS the file
  if [ "$real19" -lt 0 ]; then
    ok "a shrinking write is reported as a shrink, not as a gain"
  else
    bad "a shrinking write is reported as a shrink" "fixture did not shrink ($before19 -> $after19)"
  fi
fi

say ""
say "fixture: a compose that eats the frontmatter is refused, however well it preserved lines"
A20="$TD/frontmatter-eaten"
rm -rf "$A20"; mkdir -p "$A20/.claude/commands" "$A20/bak/.claude/commands" "$A20/src"
printf '{"name":"app"}\n' > "$A20/package.json"
printf 'export const x = 1\n' > "$A20/src/x.ts"
# ORIGINAL — parses: one frontmatter block, project description, body below.
cat > "$A20/bak/.claude/commands/redesign.md" <<'ORIG'
---
description: Project redesign command for this Vue SPA.
---

# /redesign <description | path>

> Steering note the project wrote.
ORIG
# RESULT — the real ADJUST shape measured on master-portal-v2: the project's own description
# and the prose under it are re-emitted ABOVE the pack's frontmatter, so the opening `---` is
# never closed. Every protected line is still present; the document is unreadable.
cat > "$A20/.claude/commands/redesign.md" <<'RES'
---
description: Project redesign command for this Vue SPA.
# /redesign <description | path>

> Steering note the project wrote.
description: One command full UI/UX redesign.
kind: command
allowed-tools: [Read, Write, Edit]
---

# /redesign <description-or-path>
RES
printf '.claude/commands/redesign.md\t%s\t%s\n' \
  "$A20/bak/.claude/commands/redesign.md" "$A20/.claude/commands/redesign.md" > "$A20/pairs.tsv"
out20=$(python3 "$ENGINE" --verify-pairs="$A20/pairs.tsv" --target="$A20" 2>/dev/null || true)
grep -q 'FRONTMATTER' <<<"$out20" \
  && ok "an unreadable composed frontmatter is a violation, not a silent write" \
  || bad "an unreadable composed frontmatter is a violation" "$(printf '%s' "$out20" | head -2)"

# NEGATIVE — a file that ARRIVED broken is not charged to this merge.
A21="$TD/frontmatter-already-broken"
rm -rf "$A21"; mkdir -p "$A21/.claude/commands" "$A21/bak/.claude/commands" "$A21/src"
printf '{"name":"app"}\n' > "$A21/package.json"
printf 'export const x = 1\n' > "$A21/src/x.ts"
cp "$A20/.claude/commands/redesign.md" "$A21/bak/.claude/commands/redesign.md"
cp "$A20/.claude/commands/redesign.md" "$A21/.claude/commands/redesign.md"
printf '.claude/commands/redesign.md\t%s\t%s\n' \
  "$A21/bak/.claude/commands/redesign.md" "$A21/.claude/commands/redesign.md" > "$A21/pairs.tsv"
out21=$(python3 "$ENGINE" --verify-pairs="$A21/pairs.tsv" --target="$A21" 2>/dev/null || true)
grep -q 'FRONTMATTER' <<<"$out21" \
  && bad "an already-broken original is NOT charged to the merge" "$(printf '%s' "$out21" | head -2)" \
  || ok "an already-broken original is NOT charged to the merge"

say ""
say "fixture: a frontmatter key the pack does not have survives the compose"
# 📏 Reproduced on two live repos: a `paths:` block scoping a rule to the project's source root
# was stripped by the apply, because every compose starts from the pack and inherits its key set.
# Claude Code delivers an unimported rule only on a `paths:` match, so the rule went from loading
# on the right files to loading on NO turn — and nothing in the run said so.
out22=$(python3 - "$ENGINE" <<'PYEOF'
import importlib.util, sys
spec = importlib.util.spec_from_file_location("md", sys.argv[1])
m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)

tgt = '---\npaths:\n  - "src/**"\n  - "test/**"\nname: r\ndescription: old\n---\n\nbody\n'
res = '---\nname: r\ndescription: new\nkind: rule\n---\n\npack body\n'
got = m.carry_target_only_frontmatter(res, tgt)
print("KEPT_PATHS"      if "paths:" in got else "LOST_PATHS")
print("KEPT_LIST"       if '- "test/**"' in got else "LOST_LIST")
print("PACK_WINS"       if "description: new" in got else "PACK_LOST")
print("NO_DUP"          if got.count("name: r") == 1 else "DUPLICATED")
# a target with nothing extra must come back byte-identical
print("UNCHANGED" if m.carry_target_only_frontmatter(res, '---\nname: r\n---\n\nx\n') == res else "CHURNED")
PYEOF
)
for want in KEPT_PATHS KEPT_LIST PACK_WINS NO_DUP UNCHANGED; do
  grep -qx "$want" <<<"$out22" \
    && ok "carry-back: $want" \
    || bad "carry-back: $want" "$(printf '%s' "$out22" | tr '\n' ' ')"
done

say ""
say "fixture: a scoped target keeps its paths: when the pack ships a source default"
# Pack rules now carry a broad `paths:` at source, marked `paths-origin: pack-default-<sha8>`. "Pack
# wins on shared keys" would overwrite the project's narrowed (or owner-written) block with that
# default on the next merge, and re-attach the marker that licenses the scopers to replace it.
out23=$(python3 - "$ENGINE" <<'PYEOF'
import hashlib, importlib.util, sys
spec = importlib.util.spec_from_file_location("md", sys.argv[1])
m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
g = ["**/*.{ts,js}", "**/*.py"]
h = hashlib.sha1(("\n".join(g) + "\n").encode()).hexdigest()[:8]
pack = ('---\npaths:\n  - "**/*.{ts,js}"\n  - "**/*.py"\npaths-origin: pack-default-%s\n'
        'name: r\ndescription: new\n---\n\nbody\n' % h)
owner = '---\npaths:\n  - "apps/api/src/**"\nname: r\ndescription: old\n---\n\nbody\n'
got = m.keep_owner_scope(pack, owner)
print("OWNER_KEPT"     if '- "apps/api/src/**"' in got and "**/*.py" not in got else "OWNER_LOST")
print("MARKER_DROPPED" if "paths-origin" not in got else "MARKER_KEPT")
print("PACK_WINS_REST" if "description: new" in got else "PACK_LOST")
print("DEFAULT_TAKES_PACK" if m.keep_owner_scope(pack, pack) == pack else "DEFAULT_CHURNED")
edited = pack.replace('"**/*.py"', '"**/*.rb"')
print("EDITED_KEPT" if '"**/*.rb"' in m.keep_owner_scope(pack, edited) else "EDITED_LOST")
print("UNSCOPED_TAKES_PACK" if m.keep_owner_scope(pack, '---\nname: r\n---\n\nx\n') == pack else "UNSCOPED_CHURNED")
PYEOF
)
for want in OWNER_KEPT MARKER_DROPPED PACK_WINS_REST DEFAULT_TAKES_PACK EDITED_KEPT UNSCOPED_TAKES_PACK; do
  grep -qx "$want" <<<"$out23" \
    && ok "owner scope: $want" \
    || bad "owner scope: $want" "$(printf '%s' "$out23" | tr '\n' ' ')"
done

# ── 20. a restructured procedure is REPLACED, and the project's words move by who reads them ──
# MEASURED on a project installed before the delivery split: `.claude/commands/add-feature.md`
# was the backend pack's 556-line procedure with the project's block in it. The current packs cut
# that procedure into lane skills and gave the bare name to the delivery orchestrator, and the
# ratio ladder kept the old file (KEEP-OURS-ANCHORED). The engine replaces it and moves only the
# project's own lines: run-wide ones (preamble, the hand-written block lines, sections the
# orchestrator has, sections no lane has) into the command, which every run reads at every tier;
# lane-procedure ones into EVERY installed lane with that section — a frontend-only run must still
# see the project's close-out and its copy rules. No marker pair is written: apply-anchors.sh owns
# the one block per file.
SP="$TD/sup-packs"
mkdir -p "$SP/delivery/commands" "$SP/delivery/skills/lane-backend" "$SP/delivery/skills/lane-frontend" \
         "$SP/backend/commands" "$SP/frontend/commands"
cat > "$SP/delivery/commands/add-feature.md" <<'PACK'
---
description: Build a feature as a run.
kind: command
pack: delivery
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /add-feature

The orchestrator: risk tier first, then requirements, design, a locked contract, one writer.

## Phases

P1 to P12, every tier.

## Output

The run's verdict and its record.
PACK
# The old output template is pack text from history. --no-git sees only the current packs, so the
# fixture keeps it in one (a vendored copy), as a full-history corpus would know it.
mkdir -p "$SP/delivery/templates"
printf 'Feature: <name>\nPhase 1 (Understand): goal confirmed.\nPhase 7 (Improved): learn-from-task queued.\n' \
  > "$SP/delivery/templates/old-output.md"
for st in backend frontend; do
cat > "$SP/$st/commands/add-feature.md" <<PACK
---
description: ${st} lane preset of the delivery /add-feature.
---

# /add-feature.${st}

Hands the ask to \`/add-feature --lane=${st}\`.

## Where the procedure that lived here went

The ${st} procedure this file used to hold was cut into the lane skill
\`.claude/skills/lane-${st}/SKILL.md\` (delivery pack).
PACK
done
cat > "$SP/delivery/skills/lane-backend/SKILL.md" <<'PACK'
---
name: lane-backend
description: Backend build lane of a delivery run.
---

# lane-backend

## Prior-art gate

Search for an existing implementation first.

## Sibling-shape halt

Read two siblings in the same layer before writing the first line of a new file.
Halt when no sibling exists and say which layer is missing one.

## Phase 4 — Generate

Write the domain aggregate first, then the repository, then the use-case.
Every use-case is wired with an explicit factory.

## Phase 5 — Update (run P6b)

Record the change in the module index.
PACK
cat > "$SP/delivery/skills/lane-frontend/SKILL.md" <<'PACK'
---
name: lane-frontend
description: Frontend build lane of a delivery run.
---

# lane-frontend

## Phase 1 — Understand (run P0–P2 — what this lane adds)

Read the screen the change lands on.

### Prior-art gate

Search the component library first.

## Phase 5 — Update (run P6b)

Record the new screen in the route index.
PACK
sup_target() {  # $1 = dir — the September procedure, the project's block, its own words
  mkdir -p "$1/.claude/commands" "$1/.claude/skills/lane-backend" "$1/.claude/skills/lane-frontend" "$1/src/modules/orders"
  : > "$1/src/modules/orders/order.repository.ts"
  cp "$SP/delivery/skills/lane-backend/SKILL.md" "$1/.claude/skills/lane-backend/SKILL.md"
  cp "$SP/delivery/skills/lane-frontend/SKILL.md" "$1/.claude/skills/lane-frontend/SKILL.md"
  cat > "$1/.claude/commands/add-feature.md" <<'TGT'
---
description: Comprehensive orchestration for a new feature.
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /add-feature

> Closes with the close-out snippet in this project, at every tier, before Status.

<!-- project-specific:start -->
## Project-specific (auto-generated, regenerate with `/setup-project --refine`)

> - **Data access** (`.claude/codebase-profile.md:19`): MikroORM with a tenant filter.
> - Our tenant rule: every query filters by the session tenant, never by client input.
<!-- project-specific:end -->

## Phase 1 — Understand (the ask)

The spec is the contract for what it states, not the boundary of what the thing is.

## Prior-art gate

Near-duplicate found: extend it, one way to do each thing.

## Sibling-shape halt

Read two siblings in the same layer before writing the first line of a new file.
Halt when no sibling exists and say which layer is missing one.
Our money modules mirror src/modules/orders/order.repository.ts and nothing else.

## Phase 4 — Generate

Write the domain aggregate first, then the repository, then the use-case.
Every use-case is wired with an explicit factory.

## Phase 5 — Update (persist changes)

Record the change in the module index.
Every new user-facing key lands in both ar and en, and the new copy is listed for approval.

## Output

```
Feature: <name>
Phase 1 (Understand): goal confirmed.
Phase 7 (Improved): learn-from-task queued.
Questions for the person go last, each with today's answer and an example.
```
TGT
  cat > "$1/.claude/_study-existing-report.md" <<'RPT'
## delivery

### commands
  - `add-feature.md` — target 30 / pack 18 lines; the installed file predates the delivery orchestrator → **REPLACE-SUPERSEDED**
RPT
}

say ""
say "fixture: a superseded procedure is replaced; the project's words move by who reads them"
S1="$TD/sup1"; sup_target "$S1"
cp "$S1/.claude/skills/lane-backend/SKILL.md" "$TD/sup1-lane.orig"
out20=$(python3 "$ENGINE" "$S1" --packs-root="$SP" --apply --no-git 2>&1); rc20=$?
[ $rc20 -eq 0 ] && ok "engine exited 0" || bad "supersede exit code" "rc=$rc20: $(printf '%s' "$out20" | tail -8)"
C1="$S1/.claude/commands/add-feature.md"; L1="$S1/.claude/skills/lane-backend/SKILL.md"; F1="$S1/.claude/skills/lane-frontend/SKILL.md"
_pack_prefix=1
while IFS= read -r _l; do grep -qxF -- "$_l" "$C1" || { _pack_prefix=0; break; }; done < "$SP/delivery/commands/add-feature.md"
[ "$_pack_prefix" -eq 1 ] && ! grep -qF 'Comprehensive orchestration for a new feature' "$C1" \
  && ok "the command IS the orchestrator now (never kept as the old procedure)" \
  || bad "command replaced by the pack file" "$(head -8 "$C1")"
grep -qF 'Closes with the close-out snippet in this project' "$C1" \
  && ok "the preamble's close-out line is in the command — every run, every tier, any lane" \
  || bad "close-out line not in the command" "$(cat "$C1")"
grep -qF 'Questions for the person go last' "$C1" && ! grep -qF 'Questions for the person go last' "$L1" \
  && ok "an Output line (a section the orchestrator has) went to the command, not a lane" \
  || bad "Output line routing" "$(grep -l 'Questions for the person' "$S1"/.claude/*/*.md "$S1"/.claude/skills/*/SKILL.md)"
grep -qF '> - Our tenant rule: every query filters by the session tenant' "$C1" \
  && ok "the block's hand-written line moved to the command" || bad "hand-written block line" "$(cat "$C1")"
_blk_c1=$(sed -n '/^<!-- project-specific:start -->/,/^<!-- project-specific:end -->/p' "$C1")
grep -qF 'MikroORM with a tenant filter' <<<"$_blk_c1" && ! grep -qF 'MikroORM with a tenant filter' "$L1" \
  && ok "the project block moved into the command whole, its facets with it (R3-r3), not into a lane" \
  || bad "project block not carried" "$(grep -rn MikroORM "$S1/.claude")"
grep -qF 'Our money modules mirror src/modules/orders/order.repository.ts and nothing else.' "$L1" \
  && ! grep -qF 'Our money modules mirror' "$F1" \
  && ok "a backend-only lane line went to lane-backend only" || bad "lane routing" "$(cat "$L1")"
grep -qF 'Every new user-facing key lands in both ar and en' "$L1" \
  && grep -qF 'Every new user-facing key lands in both ar and en' "$F1" \
  && ok "a Phase 5 line reaches EVERY lane that has Phase 5 — a frontend-only run sees it" \
  || bad "Phase 5 line routing" "$(cat "$F1")"
grep -qF 'From § Sibling-shape halt:' "$L1" \
  && ok "a moved line says which section it stood in" || bad "section label" "$(cat "$L1")"
grep -qF 'The spec is the contract for what it states' "$C1" && ! grep -qF 'The spec is the contract' "$F1" \
  && ok "a Phase 1 (Understand) line is run-wide: the command, not one lane" \
  || bad "Phase 1 routing" "$(grep -l 'The spec is the contract' "$C1" "$L1" "$F1")"
grep -qF 'Near-duplicate found: extend it' "$L1" && grep -qF 'Near-duplicate found: extend it' "$F1" \
  && ok "a lane line reaches a lane whose section is an ### heading too" \
  || bad "### routing" "$(grep -l 'Near-duplicate' "$C1" "$L1" "$F1")"
_carried_c1=$(sed -n '/Project-specific — carried/,$p' "$C1")
! grep -qF 'Phase 7 (Improved): learn-from-task queued.' <<<"$_carried_c1" \
  && ! grep -q '^```$' <<<"$_carried_c1" \
  && grep -qF 'Questions for the person go last' <<<"$_carried_c1" \
  && ok "from an old output template only the project's line moves, not the template" \
  || bad "fence carried whole" "$_carried_c1"
[ "$(grep -cF 'Read two siblings in the same layer' "$L1")" = "1" ] \
  && ok "the old procedure's own text was NOT copied in beside the lane's" \
  || bad "old procedure duplicated into the lane skill" "$(grep -c 'Read two siblings' "$L1")"
_lane_body_kept=1
while IFS= read -r _l; do
  [ -z "$_l" ] && continue
  grep -qxF -- "$_l" "$L1" || { _lane_body_kept=0; break; }
done < "$TD/sup1-lane.orig"
[ "$_lane_body_kept" -eq 1 ] && ok "every line of the lane skill itself is still there" \
  || bad "lane skill lost its own text" "$_l"
_pairs_bad=""
for _f in "$C1" "$L1" "$F1"; do
  _s=$(grep -c '^<!-- project-specific:start -->' "$_f"); _e=$(grep -c '^<!-- project-specific:end -->' "$_f")
  [ "$_s" -le 1 ] && [ "$_s" = "$_e" ] || _pairs_bad="$_pairs_bad ${_f##*/}($_s/$_e)"
done
[ -z "$_pairs_bad" ] && ok "no file carries more than one project-specific pair" || bad "marker pairs" "$_pairs_bad"
if [ -x "$REPO_ROOT/scripts/apply-anchors.sh" ]; then
  bash "$REPO_ROOT/scripts/apply-anchors.sh" "$S1" --apply >/dev/null 2>&1
  anc=$(bash "$REPO_ROOT/scripts/apply-anchors.sh" "$S1" --check 2>&1); arc=$?
  _c1_starts=$(grep -c '^<!-- project-specific:start -->' "$C1")
  ! grep -q 'MARKER-CORRUPT' <<<"$anc" && [ "$_c1_starts" -le 1 ] \
    && ok "apply-anchors.sh after the supersede: one clean block per file, no MARKER-CORRUPT" \
    || bad "apply-anchors after supersede" "rc=$arc $(printf '%s' "$anc" | grep -E 'CORRUPT|STALE' | head -3)"
  grep -qF '> - Our tenant rule: every query filters by the session tenant' "$C1" \
    && [ "$(grep -cF 'Our tenant rule: every query filters' "$C1")" = "1" ] \
    && ok "apply-anchors.sh keeps the carried block's hand-written line, once" \
    || bad "hand line after apply-anchors" "$(sed -n '/project-specific:start/,/project-specific:end/p' "$C1")"
fi
ls "$S1"/.claude/backups/merge-decide-*/.claude/commands/add-feature.md >/dev/null 2>&1 \
  && ls "$S1"/.claude/backups/merge-decide-*/.claude/skills/lane-backend/SKILL.md >/dev/null 2>&1 \
  && ok "every file written was backed up first" || bad "supersede backups"
grep -q 'Superseded procedures' "$S1/.claude/_merge-decisions.md" 2>/dev/null \
  && ok "the record names the replacement and where the lines went" || bad "supersede record"
grep -q '`delivery/commands/add-feature.md` → RESOLVED .*superseded by merge-decide.py.*backups:' "$S1/.claude/_refresh-decisions.md" 2>/dev/null \
  && grep -q '`delivery/skills/lane-backend/SKILL.md` → RESOLVED' "$S1/.claude/_refresh-decisions.md" \
  && ok "the ledger records the supersede (destinations + backups), so the next study does not reopen it" \
  || bad "supersede ledger" "$(cat "$S1/.claude/_refresh-decisions.md" 2>/dev/null | tail -4)"

say ""
say "fixture: no lane skill installed — the lane's lines stay with the command, nothing is lost"
S2="$TD/sup2"; sup_target "$S2"; rm -r "$S2/.claude/skills/lane-backend" "$S2/.claude/skills/lane-frontend"
python3 "$ENGINE" "$S2" --packs-root="$SP" --apply --no-git >/dev/null 2>&1
grep -qF 'pack: delivery' "$S2/.claude/commands/add-feature.md" \
  && grep -qF 'Our money modules mirror src/modules/orders/order.repository.ts' "$S2/.claude/commands/add-feature.md" \
  && ok "the command is the orchestrator and carries the lane lines itself" \
  || bad "no-lane supersede" "$(cat "$S2/.claude/commands/add-feature.md")"

say ""
say "fixture: a body nobody can trace to a lane is not replaced"
S3="$TD/sup3"; sup_target "$S3"
printf -- '---\ndescription: ours\n---\n\n# Our feature flow\n\nOur own feature flow, written here, about nothing a pack ships.\nStep one is ours.\nStep two is ours too.\n' \
  > "$S3/.claude/commands/add-feature.md"
cp "$S3/.claude/commands/add-feature.md" "$TD/sup3-cmd.orig"
python3 "$ENGINE" "$S3" --packs-root="$SP" --apply --no-git >/dev/null 2>&1
cmp -s "$S3/.claude/commands/add-feature.md" "$TD/sup3-cmd.orig" \
  && grep -q 'not proven' "$S3/.claude/_merge-decisions.md" \
  && ok "unproven lineage is DEFER, the file untouched" \
  || bad "unproven lineage must DEFER" "$(grep -i 'add-feature' "$S3/.claude/_merge-decisions.md" | head -2)"

say ""
say "fixture: an older copy of the orchestrator (no pack: line) is merged, not superseded"
S6="$TD/sup6"; sup_target "$S6"
grep -v '^pack: delivery$' "$SP/delivery/commands/add-feature.md" > "$S6/.claude/commands/add-feature.md"
cp "$S6/.claude/skills/lane-backend/SKILL.md" "$TD/sup6-lane.orig"
out26=$(python3 "$ENGINE" "$S6" --packs-root="$SP" --apply --no-git 2>&1); rc26=$?
[ $rc26 -eq 0 ] && ! grep -q 'SUPERSEDE ' <<<"$out26" \
  && cmp -s "$S6/.claude/skills/lane-backend/SKILL.md" "$TD/sup6-lane.orig" \
  && grep -qF 'The orchestrator: risk tier first' "$S6/.claude/commands/add-feature.md" \
  && ok "own lineage → MERGE path, exit 0, no lane touched, nothing of the command lost" \
  || bad "own-version branch" "rc=$rc26 $(printf '%s' "$out26" | grep -E 'SUPERSEDE|ENHANCE|ADJUST|DEFER|NO-OP' | head -3)"

say ""
say "fixture: a lane preset is installed as <name>.<pack>.md, never at the bare name"
S4="$TD/sup4"; mkdir -p "$S4/.claude/commands"
printf 'installed orchestrator\n' > "$S4/.claude/commands/add-feature.md"
cat > "$S4/.claude/_study-existing-report.md" <<'RPT'
## backend

### commands
  - `add-feature.md` — target MISSING / pack 40 lines (lane preset: installs as `add-feature.backend.md`) → **ADD**
RPT
if [ -f "$REPO_ROOT/templates/packs/backend/commands/add-feature.md" ]; then
  out24=$(bash "$REPO_ROOT/scripts/apply-study-decisions.sh" "$S4" --apply 2>&1)
  [ -f "$S4/.claude/commands/add-feature.backend.md" ] \
    && [ "$(cat "$S4/.claude/commands/add-feature.md")" = "installed orchestrator" ] \
    && ok "the backend preset landed as add-feature.backend.md and the bare name is untouched" \
    || bad "lane preset destination" "$(printf '%s' "$out24" | grep -i 'add-feature' | head -3)"
else
  bad "SKIPPED — templates/packs/backend/commands/add-feature.md is gone; update this fixture"
fi

say ""
say "fixture: study-existing reads a pre-delivery /add-feature as REPLACE-SUPERSEDED"
S5="$TD/sup5"; mkdir -p "$S5/.claude/commands" "$S5/.claude/skills"
printf -- '- track: backend\n' > "$S5/.claude/codebase-profile.md"
printf -- '---\ndescription: the September procedure\n---\n\n# /add-feature\n\nOld procedure.\n' \
  > "$S5/.claude/commands/add-feature.md"
out25=$(bash "$REPO_ROOT/scripts/study-existing.sh" "$S5" --stdout 2>/dev/null)
_sec_delivery=$(printf '%s\n' "$out25" | awk '/^## delivery$/{f=1;next} /^## /{f=0} f')
_sec_backend=$(printf '%s\n' "$out25" | awk '/^## backend$/{f=1;next} /^## /{f=0} f')
grep -q '`add-feature.md`.*\*\*REPLACE-SUPERSEDED\*\*' <<<"$_sec_delivery" \
  && ok "delivery is studied although the profile never listed it, and the old file is superseded" \
  || bad "delivery add-feature verdict" "$(printf '%s' "$_sec_delivery" | grep add-feature)"
grep -q 'installs as `add-feature.backend.md`.*\*\*ADD\*\*' <<<"$_sec_backend" \
  && ok "the backend preset is compared against add-feature.backend.md (an ADD here)" \
  || bad "backend preset row" "$(printf '%s' "$_sec_backend" | grep add-feature)"
grep -q '`lane-mobile/SKILL.md`.*DECLINED-TRACK-NOT-SELECTED' <<<"$_sec_delivery" \
  && grep -q '`lane-backend/SKILL.md`.*\*\*ADD\*\*' <<<"$_sec_delivery" \
  && ok "lane skills follow the stack tracks (backend proposed, mobile declined)" \
  || bad "lane skill selection" "$(printf '%s' "$_sec_delivery" | grep lane-)"

# ── 21. a rule's loading is never changed by a merge ────────────────────────────────────────
say ""
say "fixture: an always-loaded rule stays always-loaded; the pack's scope is listed for the person"
out26=$(python3 - "$ENGINE" <<'PYEOF'
import importlib.util, sys
spec = importlib.util.spec_from_file_location("md", sys.argv[1])
m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
pack = '---\npaths:\n  - "**/*.ts"\npaths-origin: pack-default-00000000\nname: r\ndescription: new\n---\n\nbody\n'
unscoped = '---\nname: r\ndescription: old\n---\n\nbody\n'
rec = {}
got = m.finish_frontmatter(pack, pack, "rules", "/nonexistent", None, unscoped, rec)
print("STAYS_ALWAYS" if "paths" not in got else "RESCOPED")
print("LISTED" if rec.get("scope_decision") == ["**/*.ts"] else "NOT_LISTED %r" % rec)
rec2 = {}
owner = '---\npaths:\n  - "apps/api/src/**"\nname: r\n---\n\nbody\n'
got2 = m.finish_frontmatter('---\nname: r\ndescription: new\n---\n\nbody\n', pack, "rules", "/nonexistent", None, owner, rec2)
print("OWNER_SCOPE_KEPT" if '- "apps/api/src/**"' in got2 else "OWNER_SCOPE_LOST")
print("NOTHING_TO_DECIDE" if "scope_decision" not in rec2 else "SPURIOUS_DECISION")
rec3 = {}
got3 = m.finish_frontmatter(pack, pack, "commands", "/nonexistent", None, unscoped, rec3)
print("NOT_A_RULE_UNTOUCHED" if "paths:" in got3 and "scope_decision" not in rec3 else "NON_RULE_CHANGED")
PYEOF
)
for want in STAYS_ALWAYS LISTED OWNER_SCOPE_KEPT NOTHING_TO_DECIDE NOT_A_RULE_UNTOUCHED; do
  grep -qx "$want" <<<"$out26" \
    && ok "rule loading: $want" || bad "rule loading: $want" "$(printf '%s' "$out26" | tr '\n' ' ')"
done

say ""
say "fixture: the engine run lists a rescoping it declined in the record"
RP="$TD/rule-packs"; mkdir -p "$RP/ui-ux/rules"
cat > "$RP/ui-ux/rules/ui-principles.md" <<'PACK'
---
paths:
  - "**/*.{ts,tsx}"
name: ui-principles
description: UI rules.
---

# UI principles

Every input has a label.
Every async surface has loading, empty and error states.
PACK
R1="$TD/rule1"; mkdir -p "$R1/.claude/rules"
cat > "$R1/.claude/rules/ui-principles.md" <<'TGT'
---
name: ui-principles
description: UI rules.
---

# UI principles

Every input has a label.
TGT
cat > "$R1/.claude/_study-existing-report.md" <<'RPT'
## ui-ux

### rules
  - `ui-principles.md` — target 8 / pack 12 lines → **MERGE**
RPT
python3 "$ENGINE" "$R1" --packs-root="$RP" --apply --no-git >/dev/null 2>&1
! grep -q '^paths:' "$R1/.claude/rules/ui-principles.md" \
  && grep -qF 'Every async surface has loading' "$R1/.claude/rules/ui-principles.md" \
  && ok "the pack's body arrived and the rule still loads on every turn" \
  || bad "always-loaded rule rescoped by the merge" "$(head -6 "$R1/.claude/rules/ui-principles.md")"
grep -q 'Decisions for you' "$R1/.claude/_merge-decisions.md" 2>/dev/null \
  && grep -qF '**/*.{ts,tsx}' "$R1/.claude/_merge-decisions.md" \
  && ok "the record lists the declined scope as a decision for the person" \
  || bad "scope decision not listed" "$(grep -A3 -i 'decision' "$R1/.claude/_merge-decisions.md" | head -6)"

# ── 22. a lens or a rule is written with deployed snippet links, and a second run is a no-op ─────
# rewrite_deployed covered commands and agents only. A merged lens kept the pack's
# `](../../../snippets/…)`, which is dead from `.claude/lenses/`, and the next refresh read the
# file as drift and OVERRODE it again (measured: `.claude/lenses/review-backend.md`).
say ""
say "fixture: a merged lens gets deployed links and converges"
LP="$TD/lens-packs"; mkdir -p "$LP/backend/lenses"
cat > "$LP/backend/lenses/review-backend.md" <<'PACK'
---
name: review-backend
---

# Backend review lens

Read [`proof-oracles.md`](../../../snippets/proof-oracles.md) before a verdict.

## Checks

Every handler validates its input at the boundary.
Every list endpoint is paged.
PACK
L22="$TD/lens1"; mkdir -p "$L22/.claude/lenses"
cat > "$L22/.claude/lenses/review-backend.md" <<'TGT'
---
name: review-backend
---

# Backend review lens

Read [`proof-oracles.md`](../templates/snippets/proof-oracles.md) before a verdict.

## Checks

Every handler validates its input at the boundary.

## Our tenant check

Every query in apps/api filters by the session tenant.
TGT
cat > "$L22/.claude/_study-existing-report.md" <<'RPT'
## backend

### lenses
  - `review-backend.md` — target 14 / pack 13 lines → **MERGE**
RPT
python3 "$ENGINE" "$L22" --packs-root="$LP" --apply --no-git >/dev/null 2>&1
grep -qF '](../templates/snippets/proof-oracles.md)' "$L22/.claude/lenses/review-backend.md" \
  && ! grep -qF '](../../../snippets/' "$L22/.claude/lenses/review-backend.md" \
  && ok "the merged lens links the snippets where they are installed" \
  || bad "lens deploy rewrite" "$(grep -n snippets "$L22/.claude/lenses/review-backend.md")"
cp "$L22/.claude/lenses/review-backend.md" "$TD/lens1.after"
out22b=$(python3 "$ENGINE" "$L22" --packs-root="$LP" --apply --no-git 2>&1)
cmp -s "$L22/.claude/lenses/review-backend.md" "$TD/lens1.after" \
  && grep -q 'Files written: *0' <<<"$out22b" \
  && ok "a second run writes nothing" \
  || bad "lens not converged" "$(printf '%s' "$out22b" | grep -E 'Files written|OVERRIDE|ADJUST' | head -3)"

# ── 23. a skill's sidecar the project edited is never written over ───────────────────────────
# The sidecar copy was `cp -R` over whatever was there, with no backup: a hand-written line in an
# installed `references/*.md` was lost on a real refresh. File by file now: a missing file is
# added, an older version we shipped is backed up and updated, the project's edit is kept.
SC_SRC="$REPO_ROOT/templates/packs/ui-ux/skills/ui-design-sweep"
if [ -f "$SC_SRC/SKILL.md" ] && [ -f "$SC_SRC/references/measured-from-the-render.md" ]; then
  say ""
  say "fixture: an edited sidecar is kept, the skill is added"
  W23="$TD/w23"; mkdir -p "$W23/.claude/skills/ui-design-sweep/references"
  { cat "$SC_SRC/references/measured-from-the-render.md"; printf '\nOur own render rule: every table is measured at 390 px.\n'; } \
    > "$W23/.claude/skills/ui-design-sweep/references/measured-from-the-render.md"
  cp "$W23/.claude/skills/ui-design-sweep/references/measured-from-the-render.md" "$TD/w23-sidecar.orig"
  cat > "$W23/.claude/_study-existing-report.md" <<'RPT'
## ui-ux

### skills
  - `ui-design-sweep/SKILL.md` — target MISSING / pack 5 lines → **ADD**
RPT
  out23=$(bash "$REPO_ROOT/scripts/apply-study-decisions.sh" "$W23" --apply 2>&1)
  grep -qF 'Our own render rule: every table is measured at 390 px.' \
      "$W23/.claude/skills/ui-design-sweep/references/measured-from-the-render.md" \
    && ok "the project's line in the sidecar survives the refresh" \
    || bad "edited sidecar overwritten" "$(diff "$TD/w23-sidecar.orig" "$W23/.claude/skills/ui-design-sweep/references/measured-from-the-render.md" | head -4)"
  grep -q 'sidecar-kept: .claude/skills/ui-design-sweep/references/measured-from-the-render.md' <<<"$out23" \
    && ok "and the run names it as kept" || bad "sidecar-kept not reported" "$(printf '%s' "$out23" | grep sidecar)"
  [ -f "$W23/.claude/skills/ui-design-sweep/SKILL.md" ] && ok "the skill itself was added" || bad "skill ADD"
else
  bad "SKIPPED — ui-ux/skills/ui-design-sweep or its reference file is gone; update § 23"
fi

# ── 24. a pack line the project replaced does not come back beside the project's ─────────────
# MEASURED on a real refresh of an always-loaded rule: the project had replaced "type DELETE to
# confirm or a 5-second undo", "320 / 768 / 1280 breakpoints" and "page lists over 50 items" with
# its own rules; the weave returned each generic line next to the project's — two answers to one
# question. Without history the pack line paired with the project's own line goes; with the
# version the copy was made from, every pack line the project took out stays out.
say ""
say "fixture: a section the project rewrote keeps the project's answer only"
WP="$TD/weave-packs"; mkdir -p "$WP/ui-ux/rules"
cat > "$WP/ui-ux/rules/ui.md" <<'PACK'
---
name: ui
---

# UI

## Should

- Use 3 baseline breakpoints: 320, 768, 1280.
- Run inline validation on blur.
- Add Lighthouse CI to every pull request.
PACK
W24="$TD/w24"; mkdir -p "$W24/.claude/rules"
cat > "$W24/.claude/rules/ui.md" <<'TGT'
---
name: ui
---

# UI

## Should

- Breakpoints come from theme.css; check a screen at 390 and 1440.
- Run inline validation on blur.
TGT
cat > "$W24/.claude/_study-existing-report.md" <<'RPT'
## ui-ux

### rules
  - `ui.md` — target 10 / pack 11 lines → **MERGE**
RPT
python3 "$ENGINE" "$W24" --packs-root="$WP" --apply --no-git >/dev/null 2>&1
R24="$W24/.claude/rules/ui.md"
grep -qF 'Breakpoints come from theme.css' "$R24" && ! grep -qF 'Use 3 baseline breakpoints' "$R24" \
  && ok "the generic line the project replaced did not come back" \
  || bad "replaced pack line returned" "$(cat "$R24")"
[ "$(grep -n 'Breakpoints come from' "$R24" | cut -d: -f1)" -lt "$(grep -n 'Run inline validation' "$R24" | cut -d: -f1)" ] \
  && ok "the project's line stays where it stood (first under the heading)" \
  || bad "project line moved" "$(cat "$R24")"
out24=$(python3 - "$ENGINE" <<'PYEOF'
import importlib.util, sys
spec = importlib.util.spec_from_file_location("md", sys.argv[1])
m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
class C:
    def wrote(self, l): return "theme.css" not in l
pack = ["## Should", "", "- Use 3 baseline breakpoints: 320, 768, 1280.", "- Run inline validation on blur.",
        "- Add Lighthouse CI to every pull request.", "- Name every new pack rule.", ""]
tgt = ["## Should", "", "- Breakpoints come from theme.css; check a screen at 390 and 1440.",
       "- Run inline validation on blur.", ""]
base = {m.canon(l) for l in pack[:5]}
got = m.weave_section(pack, tgt, C(), base)
print("DELETED_STAYS_OUT" if not any("Lighthouse" in l for l in got) else "DELETED_BACK")
print("NEW_PACK_LINE_ARRIVES" if any("Name every new pack rule" in l for l in got) else "NEW_LINE_LOST")
print("REPLACED_STAYS_OUT" if not any("320, 768" in l for l in got) else "REPLACED_BACK")
PYEOF
)
for want in DELETED_STAYS_OUT NEW_PACK_LINE_ARRIVES REPLACED_STAYS_OUT; do
  grep -qx "$want" <<<"$out24" && ok "with the base version: $want" \
    || bad "with the base version: $want" "$(printf '%s' "$out24" | tr '\n' ' ')"
done

# ── 25. a refresh is a three-way merge: what the project changed or removed stays out ────────
# MEASURED on a project's refresh: the two-way weave put back, beside the project's own answers,
# the pack's REWORDED successors of rules the project had rewritten or removed — "dated TODO",
# "read more, or ask", "Boy Scout", an advisory length cap, "print the brief and wait for the OK",
# and a line naming a rule file the project had deleted. Against the base (the pack version the
# copy was made from) each of those is a change both sides made to one line: the project keeps it.
say ""
say "fixture: reworded pack successors of lines the project changed or removed stay out"
M3P="$TD/m3-packs"; M3B="$TD/m3-base"
mkdir -p "$M3P/code-quality/rules" "$M3B/code-quality/rules" "$M3P/backend/commands" "$M3B/backend/commands"
cat > "$M3B/code-quality/rules/quality.md" <<'BASE'
---
name: quality
description: Quality rules.
---

# Quality

> **Hard rule.** Functions stay under the cap; TODOs are forbidden.

## Must

- Read more, or ask, before editing.
- Boy Scout Rule: leave the code cleaner than you found it.
- No cap configured: the length rule is advisory.
- See `rules/migration-frontend.md` for the V1 anti-pattern.
- Name things well.
BASE
cat > "$M3P/code-quality/rules/quality.md" <<'PACK'
---
name: quality
description: Quality rules, sharper.
---

# Quality

> **Hard rule.** Functions stay under the configured cap (`THR-FN-LEN`); undated or unowned TODOs are forbidden.

## Must

- Read more, or ask the person, before editing.
- Boy Scout Rule (reworded): leave every file you touch cleaner than you found it.
- No cap configured → the length rule is advisory; say so in the report.
- See `rules/migration-frontend.md` for the V1 anti-pattern it names.
- Name things well.
- Keep business logic in pure functions where you can.
PACK
cat > "$M3B/backend/commands/fix.md" <<'BASE'
---
description: Fix a bug.
---

# /fix

## Steps

1. Reproduce it with a failing test.
2. The agent ONLY asks the user when the fault cannot be reproduced.
3. Fix the root cause.

## After

- Add the regression test to the suite.
BASE
cat > "$M3P/backend/commands/fix.md" <<'PACK'
---
description: Fix a bug.
---

# /fix

## Steps

1. Reproduce it with a failing test.
2. The agent asks the user, before any code: print the brief and wait for the OK.
3. Fix the root cause.

## After

- Add the regression test to the suite, named for the bug it holds.
PACK
W25="$TD/w25"; mkdir -p "$W25/.claude/rules" "$W25/.claude/commands" "$W25/apps/api/src"
cat > "$W25/.claude/rules/quality.md" <<'TGT'
---
name: quality
description: Quality rules.
paths:
  - "apps/api/src/**"
---

# Quality

> **Hard rule.** Functions stay under 150 lines; a TODO in source is forbidden (here none).

## Must

- Read more before editing.
- Clean-up of what was wrong before you is its own commit.
- Name things well.
TGT
cat > "$W25/.claude/commands/fix.md" <<'TGT'
---
description: Fix a bug.
---

# /fix

## Steps

1. Reproduce it with a failing test.
3. Fix the root cause.

## After

- Add the regression test to the suite.
TGT
cat > "$W25/.claude/_study-existing-report.md" <<'RPT'
## code-quality

### rules
  - `quality.md` — target 14 / pack 16 lines → **MERGE**

## backend

### commands
  - `fix.md` — target 9 / pack 10 lines → **MERGE**
RPT
cp -R "$W25" "$TD/w25-nohist"
out25=$(python3 "$ENGINE" "$W25" --packs-root="$M3P" --base-root="$M3B" --apply --no-git 2>&1); rc25=$?
Q25="$W25/.claude/rules/quality.md"; F25="$W25/.claude/commands/fix.md"
[ $rc25 -eq 0 ] && ok "engine exited 0" || bad "three-way exit" "rc=$rc25 $(printf '%s' "$out25" | tail -5)"
_back=""
for pat in 'THR-FN-LEN' 'or ask the person' 'Boy Scout' 'advisory' 'migration-frontend' 'wait for the OK'; do
  grep -qF "$pat" "$Q25" "$F25" && _back="$_back [$pat]"
done
[ -z "$_back" ] && ok "no reworded successor of a line the project changed or removed came back" \
  || bad "pack successors came back" "$_back"
grep -qF 'Read more before editing.' "$Q25" && grep -qF 'Clean-up of what was wrong before you is its own commit.' "$Q25" \
  && grep -qF '(here none)' "$Q25" && ok "every line the project wrote is there" || bad "project lines" "$(cat "$Q25")"
grep -qF 'Keep business logic in pure functions where you can.' "$Q25" \
  && grep -qF 'named for the bug it holds.' "$F25" \
  && ok "what the pack changed and the project did not touch arrives" || bad "pack changes" "$(cat "$Q25" "$F25")"
grep -qF 'description: Quality rules, sharper.' "$Q25" && grep -qF '  - "apps/api/src/**"' "$Q25" \
  && ok "frontmatter merged by key: the pack's description, the project's paths: block" \
  || bad "frontmatter by key" "$(head -8 "$Q25")"
python3 "$ENGINE" --check-frontmatter="$W25" >/dev/null 2>&1 \
  && ok "every frontmatter still parses as a mapping" || bad "frontmatter gate" "$(python3 "$ENGINE" --check-frontmatter="$W25")"
grep -q 'Decisions for you — pack changes to lines the project changed' "$W25/.claude/_merge-decisions.md" \
  && grep -qF 'wait for the OK' "$W25/.claude/_merge-decisions.md" \
  && ok "each conflict is listed for a person, the pack's side shown" \
  || bad "conflicts not listed" "$(grep -A4 'Decisions for you' "$W25/.claude/_merge-decisions.md" | head -8)"
grep -q '`code-quality/rules/quality.md` → RESOLVED .*conflict(s) kept the project' "$W25/.claude/_refresh-decisions.md" \
  && ok "the ledger row carries the conflicts, so they outlive the run's record" \
  || bad "ledger row" "$(cat "$W25/.claude/_refresh-decisions.md" 2>/dev/null | tail -3)"

say ""
say "fixture: no exact base to merge against — a file the project edited is not woven, it is listed"
N25="$TD/w25-nohist"; cp "$N25/.claude/rules/quality.md" "$TD/w25-q.orig"
python3 "$ENGINE" "$N25" --packs-root="$M3P" --apply --no-git >/dev/null 2>&1
cmp -s "$N25/.claude/rules/quality.md" "$TD/w25-q.orig" \
  && grep -q 'no exact base to merge against' "$N25/.claude/_merge-decisions.md" \
  && grep -q '`.claude/rules/quality.md` — 7 line(s)' "$N25/.claude/_merge-decisions.md" \
  && ok "the file is untouched and the pack's lines are listed for a person" \
  || bad "no-history edited file" "$(diff "$TD/w25-q.orig" "$N25/.claude/rules/quality.md" | head -4)"

say ""
say "fixture: the frontmatter gate refuses a value line under no key"
G25="$TD/g25"; mkdir -p "$G25/.claude/rules"
printf -- '---\n  - "apps/api/src/**"\nname: broken\n---\n\nbody\n' > "$G25/.claude/rules/broken.md"
out25g=$(python3 "$ENGINE" --check-frontmatter="$G25" 2>&1)
grep -q 'BROKEN  .claude/rules/broken.md' <<<"$out25g" \
  && ok "a list item before any key is reported BROKEN" || bad "frontmatter gate missed a broken file"

say ""
say "fixture: the base is EXACT — the project's own line survives a pack that later mined it (Q5)"
# The pack's v2 copied the project's line in; v3 reworded it. The version sharing the most lines
# with the project's file is v2, and taking it as the base would read the project's line as pack
# text it left alone and replace it with v3's wording. The exact base is v1: the version the
# project's install commit equals, and the only one that existed when it was made.
Q5="$TD/q5"; mkdir -p "$Q5/packs/code-quality/rules" "$Q5/t1/.claude/rules"
_g() { local d="$1" when="$2"; shift 2
  GIT_AUTHOR_DATE="$when" GIT_COMMITTER_DATE="$when" git -C "$d" -c user.name=t -c user.email=t@t \
    -c core.hooksPath=/dev/null -c commit.gpgsign=false "$@" >/dev/null 2>&1; }
_q5v1='---
name: quality
description: Quality rules.
---

# Quality

## Must

- Read more before editing.
- Validate inputs at the boundary.

## Should

- Name things well.'
_q5p='- Keep each commit to one concern.'
_q5v2=$(printf '%s\n' "$_q5v1" | perl -pe 's/^(- Read more before editing\.)$/$1\n- Keep each commit to one concern./')
_q5v3=$(printf '%s\n' "$_q5v2" | perl -pe 's/^- Keep each commit to one concern\.$/- Keep each commit small./;
  s/^- Name things well\.$/- Name things for what they mean.\n- Prefer pure functions./')
QP="$Q5/packs/code-quality/rules/quality.md"
git -C "$Q5/packs" init -q
printf '%s\n' "$_q5v1" > "$QP"; _g "$Q5/packs" 2026-01-01T00:00:00 add -A; _g "$Q5/packs" 2026-01-01T00:00:00 commit -m v1
printf '%s\n' "$_q5v2" > "$QP"; _g "$Q5/packs" 2026-04-01T00:00:00 commit -am v2
printf '%s\n' "$_q5v3" > "$QP"; _g "$Q5/packs" 2026-05-01T00:00:00 commit -am v3
QT="$Q5/t1/.claude/rules/quality.md"
git -C "$Q5/t1" init -q
printf '%s\n' "$_q5v1" > "$QT"; _g "$Q5/t1" 2026-02-01T00:00:00 add -A; _g "$Q5/t1" 2026-02-01T00:00:00 commit -m install
printf '%s\n' "$_q5v2" > "$QT"; _g "$Q5/t1" 2026-03-01T00:00:00 commit -am "our own line"
printf '## code-quality\n\n### rules\n  - `quality.md` — target 14 / pack 15 lines → **MERGE**\n' \
  > "$Q5/t1/.claude/_study-existing-report.md"
cp -R "$Q5/t1" "$Q5/t2"
python3 "$ENGINE" "$Q5/t1" --packs-root="$Q5/packs" --apply --no-git >/dev/null 2>&1
grep -qxF -- "$_q5p" "$QT" && grep -qxF -- '- Prefer pure functions.' "$QT" \
  && grep -qxF -- '- Name things for what they mean.' "$QT" \
  && ok "the project's line is kept and the pack's other changes arrive (base = the install's v1)" \
  || bad "Q5 mined line" "$(cat "$QT")"
# Same pack history; this time the project was installed from v2, so the line IS untouched pack
# text: the exact base is v2 and v3's rewording is a clean pack update.
QT2="$Q5/t2/.claude/rules/quality.md"
git -C "$Q5/t2" checkout -q --orphan fresh; printf '%s\n' "$_q5v2" > "$QT2"
_g "$Q5/t2" 2026-04-02T00:00:00 add -A; _g "$Q5/t2" 2026-04-02T00:00:00 commit -m "install from v2"
python3 "$ENGINE" "$Q5/t2" --packs-root="$Q5/packs" --apply --no-git >/dev/null 2>&1
cmp -s "$QT2" "$QP" \
  && ok "untouched old pack text becomes the pack's new text (base = v2, the install's version)" \
  || bad "Q5 clean update" "$(diff "$QP" "$QT2" | head -6)"

say ""
say "fixture: a pack section added beside the project's block arrives; a section the project covers is listed (Q4-b, R2-r3)"
q4out=$(python3 - "$ENGINE" <<'DRIVER' 2>&1
import importlib.util, sys
spec = importlib.util.spec_from_file_location("md", sys.argv[1])
md = importlib.util.module_from_spec(spec); spec.loader.exec_module(md)
base = "# Agent\n\n## Scope\n\n- one\n- two\n\n## Output\n\n- the verdict\n"
block = ("<!-- project-specific:start -->\n## Project-specific\n\n- Our tests run with the stage-two lane.\n"
         "<!-- project-specific:end -->\n")
ours = base.replace("- two\n\n", "- two\n\n" + block + "\n")
# The pack rewords the line the block follows AND adds its section there: one diff3 hunk, in which
# the block, left in, would be the project's side and win.
theirs = base.replace("- two\n\n", "- two, said better.\n\n## Routing\n\n- A live route goes to the endpoint tester.\n\n")
res, conf, err = md.merge3(ours, base, theirs)
assert err is None, err
print("Q4B-SECTION" if "- A live route goes to the endpoint tester." in res else "Q4B-LOST")
print("Q4B-BLOCK" if block.strip() in res else "Q4B-BLOCK-LOST")
print("Q4B-CONFLICTS=%d" % len(conf))
print("Q4B-REWORD" if "- two, said better." in res else "Q4B-REWORD-LOST")
# R2-r3: the project wrote its own brief section; the pack adds another one for the same step.
base2 = "# /fix\n\n## Steps\n\n### Reproduce\n\n- Write the failing test.\n\n## After\n\n- Done.\n"
ours2 = base2.replace("## After", "### The study and the brief\n\n- The OK on the brief is the one approval.\n\n## After")
theirs2 = base2.replace("## After", "### Is it a bug? Then the brief (before any code)\n\n- Print it and wait for the OK.\n\n## After")
res2, conf2, err2 = md.merge3(ours2, base2, theirs2)
print("R2-KEPT" if "- The OK on the brief is the one approval." in res2 else "R2-OURS-LOST")
print("R2-HELD" if "wait for the OK" not in res2 else "R2-TWO-BRIEFS")
print("R2-LISTED" if any("wait for the OK" in t for t, _o in conf2) else "R2-UNLISTED")
# The held section ends where the PACK's section ends: a project line a conflict kept right
# below it (no heading between) stays. MEASURED: an end read off the result took 61 lines.
res3, held3 = md._hold_covered_sections(
    "# A\n\n### The brief first\n\n- Print it.\n- Our own line a conflict kept.\n",
    "# A\n\n### Our brief\n\n- Our own line a conflict kept.\n", "# A\n",
    "# A\n\n### The brief first\n\n- Print it.\n\n### Next\n")
# The block goes back after the line it followed even when that line occurs twice: after a code
# block's CLOSING fence, never inside the block after its opening one (MEASURED: /eval).
F = chr(96) * 3   # a fence, spelled so the shell's $( ) around this here-doc never sees a backtick
base4 = "# E\n\nLoop:\n\n" + F + "\na\nb\n" + F + "\n\n## Scope\n\n- x\n"
ours4 = base4.replace(F + "\n\n## Scope", F + "\n\n" + block + "\n## Scope")
res4, _c4, _e4 = md.merge3(ours4, base4, base4.replace("- x\n", "- x2\n"))
l4 = res4.split("\n")
fences = [i for i, x in enumerate(l4) if x == F]
print("Q4B-FENCE" if len(fences) == 2 and l4.index("<!-- project-specific:start -->") > fences[1]
      and "- x2" in l4 else "Q4B-IN-FENCE")
# A line the installer spelled differently from the base, its link dead where the base's resolves,
# is the base's line: the pack's later change to it arrives, it is not a clash kept as the project's.
import os, tempfile
D = tempfile.mkdtemp(dir=os.environ.get("TMPDIR"))
os.makedirs(D + "/snippets"); os.makedirs(D + "/a/b"); open(D + "/snippets/c.md", "w").close()
base5 = "# S\n\nContract: [c](../../snippets/c.md). Pre.\n\n## Steps\n\n- one\n"
ours5 = base5.replace("../../snippets/c.md", "../../../../snippets/c.md")
theirs5 = base5.replace("Contract: [c](../../snippets/c.md). Pre.", "Contract: [c](../../snippets/c.md). Pre, and post.")
res5, c5, _e5 = md.merge3(ours5, base5, theirs5, D + "/a/b/x.md")
print("SPELL-CLEAN" if not c5 and "Pre, and post." in res5 else "SPELL-CLASH")
# Q2-a: the project moved a citation from the home folder to its own copy. Both resolve, to two
# files: the project's spelling is written, whether or not the pack changed the line.
H = tempfile.mkdtemp(dir=os.environ.get("TMPDIR"))
os.makedirs(H + "/.claude/templates/snippets"); open(H + "/.claude/templates/snippets/t.md", "w").close()
os.makedirs(D + "/a/templates/snippets"); open(D + "/a/templates/snippets/t.md", "w").close()
os.environ["HOME"] = H
base6 = "# S\n\n- Levels: see [t](~/.claude/templates/snippets/t.md).\n\n## Steps\n\n- one\n"
ours6 = base6.replace("~/.claude/templates/snippets/t.md", "../templates/snippets/t.md")
r6a, c6a, _e = md.merge3(ours6, base6, base6.replace("- one", "- one, two"), D + "/a/b/x.md")
r6b, c6b, _e = md.merge3(ours6, base6, base6.replace("- Levels: see", "- The levels: see"), D + "/a/b/x.md")
print("SPELL-KEPT" if "(../templates/snippets/t.md)" in r6a and "~/.claude" not in r6a
      and "(../templates/snippets/t.md)" in r6b and "~/.claude" not in r6b and c6b else "SPELL-REVERTED")
# The block's neighbour reworded by the pack: it goes back where apply-anchors puts a block
# (before the first `## `), never at the end where an odd fence count hides it.
base7 = "# T\n\nIntro.\n\n## A\n\n- a\n\nEnd line.\n"
ours7 = base7 + "\n" + block
r7, _c7, _e7 = md.merge3(ours7, base7, base7.replace("End line.", "End line, reworded."))
l7 = r7.split("\n")
print("Q4B-TOP" if l7.index("<!-- project-specific:start -->") < l7.index("## A") and "End line, reworded." in l7 else "Q4B-END")
# A line still spelled as the installed version had it (the installer retargeted a probe root)
# is the installer's spelling: the pack's later change to it arrives, it is not a clash.
base8 = "# P\n\n- Probe: `rg -n foo src/`\n\n## Next\n\n- one\n"
inst8 = base8.replace("src/", "apps/")
r8, c8, _e8 = md.merge3(inst8, base8, base8.replace("rg -n foo src/", "rg -n foo src/ --type ts"), None, inst8)
print("SPELL-INSTALLED" if not c8 and "--type ts" in r8 else "SPELL-INSTALLED-CLASH")
# ...and where the pack left that line alone, the file keeps its own spelling (compared
# normalised, written as it is): only the pack's other change arrives.
r9, c9, _e9 = md.merge3(inst8, base8, base8.replace("- one", "- one, two"), None, inst8)
print("SPELL-WRITTEN-BACK" if not c9 and "`rg -n foo apps/`" in r9 and "src/" not in r9 and "- one, two" in r9 else "SPELL-WRITTEN-BASE")
print("R2-NO-SWALLOW" if "- Our own line a conflict kept." in res3 and "- Print it." not in res3 else "R2-SWALLOWED")
DRIVER
)
for k in Q4B-SECTION Q4B-BLOCK Q4B-CONFLICTS=0 Q4B-REWORD Q4B-FENCE Q4B-TOP SPELL-CLEAN SPELL-KEPT SPELL-INSTALLED SPELL-WRITTEN-BACK R2-KEPT R2-HELD R2-LISTED R2-NO-SWALLOW; do
  grep -qx "$k" <<<"$q4out" && ok "merge3: $k" || bad "merge3: $k" "$q4out"
done

say ""
say "fixture: a reviewer's findings clause arrives whatever the row's verdict (B1-r4)"
# /task's closure check refuses a review with no `refract/findings/v1` object, and a reviewer
# whose body was kept (it was longer than the pack's) or deferred (no exact base) never got the
# clause: every card touching its area was refused. The clause is a contract paragraph: inserted
# under its heading if absent, no project line touched; a deferred row's ledger line says DEFER.
B4="$TD/b4"; mkdir -p "$B4/packs/backend/agents" "$B4/long/.claude/agents" "$B4/def/.claude/agents"
_b4v1='---
name: api-reviewer
description: Reviews APIs.
---

# api-reviewer

## Scope

- Every route.

## Output

```
/api-reviewer — <scope>
```'
_b4clause='**Under a run record (`/task`).** When your brief names a `run_id`, end your final message with
ONE JSON object: `{"schema": "refract/findings/v1", "run_id": "<run_id>", "lens": "api", "findings": []}`.'
BP="$B4/packs/backend/agents/api-reviewer.md"
git -C "$B4/packs" init -q
printf '%s\n' "$_b4v1" > "$BP"; _g "$B4/packs" 2026-01-01T00:00:00 add -A; _g "$B4/packs" 2026-01-01T00:00:00 commit -m v1
printf '%s\n' "$_b4v1" | perl -pe 's/^## Output$/## Output\n\n'"$(printf '%s' "$_b4clause" | perl -pe 's/\n/\\n/g; s/([\$\@\/])/\\$1/g')"'/' > "$BP"
_g "$B4/packs" 2026-05-01T00:00:00 commit -am "findings clause"
# The long one: installed from v1, then the project wrote 40 lines of its own.
BL="$B4/long/.claude/agents/api-reviewer.md"
git -C "$B4/long" init -q
printf '%s\n' "$_b4v1" > "$BL"; _g "$B4/long" 2026-02-01T00:00:00 add -A; _g "$B4/long" 2026-02-01T00:00:00 commit -m install
{ printf '%s\n' "$_b4v1" | sed 's/^- Every route\.$/- Every route, and every webhook this project receives./'
  i=0; while [ $i -lt 40 ]; do printf -- '- Our rule %s: a check this project added.\n' "$i"; i=$((i+1)); done; } > "$BL"
_g "$B4/long" 2026-03-01T00:00:00 commit -am "our own review rules"
# The deferred one: no history (copied in by hand), the project edited a line.
BD="$B4/def/.claude/agents/api-reviewer.md"
printf '%s\n' "$_b4v1" | sed 's/^- Every route\.$/- Every route we own./' > "$BD"
printf -- '- `backend/agents/api-reviewer.md` → RESOLVED (2026-09-01, pack@deadbeef) — auto-merge3 in September\n' \
  > "$B4/def/.claude/_refresh-decisions.md"
for t in long def; do
  printf '## backend\n\n### agents\n  - `api-reviewer.md` — target 50 / pack 18 lines → **MERGE**\n' > "$B4/$t/.claude/_study-existing-report.md"
done
cp "$BL" "$TD/b4-long.orig"; cp "$BD" "$TD/b4-def.orig"
python3 "$ENGINE" "$B4/long" --packs-root="$B4/packs" --apply --no-git >/dev/null 2>&1
python3 "$ENGINE" "$B4/def" --packs-root="$B4/packs" --apply --no-git >/dev/null 2>&1
_b4_kept() {  # every line of $1 is still in $2, in order
  python3 -c 'import sys; a=[l for l in open(sys.argv[1]).read().split("\n") if l.strip()]; b=open(sys.argv[2]).read().split("\n"); i=0
for l in b:
    if i < len(a) and l == a[i]: i += 1
sys.exit(0 if i == len(a) else 1)' "$1" "$2"; }
grep -q 'refract/findings/v1' "$BL" && _b4_kept "$TD/b4-long.orig" "$BL" \
  && ok "a reviewer longer than the pack is merged: the clause arrives, all 41 project lines stay" \
  || bad "long reviewer" "$(grep -c findings "$BL") $(diff "$TD/b4-long.orig" "$BL" | head -5)"
[ "$(grep -c 'refract/findings/v1' "$BD")" = "1" ] && _b4_kept "$TD/b4-def.orig" "$BD" \
  && awk '/^## Output$/{o=1} o&&/refract\/findings\/v1/{f=1} END{exit !f}' "$BD" \
  && ok "a deferred reviewer gets the clause under its Output heading, no project line touched" \
  || bad "deferred reviewer" "$(diff "$TD/b4-def.orig" "$BD" | head -6)"
grep -q '`backend/agents/api-reviewer.md` → DEFER' "$B4/def/.claude/_refresh-decisions.md" \
  && ! grep -q '→ RESOLVED (2026-09-01' "$B4/def/.claude/_refresh-decisions.md" \
  && grep -q 'Contract sections added' "$B4/def/.claude/_merge-decisions.md" \
  && ok "the deferred row's ledger line says DEFER, not the stale September stamp; the record lists the clause" \
  || bad "deferred ledger row" "$(cat "$B4/def/.claude/_refresh-decisions.md")"
cp "$B4/def/.claude/_refresh-decisions.md" "$TD/b4-ledger.1"; cp "$BD" "$TD/b4-def.1"
python3 "$ENGINE" "$B4/def" --packs-root="$B4/packs" --apply --no-git >/dev/null 2>&1
cmp -s "$TD/b4-ledger.1" "$B4/def/.claude/_refresh-decisions.md" && cmp -s "$TD/b4-def.1" "$BD" \
  && ok "a second run changes neither the deferred file nor its ledger line" \
  || bad "second run" "$(diff "$TD/b4-ledger.1" "$B4/def/.claude/_refresh-decisions.md")"

say ""
say "fixture: the findings clause goes under the project's own Output heading, or before Related (N1-r5)"
n1out=$(python3 - "$ENGINE" <<'DRIVER' 2>&1
import importlib.util, sys
spec = importlib.util.spec_from_file_location("md", sys.argv[1])
md = importlib.util.module_from_spec(spec); spec.loader.exec_module(md)
F = chr(96) * 3
pack = ("# r\n\n## Output\n\n**Under a run record (`/task`).** End with ONE `refract/findings/v1` object.\n\n"
        + F + "\n/r — <scope>\n" + F + "\n\n## Related\n\n- x\n")
a = "# r\n\n## Output format\n\n" + F + "\n/r — ours\n" + F + "\n\n## Related\n\n- x\n"
ra, ka = md.add_missing_contracts(a, pack)
la = ra.split("\n")
c = next(i for i, l in enumerate(la) if "refract/findings/v1" in l)
print("N1-UNDER-OUTPUT-FORMAT" if ka and la.index("## Output format") < c < la.index(F)
      and la.count("## Output") == 0 else "N1-WRONG-PLACE")
b = "# r\n\n## Steps\n\n- one\n\n## Related\n\n- x\n"
rb, kb = md.add_missing_contracts(b, pack)
lb = rb.split("\n")
print("N1-BEFORE-RELATED" if kb and lb.index("## Output") < lb.index("## Related") else "N1-AFTER-RELATED")
DRIVER
)
for k in N1-UNDER-OUTPUT-FORMAT N1-BEFORE-RELATED; do
  grep -qx "$k" <<<"$n1out" && ok "contract: $k" || bad "contract: $k" "$n1out"
done

say ""
say "fixture: a probe the installer moved onto the project's root keeps it when the pack rewords it (N2-r5)"
N2="$TD/n2"; mkdir -p "$N2/apps/web" "$N2/.claude/agents"; git -C "$N2" init -q
n2out=$(python3 - "$ENGINE" "$N2" <<'DRIVER' 2>&1
import importlib.util, sys
spec = importlib.util.spec_from_file_location("md", sys.argv[1])
md = importlib.util.module_from_spec(spec); spec.loader.exec_module(md)
tgt = sys.argv[2] + "/.claude/agents/ui.md"
base = "# ui\n\n## Probes\n\n  rg \"color:\" src/\n  rg \"fetch\\(\" src/components/\n\n## End\n\n- one\n"
inst = base.replace(" src/", " apps/")
theirs = base.replace("rg \"color:\" src/", "rg -n \"color:\" src/").replace("src/components/", "src/components/ src/pages/")
r, c, e = md.merge3(inst, base, theirs, tgt, inst)
print("N2-KEPT-ROOT" if "rg -n \"color:\" apps/" in r and "apps/components/ apps/pages/" in r and " src/" not in r and not c else "N2-BACK-TO-SRC:" + r)
# A conflict that keeps the project's side keeps its spelling too, and the record shows it so.
base2 = "# ui\n\n## Probes\n\n  rg a src/\n  rg b src/\n\n## End\n\n- one\n"
inst2 = base2.replace(" src/", " apps/")
ours2 = inst2.replace("  rg b apps/\n", "  rg b apps/\n  rg ours apps/\n")
theirs2 = base2.replace("  rg a src/\n  rg b src/\n", "  rg -n a src/\n")
r2, c2, e2 = md.merge3(ours2, base2, theirs2, tgt, inst2)
print("N2-CONFLICT-KEPT-ROOT" if c2 and "  rg a apps/" in r2 and "  rg b apps/" in r2 and "rg a src/" not in r2
      and all("src/" not in o for _t, o in c2) else "N2-CONFLICT-SRC:" + r2 + repr(c2))
DRIVER
)
grep -qx "N2-KEPT-ROOT" <<<"$n2out" && ok "the pack's reworded probes search the project's apps/, not src/" || bad "N2 probe root" "$n2out"
grep -qx "N2-CONFLICT-KEPT-ROOT" <<<"$n2out" && ok "a conflict-kept probe keeps apps/, in the file and in the record" || bad "N2 conflict probe root" "$n2out"

say ""
say "fixture: three runs on one input — runs 2 and 3 write and back up nothing (R1-r5)"
L5="$TD/l5"; mkdir -p "$L5/.claude/hooks" "$L5/packs/alpha/commands" "$L5/base/alpha/commands" "$L5/.claude/commands"
printf '{\n  "hooks": { "PreToolUse": [ { "matcher": "Edit|Write|MultiEdit", "hooks": [ { "type": "command", "command": ".claude/hooks/test-lock.sh" } ] } ] }\n}\n' > "$L5/.claude/settings.json"
printf -- '---\nname: one\n---\n\n# one\n\n- pack line.\n- pack line two, reworded.\n' > "$L5/packs/alpha/commands/one.md"
printf -- '---\nname: one\n---\n\n# one\n\n- pack line.\n- pack line two.\n' > "$L5/base/alpha/commands/one.md"
printf -- '---\nname: one\n---\n\n# one\n\n- pack line.\n- pack line two.\n- our own line.\n' > "$L5/.claude/commands/one.md"
printf -- '---\nname: two\n---\n\n# two\n\n- pack line.\n' > "$L5/packs/alpha/commands/two.md"
printf -- '---\nname: two\n---\n\n# two\n\n- our version.\n' > "$L5/.claude/commands/two.md"
printf '## alpha\n\n### commands\n  - `one.md` — target 9 / pack 8 lines → **MERGE**\n  - `two.md` — target 6 / pack 6 lines → **MERGE**\n' > "$TD/l5-report.md"
_l5run() {
  bash "$REPO_ROOT/scripts/apply-baseline-sync.sh" "$L5" --apply >>"$TD/l5-bsync.log" 2>&1
  python3 "$ENGINE" "$L5" --packs-root="$L5/packs" --base-root="$L5/base" --report="$TD/l5-report.md" --apply --no-git >/dev/null 2>&1
}
_l5run
cp "$L5/.claude/_refresh-decisions.md" "$TD/l5-ledger.1"; _b1=$(ls "$L5/.claude/backups" | wc -l | tr -d ' ')
_l5run; cp "$L5/.claude/_refresh-decisions.md" "$TD/l5-ledger.2"; _b2=$(ls "$L5/.claude/backups" | wc -l | tr -d ' ')
_l5run; _b3=$(ls "$L5/.claude/backups" | wc -l | tr -d ' ')
grep -q '`settings/hooks` → PROPOSED' "$TD/l5-ledger.1" && grep -q '`alpha/commands/two.md` → DEFER' "$TD/l5-ledger.1" \
  && ok "run 1 records the proposal and the deferred row" || bad "run 1 ledger" "$(cat "$TD/l5-ledger.1")"
cmp -s "$TD/l5-ledger.1" "$TD/l5-ledger.2" && cmp -s "$TD/l5-ledger.2" "$L5/.claude/_refresh-decisions.md" \
  && ok "runs 2 and 3 leave the ledger byte-identical (no line moves)" \
  || bad "ledger churn" "$(diff "$TD/l5-ledger.1" "$L5/.claude/_refresh-decisions.md" | head -6)"
[ "$_b1" = "$_b2" ] && [ "$_b2" = "$_b3" ] \
  && ok "runs 2 and 3 make no backup ($_b1 backup dir(s) after every run)" || bad "backups per run" "$_b1 / $_b2 / $_b3"

say ""
say "fixture: a ledger row is found by its own key, never by a key its text names (R1-r6)"
R6="$TD/r6"; mkdir -p "$R6"
cat > "$R6/ledger.md" <<'L6'
# Refresh decisions ledger (M35)

---
- `zeta/commands/dup.md` → KEEP-OURS (2026-09-01, pack@aaaaaaaa) — kept by hand: our dup carries the refund rule the pack lacks
- `alpha/commands/dup.md` → KEEP-OURS (2026-12-21, pack@bbbbbbbb) — cross-pack name collision: `zeta/commands/dup.md` owns the installed file; this pack's version is not written over it
- `other/rules/x.md` → RESOLVED (2026-12-01, pack@cccccccc) — merged
L6
_r6() {  # $1 = hash seed, $2 = output
  cp "$R6/ledger.md" "$2"
  PYTHONHASHSEED="$1" python3 - "$ENGINE" "$2" <<'DRIVER'
import importlib.util, sys
spec = importlib.util.spec_from_file_location("md", sys.argv[1])
md = importlib.util.module_from_spec(spec); spec.loader.exec_module(md)
md.record_ledger(sys.argv[2], [
    ("zeta/commands/dup.md", "RESOLVED", "dddddddd", "auto-merge3 by merge-decide.py"),
    ("alpha/commands/dup.md", "KEEP-OURS", "bbbbbbbb", "cross-pack name collision: `zeta/commands/dup.md` owns the installed file; this pack's version is not written over it"),
])
DRIVER
}
_r6 1 "$TD/r6-seed1.md"; _r6 2 "$TD/r6-seed2.md"; _r6 7 "$TD/r6-seed7.md"
grep -q '^- `zeta/commands/dup.md` → RESOLVED .*\[supersedes: KEEP-OURS (2026-09-01, pack@aaaaaaaa) — kept by hand: our dup carries the refund rule' "$TD/r6-seed1.md" \
  && ok "the winner's hand-written reason survives its re-merge, read from its own row" \
  || bad "winner's reason" "$(cat "$TD/r6-seed1.md")"
[ "$(grep -n 'alpha/commands/dup.md` →' "$TD/r6-seed1.md" | cut -d: -f1)" = "5" ] \
  && grep -qxF -- "$(sed -n 5p "$R6/ledger.md")" "$TD/r6-seed1.md" \
  && ok "the collision row stays where it was, unchanged" || bad "collision row moved" "$(cat "$TD/r6-seed1.md")"
cmp -s "$TD/r6-seed1.md" "$TD/r6-seed2.md" && cmp -s "$TD/r6-seed2.md" "$TD/r6-seed7.md" \
  && ok "three hash seeds give a byte-identical ledger" || bad "hash-seed dependence" "$(diff "$TD/r6-seed1.md" "$TD/r6-seed2.md")"

say ""
printf '%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ] || exit 1
exit 0
