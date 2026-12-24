#!/usr/bin/env bash
# test-audit-precision.sh — fixture suite for the ONE thing an audit owes its reader:
# every ERR it prints must be actionable. Three checks were failing that, each in its own
# way, and each is pinned here.
#
# ── PART A — C2n's baseline. The promise it makes is
# "the state this file was in BEFORE THIS RUN". Not before some run. Before THIS one.
#
# WHY. C2n walks backup dirs oldest-first and takes the first sighting of a path as
# the pre-run state. Correct inside one run; badly wrong across runs, because a
# backup from a PREVIOUS run then supplies the baseline and every legitimate change
# made since is reported as knowledge the refresh destroyed.
#
# 📏 Measured on the reference monorepo after a third setup in three days: 15 backup dirs
# spanning 2026-08-22 to 08-24, and the audit reported 227 KNOWLEDGE_LOSS errors,
# every one reading `lost 0 line(s), 0 project token(s) and 1 project-specific
# region(s)`. Diffed by hand the regions were BYTE-IDENTICAL — 16 lines before,
# 16 after, empty diff. Zero real losses, 227 alarms, on a healthy project.
#
# `--refresh` is documented as repeatable, so this fired for anyone using the tool
# the way we tell them to. And a gate that cries wolf on a correct run teaches its
# reader to scroll past it — taking the next run's one true ERR with it.
#
# Four properties, all asserted here:
#   § 1  dirs from an EARLIER run are excluded, however recently touched;
#   § 2  every dir from THIS run is included — the Phase-0 floor and all after it;
#   § 3  the floor comes from the NAME, never the mtime (same lesson as M35);
#   § 4  no floor at all (Phase-0 backup pruned) falls back to reading everything —
#        over-reporting beats silently checking nothing.
#
# Everything runs under mktemp -d. Nothing is written outside it.
#
# Usage: test-audit-precision.sh [--quiet]
# Exit:  0 all fixtures pass / 1 a fixture failed
set -uo pipefail
export LC_ALL=C

# Symlink-resolved: ~/.claude/scripts/<name> links into this repo (see CONTRIBUTING
# § "Scripts run from two places"). Gate: lint-setup-contracts.sh Rule 10.
_ss="${BASH_SOURCE[0]}"
while [ -L "$_ss" ]; do _sd="$(cd -P "$(dirname "$_ss")" && pwd)"; _ss="$(readlink "$_ss")"; case "$_ss" in /*) ;; *) _ss="$_sd/$_ss" ;; esac; done
REPO_ROOT="$(cd -P "$(dirname "$_ss")/.." && pwd)"; unset _ss _sd

AUDIT="$REPO_ROOT/scripts/audit-setup.sh"
QUIET=0
for a in "$@"; do [ "$a" = "--quiet" ] && QUIET=1; done
say() { [ $QUIET -eq 1 ] || printf '%s\n' "$*"; }
pass=0; fail=0
ok()  { pass=$((pass+1)); say "  ok   $1"; }
bad() { fail=$((fail+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '       %s\n' "$2"; }

[ -f "$AUDIT" ] || { echo "ERR: $AUDIT not found" >&2; exit 1; }

# Lift the function out rather than sourcing the script, which would run a whole audit.
# From its definition line to the first column-0 `}`.
FN="$(awk '/^c2n_run_backups\(\) \{$/{f=1} f{print} f&&/^\}$/{exit}' "$AUDIT")"
[ -n "$FN" ] || { echo "ERR: c2n_run_backups not found in $AUDIT — did it get renamed?" >&2; exit 1; }

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
CL="$TMP/.claude"; mkdir -p "$CL/backups"

# Three runs' worth of backups, in the exact shape setup produces: a bare-timestamp
# Phase-0 dir opening each run, then `<script>-<stamp>` dirs after it.
STALE=(20260822-051300 study-decisions-20260822-051357 anchors-20260822-052509
       20260823-165413 merge-decide-20260823-165632 adapter-sync-20260823-170520)
CURRENT=(20260824-124606 merge-decide-20260824-124716 rule-imports-20260824-124746
         anchors-20260824-125803 adapter-sync-20260824-130721)
for d in "${STALE[@]}" "${CURRENT[@]}"; do mkdir -p "$CL/backups/$d"; done

# § 3 — every dir gets the SAME mtime, and it is NOW. Any implementation reaching for
# `find -mmin` or `ls -t` passes the other sections and fails here, which is the point:
# a `git reset` refreshing mtimes inside an old backup is what defeated the last one.
find "$CL/backups" -mindepth 1 -maxdepth 1 -type d -exec touch {} +

eval "$FN"
got="$(CL="$CL" c2n_run_backups | sed 's#/$##' | xargs -n1 basename 2>/dev/null)"

# § 1 — nothing from an earlier run
leaked=""
for d in "${STALE[@]}"; do
  printf '%s\n' "$got" | grep -qxF "$d" && leaked="$leaked $d"
done
if [ -z "$leaked" ]; then ok "§1 dirs from earlier runs excluded (${#STALE[@]} of them)"
else bad "§1 a previous run's backup would supply the baseline" "leaked:$leaked"; fi

# § 2 — everything from this run, floor included
missing=""
for d in "${CURRENT[@]}"; do
  printf '%s\n' "$got" | grep -qxF "$d" || missing="$missing $d"
done
if [ -z "$missing" ]; then ok "§2 all ${#CURRENT[@]} of this run's backups included"
else bad "§2 this run's own backup is not being read" "missing:$missing"; fi

# § 3 — restated as its own assertion so a failure names the right cause
n_got="$(printf '%s\n' "$got" | grep -c . )"
if [ "$n_got" -eq "${#CURRENT[@]}" ]; then ok "§3 selection came from the NAME, not the mtime"
else bad "§3 mtime leaked into the selection" "expected ${#CURRENT[@]} dirs, got $n_got"; fi

# § 4 — floor pruned: fall back to reading everything rather than checking nothing
CL2="$TMP/pruned/.claude"; mkdir -p "$CL2/backups"
for d in study-decisions-20260822-051357 anchors-20260824-125803; do mkdir -p "$CL2/backups/$d"; done
n_fb="$(CL="$CL2" c2n_run_backups | grep -c . )"
if [ "$n_fb" -eq 2 ]; then ok "§4 no Phase-0 floor → reads every dir (over-report, never under)"
else bad "§4 a pruned floor silently emptied the baseline" "expected 2 dirs, got $n_fb"; fi

# § 5 — under the caller's REAL shell flags. audit-setup.sh runs `set -euo pipefail`, and
# the first version of this function died on its own `grep` — no bare-timestamp dir means
# grep exits 1, pipefail promotes it to the substitution, and a bare assignment propagates
# it. The function returned nothing, C2n compared against nothing, and every one of its
# checks became a silent no-op. It PASSED §1–§4 while doing that, because this suite runs
# without `-e`. So the flags are part of the fixture now.
n_strict="$(bash -c "set -euo pipefail
$FN
CL='$CL2' c2n_run_backups" 2>/dev/null | grep -c . )"
if [ "$n_strict" -eq 2 ]; then ok "§5 survives set -euo pipefail with no floor present"
else bad "§5 the function dies under the caller's own shell flags" "expected 2 dirs, got $n_strict — C2n would silently check nothing"; fi

# A 4-digit stamp is what older installs wrote. It must still work as a floor.
CL3="$TMP/legacy/.claude"; mkdir -p "$CL3/backups"
for d in 20260823-1408 anchors-20260823-141145 20260824-1246 anchors-20260824-124747; do mkdir -p "$CL3/backups/$d"; done
n_lg="$(CL="$CL3" c2n_run_backups | grep -c . )"
if [ "$n_lg" -eq 2 ]; then ok "§3b legacy YYYYMMDD-HHMM stamps scope correctly too"
else bad "§3b legacy 4-digit stamp not recognised as a floor" "expected 2 dirs, got $n_lg"; fi


# ══ PART B — C2y: a probe is CODE, the word "grep" in a sentence is not ═══════════════
#
# C2y greps whole LINES for rg/grep/find/ls/fd and then harvests `a/b` tokens from the
# matched line. Artifacts are mostly prose, and "find" is an ordinary English verb, so on
# the sibling repo 26 of 55 reported probes came from sentences — `JSX/template`,
# `analytics/telemetry`, `tool/function` read as directories. The unit of judgement is now
# the CODE on the line: a fenced block, an indented block, or the inline `…` spans.
#
# The recall half matters as much as the precision half and is asserted first: this check
# exists because a probe over a directory that does not exist returns zero hits, and a
# zero-hit probe is indistinguishable from a clean result.
say ""
say "part B — C2y judges code, not prose"

FNY="$(awk '/^c2y_code_probes\(\) \{$/{f=1} f{print} f&&/^\}$/{exit}' "$AUDIT")"
[ -n "$FNY" ] || { echo "ERR: c2y_code_probes not found in $AUDIT — did it get renamed?" >&2; exit 1; }
eval "$FNY"

PROJ="$TMP/probe"; mkdir -p "$PROJ/.claude/agents" "$PROJ/.claude/commands" "$PROJ/.claude/skills" "$PROJ/.claude/rules" "$PROJ/ai" "$PROJ/apps/web"
: > "$PROJ/apps/web/main.ts"
cat > "$PROJ/.claude/agents/reviewer.md" <<'FIX'
# Reviewer

Known limit of that grep: it is line-scoped, so a multi-line JSX/template `<input>` wraps.
An APPROVE verdict on a change that adds an analytics/telemetry event is a finding.
A new tool/function the model can call must be listed. Go and find the store/service pair.

Run this probe:

```bash
rg "SELECT.*FROM (orders|products)" src/ | grep -v "tenant_id"
```

Then check `ls migrations/` for anything unversioned.
FIX

got_y="$(CL="$PROJ/.claude" TARGET="$PROJ" c2y_code_probes \
          | while IFS="$(printf '\t')" read -r loc code; do printf '%s\n' "$code"; done)"

# recall — the two REAL probes must both be seen
if printf '%s' "$got_y" | grep -q 'src/' && printf '%s' "$got_y" | grep -q 'migrations/'; then
  ok "§6 the fenced probe AND the inline-code probe are both read"
else
  bad "§6 a real probe was dropped — this check's whole point is the zero-hit it catches" \
      "saw: $(printf '%s' "$got_y" | tr '\n' '|')"
fi

# precision — no sentence may reach the path extractor
prose_leak=""
for w in JSX/template analytics/telemetry tool/function store/service; do
  printf '%s' "$got_y" | grep -qF "$w" && prose_leak="$prose_leak $w"
done
if [ -z "$prose_leak" ]; then ok "§7 English sentences are not mistaken for probes"
else bad "§7 prose reached the path extractor" "leaked:$prose_leak"; fi

# and the flag word alone must not qualify a line
n_y="$(CL="$PROJ/.claude" TARGET="$PROJ" c2y_code_probes | grep -c . )"
if [ "$n_y" -eq 2 ]; then ok "§8 exactly the 2 code lines qualify, not the 4 prose ones"
else bad "§8 wrong number of probe lines" "expected 2, got $n_y"; fi


# ══ PART C — C2x: a CLAUDE.md over 200 lines is an ERR, 200 is not ════════════════════
#
# CLAUDE.md loads in full every session; the limit was a `must` in phase-5-checklist.md with no
# script behind it, and 4 of 9 real installs were over. The edge is pinned on BOTH sides, and on
# a last line with no trailing newline (wc -l would count 200 such lines as 199).
say ""
say "part C — C2x fails a CLAUDE.md over 200 lines"
FNX="$(awk '/^c2x_claude_md_over\(\) \{$/{f=1} f{print} f&&/^\}$/{exit}' "$AUDIT")"
[ -n "$FNX" ] || { echo "ERR: c2x_claude_md_over not found in $AUDIT — did it get renamed?" >&2; exit 1; }
eval "$FNX"
mkclaude() {  # $1=dir $2=lines $3=trailing-newline(1|0)
  mkdir -p "$1"; awk -v n="$2" 'BEGIN{for(i=1;i<=n;i++) printf "line %d\n", i}' > "$1/CLAUDE.md"
  [ "$3" = 1 ] || { printf '%s' "$(cat "$1/CLAUDE.md")" > "$1/CLAUDE.md.t" && mv "$1/CLAUDE.md.t" "$1/CLAUDE.md"; }
}
mkclaude "$TMP/c200" 200 1; mkclaude "$TMP/c201" 201 1; mkclaude "$TMP/c201n" 201 0
if c2x_claude_md_over "$TMP/c200" >/dev/null; then ok "§9 a 200-line CLAUDE.md passes"
else bad "§9 a 200-line CLAUDE.md was failed" "$(c2x_claude_md_over "$TMP/c200")"; fi
if out_x=$(c2x_claude_md_over "$TMP/c201"); then bad "§10 a 201-line CLAUDE.md passed" ""
elif printf '%s' "$out_x" | grep -q "^CLAUDE.md.201$"; then ok "§10 a 201-line CLAUDE.md fails, and names its line count"
else bad "§10 a 201-line CLAUDE.md fails, and names its line count" "got: $out_x"; fi
if c2x_claude_md_over "$TMP/c201n" >/dev/null; then bad "§11 201 lines without a final newline passed (counted as 200)" ""
else ok "§11 the last line counts without a trailing newline"; fi
mkdir -p "$TMP/c201dot/.claude"; mkclaude "$TMP/c201dot/.claude" 201 1
if c2x_claude_md_over "$TMP/c201dot" >/dev/null; then bad "§12 .claude/CLAUDE.md over the limit passed" ""
else ok "§12 .claude/CLAUDE.md is held to the same limit"; fi
if grep -qE '^if c2x_out=\$\(c2x_claude_md_over "\$TARGET"\); then$' "$AUDIT" \
   && awk '/^if c2x_out=/{f=1} f&&/^fi$/{exit} f' "$AUDIT" | grep -q '^[[:space:]]*err '; then
  ok "§13 the audit calls it and reports through err (a FAIL, not a WARN)"
else
  bad "§13 the audit calls it and reports through err" "C2x is advisory again, or no longer wired"
fi


# ══ PART D — C2i: an empty registry and a gitignored log are not unwritten knowledge ═══
#
# 📏 On an installed NestJS monorepo, C2i raised four ERRs no action could clear: two registries
# (`ai/declared-idioms.md`, `ai/features/_index.md`) that are empty until the first row, and two
# gitignored hook logs that a new worktree starts from the stub. A registry declares itself with
# `<!-- refract:registry … -->` (read from the target OR its baseline source, so an older copy is
# recognised); a gitignored file is skipped. The recall half: an unmarked, tracked copy of a template
# is still a stub.
say ""
say "part D — C2i tells a registry and a runtime log from an unwritten file"
FNI="$(awk '/^c2i_classify\(\) \{$/{f=1} f{print} f&&/^\}$/{exit}' "$AUDIT")"
FND="$(awk '/^placeholder_density\(\) \{$/{f=1} f{print} f&&/^\}$/{exit}' "$AUDIT")"
MARK_LINE="$(grep -m1 '^REGISTRY_MARK=' "$AUDIT")"
if [ -z "$FNI" ] || [ -z "$FND" ] || [ -z "$MARK_LINE" ]; then
  bad "§14 c2i_classify / REGISTRY_MARK not found in the audit" "C2i judges every byte-identical copy as a stub"
else
  eval "$FND"; eval "$MARK_LINE"; eval "$FNI"
  CI="$TMP/c2i"; mkdir -p "$CI/t/ai/dynamic" "$CI/b/ai/dynamic"
  ( cd "$CI/t" && git init -q && printf 'ai/dynamic/session-log.md\n' > .gitignore )
  printf '# Idioms\n<!-- refract:registry — x -->\n\n| kind | path |\n|---|---|\n' > "$CI/t/ai/idioms.md"; cp "$CI/t/ai/idioms.md" "$CI/b/ai/idioms.md"
  printf '# Index\n\nOne folder per card.\n' > "$CI/t/ai/index.md"
  printf '# Index\n<!-- refract:registry — x -->\n\nOne folder per card.\n' > "$CI/b/ai/index.md"
  printf '# Notes\n\nWrite the notes here.\n' > "$CI/t/ai/notes.md"; cp "$CI/t/ai/notes.md" "$CI/b/ai/notes.md"
  printf '# Session log\n\n---\n' > "$CI/t/ai/dynamic/session-log.md"; cp "$CI/t/ai/dynamic/session-log.md" "$CI/b/ai/dynamic/session-log.md"
  k() { TARGET="$CI/t" c2i_classify "$1" "$CI/t/ai/$1.md" "$CI/b/ai/$1.md"; }
  [ "$(k idioms)" = registry ] && ok "§14 a registry marked in its own header is not a stub" || bad "§14 a marked registry was judged" "got $(k idioms)"
  [ "$(k index)" = registry ] && ok "§15 a copy installed before the marker is a registry when its baseline source carries it" || bad "§15 an older registry copy was judged" "got $(k index)"
  [ "$(k notes)" = stub ] && ok "§16 an unmarked, tracked copy of its template is still a stub" || bad "§16 recall lost: an unwritten file passed" "got $(k notes)"
  [ "$(k dynamic/session-log)" = ignored ] && ok "§17 a gitignored runtime log is skipped, not judged" || bad "§17 a gitignored log was judged" "got $(k dynamic/session-log)"
  # Only the baseline says what a file is, and only on the line under its heading (review of #14).
  printf '# Flows\n\n<flow-name> — <steps>\n<actor> → <action>\n' > "$CI/b/ai/flows.md"
  { cat "$CI/b/ai/flows.md"; printf '<!-- refract:registry pasted -->\n'; } > "$CI/t/ai/flows.md"
  printf '# Notes\nSee `<!-- refract:registry` for how a registry marks itself.\n\nWrite the notes here.\n' > "$CI/b/ai/quoted.md"
  cp "$CI/b/ai/quoted.md" "$CI/t/ai/quoted.md"
  case "$(k flows)" in registry) bad "§17b a marker pasted into the target made it a registry" "got registry" ;;
                       *) ok "§17b a marker pasted into the target is not read (the baseline says what a file is)" ;; esac
  [ "$(k quoted)" = stub ] && ok "§17c a baseline doc that quotes the marker in its text is not a registry" || bad "§17c a quoted marker made a registry" "got $(k quoted)"
fi
miss=""
for f in declared-idioms.md features/_index.md dynamic/changelog.md dynamic/session-log.md; do
  grep -qF '<!-- refract:registry' "$REPO_ROOT/templates/repo-baseline/ai/$f" || miss="$miss $f"
done
[ -z "$miss" ] && ok "§18 the four shipped registries carry the marker the installer writes" || bad "§18 a shipped registry has no marker" "$miss"


# ══ PART E — C2w: a helper another pack ships is checked for, never run blind ═══════════
#
# `/deploy-stage` and `/release` (devops) run the infrastructure pack's `render.sh`. 📏 Installed
# without infrastructure, both were ERRs. A command that tests the helper before running it (directly
# or through the variable holding it) has made no broken promise; one that runs it blind but names its
# owner pack on the line is a WARN; one that names no owner stays an ERR and the ERR names the owner.
say ""
say "part E — C2w knows a guarded helper and the pack that ships it"
FNP="$(awk '/^framework_path\(\) \{/{f=1} f{print} f&&/^\}$/{exit}' "$AUDIT")"
FNW="$(awk '/^c2w_command_refs\(\) \{/{f=1} f{print} f&&/^\}$/{exit}' "$AUDIT")"
FNG="$(awk '/^c2w_ref_guarded\(\) \{/{f=1} f{print} f&&/^\}$/{exit}' "$AUDIT")"
if [ -z "$FNW" ] || [ -z "$FNG" ]; then
  bad "§19 c2w_command_refs not found in the audit" "C2w cannot tell a guarded helper from a dead path"
else
  export SCRIPTS_DIR="$REPO_ROOT/scripts"   # read by framework_path, which arrives through eval
  eval "$FNP"; eval "$FNG"; eval "$FNW"
  CW="$TMP/c2w"; mkdir -p "$CW/.claude/commands"
  w() { printf '%s\n' "$2" > "$CW/.claude/commands/$1.md"; c2w_command_refs "$CW/.claude/commands/$1.md" "$CW"; }
  got="$(w plain 'Run `bash .claude/scripts/missing.sh` first.')"
  [ "$(printf '%s' "$got" | cut -f1)" = ERR ] && ok "§19 an unguarded helper nobody ships is an ERR" || bad "§19 recall lost on a dead path" "got: $got"
  got="$(w direct '```bash
[ -f .claude/skills/k8s-render-scan/scripts/render.sh ] && bash .claude/skills/k8s-render-scan/scripts/render.sh .
```')"
  [ -z "$got" ] && ok "§20 a helper tested with -f before it runs is resolved" || bad "§20 a guarded helper was reported" "got: $got"
  got="$(w viavar '```bash
RS=.claude/skills/k8s-render-scan/scripts/render.sh
if [ -f "$RS" ]; then bash "$RS" .; else echo "absent"; fi
```')"
  [ -z "$got" ] && ok "§21 a helper tested through the variable it was assigned to is resolved" || bad "§21 a helper guarded through a variable was reported" "got: $got"
  got="$(w named '```bash
bash .claude/skills/k8s-render-scan/scripts/render.sh . --out="$SCAN"   # infrastructure pack, when installed
```')"
  [ "$got" = "$(printf 'WARN\t.claude/skills/k8s-render-scan/scripts/render.sh\tinfrastructure')" ] \
    && ok "§22 a blind run whose line names the owner pack is a WARN naming it" || bad "§22 a declared cross-pack helper" "got: $got"
  got="$(w unnamed '```bash
bash .claude/skills/k8s-render-scan/scripts/render.sh . --out="$SCAN"
```')"
  [ "$got" = "$(printf 'ERR\t.claude/skills/k8s-render-scan/scripts/render.sh\tinfrastructure')" ] \
    && ok "§23 a blind run naming no owner is an ERR, and the row names the owner pack" || bad "§23 an undeclared cross-pack helper" "got: $got"
  bl=""
  for case_ in 'bash -x .claude/scripts/helper.sh .' 'ls -f .claude/scripts/helper.sh && bash .claude/scripts/helper.sh'; do
    got="$(w blind "$(printf '```bash\n%s\n```' "$case_")")"
    [ "$(printf '%s' "$got" | cut -f1)" = ERR ] || bl="$bl [$case_]"
  done
  got="$(w elsewhere "$(printf 'Section A: `[ -f .claude/scripts/helper.sh ] || echo missing`\n\nSection B:\n```bash\nbash .claude/scripts/helper.sh\n```')")"
  [ "$(printf '%s' "$got" | cut -f1)" = ERR ] || bl="$bl [a test in another section]"
  got="$(w after '```bash
bash .claude/scripts/helper.sh
[ -f .claude/scripts/helper.sh ] || echo gone
```')"
  [ "$(printf '%s' "$got" | cut -f1)" = ERR ] || bl="$bl [a test after the run]"
  # Round 2: a test of another file, or a word ending in "test", is not a check; a negated test is.
  got="$(w bak '```bash
[ -f .claude/scripts/helper.sh.bak ] && bash .claude/scripts/helper.sh
```')"
  [ "$(printf '%s' "$got" | cut -f1)" = ERR ] || bl="$bl [a test of helper.sh.bak]"
  got="$(w latest '```bash
latest -f .claude/scripts/helper.sh && bash .claude/scripts/helper.sh
```')"
  [ "$(printf '%s' "$got" | cut -f1)" = ERR ] || bl="$bl [latest -f]"
  got="$(w negated '```bash
[ ! -f .claude/scripts/helper.sh ] && { echo "helper.sh absent"; exit 1; }
bash .claude/scripts/helper.sh
```')"
  [ -z "$got" ] || bl="$bl [a negated test before the run was not taken: $got]"
  [ -z "$bl" ] && ok "§23b \`bash -x\`, \`ls -f\`, \`latest -f\`, a test of x.sh.bak, in another section or after the run is not a check; \`[ ! -f x ] && exit\` is" \
    || bad "§23b counted as checked" "$bl"
  rows=""
  for c in deploy-stage release; do
    cp "$REPO_ROOT/templates/packs/devops/commands/$c.md" "$CW/.claude/commands/$c.md"
    rows="$rows$(c2w_command_refs "$CW/.claude/commands/$c.md" "$CW" | grep -F 'k8s-render-scan' || true)"
  done
  [ -z "$rows" ] && ok "§24 the shipped /deploy-stage and /release check for render.sh before running it" \
    || bad "§24 a shipped devops command runs another pack's helper blind" "$rows"
fi

# lint-setup-contracts R13 reads `scripts/<x>.sh` in a runtime string as a framework sibling that must
# exist. A skill's own `.claude/skills/<skill>/scripts/<x>` is a path in the TARGET, like
# `.claude/scripts/<x>`; quoting the infrastructure renderer above made R13 demand the framework ship it.
# The names are assembled at run time: written out here, R13 would read this very file as prescribing them.
R13="$TMP/r13"; mkdir -p "$R13/scripts"; dead="no-such-helper"; sk="scripts"
printf '#!/usr/bin/env bash\necho "run .claude/skills/k8s-render-scan/%s/render.sh"\necho "run %s/%s.sh"\n' "$sk" "$sk" "$dead" > "$R13/$sk/probe.sh"
r13="$(bash "$REPO_ROOT/scripts/lint-setup-contracts.sh" --repo-root="$R13" 2>&1 | grep -A1 'R13-dead-remediation' || true)"
if printf '%s' "$r13" | grep -qF "$sk/$dead.sh" && ! printf '%s' "$r13" | grep -qF "$sk/render.sh"; then
  ok "§24b R13 reads a skill's own scripts/ path as the target's, and still names a missing framework script"
else
  bad "§24b R13 on a skill's scripts/ path" "got: $(printf '%s' "$r13" | tr '\n' '|')"
fi

# ══ PART F — C2y: a probe's operands, in one unit of code, with its root resolved ═══════
#
# 📏 On an installed NestJS monorepo C2y reported 33 probes over missing directories; 30 were the check's
# reading: 18 joined two spans of one sentence (`(\`benchmarks/fixtures/*\`, 24 trees): 0 \`rg\` errors`),
# 5 were a sed script or replacement after the pipe (`s/`, `restrictions/`), one was a regex in double
# quotes (`react-hooks/`), two were report examples quoting a probe, one was kubectl's `job/`. The real
# ones it must keep: a probe's own operand over a missing root.
say ""
say "part F — C2y reads a probe's own operands"
FNO="$(awk '/^c2y_operands\(\) \{$/{f=1} f{print} f&&/^\}$/{exit}' "$AUDIT")"
FNU="$(awk '/^c2y_unresolved\(\) \{$/{f=1} f{print} f&&/^\}$/{exit}' "$AUDIT")"
if [ -z "$FNO" ] || [ -z "$FNU" ]; then
  bad "§25 c2y_operands / c2y_unresolved not found in the audit" "C2y harvests every path-shaped word on the line"
else
  eval "$FNO"; eval "$FNU"
  PY2="$TMP/probe2"; mkdir -p "$PY2/.claude/skills/s" "$PY2/.claude/agents" "$PY2/.claude/commands" "$PY2/.claude/rules" "$PY2/ai/runbooks" "$PY2/apps/web"
  : > "$PY2/apps/web/main.ts"
  cat > "$PY2/.claude/skills/s/SKILL.md" <<'FIX'
# Skill

```bash
rg -n --pcre2 'eslint-disable' -g '!**/node_modules/**' . | sed -E 's/^[^:]+://; s/--file[ =]/-f /g' | sed 's/$/: check the API-key restrictions/'
rg -n --pcre2 "(?:@typescript-eslint/|react-hooks/)?no-floating" .
tail -F logs/app.log | grep -E 'ERROR|FATAL'
[ -d tests ] && rg -n 'describe\(' tests/ || echo "n-a (no tests/)"
rg "SELECT.*FROM (orders|products)" src/ | grep -v "tenant_id"
```

- **Fixtures** (`benchmarks/fixtures/*`, 24 trees): 0 `rg` errors on any root.

```text
Unproven link: a nightly reset may exist outside the file. Settling probe: rg -n 'snapshots' lib/
```
FIX
  printf '# Runbook\n\n```bash\nrg -n "Job" job/\n```\n' > "$PY2/ai/runbooks/r.md"
  rows_f="$(CL="$PY2/.claude" TARGET="$PY2" c2y_unresolved)"
  inst="$(printf '%s\n' "$rows_f" | awk -F'\t' '$1 == "installed" { print $3 }' | tr '\n' ' ')"
  [ "$inst" = "src/ " ] && ok "§25 only the probe's own operand over a missing root is reported (src/), once" \
    || bad "§25 C2y reported something that is not a probe operand over a missing root, or missed src/" "installed: [$inst]"
  leak=""
  for w in s/ restrictions/ react-hooks/ logs/app.log tests/ 'benchmarks/fixtures/*' lib/; do
    printf '%s\n' "$rows_f" | awk -F'\t' '{ print $3 }' | grep -qxF -- "$w" && leak="$leak $w"
  done
  [ -z "$leak" ] && ok "§26 a sed script, a quoted regex, another command's path, a guarded root, a sentence and an output block are not probes" \
    || bad "§26 not a probe operand, reported" "$leak"
  docs="$(printf '%s\n' "$rows_f" | awk -F'\t' '$1 == "doc" { print $2 " " $3 }')"
  [ "$docs" = "ai/runbooks/r.md:4 job/" ] && ok "§27 a probe in the project's own ai/ docs is scoped doc, never counted as installed" \
    || bad "§27 ai/ docs scope" "got: [$docs]"
  PY3="$TMP/probe3"; mkdir -p "$PY3/.claude/agents" "$PY3/.claude/commands" "$PY3/.claude/rules" "$PY3/ai" "$PY3/apps/web"
  : > "$PY3/apps/web/main.ts"
  for sk in backend/skills/log-tail-method testing/skills/assertion-strength-scan performance/skills/memory-growth-scan; do
    mkdir -p "$PY3/.claude/skills/${sk##*/}"; cp "$REPO_ROOT/templates/packs/$sk/SKILL.md" "$PY3/.claude/skills/${sk##*/}/SKILL.md"
  done
  shipped="$(CL="$PY3/.claude" TARGET="$PY3" c2y_unresolved)"
  # Review of #14: a substring `-d tests` is not a test, and a pack-shipped ai/patterns file is installed.
  PY4="$TMP/probe4"; mkdir -p "$PY4/.claude/skills/s" "$PY4/.claude/agents" "$PY4/.claude/commands" "$PY4/.claude/rules" "$PY4/ai/patterns" "$PY4/ai/notes" "$PY4/apps/web"
  : > "$PY4/apps/web/main.ts"
  printf '# S\n\n```bash\nls -d tests/*/\n```\n' > "$PY4/.claude/skills/s/SKILL.md"
  printf '# Permissions\n\n- `grep -rniE "requestPermission" src/ app/`\n' > "$PY4/ai/patterns/permissions.md"
  printf '# Mine\n\n- `grep -rn "x" lib/`\n' > "$PY4/ai/patterns/our-own-pattern.md"
  r4="$(CL="$PY4/.claude" TARGET="$PY4" c2y_unresolved | cut -f1,2 | tr '\t' ' ' | sort | tr '\n' '|')"
  [ "$r4" = "doc ai/patterns/our-own-pattern.md:3|installed .claude/skills/s/SKILL.md:4|installed ai/patterns/permissions.md:3|" ] \
    && ok "§28b \`ls -d tests/*/\` is not a test of its root; a pack's ai/patterns file counts as installed, the project's own does not" \
    || bad "§28b C2y guard and pattern scope" "got: $r4"
  # Round 2: artifact-ownership.json says who may WRITE a path, not what was installed; the install
  # record is _install-claims.tsv.
  mkdir -p "$PY4/ai/runbooks"; printf '# R\n\n```bash\nrg -n "Job" services/\n```\n' > "$PY4/ai/runbooks/r.md"
  printf '{"roles":{"platform-engineer":["ai/runbooks/**"],"doc-writer":["ai/**"]}}\n' > "$PY4/.claude/artifact-ownership.json"
  printf 'ai-patterns\tour-own-pattern\tsome-pack\tabc\n' > "$PY4/.claude/_install-claims.tsv"
  r5="$(CL="$PY4/.claude" TARGET="$PY4" c2y_unresolved | cut -f1,2 | tr '\t' ' ' | sort | tr '\n' '|')"
  [ "$r5" = "doc ai/runbooks/r.md:4|installed .claude/skills/s/SKILL.md:4|installed ai/patterns/our-own-pattern.md:3|installed ai/patterns/permissions.md:3|" ] \
    && ok "§28c an ownership glob keeps the project's runbook a doc; an install-record row makes a pattern installed" \
    || bad "§28c C2y install scope" "got: $r5"
  [ -z "$shipped" ] && ok "§28 log-tail-method finds its log file, and the two report examples are labelled output" \
    || bad "§28 a shipped skill still probes a root it did not resolve" "$shipped"
fi

say ""
say "part G — C2b1 reads the mode and the value of the migration field"
GT="$TMP/c2b1"; mkdir -p "$GT/.claude"
{ printf '# extract\n\n## 2. ADRs preserved\n\n<TBD>\n\n## 9. Migration mapping\n\n<TBD>\n'; } > "$GT/.claude/_refresh-extract.md"
c2b1() { bash "$AUDIT" "$GT" --mode="$1" --read-only 2>&1 | awk '/^C2b1:/{f=1} f&&/^$/{exit} f' | grep -c ERR || true; }
printf '# p\n- **migration_layout_detected**: false\n' > "$GT/.claude/codebase-profile.md"
n="$(c2b1 ENHANCE-retrofit)"; [ "$n" = 0 ] && ok "§G an ENHANCE run owes no refresh section, and migration false is no migration" || bad "§G ENHANCE without migration" "$n ERR"
printf '# p\n- **migration_layout_detected**: true\n' > "$GT/.claude/codebase-profile.md"
n="$(c2b1 ENHANCE-retrofit)"; [ "$n" = 1 ] && ok "§G migration true still owes section 9" || bad "§G migration true still owes section 9" "$n ERR"
say ""
say "  $pass passed, $fail failed"
[ $fail -eq 0 ]
