#!/usr/bin/env bash
# data-test-scan.sh: the places this skill's page asks you to read. Every line printed is a candidate, not a finding.
# Usage: data-test-scan.sh [root]    RUN=<folder outside the repository> keeps the tables · DIRS="a b" searches only those folders
# Output: "== §<n> <what>" and its lines. Nothing under a header: searched and empty. Exit: 0 all ran, 3 something printed NOT-RUN, 2 bad root.
HERE="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; LIB="$HERE/../../incremental-load-scan/scripts"
[ -f "$LIB/data-lib.sh" ] || { echo 'NOT-RUN (the incremental-load-scan skill is not installed beside this one): search by hand with the words on the page'; exit 3; }
. "$LIB/data-lib.sh" data-test-scan "${1:-.}"
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,target,coverage,.venv,venv,dbt_packages,logs}/**' -g '!**/{docs,ai,.claude}/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?:#|--|//)')
graph DQ,SC 10
# 0 THE SURFACE: 0a CI files that run dbt / GX / SQLMesh · 0b GX suites and runners · 0c Soda check files · 0d SQLMesh audits
h '0a where dbt, GX or SQLMesh is run'; rg -n --pcre2 '\b(?:dbt\s+(?:run|build|test|seed|snapshot|source\s+freshness)|great_expectations\s+checkpoint|gx\s+checkpoint|\.run_checkpoint\(|sqlmesh\s+(?:run|plan|test|audit))\b[^\n]*' -g '**/.github/workflows/*.{yml,yaml}' -g '**/.gitlab-ci.yml' -g '**/Jenkinsfile' -g '**/azure-pipelines*.yml' -g '**/bitbucket-pipelines.yml' -g '**/.circleci/*.yml' -g '**/Makefile' -g '**/*.sh' -g '**/dags/**/*.py' --hidden "${X[@]}" "${ROOTS[@]}" | tee "$OUT/CI.txt"; ck 0a ${PIPESTATUS[0]}
h '0b GX suites (count)'; rg -l --pcre2 '"expectation_type"|\bexpect_[a-z_]+\b\s*[(:"]|\bgx\.expectations\.|\bValidationDefinition\b|\bExpectationSuite\b' -g '*.{py,json,yml,yaml}' "${X[@]}" "${ROOTS[@]}" | tee "$OUT/GX.txt" | wc -l; ck 0b ${PIPESTATUS[0]}
h '0c Soda files (count)'; rg -l --pcre2 '^\s*checks\s+for\s+[\w."-]+\s*:|^\s*dataset\s*:\s*\S+[\s\S]{0,400}^\s*checks\s*:' -U -g '*.{yml,yaml}' "${X[@]}" "${ROOTS[@]}" | tee "$OUT/SODA.txt" | wc -l; ck 0c ${PIPESTATUS[0]}
h '0d SQLMesh audits (count)'; rg -n --pcre2 '(?i)^\s*AUDIT\s*\(|^\s*audits\s*[(\[]' -g '*.sql' "${X[@]}" "${ROOTS[@]}" | wc -l; ck 0d ${PIPESTATUS[0]}
# 1 DQ-1 grain: from G (DQ-1 rows); hand lane: model YAML files with no grain test at all
h '1 model YAML with no grain test'; rg -l --pcre2 '^\s*models\s*:' -g '**/models/**/*.{yml,yaml}' "${X[@]}" "${ROOTS[@]}" | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 '^\s*-\s*unique\b|[\[,]\s*unique\s*[\],]|unique_combination_of_columns|dbt_constraints\.primary_key'
# 2 DQ-2 cannot fail: 2a dbt YAML settings (G resolves the effective value); 2b GX tolerance and swallowed errors; 2c Soda datasets with no row_count; 2d SQLMesh non-blocking
h '2 warn, where, enabled: false, error_if'; rg -n --pcre2 '\bseverity\s*:\s*["\x27]?warn\b|\bwhere\s*:\s*["\x27][^\n]*(?i:current_date|current_timestamp|now\(\)|getdate|sysdate|\{\{)|\benabled\s*:\s*false\b|\b(?:error_if|warn_if)\s*:|\bwarn_unenforced\s*:\s*false' -g '*.{yml,yaml}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 2a ${PIPESTATUS[0]}
GX=(); while IFS= read -r f; do GX+=("$f"); done < "$OUT/GX.txt"; [ ${#GX[@]} -gt 0 ] || GX=("$OUT/none")
h '2 GX tolerance and swallowed errors'; rg -n --pcre2 '\bmostly["\x27]?\s*[=:]\s*0?\.\d+|\bcatch_exceptions\s*=\s*True|\bresult_format\s*[=:]\s*["\x27]?BOOLEAN_ONLY' "${GX[@]}" | "${NC[@]}"; ck 2b ${PIPESTATUS[0]}
h '2 Soda datasets with no row_count'; [ -s "$OUT/SODA.txt" ] && tr '\n' '\0' < "$OUT/SODA.txt" | xargs -0 -n1 awk 'function out(){ if (ds != "" && !rc) print FILENAME ": " ds ": no row_count check" } /^[[:space:]]*checks[[:space:]]+for[[:space:]]/{ out(); ds=$3; sub(/:$/, "", ds); rc=0; next } /row_count/{ rc=1 } END{ out() }'
h '2 SQLMesh non-blocking'; rg -n --pcre2 '(?i)\bblocking\s*(?::=|=|:)\s*false\b|_non_blocking\b' -g '*.{sql,py,yml,yaml}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 2d ${PIPESTATUS[0]}
# 3 DQ-3 never executed: 3a CI files that run dbt but never test/build; 3b selectors and exclusions; 3c test steps whose failure is swallowed; 3d GX suites never run
h '3 files that run dbt and never test'; [ -s "$OUT/CI.txt" ] && cut -d: -f1 "$OUT/CI.txt" | sort -u | tr '\n' '\0' | xargs -0 rg -l --pcre2 '\bdbt\s+run\b' | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 '\bdbt\s+(?:build|test)\b'
h '3 selectors that may leave tests out'; [ -s "$OUT/CI.txt" ] && rg --pcre2 '\bdbt\s+(?:build|test|run)\b[^\n]*(?:--exclude\b|--resource-type\b|--select\s+(?!\S*source:)\S+)' "$OUT/CI.txt"
h '3 failures swallowed'; [ -s "$OUT/CI.txt" ] && cut -d: -f1 "$OUT/CI.txt" | sort -u | tr '\n' '\0' | xargs -0 rg -H -n --pcre2 '\b(?:dbt\s+(?:build|test|source\s+freshness)|checkpoint|sqlmesh\s+(?:test|audit))\b[^\n]*(?:\|\|\s*(?:true|:|exit\s+0)|;\s*true\b)|^\s*continue-on-error\s*:\s*true|^\s*allow_failure\s*:\s*true'
h '3 GX suites nobody runs'; [ -s "$OUT/GX.txt" ] && { rg -c --pcre2 '\.run\(|run_checkpoint|checkpoint\s+run|ValidationDefinition|great_expectations|\bgx\b' "$OUT/CI.txt" 2>/dev/null || echo 'GX suites exist and no CI line runs a checkpoint: read the DAGs and jobs that should'; }
# 4 DQ-4 freshness: from G (sources.tsv); hand lane: source YAML files with no freshness or no error_after
h '4 source YAML with no error_after'; rg -l --pcre2 '^\s*sources\s*:' -g '*.{yml,yaml}' "${X[@]}" "${ROOTS[@]}" | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 '\berror_after\b'
# 5 DQ-5 FK and enum gaps: from G (relationships on nullable keys, numeric accepted_values without quote: false, CASE literals vs accepted_values)
# 6 DQ-6 reconciliation: from G (rollup models with no comparing test); 6a package tests comparing two relations; 6b singular tests named for it; in-app rollups → derived-data-scan §3
h '6 tests that compare two relations'; rg -n --pcre2 '\b(?:equal_rowcount|fewer_rows_than|equality|expect_table_aggregation_to_equal_other_table|expect_table_row_count_to_equal_other_table)\b' -g '*.{yml,yaml,sql}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 6a ${PIPESTATUS[0]}
h '6 tests named for reconciliation'; rg --files -g '**/tests/**/*{reconcil,match,equal,tie_out,tieout}*.sql' "${X[@]}" "${ROOTS[@]}"; ck 6b $?
# 7 DQ-7 zero-row success: row-count guards that exist (dbt, GX, Soda, SQLMesh); G lists sources and incrementals with none
h '7 row-count guards (count)'; rg -n --pcre2 '\b(?:expect_table_row_count_to_be_between|expect_table_row_count_to_equal|at_least_one|not_empty|number_of_rows|row_count\s*[>=]|ExpectTableRowCountToBeBetween)\b' -g '*.{yml,yaml,sql,py,json}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | wc -l; ck 7 ${PIPESTATUS[0]}
# 8 DQ-8 coverage shape: from G (tests per layer; incrementals with window/CASE logic and no unit test); unit-test blocks present
h '8 unit tests'; rg -c --pcre2 '^\s*unit_tests\s*:' -g '*.{yml,yaml}' "${X[@]}" "${ROOTS[@]}"; ck 8 $?
exit $RC
