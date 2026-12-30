#!/usr/bin/env bash
# tf-plan-review.sh <plan.json>: the joins over one saved plan. The plan comes from the user's or CI's own run:
#   terraform plan -out=tfplan -detailed-exitcode && terraform show -json tfplan > tfplan.json
# Every row is a candidate, never a finding. Reads the file only: no init, no plan, no cloud call. bash 3.2 and later.
# Windows: jq ends its lines with CRLF there, unless told not to.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || ! type -P jq >/dev/null || if command jq -bn 1 >/dev/null 2>&1; then jq() { command jq -b "$@"; }; else jq() { command jq "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"; }; fi # -b came in 1.7
SK="$(cd "$(dirname "$0")/../.." && pwd)"   # the folder that holds the sibling skills
P="${1:-tfplan.json}"; LS="${LS:-$SK/iac-lifecycle-scan/scripts}"
[ -f "$P" ] || { echo "NOT-RUN: no plan at $P" >&2; exit 2; }
command -v jq >/dev/null 2>&1 || { echo "NOT-RUN: jq is not installed. Read the plan with the questions in SKILL.md."; exit 2; }
echo '# engine version, number of resource changes'
jq -r '.terraform_version, (.resource_changes | length)' "$P"
echo '# joins: CLASS, address, detail'
jq -r -f "$LS/plan-joins.jq" "$P" | sort -u
echo '# changes: address, actions, reason, replace_paths, type'
jq -r '.resource_changes[] | select(.change.actions != ["no-op"] and .change.actions != ["read"])
  | [.address, (.change.actions | join(",")), (.action_reason // "-"), (.change.replace_paths // [] | tostring), .type] | @tsv' "$P"
