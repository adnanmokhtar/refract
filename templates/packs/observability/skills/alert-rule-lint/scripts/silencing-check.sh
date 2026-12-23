#!/usr/bin/env bash
# silencing-check.sh: does a fix quiet the signal instead of repairing it? Reads the diff from a commit to the working tree.
# Usage: bash silencing-check.sh <commit the fix started from>   from the repository root
# Every line printed is cited as right in the closure row (a person's yes for an existing alert), or its change is reverted.
# Exit: 0 nothing printed, 1 lines printed, 3 did not run.
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN: ripgrep (rg) is absent; read the diff by hand'; exit 3; }
BASE="$1"; git rev-parse --verify -q "$BASE^{commit}" >/dev/null || { echo "NOT-RUN: no such commit: ${BASE:-none given}"; exit 3; }
D="$(mktemp "${TMPDIR:-/tmp}/silencing.XXXXXX")"; found=0
show() { [ -n "$2" ] && { echo "## $1"; printf '%s\n' "$2"; found=1; }; return 0; }
git diff -U0 "$BASE" > "$D"
show 'added: quiets a signal' "$(rg -n --pcre2 '^\+(?!\+\+)(?:\s*-?\s*(?:for|keep_firing_for):|.*(?:exp_alerts:\s*\[\s*\]|#\s*pint\s+(?:disable|snooze|ignore)|--lint=none|\bseverity:\s*["\x27]?(?:ticket|info|none|warning|low)\b|\breceiver:\s*["\x27]?(?:null|blackhole|devnull|dev-null)\b|\binhibit_rules:|\b(?:mute_)?time_intervals:|\bnotify_no_data\s*=\s*false|\bon_missing_data\b|\bnoDataState:\s*["\x27]?OK\b|\blevel:\s*["\x27]silent["\x27]|\benabled:\s*false|\bautoLogging:\s*false|\balways_off\b|\bOTEL_SDK_DISABLED\b|(?:sampleRate|tracesSampleRate|traces_sample_rate|OTEL_TRACES_SAMPLER_ARG|ratio)\s*[:=]\s*["\x27]?0(?:\.0+)?(?![.\d])|\bignoreErrors\s*:|\baction:\s*["\x27]?(?:drop|labeldrop)\b|\b(?:jest|vi)\.mock\([^)]*(?:pino|logger|winston|@opentelemetry|@sentry|prom-client)|#\s*noqa:\s*(?:G00\d|TRY40\d|T201|LOG\d+)|//\s*nolint:\s*(?:sloglint|spancheck|contextcheck|loggercheck)|#pragma\s+warning\s+disable\s+CA(?:2254|2017|1848)|eslint-disable[^\n]*no-console))' "$D")"
show 'removed: a rule, its test, or a metric or label name' "$(rg -n --pcre2 '^-(?!--)(?:\s*-?\s*(?:alert|record):\s*\S|.*\b(?:exp_alerts|alert_rule_test|promql_expr_test):|.*(?:\bname\s*:\s*["\x27][a-z_:][\w:.]*["\x27]|\blabelNames\b|\bWithLabelValues\(|\bOpts\s*\{))' "$D")"
show 'files that decide who is paged, SLOs, the pipeline or retention' "$(git diff --name-only "$BASE" | rg -n --pcre2 '(?:alertmanager|sloth|pyrra|openslo|(?:^|/)slos?/|loki|promtail|alloy|collector|otel|fluent-bit|vector)[^\n]*\.(?:ya?ml|alloy|river|conf)$|values[^/]*\.ya?ml$|(?:^|/)prometheus\.ya?ml$|\.tf$|(?:^|/)slos\.md$')"
rm -f "$D"; [ $found = 0 ] && echo "nothing in this diff quiets a signal"; exit $found
