#!/usr/bin/env bash
# align-scan-context.sh: what an align audit needs before it reads a site: the oracle map and its tiers, the inventory, the detectors present, history.
# Usage: align-scan-context.sh [root]     Env: PACKS=<installed skills folder, or a pack checkout> RUN= BASE=<ref> BASE_DIR=<copy of the base tree>
# Exit: 0 ran, 2 bad root. Bash 3.2. Read-only on the repo; writes only under $RUN.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
HERE="$(cd "$(dirname "$0")" && pwd)"
RUN="${RUN:-$(mktemp -d "${TMPDIR:-/tmp}/align.XXXXXX")}"; mkdir -p "$RUN"; RUN="$(cd "$RUN" && pwd)"; echo "RUN=$RUN"
cd "${1:-.}" || exit 2; export GIT_OPTIONAL_LOCKS=0 DO_NOT_TRACK=1 CI=true
P="${PACKS:-$HERE/../../..}"   # the skills folder this script is installed in
OM="$HERE/oracle-map.py"
# C1 the oracle map and its tier line (`oracle: T1 n · T1-warn n · T1-noci n · T2 n · T2g n (unratified) · contested n …`)
if [ -f "$OM" ]; then python3 -I "$OM" . --out="$RUN/oracle" --age-buckets 2>&1 | tee "$RUN/oracle.log" | grep -E '^(oracle|gate|vacuous|ages|structural)'; echo "oracle-map exit ${PIPESTATUS[0]} (2 = not built: every align class blocked)"
else echo "C1 blocked (oracle-map.py not found beside this script) — every align class prints blocked; owners still run"; fi
# C2 inventory fallback and PROJECT_KIND
INV=none; for f in .claude/_extracted-idioms.md .claude/codebase-profile.md ai/conventions.md; do [ -s "$f" ] && { INV=$f; break; }; done; echo "inventory: $INV"
K=$(grep -h '^PROJECT_KIND:' .claude/_extracted-codebase.md .claude/codebase-profile.md 2>/dev/null | head -1); echo "${K:-PROJECT_KIND: inferred}"
# C3 which detectors and owners exist (an absent one is a ledger line, never a silent gap)
for s in convention-oracle wrapper-adoption-scan naming-layout-scan convention-ratchet-scan design-token-audit architectural-diagnosis \
         duplication-scan i18n-scan a11y-code-scan edge-error-scan api-consistency-audit; do
  [ -n "$(find "$P" -path "*/$s/SKILL.md" 2>/dev/null | head -1)" ] && echo "detector: $s" || echo "absent: $s"; done
# C4 history depth (AL-02 age buckets, AL-04, AL-30, AL-32 need it); with no usable history AL-30 compares against a base copy
n=$(git rev-list --count HEAD 2>/dev/null || echo 0); [ "$n" -le 1 ] && echo "history-blind ($n commits)" || echo "history: $n commits (an import or squash is blind too: read the oracle's ages line)"
[ -z "${BASE_DIR:-}" ] && [ -d .refract-fixture/align-base ] && BASE_DIR=.refract-fixture/align-base; echo "AL-30 base: ${BASE_DIR:-git ${BASE:-HEAD~1}}"; export BASE_DIR
[ -z "${BASE_DIR:-}" ] && [ -n "${BASE:-}" ] && [ "$(git rev-parse -q --verify "$BASE^{commit}")" = "$(git rev-parse -q --verify HEAD)" ] && echo "AL-30 NOT RUN: BASE == HEAD (pass BASE=<an older commit or tag>)"
# C5 the diff, on a diff run only
if [ -n "${BASE:-}" ]; then git diff --name-only "$BASE"...HEAD > "$RUN/changed.txt" && wc -l < "$RUN/changed.txt"; fi
exit 0
