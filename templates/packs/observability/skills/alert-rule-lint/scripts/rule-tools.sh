#!/usr/bin/env bash
# rule-tools.sh: promtool, pint and amtool over COPIES of the rules, never in the project tree.
# Usage: bash rule-tools.sh <copies folder printed by alert-rule-lint.sh> [folder with the binaries]   from the same root
# Use a promtool of the server's own major: the binary decides what parses (2.x rejects group labels, 3.x accepts them).
# Exit: 0 every tool ran, 1 a tool is absent (named; that lane did not run), 3 no copies folder.
T="$1"; B="${2:-}"; HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; miss=0
[ -n "$T" ] && [ -f "$T/hits" ] || { echo "NOT-RUN: run alert-rule-lint.sh first and pass the folder it prints"; exit 3; }
tool() { if [ -n "$B" ] && [ -x "$B/$1" ]; then echo "$B/$1"; else command -v "$1"; fi; }
mkdir -p "$T/tree"
awk '/^## /{p = ($0 == "## 1 rule files"); next} p { sub(/^  /, ""); print }' "$T/hits" | while IFS= read -r f; do
  mkdir -p "$T/tree/$(dirname "$f")"; cp "$f" "$T/tree/$f"; done
PLAIN=(); while IFS= read -r f; do PLAIN+=("$f"); done < <(rg -l '^groups:' "$T/tree"; ls "$T"/plain/*.yml 2>/dev/null)
if P="$(tool promtool)" && [ ${#PLAIN[@]} -gt 0 ]; then "$P" check rules --lint=all --lint-fatal "${PLAIN[@]}"; echo "promtool exit $? (1 error, 3 lint)"
else echo "NOT-RUN: promtool"; miss=1; fi
if P="$(tool pint)"; then "$P" -c "$HERE/pint.hcl" --offline --no-color --show-duplicates lint --min-severity=info "$T/tree"; echo "pint exit $? (1 = a problem)"
else echo "NOT-RUN: pint"; miss=1; fi
if P="$(tool amtool)" && [ -s "$T/am.json" ]; then "$P" check-config "$T/am.json"; echo "amtool exit $?"
  echo "receiver each emitted label set reaches (this always exits 0; prove a page set with --verify.receivers=<name>):"
  while read -ra L; do [ "${L[0]}" = "(no" ] && L=(); printf '%-40s -> %s\n' "${L[*]:-<none>}" "$("$P" config routes test --config.file="$T/am.json" ${L[@]+"${L[@]}"} 2>/dev/null)"; done < "$T/label-sets.txt"
else echo "NOT-RUN: amtool (absent, or no Alertmanager config was found)"; miss=1; fi
exit $miss
