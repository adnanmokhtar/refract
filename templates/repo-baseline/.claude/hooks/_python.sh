#!/usr/bin/env bash
# Sourced by the hooks whose engine is a Python script: runs it, and tells an answer from a python that did not run.
#
#   refract_python <script> [args…]      gives $payload to the script on stdin
#     returns the script's own 0 or 2; 127 when no working Python 3 is here; any other code: the script broke.
#
# On Windows `python3` may be the shop's stub, which runs nothing and ends with 49, while the real one is `python`.
# The working case costs nothing extra: python is only probed after an answer that is neither 0 nor 2.
# What each caller does with "did not run" is its own rule, and never silence: Claude Code lets a call through on
# every exit but 2, so a guard that dies looks exactly like a guard that agreed.
export PYTHONUTF8=1

refract_python() {
  local code=127
  if command -v python3 >/dev/null 2>&1; then
    printf '%s' "${payload:-}" | python3 "$@"; code=${PIPESTATUS[1]}
    case "$code" in 0 | 2) return "$code" ;; esac
    python3 -c "" >/dev/null 2>&1 && return "$code"
  fi
  python -c "import sys; sys.exit(sys.version_info[0] != 3)" >/dev/null 2>&1 || return 127
  printf '%s' "${payload:-}" | python "$@"; return "${PIPESTATUS[1]}"
}
