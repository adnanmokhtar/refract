#!/usr/bin/env bash
# tests/other-readers/run.sh: other-readers.py names the untouched files that work with a change's names.
# The checks are in run.py. Usage: bash tests/other-readers/run.sh   Exit: 0 all hold · 1 any failed.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
exec python3 "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/run.py"
