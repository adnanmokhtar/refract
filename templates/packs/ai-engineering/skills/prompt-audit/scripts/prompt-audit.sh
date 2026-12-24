#!/usr/bin/env bash
# prompt-audit.sh: the candidate lists behind this skill's page. Every line printed is a candidate, not a finding.
# Usage: prompt-audit.sh [root]    MAX=60 lines shown per group (0 = all) · RUN=<folder outside the repository> to share the inventory
# Output: the inventory's summary, then "== <group>: <count>" and its hits. Exit: 0 every lane ran, 3 a lane printed NOT-RUN, 2 bad root.
HERE="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; LIB="$HERE/../../llm-gateway-audit/scripts"
[ -f "$LIB/ai-lib.sh" ] || { echo 'NOT-RUN (the llm-gateway-audit skill is not installed beside this one): search by hand with the words on the page'; exit 3; }
. "$LIB/ai-lib.sh" prompt-audit "${1:-.}"

g '§S1 §S2 output text matched, split or parsed'
r '\b(?:content|text|output|completion|answer|reply|arguments|result)\w*\b[^\n]{0,40}(?:\.match\(|\.split\(|\.replace\(/|\bre\.(?:search|match|findall)\()|\b(?:re\.(?:search|match|findall)|JSON\.parse|json\.loads)\s*\(\s*[\w.\[\]?]*\b(?:content|text|output|completion|answer|arguments)\b' "${X[@]}" "${T[@]}" "${MOD_DIRS[@]}"
g '§S2 call files with no validation'
site '$3=="call" && $20=="-"' '$5'
g '§S3 call files that never read the stop reason or a refusal'
site '$3=="call" && ($17=="-" || $18=="-")' '"stop_read="$17"\trefusal_read="$18"\t"$5'
g '§S4 validation retries'
r '\bwhile\b[^\n]*\b(?:valid|isValid|parsed|success|ok)\b|\bmax_retries\s*=\s*(?:None|\d{2,})|\binstructor\.(?:from_\w+|patch)\b|\bOutputFixingParser\b|\bRetryOutputParser\b' "${X[@]}" "${T[@]}" "${MOD_DIRS[@]}"
g '§S5 tool calls without strict'
site '$3=="call" && $14=="y" && $16=="-"' '$5"\ttool_choice="$15'
g '§S5 JSON mode with no schema'
r 'response_format\s*[:=]\s*\{\s*["\x27]?type["\x27]?\s*:\s*["\x27]json_object' "${X[@]}" "${T[@]}" "${MOD_DIRS[@]}"
g '§V1 model ids with a dated status'
awk -F'\t' 'NR>1 && $6!="UNLISTED"' "$MODELS"
g '§V1 model ids the table does not list: check each on the provider page'
awk -F'\t' 'NR>1 && $6=="UNLISTED" {print $3}' "$MODELS" | sort | uniq -c
g '§V2 model id read from config'
awk -F'\t' 'NR>1 && $3=="config" && $25 ~ /MODEL/ {print $1":"$2"\t"$25}' "$SITES"
r '(?:process\.env|import\.meta\.env|os\.environ|os\.getenv|getenv)\W{1,3}\w*MODEL\w*' "${X[@]}" "${T[@]}" .
g '§V3 model, cap and tool choice of each call'
site '$3=="call"' '"model="$8"\tcap="$9"\ttool_choice="$15"\tstream="$12'
g '§V3 sampling, thinking, reasoning parameters'
r '\b(?:temperature|top_p|top_k|topP|topK|frequency_penalty|presence_penalty)\b\s*["\x27]?\s*[:=]|\bthinking\s*[:=]|\bbudget_tokens\b|\breasoning_effort\b|\breasoning\s*:\s*\{' "${X[@]}" "${T[@]}" "${MOD_DIRS[@]}"
g '§V3 assistant message written by hand: is it the last one sent?'
r 'role\s*["\x27]?\s*:\s*["\x27]assistant["\x27]\s*,\s*["\x27]?content\b' "${X[@]}" "${T[@]}" "${MOD_DIRS[@]}"
g '§P prompt version ids'
r '\b(?:prompt_?version|promptVersion|PROMPT_V\w*|prompt_?id|promptHash|prompt_hash)\b' "${X[@]}" "${T[@]}" .
g '§P instructions written into data or tool results'
r '["\x27\x60]\s*(?:SYSTEM|IMPORTANT|INSTRUCTIONS?)\s*:' "${X[@]}" "${T[@]}" "${MOD_DIRS[@]}"
g '§R files that hold a prompt'
awk -F'\t' 'NR>1 && $3=="prompt" {print $1":"$2}' "$SITES"
g ''
exit $RC
