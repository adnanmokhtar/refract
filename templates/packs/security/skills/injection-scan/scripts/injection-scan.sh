#!/usr/bin/env bash
# injection-scan: prints candidate lines per group. A hit is a candidate to read, never a finding.
# Usage: bash injection-scan.sh [root]    (default: the current directory)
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
# Not sinks: generated/vendored/static code, tests, migrations, catalogs, docs, prior audit output.
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/target/**' -g '!**/.venv/**'
   -g '!**/*.min.*' -g '!**/public/**/*.js' -g '!**/static/**/*.js' -g '!*.{md,mdx,sql,json,snap,lock}' -g '!**/docs/**'
   -g '!**/{test,tests,spec,e2e,__tests__,__mocks__,__snapshots__,__fixtures__,testdata}/**' -g '!**/*{.,_}{test,spec}.*'
   -g '!**/test_*.py' -g '!**/migrations/**' -g '!**/db/migrate/**' -g '!**/{locales,locale,i18n,translations}/**' -g '!/ai/{audits,design}/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(//|/\*|\*(\s|/|$)|#(?!\{)|<!--)')        # drops comment-only lines; every -n grep ends in it
SQL='(?i:\bselect\b.{0,120}\bfrom\b|\binsert\s+into\b|\bupdate\s+\S+\s+set\b|\bdelete\s+from\b|\b(order|group)\s+by\b|\bwhere\s+[\w.]+\s*(=|<|>|like\b|in\b))|\b(WHERE|AND|OR|LIMIT|OFFSET|VALUES)\b|\s(=|<>|!=)\s+(?=\x27%?(\$\{|#\{|\{\$))'
for t in js ts py go java kotlin ruby php cs; do printf '%-7s %s\n' "$t" "$(rg --files -t "$t" "${X[@]}" . | wc -l)"; done   # 0 = lane absent

# 1. SQL text built from strings — concat / interpolation after (1a) or a format call before (1b); dynamic SQL inside
#    stored procedures (1c); the raw escape hatch per lane (1d); a JS/TS template holding SQL and ${} on different lines (1e).
h 1a 'SQL text built by concatenation or interpolation'
rg -n --pcre2 "($SQL)"'.*(\$\{|#\{|\{\$|["\x27\x60]\s*[+.]\s*[\w$(]|["\x27](\s*%\s+|\s+%\s*)[\w(]|["\x27]\s*%\s*\(|\.format\()|\bI?LIKE\s+["\x27]%?(\$\{|#\{|\{\$|["\x27]\s*[+.])' "${X[@]}" . | "${NC[@]}"
h 1b 'SQL text built by a format call'
rg -n --pcre2 '(\bf["\x27]|\$@?"|\b[Ss]printf\(\s*["\x60]|String\.format\(\s*")'".*($SQL)" "${X[@]}" . | "${NC[@]}"
h 1c 'dynamic SQL inside stored procedures'
rg -n --pcre2 -i '\b(execute|exec|sp_executesql|prepare\s+\w+\s+from)\b.*(\|\||\+\s*@|concat\s*\(|format\s*\([^)]*%s)' -g '*.sql' -g '!**/node_modules/**' . | "${NC[@]}"
h 1d-node 'raw SQL escape hatches: JS/TS'
rg -n --pcre2 '(\$(queryRawUnsafe|executeRawUnsafe)|Prisma\.raw|\bsql\.(raw|unsafe)|\b[sS]equelize\.(query|literal)|\bknex\.raw|\.\w+Raw)\((?!\s*(["\x27][^"\x27]*["\x27]|\x60[^\x60$]*\x60)\s*[,)])|\.(query|where|andWhere|orWhere|having|orderBy|addOrderBy|groupBy|select|addSelect)\(\s*(\x60[^\x60]*\$\{|["\x27][^"\x27]*["\x27]\s*\+)' -t js -t ts "${X[@]}" . | "${NC[@]}"
h 1d-orm 'raw SQL escape hatches: MikroORM, knex'
rg -n -U --pcre2 '(\b(em|orm|knex|trx|tx|conn|connection|driver|entityManager|manager)|getConnection\([^)]*\)|getKnex\(\))\s*\.\s*(execute|raw)\s*(<[^()]*>)?\((?!\s*\)|\s*("[^"\n]*"|\x27[^\x27\n]*\x27|\x60[^\x60$]*\x60)\s*[,)])|(?<![.\w$])raw\((?!\s*\)|\s*("[^"\n]*"|\x27[^\x27\n]*\x27|\x60[^\x60$]*\x60)\s*[,)]|\s*\(?\s*(?<a>\w+)\s*\)?\s*=>\s*\x60(?:[^\x60$]|\$(?!\{)|\$\{\s*\k<a>\s*\})*\x60)' -t js -t ts "${X[@]}" . | "${NC[@]}"   # MikroORM / knex
h 1d-py 'raw SQL escape hatches: Python'
rg -n --pcre2 '\bobjects\.raw\(|\.extra\(\s*(select|where|tables|order_by)\s*=|\bRawSQL\(|(?<![.\w])(text|literal_column)\(\s*(f["\x27]|\w+\s*[,)]|["\x27][^"\x27]*["\x27]\s*[%+])|\.execute(many)?\(\s*(f["\x27]|\w+\s*[,)]|["\x27][^"\x27]*["\x27]\s*(%|\+|\.format))' -t py "${X[@]}" . | "${NC[@]}"
h 1d-go 'raw SQL escape hatches: Go'
rg -n --pcre2 '\.(Query|QueryRow|QueryContext|QueryRowContext|Exec|ExecContext|Raw|Where|Order|Group|Having|Joins|Select)\(\s*(ctx,\s*)?(fmt\.Sprintf|"[^"]*"\s*\+|[a-z]\w*\s*[)+])' -t go "${X[@]}" . | "${NC[@]}"
h 1d-jvm 'raw SQL escape hatches: Java, Kotlin'
rg -n --pcre2 '\b(createNativeQuery|createQuery|createSQLQuery|sqlRestriction|executeQuery|executeUpdate|addBatch|prepareStatement|query|queryForObject|queryForList|queryForMap|update|batchUpdate)\(\s*("[^"]*"\s*\+|[a-z]\w*\s*[)+,]|String\.format)|\bcreateStatement\(\)|@(Select|Update|Insert|Delete)\([^)]*\$\{' -t java -t kotlin "${X[@]}" . | "${NC[@]}"
h 1d-mybatis 'raw SQL escape hatches: MyBatis XML'
rg -n '\$\{' -g '*[Mm]apper*.xml' "${X[@]}" . | "${NC[@]}"                 # MyBatis ${} is spliced, #{} is bound
h 1d-ruby 'raw SQL escape hatches: Ruby'
rg -n --pcre2 '\.(where|order|reorder|group|having|joins|select|pluck|from|lock|find_by_sql|exists\?|update_all|delete_all|calculate)\(\s*("[^"]*#\{|params\[|params\.)|\bfind_by_sql\(|\bArel\.sql\(|\bconnection\.(execute|exec_query|select_all|select_value|select_rows)\(' -t ruby "${X[@]}" . | "${NC[@]}"
h 1d-php 'raw SQL escape hatches: PHP'
rg -n --pcre2 '(DB::(raw|select|statement|unprepared)|->\w+Raw)\((?!\s*["\x27][^"\x27$]*["\x27]\s*[,)])|->(orderBy|groupBy|where|select|having)\(\s*\$request|->(query|exec|prepare)\(\s*("[^"]*\$|\$\w+\s*\.|["\x27][^"\x27]*["\x27]\s*\.)|\bmysqli?_query\(' -t php "${X[@]}" . | "${NC[@]}"
h 1d-net 'raw SQL escape hatches: .NET'
rg -n --pcre2 '\b(FromSqlRaw|ExecuteSqlRaw|ExecuteSqlRawAsync|SqlQueryRaw)\(|new\s+\w*Command\(\s*(\$"|"[^"]*"\s*\+)|\.CommandText\s*=\s*(\$"|"[^"]*"\s*\+)' -t cs "${X[@]}" . | "${NC[@]}"
h 1e 'JS/TS template holding SQL with the value on another line'
rg -n -U --pcre2 '(?<![\w$])(?<![\w\]]>)\x60(?=[^\x60]*\$\{)(?=[^\x60]*?(?i:\bselect\b[^\x60]{0,400}?\bfrom\b|\binsert\s+into\b|\bupdate\s+["\w.]+\s+set\b|\bdelete\s+from\b|\b(order|group)\s+by\b|\bwhere\s+[\w."]+\s*(=|<|>|like\b|in\b|is\b)))' -t js -t ts "${X[@]}" . | "${NC[@]}"

# 2. Identifiers from input (2a); an identifier interpolated beside a bound placeholder or after a SQL keyword (2b);
#    a migration runner reachable outside the CLI, which puts the excluded migrations back in scope (2c).
#    2a reads the field through an accessor (`.sort`, `['sort']`, `[:sort]`, `('sort')`, `.get('sort')`), never across
#    `params: [order.id…]` or `request.body = fields`; browser code builds query strings, not SQL, so it is left out.
h 2a 'sort, column or table names read from input'
rg -n --pcre2 '(?i)(\b(req|request)\.(query|body|params|args|GET|POST|query_params|data|form)|\bparams|\$request->(input|get|query)|\$_(GET|POST|REQUEST)|getParameter|\bc\.(Query|Param)|Query\(\)\.Get|searchParams)(\??\.(get\(\s*["\x27])?|\[\s*["\x27:]|\(\s*["\x27]|->)(sort|sort_?by|order|order_?by|dir|direction|column|col|field|fields|table|table_?name|group_?by)\b' "${X[@]}" -g '!**/*.{tsx,jsx,vue,svelte}' -g '!**/{web,frontend,client}/src/**' . | "${NC[@]}"
h 2b 'an identifier spliced beside a bound value or after a SQL keyword'
rg -n --pcre2 '(\$\{\w+\}|\{\w+\}|#\{\w+\}|["\x27]\s*\+\s*\w+\s*\+\s*["\x27])\s*(=|<|>|(?i:like|in))\s*(\$\d|\$\$\{|\?|%s|:\w|@\w)|(?i:order\s+by|group\s+by|\bselect\b[^\n]*\bfrom|\bdelete\s+from|\binsert\s+into|\bjoin|\bupdate|\b(create|alter|drop|truncate|lock)\s+table)\s+["\x27]?\s*(\$\{|\{\w|#\{|%s|["\x27]\s*\+)' "${X[@]}" . | "${NC[@]}"
h 2c 'a migration runner called outside the CLI'
rg -n --pcre2 '\bgetMigrator\(\)\s*\.\s*(up|down)\(|\bmigrate\.(latest|up)\(|\brunMigrations\(|\bcall_command\(\s*["\x27]migrate|\bcommand\.upgrade\(|\bMigrator\(\)\.(up|run)\(' "${X[@]}" . | "${NC[@]}"

# 3. NoSQL — a request object as a filter, server-side JS operators, user-supplied $regex (3a); decorator-bound
#    parameters a validation pipe never validates (a primitive metatype) and DTO properties that survive whitelist (3b).
h 3a 'request object as a filter, server-side JS, $regex'
rg -n --pcre2 '\$where|\$function|\$accumulator|\bmapReduce\(|(\.|->)(find|findOne|find_one|findOneAndUpdate|findOneAndDelete|updateOne|updateMany|deleteOne|deleteMany|countDocuments|count_documents|aggregate|where)\(\s*(req\.(body|query|params)|request\.(json|get_json\(\)|args|form|data)|params\b|\$_(GET|POST|REQUEST))|\{[^}\n]*:\s*(req\.(body|query|params)|request\.json|params)\b[\w.\[\]"\x27]*\s*[},]' "${X[@]}" . | "${NC[@]}"
h 3b 'NestJS parameters and DTO fields validation skips'
rg -n --pcre2 '@(Body|Query)\(\s*["\x27][\w.-]+["\x27]\s*\)\s*\w+\??\s*:\s*(string|number|boolean|any|unknown)\b|@(Allow|IsObject)\(\)' -t ts "${X[@]}" . | "${NC[@]}"

# 4. Shell-interpreted command sinks (4a); shell backticks in Ruby/PHP/sh (4b); a command-line string that
#    interpolates, whatever runs it (4c); files importing a process API — read every call in them (4d).
h 4a 'command sinks a shell parses'
rg -n --pcre2 '(?<![.\w>:$])(exec|execSync|popen|system|passthru|shell_exec|proc_open|pcntl_exec)\(|\b(child_process|cp)\.(exec|execSync)\(|\bshell\s*[:=]\s*(true|True)\b|\bos\.(system|popen|exec[lv]p?e?)\(|\b(commands|subprocess)\.getoutput\(|Runtime\.getRuntime\(\)\.exec\(|\bspawn\w*\(\s*["\x27](sh|bash|cmd|cmd\.exe|powershell)["\x27]|exec\.Command(Context)?\([^)]*"(sh|bash|cmd|powershell)"|%x[{(\[]|\b(IO\.popen|Open3\.\w+|Kernel\.(system|exec|spawn))\(|\bProcess\.Start\(' "${X[@]}" . | "${NC[@]}"
h 4b 'shell backticks (Ruby, PHP, sh)'
rg -n --pcre2 '\x60[^\x60\n]*(#\{|\$\w|\$\{)[^\x60\n]*\x60' -t ruby -t php -t sh -g '!*.blade.php' "${X[@]}" . | "${NC[@]}"
h 4c 'a command-line string that interpolates, whatever runs it'
rg -n --pcre2 '["\x27\x60](convert|magick|identify|ffmpeg|ffprobe|gs|git|curl|wget|tar|zip|unzip|7z|rm|cp|mv|ls|cat|ping|nslookup|dig|sh|bash|openssl|pdftk|qpdf|wkhtmltopdf|soffice|libreoffice|pandoc|exiftool|mysqldump|pg_dump|psql|mysql|rsync|ssh|scp|chmod|chown|mkdir|find|grep|sed|awk|docker|kubectl)\s[^\n]*?(\$\{|#\{|\{\w*\}|%s|["\x27\x60]\s*[+.]\s*[\w$(])' "${X[@]}" . | "${NC[@]}"
h 4d 'files that import a process API: read every call in them'
rg -ln --pcre2 '(from\s+|require\(\s*)["\x27](node:)?child_process["\x27]|\b(execa|shelljs|zx)\b["\x27]|^\s*(import\s+subprocess|from\s+subprocess\s+import)|"os/exec"|\bProcessBuilder\b|\bOpen3\b|\bSymfony\\Component\\Process\b' "${X[@]}" .

# 5. Option-parsing binaries spawned with an argv (5a); escaping helpers to read for argument injection (5b).
h 5a 'option-parsing binaries spawned with an argv'
rg -n --pcre2 '[(=]\s*\[?\s*["\x27](git|hg|svn|ffmpeg|ffprobe|convert|magick|identify|gs|curl|wget|tar|zip|unzip|7z|rsync|ssh|scp|psql|mysql|mysqldump|pg_dump|find|sendmail|grep|openssl|soffice|libreoffice|pandoc|wkhtmltopdf|yt-dlp|youtube-dl)["\x27]\s*,' "${X[@]}" . | "${NC[@]}"
h 5b 'shell-escaping helpers'
rg -n --pcre2 '\b(escapeshellarg|escapeshellcmd|shlex\.quote|shellescape|Shellwords\.escape)\(' "${X[@]}" . | "${NC[@]}"

# 6. Code evaluation, dynamic code loading, expression languages, reflective dispatch.
h 6 'code evaluation, dynamic loading, expression languages, reflection'
rg -n --pcre2 '(?<![.\w>:$])(eval|exec|execfile|compile)\s*\(\s*[^)\s]|(?<![.\w>:$])(require|import)\(\s*(?![)"\x27\x60])[\w$]|\bnew\s+Function\s*\(|\bvm\.(runIn\w+|Script|compileFunction)\b|\bset(Timeout|Interval)\(\s*["\x27\x60]|\b(instance_eval|class_eval|module_eval|instance_exec)\b|\.(send|public_send|__send__)\(\s*params|\b(constantize|safe_constantize|const_get)\b|(?<![.\w>])assert\s*\(\s*\$|\bcreate_function\(|preg_replace\(\s*["\x27]/[^/]*/[a-zA-Z]*e|\b(SpelExpressionParser|parseExpression|ScriptEngineManager|GroovyShell|Ognl\.\w+|MVEL\.\w+|ELProcessor|createValueExpression)\b|\b(getattr|__import__|importlib\.import_module)\(\s*[\w.]+\s*,\s*[^,)\n]*\b(request|params|args|data)\b' "${X[@]}" . | "${NC[@]}"

# 7. A template compiled from a string (7a); Spring view names built from input + Thymeleaf preprocessing (7b);
#    hand-rolled {{var}} substitution through String.replace with a string replacement (7c). 7a's last filter drops a
#    METHOD named template / createTemplate (its declaration line); `createTemplate(` counts only on an engine object.
h 7a 'a template compiled from a string'
rg -n --pcre2 '\brender_template_string\(|(?<![.\w])[Tt]emplate\(\s*(?!["\x27])\w|\.from_string\(|\b(Handlebars|handlebars|hbs|Mustache|mustache|ejs|pug|jade|nunjucks|swig|doT|_|lodash)\.(compile|render|renderString|template)\((?!\s*["\x27])|\bres\.render\(\s*["\x27][^"\x27]+["\x27]\s*,\s*req\.(query|body|params)\b|\b\w*([Ee]ngine|[Gg]roovy|[Vv]elocity|[Ff]reemarker|[Cc]fg|[Cc]onfiguration)\w*(\(\))?\.(createTemplate|getTemplate)\(|\bVelocity(Engine)?\b.*\.evaluate\(|\bnew\s+Template\([^)]*StringReader|\bERB\.new\(|\bLiquid::Template\.parse\(|\brender\s*\(?\s*inline:|\btemplate\.New\([^)]*\)\.Parse\(|\bBlade::render\(' "${X[@]}" . | "${NC[@]}" \
  | rg -v --pcre2 '^[^:]+:\d+:\s*((export|public|private|protected|static|async|override|abstract|readonly|def|function)\s+)*\w*[Tt]emplate\s*\([^)]*\)?\s*(:\s*[\w<>\[\], |]+)?\s*[{;]?\s*$|^[^:]+:\d+:\s*((export|public|private|protected|static|async|override|abstract|readonly)\s+)*\w*[Tt]emplate\s*\(\s*$'
h 7b 'Spring view names from input, Thymeleaf preprocessing'
rg -n --pcre2 '\breturn\s+"[^"]*"\s*\+\s*\w' -g '*Controller.java' -g '*Controller.kt' "${X[@]}" . | "${NC[@]}"; rg -n '__\$\{' -t html "${X[@]}" . | "${NC[@]}"
h 7c 'hand-made {{var}} replacement'
rg -n --pcre2 '\.replace(All)?\(\s*/[^/\n]*\\?\{\\?\{[^/\n]*/[gimsuy]*\s*,\s*(?!\(|function\b|async\b|\w+\s*=>|["\x27\x60][^"\x27\x60$]*["\x27\x60]\s*\))' -t js -t ts "${X[@]}" . | "${NC[@]}"

# 8. XML parsers (8a), entity-enabling flags (8b), files that harden a parser (8c).
#    8a minus 8c is the "parser with unsafe defaults" set; any 8b hit is a candidate on its own.
h 8a 'XML parsers'
rg -n --pcre2 '\b(DocumentBuilderFactory|SAXParserFactory|XMLInputFactory|TransformerFactory|SchemaFactory|SAXReader|SAXBuilder|XMLReaderFactory|XMLDecoder|Unmarshaller)\b|\betree\.(XMLParser|parse|fromstring|XML)\(|\bxml\.(dom|sax)\b|\blibxmljs\b|\bparseXml(String)?\(|\bsimplexml_load_(string|file)\(|->loadXML\(|\b(XmlDocument|XmlReaderSettings|XmlTextReader)\b|\bNokogiri::XML\b|\bREXML::Document\b|\bLibXML::XML\b|\b(node-saml|passport-saml|python3-saml|pysaml2|ruby-saml|php-saml|opensaml)\b' "${X[@]}" . | "${NC[@]}"
h 8b 'flags that enable external entities'
rg -n --pcre2 '\bresolve_entities\s*=\s*True|\bno_network\s*=\s*False|\bnoent\s*:\s*true|\bLIBXML_(NOENT|DTDLOAD)\b|\bDtdProcessing\.Parse\b|\.(noent|dtdload)\b|\bXmlResolver\s*=\s*new' "${X[@]}" . | "${NC[@]}"
h 8c 'files that harden a parser (8a minus 8c is the work list)'
rg -ln --pcre2 'disallow-doctype-decl|external-(general|parameter)-entities|FEATURE_SECURE_PROCESSING|ACCESS_EXTERNAL_(DTD|SCHEMA)|setExpandEntityReferences\(false\)|SUPPORT_DTD|defusedxml|resolve_entities\s*=\s*False|DtdProcessing\.Prohibit|XmlResolver\s*=\s*null' "${X[@]}" .

# 9. LDAP filters and XPath expressions assembled from strings.
h 9 'LDAP filters and XPath built from strings'
rg -n --pcre2 '\((uid|cn|sAMAccountName|mail|userPrincipalName|memberOf|ou|objectClass|givenName|sn)\s*=[^)\n]*(["\x27]\s*[+.]\s*[\w$]|\$\{|#\{|%s|\{\w*\})|\b(xpath|XPath|selectNodes|selectSingleNode|evaluate|compile)\([^)\n]*(["\x27]\s*[+.]\s*[\w$]|\$\{|#\{|f["\x27]|["\x27]\s*%)' "${X[@]}" . | "${NC[@]}"

# 10. Header / cookie values that are not one constant (10a); log lines that interpolate input (10b).
h 10a 'header and cookie values that are not one constant'
rg -n --pcre2 '\b(setHeader|addHeader|setCookie|add_header|header|cookie|Header\(\)\.(Set|Add))\(\s*["\x27][\w-]+["\x27]\s*,(?!\s*["\x27][^"\x27$]*["\x27]\s*[,)])|\bheader\(\s*["\x27][^"\x27]*(["\x27]\s*\.|\$)|\.headers\[\s*["\x27][\w-]+["\x27]\s*\]\s*=(?!\s*["\x27][^"\x27]*["\x27]\s*;?\s*$)' "${X[@]}" . | "${NC[@]}"
h 10b 'log lines that interpolate input'
rg -n --pcre2 '\b(log|logger|logging|console|Log|LOG|[A-Z]\w*\.logger|slog|winston|pino)(\.|::)(\w+\.)?(info|warn|warning|error|debug|log|trace|fatal|critical|Printf|Println|Info|Warn|Error)\w*\s*\(?[^\n]*(\$\{|#\{|["\x27]\s*[+.]\s*[\w$]|["\x27]\s*%\s*[\w(]|\bf["\x27]|%s|\{\})[^\n]*\b(req|request|params|body|query|headers|form|getParameter|FormValue|username|user_?agent|email|\$_(GET|POST))\b' "${X[@]}" . | "${NC[@]}"

# 11. Deserializers that rebuild arbitrary types.
h 11 'deserializers that rebuild types'
rg -n --pcre2 '\b(pickle|cPickle|_pickle|dill|jsonpickle|shelve|marshal)\.(loads?|Unpickler|decode|open)\b|\bjoblib\.load\(|\bpd\.read_pickle\(|\btorch\.load\(|allow_pickle\s*=\s*True|\byaml\.(load|load_all|unsafe_load|full_load)\(|\bYAML\.(load|unsafe_load|load_file)\b|\bPsych\.unsafe_load\b|\bMarshal\.load\b|\bObjectInputStream\b|\bXMLDecoder\b|\bXStream\b|\b(enableDefaultTyping|activateDefaultTyping)\(|JsonTypeInfo\.Id\.(CLASS|MINIMAL_CLASS)|\bnew\s+Yaml\(\s*\)|(?<![.\w])unserialize\(|\bnode-serialize\b|\bserialize\.unserialize\(|\b(BinaryFormatter|NetDataContractSerializer|LosFormatter|SoapFormatter|ObjectStateFormatter)\b|TypeNameHandling\.(All|Auto|Objects|Arrays)|\bphar://' "${X[@]}" . | "${NC[@]}"

# 12. Deep merge / path-set of request JSON (12a); hand-written recursive merges to read (12b) — lower-case, non-hook names.
h 12a 'deep merge or path-set of request JSON'
rg -n --pcre2 '\b(_|lodash)\.(merge|mergeWith|defaultsDeep|set|setWith|zipObjectDeep)\(|\b(deepmerge|deepMerge|deep_merge|mergeDeep|deepExtend|extendDeep|assignDeep|setPath|dset|unflatten)\(|\b(dotProp|objectPath|dot)\.set\(|\$\.extend\(\s*true|\bObject\.assign\(\s*[\w{}]+\s*,[^)\n]*\b(req\.(body|query)|JSON\.parse)|\w+\[\s*[\w.]{3,}\s*\]\[\s*[\w.]{3,}\s*\]\s*=(?!=)' -t js -t ts "${X[@]}" . | "${NC[@]}"
h 12b 'hand-written merges: read each for a key guard'
rg -n --pcre2 '\bfunction\s+(?![A-Z]|use[A-Z])\w*([mM]erge|[eE]xtend|[cC]lone|[dD]eepAssign|[aA]ssign(Deep|In|With)\b)\w*\s*\(|\bfunction\s+assign\s*\(|^\s*((private|public|protected|static|async)\s+)*\w*([mM]erge|[eE]xtend|[cC]lone)\w*\s*\([^)]*\)\s*(:[^{=]*)?\{|function\s+(set|setPath|setValue|setIn|setDeep)\s*\(|\b(const|let)\s+\w*(merge|Merge|extend|Extend)\w*\s*=\s*(async\s*)?\(' -t js -t ts "${X[@]}" . | "${NC[@]}"

# 13. Regex built from input, incl. an implicit compile by .match/.matchAll (13a); nested quantifiers (13b); every
#     constant JS/TS regex through recheck, which also finds polynomial ReDoS (13c). Go/RE2 engines are linear.
#     13c needs recheck@4 already installed (the audit never installs it). Absent, it prints NOT-RUN and a heuristic over the same extract instead:
#     adjacent quantifiers and two `.*` — a read list, never a verdict; the class is `partial` in the coverage block.
h 13a 'a regex built from input'
rg -n --pcre2 '\bnew\s+RegExp\((?!\s*["\x27/])|(?<![.\w])RegExp\(\s*(?!["\x27/])\w|\bre\.(compile|match|search|fullmatch|sub|subn|findall|finditer|split)\(\s*(?![rbuf]*["\x27])\w|\bnew\s+Regex\(\s*(?!@?")\w|\bRegex\.(Match|IsMatch|Replace|Matches)\(\s*\w+\s*,\s*(?!@?")\w|\bPattern\.(compile|matches)\(\s*(?!")\w|\bRegexp\.new\((?!\s*["\x27/])|\bpreg_\w+\(\s*["\x27][^"\x27]*["\x27]\s*\.\s*\$|\$regex|\.(match|matchAll)\(\s*(?![/"\x27\x60)]|[A-Z][A-Z0-9_]*\b|new\s+RegExp)[\w$.]+\s*\)' "${X[@]}" . | "${NC[@]}"
h 13b 'nested quantifiers'
rg -n --pcre2 '\((?:[^()\n\\]|\\.)*[+*](?:[^()\n\\]|\\.)*\)(?:[+*]|\{\d+,\d*\})' "${X[@]}" . | rg --pcre2 '(RegExp|re\.\w+\(|Pattern\.compile|Regex|Regexp|preg_\w+|=~|\.(match|test|replace|search|split)\(|=\s*/|\(\s*/|\br["\x27])' | "${NC[@]}"
RC="$(mktemp -d "${TMPDIR:-/tmp}/recheck.XXXXXX")"
h 13c 'every JS/TS regex literal (recheck, or a heuristic)'
rg -n -o --no-heading --pcre2 '(?:(?<=[=(,:!&|?{};\[])|(?<=\breturn))\s*/((?![*/\s])(?:\\.|\[(?:\\.|[^\]\\\n])*\]|[^/\\\n\[])+)/([dgimsuyv]*)(?![\w$])' -r $'$1\t$2' -t js -t ts "${X[@]}" . > "$RC/re.tsv"
RT="${REFRACT_RECHECK:-$HOME/.cache/refract/recheck}"   # recheck@4, installed once by the user
[ -d "$RT/node_modules/recheck" ] || { echo "# recheck NOT-RUN (recheck not installed — to enable: npm i --prefix \"$RT\" recheck@4): 13c partial — heuristic candidates:"; rg --pcre2 '^[^\t]*:\d+:.*([+*]\}?[^\t]{0,6}[+*]|\.\*.*\.\*)' "$RC/re.tsv"; } && [ -d "$RT/node_modules/recheck" ] && \
node -e 'const {checkSync}=require(process.argv[2]+"/node_modules/recheck"),seen=new Map(),n={};for(const l of require("fs").readFileSync(process.argv[1]+"/re.tsv","utf8").split("\n")){const m=l.match(/^(.+?:\d+):(.*)\t([a-z]*)$/);if(!m)continue;const k=m[2]+"/"+m[3];if(!seen.has(k)){let r;try{r=checkSync(m[2],m[3],{timeout:5000})}catch{r={status:"unknown"}}seen.set(k,r)}const r=seen.get(k);n[r.status]=(n[r.status]||0)+1;if(r.status==="vulnerable")console.log(m[1]+"  "+r.complexity.type+"  /"+m[2]+"/"+m[3])}console.log("# recheck:",JSON.stringify(n),"— unknown = timeout or a non-regex the extractor caught")' "$RC" "$RT"

# 14. GraphQL documents assembled as strings instead of sent with `variables`: the keyword, an optional operation name,
#     then `{` or `(` — a toast id such as `query-error:${msg}` is not a document.
h 14 'GraphQL documents built from strings'
rg -n --pcre2 '(?i)["\x27\x60]\s*(query|mutation|subscription)\b\s*(\w+\s*)?[({][^\n]*(\$\{|#\{|["\x27]\s*\+)' "${X[@]}" . | "${NC[@]}"

# 15. Files that write CSV / spreadsheet output (15a) and files holding a formula neutralizer (15b). 15a minus 15b is the work list.
h 15a 'files that write CSV or spreadsheets'
rg -n --pcre2 '\b(text/csv|text/tab-separated-values|application/vnd\.ms-excel|spreadsheetml)\b|[\w-]\.(csv|tsv|xlsx|xls)["\x27\x60]|\b(json2csv|csv-stringify|csv-writer|fast-csv|exceljs|ExcelJS|unparse|json_to_sheet|aoa_to_sheet|sheet_add_aoa|sheet_add_json|DictWriter|xlsxwriter|openpyxl|fputcsv|PhpSpreadsheet|excelize|CSVPrinter|CSVWriter|CsvWriter|ClosedXML|EPPlus|XSSFWorkbook)\b|\bcsv\.(writer|NewWriter)\(|\.to_(csv|excel)\(|\bCSV\.(generate|open)\b' "${X[@]}" . | "${NC[@]}"
h 15b 'files that neutralise formulas (15a minus 15b is the work list)'
rg -ln --pcre2 '\[(?=[^\]\n]*=)(?=[^\]\n]*@)(?=[^\]\n]*\+)[^\]\n]{2,24}\]|["\x27]=["\x27]\s*,\s*["\x27]\+["\x27]|(?i:formula.?injection|csv.?injection|CWE-1236)' "${X[@]}" .

# 16. Sources beyond HTTP — queue consumers, gateways, webhook routes, model calls. Not a detector: these
#     are the entry points the trace must also start from (§ The taint rule).
h 16 'entry points beyond HTTP: also trace from these'
rg -n --pcre2 '@(RabbitListener|KafkaListener|SqsListener|JmsListener|EventPattern|MessagePattern|SubscribeMessage|Processor|Process)\(|\bextends\s+\w*WorkerHost\b|\b(consume|subscribe)\(\s*["\x27]|\.on\(\s*["\x27]message["\x27]|\bdef\s+(perform|handle_message|on_message)\b|\bShouldQueue\b|\bSidekiq::(Worker|Job)\b|@(shared_task|app\.task)\b|(@(Controller|Post|All|Put|PostMapping|RequestMapping)\(|\.(post|all|put|route|add_url_rule)\(|^\s*(post|match)\s)\s*["\x27][^"\x27\n]*webhook|\b(chat\.completions\.create|messages\.create|responses\.create|generateContent|generateText|streamText|invoke_model)\(|\btool_calls\b' "${X[@]}" . | "${NC[@]}"
} | awk '/^rg [A-Za-z0-9]+ exit [01]$/{next} /^== /{if(t!="")z=z" "id; t=$0; id=$2; next} $0==""&&t!=""{next} {if(t!=""){print "\n" t; t=""} print} END{if(t!="")z=z" "id; print "\nRan, no hits:" (z==""?" none":z)}'
