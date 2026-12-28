#!/usr/bin/env bash
# tests/other-readers/run.sh: other-readers.py names the untouched files that work with a change's names.
# The checks are in run.py. Usage: bash tests/other-readers/run.sh   Exit: 0 all hold · 1 any failed.
exec python3 "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/run.py"
