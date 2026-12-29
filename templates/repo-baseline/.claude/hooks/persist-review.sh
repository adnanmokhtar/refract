#!/usr/bin/env bash
# SubagentStop hook (every agent but the verifier) — persists a review lens's candidate findings.
#
# A read-only reviewer that was briefed with a run_id ends with one JSON object (schema
# refract/findings/v1). This hook validates it against .claude/schemas/findings.schema.json and the
# posting bar (templates/snippets/posting-bar.md: at most 5 NITs; IMPORTANT only from round 2; no
# style finding where a formatter is configured; every claim restated), stamps signer / authors /
# scope / round from the hook input and git, and writes ai/runs/<run_id>/reviews/<agent>-<lens>.json.
# An agent whose output carries no refract/findings/v1 object writes no review. When it is a run
# reviewer whose brief named a run (or the second reader), the hook records that instead —
# ai/runs/<run_id>/reviews/<agent>.no-findings.json, which the card's closure check refuses ("dispatch
# it again") — and tells the session in a systemMessage. Any other agent: nothing happens.
# A record that arrives with no agent_transcript_path is refused: Claude Code gives one to every
# subagent it runs, so such a record was piped in by hand.
# An investigator instance (/investigate-incident) ends with a refract/hypotheses/v1 object instead: it is
# validated (a supported hypothesis cites evidence and a root-cause line, a refuted one cites contradicting
# evidence), stamped and MERGED by hypothesis id into ai/runs/<run_id>/reviews/hypotheses.json.
#   exit 2  malformed output, a posting-bar breach or no transcript path — stderr goes back to the reviewer
#   exit 0  persisted, a missing findings object recorded, or nothing to persist
# Engine: .claude/scripts/refract_records.py persist-review.
set -uo pipefail
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ${OSTYPE:-} != msys ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
if ! python3 -c "" >/dev/null 2>&1; then
  echo "persist-review: python3 does not run here — this review was NOT persisted." >&2
  exit 1
fi
[ -f .claude/scripts/refract_records.py ] || exit 0
exec python3 .claude/scripts/refract_records.py persist-review
