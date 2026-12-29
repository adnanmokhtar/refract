#!/usr/bin/env bash
# llm-trust-scan: prints candidate lines per group. A hit is a candidate to read, never a finding.
# Usage: bash llm-trust-scan.sh [root]    (default: the current directory)
# The last line lists the groups that ran and found nothing. NOT-RUN = that lane was not searched.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
cd "${1:-.}" || exit 2
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: every group. ripgrep (rg) is not installed; search by hand from the skill page."; exit 3; }
echo x | command rg -q --pcre2 x 2>/dev/null || { echo "NOT-RUN: every group. This rg has no PCRE2 support; search by hand from the skill page."; exit 3; }
_g=setup
h() { _g="$1"; printf '\n== %s  %s\n' "$1" "$2"; }
rg() { command rg "$@"; local r=$?; [ "$r" -le 1 ] || echo "NOT-RUN: $_g (rg exit $r; its error is above, hits shown are partial)" >&3; return "$r"; }

{ exec 3>&1
RUN="${RUN:-$(mktemp -d "${TMPDIR:-/tmp}/llm-trust.XXXXXX")}"; LS=.claude/skills/llm-gateway-audit/scripts/llm-sites.py
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,target,coverage,.next,.venv,venv,generated,__generated__}/**' -g '!**/*.min.*' -g '!*.{md,mdx,lock,snap,map,svg}' -g '!**/docs/**' -g '!/ai/**' -g '!/.claude/**')
T=(-g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata}/**' -g '!**/*.{spec,test,e2e-spec,stories,test-data}.*' -g '!**/test_*.py' -g '!**/*_test.go' -g '!**/{migrations,locales,locale,i18n,translations}/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(//|/\*|\*(\s|/|$)|#(?!\{)|<!--)')        # drops comment-only lines
ROOTS=(); while IFS= read -r d; do ROOTS+=("$d"); done < <(rg --files -g '*.{ts,tsx,mts,js,jsx,mjs,py,go,rb,java,kt,cs,php,vue,svelte}' -g '!*.config.*' "${X[@]}" "${T[@]}" . | cut -d/ -f2 | sort -u | while IFS= read -r t; do if [ -d "$t" ]; then echo "$t"; else echo .; fi; done | sort -u)
case " ${ROOTS[*]} " in *" . "*) ROOTS=(.) ;; esac; [ ${#ROOTS[@]} -gt 0 ] || ROOTS=(.); echo "ROOTS: ${ROOTS[*]}"
# F. the LLM files: the inventory when the ai-engineering pack is installed, plus a wire / SDK / role lane that works without it
if [ -f "$LS" ]; then python3 -I -B "$LS" . --out="$RUN/inv" > "$RUN/inv.txt"; echo "llm-sites exit $? (2 = blocked: stop)"; awk -F'\t' 'NR>1 && $3!="config" {print $1}' "$RUN/inv/sites.tsv" | sort -u > "$RUN/llm-files.txt"; else echo "llm-sites NOT-RUN (ai-engineering pack not installed): lane F alone"; : > "$RUN/llm-files.txt"; fi
h F 'the model-call files'
echo "run folder: $RUN"
rg -l --pcre2 '\b(?:max_tokens|max_completion_tokens|tool_choice|toolChoice|response_format|stream_options)\b\s*["\x27]?\s*[:=]|/chat/completions\b|/v1/responses\b|:generateContent\b|(?:\bfrom\s+|\brequire\(\s*|\bimport\(\s*)["\x27](?:openai|@anthropic-ai/sdk|ai|@ai-sdk/[\w-]+|@langchain/[\w-]+|langchain(?:/[\w/-]+)?|@openai/agents|@google/genai|@modelcontextprotocol/sdk[\w/.-]*)["\x27]|^\s*(?:from|import)\s+(?:openai|anthropic|langchain\w*|langgraph|llama_index|litellm|mcp)\b|\brole\s*:\s*["\x27](?:system|developer|tool)["\x27](?!\s*\|)' -g '*.{ts,tsx,mts,cts,js,jsx,mjs,cjs,py,go,rb,java,kt,cs,php,vue,svelte}' "${X[@]}" "${T[@]}" "${ROOTS[@]}" >> "$RUN/llm-files.txt"; echo "rg F exit $?"
sort -u -o "$RUN/llm-files.txt" "$RUN/llm-files.txt"; LLM_PATHS=(); while IFS= read -r f; do [ -f "$f" ] && LLM_PATHS+=("$f"); done < "$RUN/llm-files.txt"
AI_DIRS=(); while IFS= read -r d; do AI_DIRS+=("$d"); done < <(for f in "${LLM_PATHS[@]}"; do dirname "$(dirname "$f")"; done | sort -u | awk '{ for (i = 1; i <= n; i++) if (index($0 "/", k[i] "/") == 1) next; k[++n] = $0; print }')
case " ${AI_DIRS[*]} " in *" . "*) AI_DIRS=(.) ;; esac
[ ${#AI_DIRS[@]} -gt 0 ] && while IFS= read -r f; do LLM_PATHS+=("$f"); done < <(rg --files -g '*{prompt,Prompt,PROMPT}*' -g '*{context-builder,context_builder}*' "${X[@]}" "${T[@]}" "${AI_DIRS[@]}")   # prompt modules hold no call
LLM_ROOTS=("${ROOTS[@]}"); CFG_ROOTS=(.); echo "LLM files: ${#LLM_PATHS[@]} · AI_DIRS: ${AI_DIRS[*]:-none}"
[ ${#LLM_PATHS[@]} -gt 0 ] || { echo "no LLM call site: §1–§3 and §5 are N/A (no model call); §4a and §6 still run repo-wide"; mkdir -p "$RUN/none"; LLM_PATHS=("$RUN/none"); AI_DIRS=("$RUN/none"); LLM_ROOTS=("$RUN/none"); CFG_ROOTS=("$RUN/none"); }
# 1. prompt roles: privileged text with interpolation (1a); third-party text in the user role (1b); tool results fed back (1c);
#    fixed delimiters (1d); classifier-only defences (1e); memory writes and agent handoffs (1f)
h 1a 'text placed into a system or developer prompt'
rg -n --pcre2 '(?:\bsystem\s*[:=]|\binstructions\s*[:=]|\bsystem_prompt\s*[:=]|\bSystemMessage\s*\(|\(\s*["\x27]system["\x27]\s*,|\brole\s*:\s*["\x27](?:system|developer)["\x27]).*(?:\$\{|\bf["\x27]|\.format\(|["\x27\x60]\s*\+\s*[\w(]|%\s*\()|["\x27]?\btext["\x27]?\s*:\s*(?:\x60[^\x60\n]*\$\{|f["\x27][^"\x27\n]*\{)|\bSystemMessage\(\s*(?:content\s*=\s*)?(?!["\x27f])[\w\[]' "${LLM_PATHS[@]}"; echo "rg 1a exit $?"
h 1b 'third-party text in the user role'
rg -n --pcre2 '\brole\s*:\s*["\x27]user["\x27]\s*,\s*content\s*:\s*[^,}\n]*\b(?:doc|docs|document|chunk|chunks|context|email|mail|body|page|html|retrieved|results?|ticket|issue|transcript|notes?)\b|\bHumanMessage\(\s*(?:content\s*=\s*)?(?:doc|document|context|retrieved|email|page)' "${LLM_PATHS[@]}"; echo "rg 1b exit $?"
h 1c 'tool results fed back to the model'
rg -n --pcre2 '\brole\s*:\s*["\x27]tool["\x27]|\btype\s*:\s*["\x27]tool_result["\x27]|\bToolMessage\(|\bfunction_call_output\b|\btool_call_id\s*:|\.join\([^)\n]*\b(?:page_content|pageContent)\b|\bpage_?[cC]ontent\b[^\n]*\.join\(' "${LLM_PATHS[@]}"; echo "rg 1c exit $?"
h 1d 'fixed delimiters around outside text'
rg -n --pcre2 '["\x27\x60]\s*<(?:document|doc|context|data|email|untrusted|input|user_input|search_results?)>\s*(?:\$\{|["\x27\x60]\s*\+)' "${LLM_PATHS[@]}"; echo "rg 1d exit $?"
h 1e 'classifier defences'
rg -n --pcre2 '\b(?:moderations\.create|LLMGuard|llm_guard|[Rr]ebuff|[Ll]akera|[Pp]romptShields?|nemoguardrails|detect_?[iI]njection|is_?[iI]njection|check_?[pP]rompt_?[iI]njection)\b' "${X[@]}" "${T[@]}" "${AI_DIRS[@]}"; echo "rg 1e exit $?"
h 1f 'memory writes and agent handoffs'
rg -n --pcre2 '\b(?:memory|memories|longTermMemory|store)\.(?:save|add|put|upsert|write|remember)\w*\(|\bremember\w*\s*\(|\bsave_memory\b|\badd_memories\b|\bhandoffs?\s*[:=(]|\btransfer_to_\w+' "${X[@]}" "${T[@]}" "${AI_DIRS[@]}"; echo "rg 1f exit $?"
# 2. tools and agency: the tool inventory (2a); ids taken from model arguments (2b); service credentials in tool code (2c);
#    effectful tools (2d) against approval markers (2e); unconstrained sink arguments (2f); approval the model can supply (2g);
#    restrictions stated only in prompts (2h)
h 2a 'the tool list'
rg -n --pcre2 '\btool\(\s*\{|@tool\b|\bfunction_tool\b|\b(?:Dynamic)?StructuredTool\b|\bFunctionTool\b|\bfunction_declarations\b|\b(?:server|mcp)\.(?:tool|registerTool)\(|\btools\s*[:=]\s*(?:\[|\{|[A-Z][A-Z0-9_]{2,}\b)|\btype\s*:\s*["\x27]function["\x27]|\bname\s*:\s*["\x27][a-z][a-z0-9]*(?:_[a-z0-9]+)+["\x27]\s*,\s*\n\s*description\s*:' -U "${X[@]}" "${T[@]}" "${ROOTS[@]}" > "$RUN/tools.txt"; echo "rg 2a exit $? ($(wc -l < "$RUN/tools.txt") tool lines)"
cat "$RUN/tools.txt"
TOOL_PATHS=(); while IFS= read -r f; do TOOL_PATHS+=("$f"); done < <({ cut -d: -f1 "$RUN/tools.txt"; rg --files -g '*{tool,Tool}*' "${X[@]}" "${T[@]}" "${AI_DIRS[@]}"; } | sort -u); [ ${#TOOL_PATHS[@]} -gt 0 ] || TOOL_PATHS=("$RUN/none")
h 2b 'ids taken from the model'\''s arguments'
rg -n --pcre2 '\b(?:args|input|params|arguments|toolInput|tool_input|parsedArgs)\.(?:tenant_?[iI]d|user_?[iI]d|account_?[iI]d|org(?:anization)?_?[iI]d|customer_?[iI]d|workspace_?[iI]d|owner_?[iI]d)\b|\b(?:tenant_?[iI]d|user_?[iI]d|account_?[iI]d|org_?[iI]d|customer_?[iI]d)\s*:\s*(?:z\.|\{\s*type\s*:)|\bdef\s+\w+\(\s*(?:self,\s*)?(?:user_id|tenant_id|account_id|org_id|customer_id)\s*:|\bargs\??\s*:\s*\{[^}\n]*\b(?:tenant_?[iI]d|user_?[iI]d|account_?[iI]d|org_?[iI]d|customer_?[iI]d)\??\s*:' "${TOOL_PATHS[@]}"; echo "rg 2b exit $?"
h 2c 'service credentials in tool code'
rg -n --pcre2 '\b(?:SERVICE_ROLE\w*|service_role|serviceRole|supabaseAdmin|createAdminClient|adminClient|ADMIN_(?:TOKEN|KEY|API_KEY)|GITHUB_(?:TOKEN|PAT)|GH_TOKEN|asAdmin|runAsSystem|bypassRls|BYPASSRLS|[A-Z_]*ADMIN[A-Z_]*_(?:URL|DSN|KEY|TOKEN|SECRET))\b' "${TOOL_PATHS[@]}"; echo "rg 2c exit $?"
h 2d 'tools that write, spend, send or run'
rg -n --pcre2 '\b(?:name\s*:\s*|def\s+|tool\(\s*)["\x27]?(?:delete|drop|remove|refund|transfer|pay|charge|send|email|post|publish|merge|exec|execute|run|write|cancel|grant|invite|create|edit|update|change|set|push|export|assign|approve|submit|place|upload|move|archive|close)_\w*' "${TOOL_PATHS[@]}" > "$RUN/effect-tools.txt"; echo "rg 2d exit $?"; cat "$RUN/effect-tools.txt"
h 2e 'files holding an approval step'
rg -l --pcre2 '\b(?:needsApproval|interrupt\(|requireApproval|requires_approval|confirm(?:ation)?_?[tT]oken|approval_?[tT]oken|HumanInTheLoop|human_in_the_loop|permissionMode|pendingConfirmation)\b' "${X[@]}" "${T[@]}" "${AI_DIRS[@]}"; echo "rg 2e exit $? (files holding an approval primitive)"
h 2f 'unlimited url, path, sql or command arguments'
rg -n --pcre2 '\b(?:url|uri|href|link|path|filePath|file_path|filename|cmd|command|sql|query|selector)\s*:\s*z\.string\(\)(?!\s*\.(?:url|regex|max|refine|startsWith|uuid|enum))|\bexecute\s*:\s*async\s*\(\s*\{[^}]*\b(?:url|path|file|sql|cmd|command)\b' "${TOOL_PATHS[@]}"; echo "rg 2f exit $?"
h 2g 'approval the model can supply'
rg -n --pcre2 '\b(?:approved|confirmed|userConfirmed|user_confirmed|is_approved|confirmation)\s*:\s*(?:z\.(?:boolean|string)|boolean|bool|\{\s*type\s*:\s*["\x27](?:boolean|string))|\b(?:args|input|params)\.(?:approved|confirmed|confirmationToken|approvalToken)\b' "${TOOL_PATHS[@]}"; echo "rg 2g exit $?"
h 2h 'restrictions stated only in the prompt'
rg -n --pcre2 '(?i)\b(?:you are (?:in )?read[- ]only|read[- ]only mode|do not (?:call|use) (?:the )?\w+ tool|never (?:call|use) (?:the )?\w+ tool|only (?:call|use) (?:the )?\w+ tools?)\b' "${X[@]}" "${T[@]}" "${AI_DIRS[@]}"; echo "rg 2h exit $?"
# 3. output: renderers of model text and their image / raw-HTML handling (3a), CSP img-src (3b), model fields driving price,
#    status or role (3c); the completion-source list the sink detectors read (3s)
h 3a 'renderers of model text'
rg -n --pcre2 '<(?:ReactMarkdown|Markdown|Streamdown|MessageResponse)\b|\brehype-?[rR]aw\b|\bmarked(?:\.parse)?\(|\bmarkdown-it\b|\bmd\.render\(|\bmermaid\.(?:render|run|init)\b|\bv-html\s*=' "${X[@]}" "${T[@]}" "${LLM_ROOTS[@]}" | "${NC[@]}"; echo "rg 3a exit ${PIPESTATUS[0]}"
h 3b 'content policy for images'
rg -n --pcre2 '\bimg-src\b[^;\n"\x27]*(?:\*|https:|data:|blob:)' "${X[@]}" "${LLM_ROOTS[@]}" | "${NC[@]}"; echo "rg 3b exit ${PIPESTATUS[0]}"
h 3c 'model fields that set a price, status or role'
rg -n --pcre2 '\b(?:parsed|output|completion|extraction|extracted|draft|verdict|toolArgs|toolInput|llmResult|aiResult|modelOutput|result)\.(?:price|unit_?[pP]rice|amount|total|discount\w*|quantity|qty|status|role|isAdmin|is_admin|permissions?|plan|credits?)\b(?!\s*[=!]==?)' "${LLM_PATHS[@]}"; echo "rg 3c exit $?"
h 3s 'completion values the other detectors take as a source'
rg -n --pcre2 '\.choices\[\d+\]\.(?:message\.content|delta\.content)|\.content\[\d+\]\.text\b|\.output_text\b|\b(?:result|response|completion|res)\.text\b|\.tool_calls\b|\btoolCalls\b|\.toolCalls\[|\bAIMessage\b|\.function\.arguments\b' "${LLM_PATHS[@]}" > "$RUN/completion-sources.txt"; echo "rg 3s exit $? ($(wc -l < "$RUN/completion-sources.txt") completion sources → xss-scan, injection-scan, ssrf-scan, file-access-scan)"
cat "$RUN/completion-sources.txt"
# 4. secrets and data: provider keys behind a client bundler prefix or browser flag (4a); env and secrets interpolated into prompts (4b);
#    authorization stated in a prompt (4c); whole records serialised into prompts (4d); the transfer register (4r)
h 4a 'provider key behind a client prefix'
rg -n --pcre2 '\b(?:NEXT_PUBLIC|VITE|EXPO_PUBLIC|REACT_APP|NUXT_PUBLIC|GATSBY|PUBLIC)_\w*(?:OPENAI|ANTHROPIC|CLAUDE|GEMINI|GENAI|MISTRAL|COHERE|GROQ|OPENROUTER|LLM)\w*\b|\bdangerouslyAllowBrowser\s*:\s*true\b' --hidden -g '!**/node_modules/**' -g '!*.md' "${ROOTS[@]}"; echo "rg 4a exit $?"
h 4b 'environment values placed in prompts'
rg -n --pcre2 '\$\{\s*(?:process\.env|import\.meta\.env|config(?:Service)?\.get)\b|\{\s*(?:os\.environ|os\.getenv|settings\.)\w*' "${LLM_PATHS[@]}"; echo "rg 4b exit $?"
h 4c 'access rules stated in a prompt'
rg -n --pcre2 '(?i)\b(?:only (?:show|return|answer about|access|use) (?:data|records|orders|documents)|never (?:reveal|show|disclose|return) (?:data|records|information)|(?:other|another) (?:users?|tenants?|customers?|accounts?)\x27?s? (?:data|records|orders|documents)|the current (?:user|tenant|customer)\x27?s? (?:data|records|orders))' "${LLM_PATHS[@]}"; echo "rg 4c exit $?"
h 4d 'whole personal records sent to the model'
rg -n --pcre2 'JSON\.stringify\(\s*(?:user|customer|profile|patient|account|member|contact|person)\w*\s*[,)]|json\.dumps\(\s*(?:user|customer|profile|patient|account|member)\w*|\b(?:user|customer|profile|patient)\w*\.(?:model_dump|dict|to_dict)\(\)' "${X[@]}" "${T[@]}" "${AI_DIRS[@]}"; echo "rg 4d exit $?"
h 4r 'transfer register files'
rg --files --hidden -g '*{transfer-register,transfer_register,subprocessor,sub-processor,ropa,dpa,data-processing}*' -g '!**/node_modules/**' .; echo "rg 4r exit $?"
# 5. tracing content: GenAI capture and tracing-vendor env in deploy files and env templates (5a); SDK telemetry and Sentry PII (5b); vendor clients and masking (5c)
h 5a 'content capture settings'
rg -n --hidden --pcre2 '\b(?:OTEL_INSTRUMENTATION_GENAI_CAPTURE_MESSAGE_CONTENT|TRACELOOP_TRACE_CONTENT|LANGSMITH_TRACING|LANGCHAIN_TRACING_V2|LANGSMITH_HIDE_(?:INPUTS|OUTPUTS)|LANGFUSE_\w+|HELICONE_\w+)\b' -g '!**/node_modules/**' -g '!*.md' "${CFG_ROOTS[@]}"; echo "rg 5a exit $?"
h 5b 'SDK telemetry and personal data flags'
rg -n --pcre2 '\bexperimental_telemetry\s*:\s*\{|\bregisterTelemetry\(|\brecord(?:Inputs|Outputs)\s*:|\bsendDefaultPii\s*:\s*true\b|\bsend_default_pii\s*=\s*True\b' "${X[@]}" "${T[@]}" "${LLM_ROOTS[@]}"; echo "rg 5b exit $?"
h 5c 'tracing clients'
rg -n --pcre2 '\bnew\s+Langfuse\(|\bLangfuse\(|\bobserveOpenAI\(|\bwrapOpenAI\(|\bLangfuseCallbackHandler\b|@observe\b|@traceable\b|\btraceable\(' "${X[@]}" "${T[@]}" "${LLM_ROOTS[@]}"; echo "rg 5c exit $?"
# 6. retrieval and caches: vector queries (6a) and their tenant / ACL predicate (read per hit); filter values from the request or the model (6b);
#    ingestion and its provenance (6c); semantic and response caches (6d)
h 6a 'vector queries'
rg -n --pcre2 '(?:<=>|<->|<#>)\s*(?:\$\d|:\w|%s|\?)|\.similarity_search\w*\(|\.as_retriever\(|\bquery_points\(|\.search\(\s*collection_name|\bwith_near_(?:vector|text)\b|\bcollection\.query\(|\bindex\.query\(|\.namespace\(\s*\w+\s*\)\.query\(|\bvectorStore\.\w*[sS]earch\w*\(|\bknn\b' "${X[@]}" "${T[@]}" "${ROOTS[@]}" > "$RUN/vector-queries.txt"; echo "rg 6a exit $? ($(wc -l < "$RUN/vector-queries.txt") vector queries)"
cat "$RUN/vector-queries.txt"
VQ_PATHS=(); while IFS= read -r f; do VQ_PATHS+=("$f"); done < <(cut -d: -f1 "$RUN/vector-queries.txt" | sort -u); VQ_PATHS+=("${TOOL_PATHS[@]}")
h 6b 'filter values from the request or the model'
rg -n --pcre2 '\b(?:namespace|filter|where|query_filter|search_kwargs|tenant_?[iI]d|tenant)\s*[:=]\s*\{?\s*["\x27]?\w*["\x27]?\s*:?\s*(?:req|request|body|args|params|toolInput|tool_input)\.\w+|\.namespace\(\s*(?:req|request|body|args|params)\.|\b(?:body|req\.body|request\.body|args|toolInput)\.(?:tenant_?[iI]d|namespace|org_?[iI]d|workspace_?[iI]d)\b' "${VQ_PATHS[@]}" "${AI_DIRS[@]}"; echo "rg 6b exit $?"
h 6c 'ingestion into an index'
rg -n --pcre2 '\b(?:add_documents|addDocuments|from_documents|fromDocuments|add_texts|addTexts|insert_documents)\s*\(|\b(?:index|collection|vectorStore|vectorstore)\.(?:upsert|add)\s*\(|\bINSERT\s+INTO\s+\w*(?:chunk|embedding|document)s?\b' "${X[@]}" "${T[@]}" "${ROOTS[@]}"; echo "rg 6c exit $?"
h 6u 'uploads in the AI folders'
rg -n --pcre2 '@UploadedFiles?\(|\bUploadFile\b|\bmulter\(|\.originalname\b|\bupload_?file\b' "${X[@]}" "${T[@]}" "${AI_DIRS[@]}"; echo "rg 6u exit $? (uploads in the AI folders: does each write to a shared index with an owner and source?)"
h 6d 'semantic and response caches'
rg -n --pcre2 '\b(?:RedisSemanticCache|SemanticCache|GPTCache|set_llm_cache|semantic_cache|semanticCache|responseCache|llmCache|completionCache)\b|\bcache\.(?:get|set)\(\s*(?:hash|sha\w*|md5|createHash)\b[^\n]*\b(?:prompt|messages|question|query)\b|\bcreateHash\([^)]*\)\.update\(\s*(?:question|prompt|query|messages)\b|\bhashlib\.\w+\(\s*(?:question|prompt|query)\b' "${X[@]}" "${T[@]}" "${ROOTS[@]}"; echo "rg 6d exit $?"
} | awk '/^rg [A-Za-z0-9]+ exit [01]$/{next} /^== /{if(t!="")z=z" "id; t=$0; id=$2; next} $0==""&&t!=""{next} {if(t!=""){print "\n" t; t=""} print} END{if(t!="")z=z" "id; print "\nRan, no hits:" (z==""?" none":z)}'
