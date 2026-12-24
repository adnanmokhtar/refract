#!/usr/bin/env bash
# algo-context.sh: what an algorithms audit of a large tree needs first: the entry points per file and the test harness a proof can use.
# Usage: algo-context.sh [root] [code-root ...]     Exit: 0 ran, 2 bad root, 3 no ripgrep with PCRE2. Bash 3.2. Read-only.
set -u
rg --pcre2-version >/dev/null 2>&1 || { echo "NOT-RUN: every group (ripgrep with PCRE2 is not installed). Search by hand with the page's class list."; exit 3; }
rg() { command rg --sort path "$@"; }   # stable order, so two runs compare
say() { printf '\n== %s\n' "$1"; }
cd "${1:-.}" || exit 2; [ $# -gt 0 ] && shift
ROOTS=("$@"); [ ${#ROOTS[@]} -eq 0 ] && ROOTS=(.)
X=(-g '!**/node_modules/**' -g '!**/{dist,build,target,vendor,.venv,coverage,generated}/**' -g '!**/*.{md,mdx,lock,snap,map,min.js}')
T=(-g '!**/{test,tests,__tests__,spec,e2e,__mocks__,fixtures,testdata,seeds,migrations,docs,locales,i18n}/**' -g '!**/*.{spec,test,e2e-spec,stories,fuzz-spec}.*')
say 'A1. Entry points per file: routes, resolvers, consumers, schedules. Read these paths first.'
rg -c --pcre2 '@(?:Get|Post|Put|Patch|Delete|ResolveField|Process|Cron|Interval|EventPattern|MessagePattern|GetMapping|PostMapping|RequestMapping|Scheduled|KafkaListener)\(|@(?:Query|Mutation)\(\s*\(\)\s*=>|\b(?:app|router|fastify|server)\.(?:get|post|put|patch|delete|route)\(\s*["\x27`]|@(?:app|router|api)\.(?:get|post|put|patch|delete)\(|@(?:shared_task|celery\.task)\b|\.(?:HandleFunc|GET|POST)\(\s*"/' "${X[@]}" "${T[@]}" "${ROOTS[@]}"
say 'A2. The proof harness: property libraries, a fuzzer, spies. None: HARNESS is UNVERIFIED (no harness).'
rg -l --pcre2 '(?:from\s+|require\(\s*)["\x27](?:fast-check|@fast-check/\w+)["\x27]|^\s*(?:from|import)\s+hypothesis\b|\bnet\.jqwik\b|\bproptest!|pgregory\.net/rapid|\bFsCheck\b|\bCsCheck\b|\bvi\.spyOn\(|\bjest\.spyOn\(|\bmock\.patch\(' -g '!**/node_modules/**' -g '!**/{dist,build,vendor,.venv}/**' .
rg --files -g '**/*.fuzz-spec.*' -g '**/fuzz/**' -g '!**/node_modules/**' .
exit 0
