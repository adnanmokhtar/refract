#!/usr/bin/env bash
# test-validators.sh — the harness that pins gate behaviour with known-good / known-bad
# fixtures, so a future edit can't silently regress a validator to always-pass (the root
# cause of the latent-bug class this framework keeps hitting).
#
# Convention:
#   tests/validators/<script-name>/good/<case>/   → the script MUST exit 0 against it
#   tests/validators/<script-name>/bad/<case>/    → the script MUST exit non-zero against it
# Each <case> dir is a self-contained mini-repo-root; the script is invoked
# `scripts/<script-name> --repo-root=<case>`. Add a new script by dropping a folder here +,
# if it doesn't take --repo-root, an entry in invoke()'s case statement.
#
# Usage:  test-validators.sh [--quiet]
# Exit:   1 if any fixture's actual exit disagrees with its good/bad contract; 0 otherwise.

set -uo pipefail   # NOT -e: we capture non-zero exits deliberately
# Windows (Git Bash): a python3 that runs, and reads, writes and names paths as elsewhere.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || PATH="$(cd -P "$(dirname "${BASH_SOURCE[0]}")/../templates/repo-baseline/.claude/scripts/windows" && pwd):$PATH"
export LC_ALL=C

# Symlink-resolved: ~/.claude/scripts/<name> links into this repo (see CONTRIBUTING
# § "Scripts run from two places"). Gate: lint-setup-contracts.sh Rule 10.
_ss="${BASH_SOURCE[0]}"
while [ -L "$_ss" ]; do _sd="$(cd -P "$(dirname "$_ss")" && pwd)"; _ss="$(readlink "$_ss")"; case "$_ss" in /*) ;; *) _ss="$_sd/$_ss" ;; esac; done
REPO_ROOT="$(cd -P "$(dirname "$_ss")/.." && pwd)"; unset _ss _sd
TESTS_DIR="$REPO_ROOT/tests/validators"
QUIET=0
[ "${1:-}" = "--quiet" ] && QUIET=1

invoke() {  # $1=script-name $2=case-dir → prints exit code
  local script="$1" case="$2"
  case "$script" in
    # migration-reachability.sh: positional `--lint <slug>`, reads cwd-relative
    # ai/migration/reachability/<slug>.md. Case-dir basename = the slug.
    migration-reachability.sh)
      ( cd "$case" && bash "$REPO_ROOT/scripts/migration-reachability.sh" --lint "$(basename "$case")" ) >/dev/null 2>&1; echo $? ;;
    # audit-anchoring.sh: positional <target> + --strict (no --repo-root). --strict
    # makes a skeleton/leak finding exit non-zero (the bad-case contract). Pins the
    # extract_anchor_block fence-skip: good/ proves a FENCED example anchor is ignored,
    # bad/ proves a real (unfenced) skeleton anchor is still caught.
    # --stdout is not incidental here: it keeps the harness from writing a report into
    # every fixture on every run (that is what tests/validators/audit-anchoring.sh/
    # .gitignore used to exist for), and it exercises the read-only mode against all of
    # them, so a regression that reinstates the in-target write shows up as a red gate
    # rather than as a quietly dirtied fixture tree.
    audit-anchoring.sh)
      bash "$REPO_ROOT/scripts/audit-anchoring.sh" "$case" --strict --quiet --stdout >/dev/null 2>&1; echo $? ;;
    # audit-adapter-coverage.sh: positional <target> + --strict (no --repo-root). --strict is what
    # gives it a non-zero exit, which is the bad-case contract. --stdout keeps the run read-only so
    # the harness does not write a report into every fixture on every pass (same reasoning as
    # audit-anchoring.sh above). These cases pin the `anchor` verdict specifically: a tool that was
    # never selected as a full adapter must not read as `ok | 1/1 (100%)` beside a real 249/249, and
    # must not count as a failure under --strict either — it is neither covered nor broken.
    audit-adapter-coverage.sh)
      bash "$REPO_ROOT/scripts/audit-adapter-coverage.sh" "$case" --strict --stdout >/dev/null 2>&1; echo $? ;;
    # standards-check.py: positional <target>; exit 1 = an OPEN finding (the bad-case contract).
    # Each good/bad case is a small app whose one difference from good/complete-app is the defect.
    standards-check.py)
      python3 "$REPO_ROOT/scripts/standards-check.py" "$case" --quiet >/dev/null 2>&1; echo $? ;;
    # requirements-check.py: each case dir holds case.json naming a whole card that
    # tests/requirements-check/cards.py builds in git (worktree, commits, the reviewers' stamped
    # output, the record folder) and checks with --diff/--worktree; the exit is the check's. A
    # record folder means nothing without its git history, so the case is built, never stored.
    requirements-check.py)
      python3 "$REPO_ROOT/tests/requirements-check/cards.py" --case "$case" >/dev/null 2>&1; echo $? ;;
    # All other fixtured scripts honour --repo-root. New non-repo-root scripts get an arm here.
    *) bash "$REPO_ROOT/scripts/$script" --repo-root="$case" >/dev/null 2>&1; echo $? ;;
  esac
}

pass=0; fail=0
[ -d "$TESTS_DIR" ] || { echo "no tests/validators/ dir — nothing to test"; exit 0; }

for sdir in "$TESTS_DIR"/*/; do
  [ -d "$sdir" ] || continue
  script="$(basename "$sdir")"
  [ -f "$REPO_ROOT/scripts/$script" ] || { echo "  WARN  fixture dir '$script' has no scripts/$script — skipping"; continue; }
  if [[ ${OSTYPE:-} =~ ^(msys|cygwin) && $script == lint-shell-portability.sh ]] && ! command -v shellcheck >/dev/null 2>&1; then
    echo "  SKIP  $script — its shellcheck is pinned to a Linux build"; continue
  fi

  ran_any=1
  for good in "$sdir"good/*/; do
    [ -d "$good" ] || continue
    rc=$(invoke "$script" "$good")
    if [ "$rc" -eq 0 ]; then
      [ $QUIET -eq 0 ] && echo "  ok    $script  good/$(basename "$good")"
      pass=$((pass + 1))
    else
      echo "  FAIL  $script  good/$(basename "$good")  — expected exit 0, got $rc"
      fail=$((fail + 1))
    fi
  done

  for bad in "$sdir"bad/*/; do
    [ -d "$bad" ] || continue
    rc=$(invoke "$script" "$bad")
    if [ "$rc" -ne 0 ]; then
      [ $QUIET -eq 0 ] && echo "  ok    $script  bad/$(basename "$bad")  (correctly rejected, exit $rc)"
      pass=$((pass + 1))
    else
      echo "  FAIL  $script  bad/$(basename "$bad")  — expected non-zero exit, got 0 (gate is blind to this fingerprint)"
      fail=$((fail + 1))
    fi
  done
done

# Engines whose contract is a fixture tree plus recorded expectations rather than a good/bad case
# pair. Each runner exits 0 only when every expectation holds (and proves it can fail); a missing
# runner is a FAIL, not a skip, so renaming one cannot turn this section into a silent pass.
RUNNERS=(tests/align-sweep-gate/run.sh tests/doc-claims/run.sh)
for runner in "${RUNNERS[@]}"; do
  if [ ! -f "$REPO_ROOT/$runner" ]; then
    echo "  FAIL  $runner  — runner missing"
    fail=$((fail + 1))
  elif out="$(bash "$REPO_ROOT/$runner" --quiet 2>&1)"; then
    [ $QUIET -eq 0 ] && echo "  ok    $runner  ($(printf '%s\n' "$out" | tail -1))"
    pass=$((pass + 1))
  else
    echo "  FAIL  $runner"
    printf '%s\n' "$out" | sed 's/^/        /' | tail -20
    fail=$((fail + 1))
  fi
done

# Pack scripts whose contract is their own --self-test (a seeded tree + expectations, exit 0 only when
# every check holds). Batch 8 (2026-10-19): algorithms IR-6 asked for algo-sites.py; the other three
# batch-8 inventories ride along — each runs in about a second. A missing script is a FAIL.
# Each entry is "<skill dir>:<script>" — a pack skill's own scripts/ sidecar, not a framework script
# (lint-setup-contracts R13 reads a literal `scripts/<name>.py` here as a sibling of this file).
SELF_TESTS=(templates/packs/algorithms/skills/complexity-scan:algo-sites.py
            templates/packs/ai-engineering/skills/llm-gateway-audit:llm-sites.py
            templates/packs/data-engineering/skills/incremental-load-scan:model-graph.py
            templates/packs/finops/skills/unit-cost-probe:bill-lane.py)
for ent in "${SELF_TESTS[@]}"; do
  st="${ent%%:*}/scripts/${ent#*:}"
  if [ ! -f "$REPO_ROOT/$st" ]; then
    echo "  FAIL  $st  — script missing"
    fail=$((fail + 1))
  elif out="$(python3 -I -B "$REPO_ROOT/$st" --self-test 2>&1)"; then
    [ $QUIET -eq 0 ] && echo "  ok    $st --self-test  ($(printf '%s\n' "$out" | tail -1))"
    pass=$((pass + 1))
  else
    echo "  FAIL  $st --self-test"
    printf '%s\n' "$out" | sed 's/^/        /' | tail -20
    fail=$((fail + 1))
  fi
done

# Repo lints that guard what an audit may DO and what a skill may KNOW (2026-10-19, Phase-6 bench defects):
# an audit pre-flight never installs or downloads a tool, and shipped text never names a benchmark
# fixture's seeded files or functions. Each runs its fail-first --self-test, then the repo check.
LINT_GATES=("bash scripts/lint-no-install-in-preflight.sh --self-test"
            "bash scripts/lint-no-install-in-preflight.sh --quiet"
            "python3 -I scripts/lint-fixture-leakage.py --self-test"
            "python3 -I scripts/lint-fixture-leakage.py --quiet")
for lg in "${LINT_GATES[@]}"; do
  if out="$(cd "$REPO_ROOT" && bash -c "$lg" 2>&1)"; then
    [ $QUIET -eq 0 ] && echo "  ok    $lg  ($(printf '%s\n' "$out" | tail -1))"
    pass=$((pass + 1))
  else
    echo "  FAIL  $lg"
    printf '%s\n' "$out" | sed 's/^/        /' | tail -20
    fail=$((fail + 1))
  fi
done

echo ""
# A fixture directory whose backing script was renamed WARNs and is skipped WITHOUT touching
# `fail`, and a run that matched zero fixtures still printed a pass line and exited 0. A harness
# that can pass having executed nothing is the always-pass shape this repo keeps closing.
if [ "$pass" -eq 0 ] && [ "$fail" -eq 0 ]; then
  echo "validators-test: REFUSED — no fixture ran at all (renamed script? empty tests/validators/?)"
  exit 1
fi
echo "validators-test: pass=$pass fail=$fail"
[ "$fail" -eq 0 ] || exit 1
exit 0
