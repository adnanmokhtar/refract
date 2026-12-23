#!/usr/bin/env bash
# event-contract-stacks.sh: event contracts and stores in .NET, JVM and Python code
# Usage: bash event-contract-stacks.sh [root ...]   from the repository root; default root "."
# Prints hits under one heading per class, then the classes with no hit. A hit is a candidate, not a finding.
# CAP=<n> lines printed per heading (default 40). Exit: 0 ran, 1 a search failed (named), 3 nothing ran.
if [ $# -gt 0 ]; then ROOTS=("$@"); else ROOTS=(.); fi
for r in "${ROOTS[@]}"; do [ -e "$r" ] || { echo "NOT-RUN: no such root: $r"; exit 3; }; done
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN: ripgrep (rg) is absent. Nothing was searched; search by hand.'; exit 3; }
rg --pcre2-version >/dev/null 2>&1 || { echo 'NOT-RUN: this ripgrep has no PCRE2. Nothing was searched; search by hand.'; exit 3; }
O="$(mktemp -d "${TMPDIR:-/tmp}/event-contract-stacks.XXXXXX")"
g() { echo "## $1"; echo "## $1" >&2; }
scan() {
export LC_ALL=C; ROOTS=(.)
XT=(-g '!**/node_modules/**' -g '!**/{dist,build,out,coverage,generated,__generated__,vendor,target,bin,obj}/**'
    -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata}/**'
    -g '!**/{test_*,*_test}.{py,go}' -g '!**/*{Test,Tests,IT}.{java,kt,cs}' -g '!**/{migrations,migration,seeders,seeds}/**' -g '!**/{docs,ai,.claude,.refract-fixture}/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#)')
# S2 .NET / JVM / Python inbound payloads: files with a typed deserialize and no validation call (read: is the type validated, or is a raw dictionary used?)
g '§2 .NET, JVM, Python: files that parse a message and never validate it'
rg -l0 --pcre2 '\bJsonSerializer\.Deserialize<|\bJsonConvert\.DeserializeObject<|\.readValue\(\s*\w+\.value\(\)|\bjson\.loads\(|\borjson\.loads\(' -g '*.{cs,java,kt,py}' "${XT[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 '\bValidator\b|\bValidate\w*\(|@Valid\b|\bmodel_validate\w*\(|\bparse_obj\(|\bTypeAdapter\(|\bjsonschema\.validate\(|\bfastavro\b|\bAvroDeserializer\b|\bProtobufDeserializer\b'
# S6 KurrentDB .NET and Python appends with no check; Marten: a read-decide (AggregateStreamAsync) then a plain Append in the same file
g '§6 KurrentDB .NET and Python: an append with no check'
rg -n --no-heading --pcre2 '\bAppendToStreamAsync\([^\n]*\bStreamState\.Any\b|\bappend_to_stream\([^\n]*\bcurrent_version\s*=\s*StreamState\.ANY\b|\bappend_to_stream\((?![^\n]*\bcurrent_version\s*=)[^\n]*\)' -g '*.{cs,py}' "${XT[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '§6 Marten: a decision on loaded state, then a plain Append'
rg -l0 --pcre2 '\bAggregateStreamAsync<' -g '*.cs' "${XT[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading --pcre2 '\.Events\.Append\(\s*\w+\s*,\s*(?:new\b|\w+\s*\))' | "${NC[@]}"
# S9 .NET / JVM apply handlers that do I/O (read: does it run on rehydration?); Marten daemon mode (one async projection process per store, EV3; replicas → performance §20)
g '§9 .NET, JVM: I/O inside an apply handler'
rg -n --no-heading -U -o -r '$2' --pcre2 '^(?:[ \t]*@EventSourcingHandler[^\n]*\n)?([ \t]*)(?:(?:public|private|protected|internal)\s+)?(?:void|Task)\s+((?:Apply|When|On)\w*)\s*\([^)]*\)\s*\{(?:(?!\1\})[^\n]*\n){0,12}?(?!\1\})[^\n]*(?:\bawait\s|\.Send\w*\(|\.Publish\w*\(|\bHttpClient\b|\.send\(|\.publish\()' -g '*.{cs,java,kt}' "${XT[@]}" "${ROOTS[@]}"
g '§9 Marten daemon mode'
rg -n --no-heading --pcre2 '\bDaemonMode\.(?:Solo|HotCold)\b|\bAddAsyncDaemon\(' -g '*.cs' "${XT[@]}" "${ROOTS[@]}" | "${NC[@]}"
}
scan > "$O/hits" 2> "$O/err"
awk -v cap="${CAP:-40}" -v full="$O/hits" '
  function done() { if (h != "" && !n) none = none "\n  " h; if (n > cap) print "   ... " n - cap " more in " full }
  /^## / { done(); h = substr($0, 4); n = 0; next }
  h != "" { if (++n == 1) print "## " h; if (n <= cap) print }
  END { done(); print "searched, no hit:" (none == "" ? " none" : none) }' "$O/hits"
awk '/^## / { h = substr($0, 4); next } NF { if (!(h in s)) print "NOT-RUN: " h ": " $0; s[h] = 1; bad = 1 } END { exit bad }' "$O/err"
