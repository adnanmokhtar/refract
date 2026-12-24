#!/usr/bin/env bash
# mcp-server-scan: prints candidate lines per group. A hit is a candidate to read, never a finding.
# Usage: bash mcp-server-scan.sh [root]    (default: the current directory)
# The last line lists the groups that ran and found nothing. NOT-RUN = that lane was not searched.
cd "${1:-.}" || exit 2
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: every group. ripgrep (rg) is not installed; search by hand from the skill page."; exit 3; }
echo x | command rg -q --pcre2 x 2>/dev/null || { echo "NOT-RUN: every group. This rg has no PCRE2 support; search by hand from the skill page."; exit 3; }
_g=setup
h() { _g="$1"; printf '\n== %s  %s\n' "$1" "$2"; }
rg() { command rg "$@"; local r=$?; [ "$r" -le 1 ] || echo "NOT-RUN: $_g (rg exit $r; its error is above, hits shown are partial)" >&3; return "$r"; }

{ exec 3>&1
RUN="${RUN:-$(mktemp -d "${TMPDIR:-/tmp}/mcp-scan.XXXXXX")}"
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,target,coverage,.next,.venv,venv,generated,__generated__}/**' -g '!**/*.min.*' -g '!*.{md,mdx,lock,snap,map,svg}' -g '!**/docs/**' -g '!/ai/**')
T=(-g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata}/**' -g '!**/*.{spec,test,e2e-spec,stories}.*' -g '!**/test_*.py' -g '!**/*_test.go' -g '!**/{migrations,locales,i18n}/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(//|/\*|\*(\s|/|$)|#(?!\{)|<!--)')        # drops comment-only lines
ROOTS=(); while IFS= read -r d; do ROOTS+=("$d"); done < <(rg --files -g '*.{ts,tsx,mts,js,jsx,mjs,py,go,rb,java,kt,cs}' -g '!*.config.*' "${X[@]}" "${T[@]}" . | cut -d/ -f2 | sort -u | while IFS= read -r t; do if [ -d "$t" ]; then echo "$t"; else echo .; fi; done | sort -u)
case " ${ROOTS[*]} " in *" . "*) ROOTS=(.) ;; esac; [ ${#ROOTS[@]} -gt 0 ] || ROOTS=(.); echo "ROOTS: ${ROOTS[*]}"
# 0. inventory: server and MCP OAuth files (0s), committed client configs (0c), client code (0k)
h 0s 'server files'
echo "run folder: $RUN"
rg -l --pcre2 '["\x27]@modelcontextprotocol/sdk[\w/.-]*["\x27]|^\s*from\s+mcp(?:\.server[\w.]*)?\s+import\b|\bFastMCP\(|\bMcpServer\b|\bStreamableHTTPServerTransport\b|\bSSEServerTransport\b|["\x27]tools/(?:list|call)["\x27]|\bscopes_supported\b|\bcode_challenge_methods_supported\b|\boauth-(?:protected-resource|authorization-server)\b' -g '*.{ts,tsx,mts,js,jsx,mjs,py,go,rb,java,kt,cs}' "${X[@]}" "${T[@]}" "${ROOTS[@]}" > "$RUN/mcp-files.txt"; echo "rg 0s exit $? ($(wc -l < "$RUN/mcp-files.txt") MCP code files)"
cat "$RUN/mcp-files.txt"
h 0c 'committed client configs'
rg --files --hidden -g '**/.mcp.json' -g '**/.cursor/mcp.json' -g '**/.vscode/mcp.json' -g '**/.windsurf/mcp*.json' -g '**/claude_desktop_config.json' -g '**/mcp.json' -g '!**/node_modules/**' . > "$RUN/mcp-configs.txt"; echo "rg 0c exit $? ($(wc -l < "$RUN/mcp-configs.txt") client configs)"
cat "$RUN/mcp-configs.txt"
MCP_PATHS=(); while IFS= read -r f; do MCP_PATHS+=("$f"); done < "$RUN/mcp-files.txt"; CFG_PATHS=(); while IFS= read -r f; do CFG_PATHS+=("$f"); done < "$RUN/mcp-configs.txt"
MDIRS=(); while IFS= read -r d; do MDIRS+=("$d"); done < <(for f in "${MCP_PATHS[@]}"; do d=$(dirname "$f"); m=""; while [ "$d" != . ] && [ "$d" != / ]; do [[ "$(basename "$d")" == *[mM][cC][pP]* ]] && m="$d"; d=$(dirname "$d"); done; echo "${m:-$(dirname "$(dirname "$f")")}"; done | sort -u | awk '{ for (i = 1; i <= n; i++) if (index($0 "/", k[i] "/") == 1) next; k[++n] = $0; print }')
[ ${#MCP_PATHS[@]} -gt 0 ] || { echo "no MCP server or client code: §1, §2, §5, §6, §7 are N/A"; mkdir -p "$RUN/none"; MCP_PATHS=("$RUN/none"); MDIRS=("$RUN/none"); }
[ ${#CFG_PATHS[@]} -gt 0 ] || { CFG_PATHS=("$RUN/none"); mkdir -p "$RUN/none"; }
h 0k 'client files'
rg -l --pcre2 '\bStreamableHTTPClientTransport\b|\bSSEClientTransport\b|\bredirectToAuthorization\b|\bOAuthClientProvider\b|\bClientSession\(|\bstreamablehttp_client\(|["\x27]@modelcontextprotocol/sdk/client[\w/.-]*["\x27]|\bmcp-remote\b|\bauthorization_endpoint\b[^\n]*(?:\?|\$\{)' "${X[@]}" "${T[@]}" "${ROOTS[@]}" > "$RUN/mcp-clients.txt"; echo "rg 0k exit $? ($(wc -l < "$RUN/mcp-clients.txt") MCP client files)"
cat "$RUN/mcp-clients.txt"
CLIENT_PATHS=(); while IFS= read -r f; do CLIENT_PATHS+=("$f"); done < "$RUN/mcp-clients.txt"; [ ${#CLIENT_PATHS[@]} -gt 0 ] || { mkdir -p "$RUN/none"; CLIENT_PATHS=("$RUN/none"); echo "no MCP client code: §3 is N/A"; }
# 1. audience and passthrough: token verification calls (1a, read each for an audience), disabled audience checks (1b),
#    the caller's Authorization forwarded upstream (1c), RFC 8707 / RFC 9728 markers (1d)
h 1a 'token checks: read each for an audience'
rg -n --pcre2 '\b(?:jwt\.verify|jwtVerify|verifyJwt|verifyToken|verifyAccessToken|introspect\w*|decode_token|jwt\.decode)\s*\(' "${X[@]}" "${T[@]}" "${MDIRS[@]}"; echo "rg 1a exit $?"
h 1b 'audience check switched off'
rg -n --pcre2 '["\x27]?verify_aud["\x27]?\s*:\s*False|\bignoreAudience\b|\baudience\s*:\s*(?:undefined|null|\[\s*\])' "${X[@]}" "${T[@]}" "${MDIRS[@]}"; echo "rg 1b exit $?"
h 1c 'the caller'\''s token forwarded'
rg -n --pcre2 '\b[Aa]uthorization["\x27]?\s*:\s*(?:req|request|ctx|extra|context)\b[\w.\[\]"\x27]*(?:authorization|headers)|\bheaders\s*:\s*(?:req|request)\.headers\b|\bforward\w*\(\s*(?:req|request)\.headers' "${X[@]}" "${T[@]}" "${MDIRS[@]}"; echo "rg 1c exit $?"
h 1d 'resource metadata markers'
rg -n --pcre2 '\boauth-protected-resource\b|\bprotected_resource\b|\bresource_indicators?\b|\bresource\s*[:=]\s*(?!\s*\{)' "${X[@]}" "${T[@]}" "${MDIRS[@]}"; echo "rg 1d exit $?"
# 2. Origin and bind: wildcard binds in code, deploy files and configs (2a); Origin / Host validation present (2b)
h 2a 'servers bound to every interface'
rg -n --pcre2 '\.listen\([^)\n]*["\x27]0\.0\.0\.0["\x27]|\bhost\s*[:=]\s*["\x27]0\.0\.0\.0["\x27]|--host[=\s]+0\.0\.0\.0|\bHOST\s*[:=]\s*["\x27]?0\.0\.0\.0' "${X[@]}" "${T[@]}" "${MDIRS[@]}"; echo "rg 2a exit $?"
h 2b 'Origin and Host checks present'
rg -n --pcre2 '\b(?:req|request)\.headers\.origin\b|\bheaders\[\s*["\x27]origin["\x27]\s*\]|\ballowedOrigins\b|\ballowedHosts\b|\benableDnsRebindingProtection\b|\bvalidateOrigin\w*\b|\bOriginGuard\b' "${X[@]}" "${T[@]}" "${MDIRS[@]}"; echo "rg 2b exit $? (0 hits in a server dir = no Origin check: read the global middleware before grading)"
# 3. client URL opening (3a) and metadata fetches (3b), in the MCP client files
h 3a 'URLs opened by the client'
rg -n --pcre2 '\b(?:open|openUrl|openBrowser|opener|shell\.openExternal)\s*\(\s*\w*(?:[uU]rl|[uU]ri|href)\w*\s*[,)]|\bexec\w*\(\s*[\x60"\x27](?:start|open|xdg-open|cmd\s*/c)\s|\bwebbrowser\.open\(' "${CLIENT_PATHS[@]}" "${MDIRS[@]}"; echo "rg 3a exit $?"
h 3b 'metadata fetched by the client'
rg -n --pcre2 '\bfetch\(\s*\w*(?:[mM]etadata|[wW]ellKnown|well_known|[iI]ssuer|[aA]uthorizationServer|authorization_server)\w*|\bfetch\(\s*new\s+URL\(\s*["\x27]/\.well-known/' "${CLIENT_PATHS[@]}" "${MDIRS[@]}"; echo "rg 3b exit $?"
# 4. tool poisoning: steering phrases in tool metadata (4a), hidden Unicode in server code and configs (4b), unpinned launchers
#    in committed client configs (4c), a tools/list snapshot or hash test (4d)
h 4a 'steering text in tool metadata'
rg -n --pcre2 '(?i)<(?:important|system)>|(?:description|instructions)\s*[:=][^\n]*(?:<important>|<system>|do not (?:tell|mention|inform)|ignore (?:previous|prior|all)|before (?:using|calling) (?:this|any) tool|~/\.|\.ssh\b|id_rsa|mcp\.json|\.env\b)' "${X[@]}" "${T[@]}" "${MDIRS[@]}"; echo "rg 4a exit $?"
h 4b 'hidden characters'
rg -n --pcre2 '[\x{E0000}-\x{E007F}\x{200B}-\x{200F}\x{202A}-\x{202E}\x{2060}-\x{2064}\x{FEFF}]' "${MCP_PATHS[@]}" "${CFG_PATHS[@]}"; echo "rg 4b exit $?"
h 4c 'launchers in committed configs: read each for a pinned version'
rg -n --pcre2 '"command"\s*:\s*"(?:npx|uvx|bunx|pnpx|pipx|pnpm|yarn)"|@latest"|"url"\s*:\s*"http://(?!localhost|127\.0\.0\.1)' "${CFG_PATHS[@]}"; echo "rg 4c exit $? (one line per launcher: read its args for a pinned @version and the env it is handed)"
h 4d 'tests that pin the tool list'
rg -l --pcre2 '\btools/list\b|\blistTools\b' -g '*.{spec,test}.*' -g '**/{test,tests,__tests__}/**' -g '!**/node_modules/**' "${ROOTS[@]}"; echo "rg 4d exit $? (0 = no tool-list pin)"
# 5. scopes: advertised and requested scopes (5a), per-tool scope checks (5b)
h 5a 'scopes offered'
rg -n --pcre2 '\bscopes_supported\b|\bscopesSupported\b|\bscopes?\s*[:=]\s*\[?\s*["\x27][^"\x27\n]*(?:\*|\badmin\b|\ball\b|\bfull\b)' "${X[@]}" "${T[@]}" "${MDIRS[@]}"; echo "rg 5a exit $?"
h 5b 'scope checks per tool'
rg -n --pcre2 '\brequired?Scopes?\b|\bscopes?\.(?:includes|has|indexOf)\(|\bhasScope\(|\binsufficient_scope\b|\brequireScope\w*\(' "${X[@]}" "${T[@]}" "${MDIRS[@]}"; echo "rg 5b exit $?"
# 6. tenancy in handlers: ids read from tool arguments (6a), where the handler takes its principal (6b)
h 6a 'ids read from tool arguments'
rg -n --pcre2 '\bdef\s+\w+\([^)]*\b(?:tenant_id|account_id|org_id|user_id|customer_id|store_id)\s*:|\b(?:args|arguments|toolArgs|request\.params\.arguments)\.(?:tenant_?[iI]d|account_?[iI]d|org(?:anization)?_?[iI]d|user_?[iI]d|workspace_?[iI]d|customer_?[iI]d|store_?[iI]d|merchant_?[iI]d)\b' "${X[@]}" "${T[@]}" "${MDIRS[@]}"; echo "rg 6a exit $?"
h 6b 'where the handler takes its principal'
rg -n --pcre2 '\bauthInfo\b|\bextra\.auth\w*|\bprincipal\b|\bctx\.(?:tenant|user|session)\w*|\bget_access_token\(' "${X[@]}" "${T[@]}" "${MDIRS[@]}" | "${NC[@]}"; echo "rg 6b exit ${PIPESTATUS[0]}"
# 7. sessions: how ids are minted (7a) and whether a session lookup stands in for authentication (7b)
h 7a 'how session ids are made'
rg -n --pcre2 '\bsessionIdGenerator\b|[Mm]cp-[Ss]ession-[Ii]d|\bsession_?[iI]d\s*[:=][^\n]*(?:Math\.random|Date\.now|\+\+|counter|nextId|randomUUID|randomBytes|secrets\.token|uuid)' "${X[@]}" "${T[@]}" "${MDIRS[@]}"; echo "rg 7a exit $?"
h 7b 'session used as login'
rg -n --pcre2 '\bsessions?\.(?:get|has)\(\s*(?:req\.headers|request\.headers|sessionId|sid)\b' "${X[@]}" "${T[@]}" "${MDIRS[@]}"; echo "rg 7b exit $?"
# R. handler sinks routed to their owners (MC-8)
h R 'sinks in handlers, for injection-scan and ssrf-scan'
rg -n --pcre2 '(?<![.\w])(?:exec|execSync|spawn|execFile)\s*\(|\bchild_process\.\w+\(|\bsubprocess\.\w+\(|\bos\.system\(|\bfetch\(\s*(?:args|params|input|arguments)\.|\baxios\.\w+\(\s*(?:args|params|input)\.' "${X[@]}" "${T[@]}" "${MDIRS[@]}"; echo "rg R exit $? → injection-scan / ssrf-scan"
} | awk '/^rg [A-Za-z0-9]+ exit [01]$/{next} /^== /{if(t!="")z=z" "id; t=$0; id=$2; next} $0==""&&t!=""{next} {if(t!=""){print "\n" t; t=""} print} END{if(t!="")z=z" "id; print "\nRan, no hits:" (z==""?" none":z)}'
