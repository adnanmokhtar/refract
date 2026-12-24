#!/usr/bin/env bash
# llm-gateway-audit.sh: the candidate lists behind this skill's page. Every line printed is a candidate, not a finding.
# Usage: llm-gateway-audit.sh [root]    MAX=60 lines shown per group (0 = all) · RUN=<folder outside the repository> to share the inventory · SEAM=<glob> names the gateway
# Output: the inventory's summary, then "== <group>: <count>" and its hits. Exit: 0 every lane ran, 3 a lane printed NOT-RUN, 2 bad root.
HERE="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; LIB="$HERE"
[ -f "$LIB/ai-lib.sh" ] || { echo 'NOT-RUN (the llm-gateway-audit skill is not installed beside this one): search by hand with the words on the page'; exit 3; }
. "$LIB/ai-lib.sh" llm-gateway-audit "${1:-.}"

g '§1 call or client outside the seam'
site '$23=="out"' '$3"\t"$5"\tmodel="$8'
g '§B1 call on SDK default timeout or retries, or with none'
site '$3=="call" && ($10=="-" || $10 ~ /^sdk-default/ || $11 ~ /^sdk-default/)' '"timeout="$10"\tretries="$11'
g '§B1a retry layers in the feature folders'
r '\battempts\s*[:=]\s*[2-9]|\bautoretry_for\b|\bmax_retries\s*[:=]\s*[1-9]|\bmaxRetries\s*:\s*[1-9]|@retry\b|\btenacity\b|\bpRetry\s*\(|\bwith_retry\s*\(|\b(?:Model|Tool)RetryMiddleware\b' "${X[@]}" "${T[@]}" "${MOD_DIRS[@]}"
g '§B1b deadlines of the callers'
r '\bmaxDuration\b|\bproxy[-_]read[-_]timeout\b|\btimeout_keep_alive\b|\b(?:server|app)\.(?:setTimeout|timeout)\b|\b(?:requestTimeout|headersTimeout)\b|\b\w*[Dd]eadline\w*Interceptor\b|\bAbortSignal\.any\b' "${X[@]}" "${T[@]}" .
g '§B2 call with no output cap'
site '$3=="call" && $9=="-"' '$5"\tmodel="$8'
g '§B2 history that grows in the files that build prompts'
r '\b(?:history|messages|turns|conversation|chatHistory|chat_history)\b\s*(?:=\s*\[\s*\.\.\.\w+|\.concat\(|\.push\(|\+=|\.extend\(|\.append\()' "${CALLS[@]}"
g '§B3 fallback and overload branches'
r '\b(?:overloaded_error|RateLimitError|APIStatusError|InternalServerError|with_fallbacks|ModelFallbackMiddleware|fallbackModels?|FALLBACK_MODEL\w*)\b|\bstatus(?:Code)?\s*===?\s*529\b' "${X[@]}" "${T[@]}" "${MOD_DIRS[@]}"
g '§B4 streaming calls'
site '$3=="call" && $12=="y"' '$5"\tinclude_usage="$13'
g '§B4 abort and error branches in the files that call or build prompts'
r '\babortSignal\b|\b(?:req|request)\.signal\b|\.on\(\s*["\x27]close["\x27]|\bis_disconnected\s*\(|\br\.Context\(\)|\bcontext\.Background\(\)|\btype\s*===?\s*["\x27]error["\x27]|\bfinally\b' "${CALLS[@]}"
g '§B5 prompt cache markers and keys'
r '\bcache_control\b|\bcacheControl\b|\bprompt_cache_key\b|\bcachePoint\b' "${X[@]}" "${T[@]}" "${MOD_DIRS[@]}"
g '§L1 calls inside a loop'
site '$3=="call" && $21!="-"' '"loop="$21"\tcap="$22'
g '§L1 SDK and framework versions'
awk 'NR > 1 && NF' "$INV/versions.tsv"
g '§L1 loop conditions and caps'
r '\bwhile\b[^\n]*\b(?:stop_reason|finish_reason|finishReason|tool_calls|toolCalls)\b|\bmax_iterations\s*=\s*None\b|\bmax_turns\s*=\s*None\b|\brecursion_limit\b|\brecursionLimit\b|\bstopWhen\b|\bmaxSteps\b|\b(?:ModelCall|ToolCall)LimitMiddleware\b|\bMAX_\w*(?:ITERATION|STEP|ROUND|TURN|HOP)S?\b' "${X[@]}" "${T[@]}" "${MOD_DIRS[@]}"
g '§L2 tool definitions and call ids'
r '\b(?:tool_call_id|toolCallId|tool_use_id)\b|@tool\b|\bfunction_tool\b|\btool\(\s*\{|\bDynamicStructuredTool\b' "${X[@]}" "${T[@]}" "${MOD_DIRS[@]}"
g '§M1 files that meter model use, most words first'
rg -l0 --pcre2 '(?i)\b(?:assistant|extraction|completion|ai[_-]?(?:chat|credit|wallet)|llm|prompt|tool_calls)\b' "${X[@]}" "${T[@]}" "${MOD_DIRS[@]}" | xargs -0 -r rg -c --with-filename --pcre2 '(?i)\b(?:debit|charge|credit|wallet|meter|billing|quota|consume|deduct|reserve|settle|refund)\w*\b' | sort -u | sort -t: -k2 -nr | head -15
g '§M2 where usage and price come from'
r '\binclude_usage\b|\bmessage_delta\b|\busage\.\w+\s*\+=|\b(?:tiktoken|gpt-tokenizer|countTokens|count_tokens)\b|\.length\s*/\s*4\b|\bPRICES?\s*\[|\.get\(\s*\w*[mM]odel\w*\s*,\s*0\s*\)' "${X[@]}" "${T[@]}" "${MOD_DIRS[@]}"
g ''
exit $RC
