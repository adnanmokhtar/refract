#!/usr/bin/env bash
# wrapper-adoption-scan.sh: candidates for raw or banned imports (AL-11, 22), helper copies (13), deep imports (14), missing props or gates (15).
# Usage: wrapper-adoption-scan.sh [root] [code-root ...]
# Env: RUN=<run folder outside the repo>. Reads $RUN/oracle (built here if absent) and the tables you fill in $RUN/wa/ (see the page).
# Exit: 0 ran, 2 bad root, 3 no ripgrep with PCRE2. Bash 3.2. A blocked line means nobody looked. Writes only under $RUN.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
HERE="$(cd "$(dirname "$0")" && pwd)"
rg --pcre2-version >/dev/null 2>&1 || { echo "NOT-RUN: every group (ripgrep with PCRE2 is not installed). Search by hand with the page's class list."; exit 3; }
rg() { command rg --sort path "$@"; }   # stable order, so two runs compare
say() { printf '\n== %s\n' "$1"; }
RUN="${RUN:-$(mktemp -d "${TMPDIR:-/tmp}/align.XXXXXX")}"; mkdir -p "$RUN"; RUN="$(cd "$RUN" && pwd)"; echo "RUN=$RUN"
cd "${1:-.}" || exit 2; [ $# -gt 0 ] && shift
ROOTS=("$@"); [ ${#ROOTS[@]} -eq 0 ] && ROOTS=(.)
export GIT_OPTIONAL_LOCKS=0 DO_NOT_TRACK=1 CI=true
OM="$RUN/oracle"; WA="$RUN/wa"; mkdir -p "$WA"
[ -s "$OM/rules.tsv" ] || { python3 -I "$HERE/../../convention-oracle/scripts/oracle-map.py" . --out="$OM" --age-buckets; echo "oracle-map exit $?"; }
for x in wrappers-t2 helpers props gates; do [ -s "$WA/$x.tsv" ] || echo "NOT-FILLED: $WA/$x.tsv: sites only a document declares are not searched"; done
X=(-g '!**/node_modules/**' -g '!**/{dist,build,out,.next,.nuxt,.output,.svelte-kit,coverage,storybook-static,vendor,third_party,generated,__generated__}/**'
   -g '!**/*.{min.js,map,lock,snap,md,mdx,json,yml,yaml,svg}' -g '!ai/**' -g '!docs/**')
T=(-g '!**/{test,tests,__tests__,spec,e2e,__mocks__,mocks,fixtures,__fixtures__,testdata,stories,.storybook}/**'
   -g '!**/*.{test,spec,e2e,stories,story,mock,test-data,fixture,fixtures,doc}.*' -g '!**/{conftest,*_test,test_*}.*')
J=(-g '*.{js,jsx,ts,tsx,mjs,cjs,mts,cts,vue,svelte,astro}'); TB='(?:[^>{]|\{(?:[^{}]|\{[^{}]*\})*\})*'   # JSX-aware tag body
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#(?!\{)|\{/\*|<!--)')                       # drops comment-only lines
# rg runs inside each root: from above, `!**/fixtures/**` would drop a whole root that sits under a fixtures/ folder.
G() { local r o; for r in "${ROOTS[@]}"; do o=$(cd "$r" && rg -n --no-heading --pcre2 "$@" .); [ $? -eq 2 ] && echo "blocked (rg exit 2) in $r" >&2
  [ -n "$o" ] && printf '%s\n' "$o" | sed "s#^\./#${r%/}/#; s#^\./##"; done; return 0; }
# The module table: one alternation file per 300 modules (a larger pattern fails to compile).
say '0. Vue global registrations (context).'
python3 -I - "$OM" "$WA" <<'PY'
import os, re, sys
om, wa = sys.argv[1:3]; mods = {'wrap': set(), 'ban': set(), 'global': set()}
for p in (os.path.join(om, 'wrappers.tsv'), os.path.join(wa, 'wrappers-t2.tsv')):
    for ln in (open(p, encoding='utf-8') if os.path.exists(p) else []):
        c = ln.rstrip('\n').split('\t') + ['', '']
        if ln.startswith('#') or not c[0]: continue
        mods['global' if c[2] == 'global' else 'wrap' if c[1] else 'ban'].add(re.escape(c[0]).replace(r'\*', '[^\'"]*'))
for k, v in mods.items():
    v = sorted(v)
    for i in range(0, len(v), 300): open(os.path.join(wa, 'mods-%s.%02d' % (k, i // 300)), 'w').write('(?:' + '|'.join(v[i:i + 300]) + ')')
PY
G '\b(?:app|createApp\([^)]*\))\.component\(\s*["\x27][\w-]+["\x27]' -g '*.{js,ts,vue}' "${X[@]}" "${T[@]}"
say '1 and 5. Raw or banned module or reserved global, scoped to its rule: site, class, oracle, text, note. AL-14 rows belong to 3.'
# Every import form: 1a value import; 1b the closing line of a multi-line import; 1c require, dynamic
#    import(), re-export; 1d Python, Go, .NET / Java / Kotlin, Ruby, PHP; 1e a reserved global (fetch, XMLHttpRequest, WebSocket).
for f in "$WA"/mods-wrap.* "$WA"/mods-ban.*; do [ -f "$f" ] || continue; M=$(cat "$f")
  G '^\s*import\s+(?!type\b)(?:[^;\n]*?\bfrom\s+)?["\x27]'"$M"'(?:/[^"\x27]*)?["\x27]' "${J[@]}" "${X[@]}" "${T[@]}" \
    | rg -v --pcre2 'import\s+\{\s*(?:type\s+[\w$]+(?:\s+as\s+[\w$]+)?\s*(?:,\s*|(?=\})))+\}' | "${NC[@]}"
  G '^\s*\}\s*from\s+["\x27]'"$M"'(?:/[^"\x27]*)?["\x27]' "${J[@]}" "${X[@]}" "${T[@]}"
  G '\b(?:require|import)\(\s*["\x27]'"$M"'(?:/[^"\x27]*)?["\x27]\s*\)|^\s*export\s+(?!type\b)(?:\*|\{[^}]*\})\s+from\s+["\x27]'"$M"'(?:/[^"\x27]*)?["\x27]' "${J[@]}" "${X[@]}" "${T[@]}" | "${NC[@]}"
  G '^\s*(?:from\s+'"$M"'(?:\.\w+)*\s+import\b|import\s+'"$M"'(?:\.\w+)*\b)' -t py "${X[@]}" "${T[@]}"
  G '^\s*(?:import\s+)?(?:[\w.]+\s+)?"'"$M"'(?:/[^"]*)?"\s*$' -t go "${X[@]}" -g '!**/*_test.go'
  G '^\s*(?:using\s+(?:static\s+)?|import\s+(?:static\s+)?|use\s+)'"$M"'(?:[.\\][\w*]+)*\s*;?\s*$|^\s*require(?:_relative)?\s+["\x27]'"$M"'(?:/[^"\x27]*)?["\x27]' -g '*.{cs,java,kt,php,rb}' "${X[@]}" "${T[@]}"
done > "$WA/hits.raw"
for f in "$WA"/mods-global.*; do [ -f "$f" ] || continue; M=$(cat "$f")
  G '(?<![\w$.])(?:(?:window|globalThis|self)\.)?'"$M"'\s*\(|\bnew\s+'"$M"'\s*\(' "${J[@]}" "${X[@]}" "${T[@]}" | "${NC[@]}"
done >> "$WA/hits.raw"
#    Scope filter: a hit counts only for a rule whose module it imports AND whose scope holds the file (eslint `files`/`ignores`
#    globs; a depcruise `from.path` regex, relative to its config's directory; a T2 row: its optional `scope` / `ignores`
#    columns, else the whole tree), and only where no config of the same tool turns that rule `off` for the file (a package
#    config's `off` is AL-31, `convention-ratchet-scan` §3: the T1 row is not cited there). The wrapper's own file, or its
#    package directory from exports.tsv, is § 8. One row per site: the class is AL-14 when the rule bans a deep subpath, else
#    AL-22 when any matching rule bans the module outright, else AL-11; every matching oracle is joined into the one row.
#    A row narrows as ESLint does: an ESLint `paths` name matches that exact specifier only; a group's `!x` (the `except`
#    column) re-includes x; `import_names` bans only those names (a namespace import binds all of them; `import()` none).
#    Prints: path:line TAB AL-11|AL-14|AL-22 TAB sources TAB text [TAB note]; the rows also land in $WA/rows.tsv.
python3 -I - "$OM" "$WA" <<'PY' | tee "$WA/rows.tsv"
import fnmatch, os, re, sys
om, wa = sys.argv[1:3]
def tsv(p, cols=('raw', 'wrapper', 'kind', 'source', 'quote', 'scope', 'ignores')):
    if not os.path.exists(p): return []
    rows = [l.rstrip('\n').split('\t') for l in open(p, encoding='utf-8')]
    head = [h.lstrip('# ') for h in rows[0]] if rows and rows[0][0].startswith('#') else list(cols)
    return [dict(zip(head, r)) for r in rows if r and r[0] and not r[0].startswith('#')]
cfg = tsv(os.path.join(om, 'rules.tsv')); scope = {r['source']: r for r in cfg}
own = {r['package']: os.path.dirname(r['source']) for r in tsv(os.path.join(om, 'exports.tsv')) if r.get('kind') != 'alias'}
rules = tsv(os.path.join(om, 'wrappers.tsv')) + tsv(os.path.join(wa, 'wrappers-t2.tsv'))
DEEP = re.compile(r'/(?:src|dist|lib|internal|esm|cjs|build)(?:/|\*|$)')
def braces(g):
    m = re.search(r'\{([^{}]*)\}', g)
    return [x for alt in m.group(1).split(',') for x in braces(g[:m.start()] + alt + g[m.end():])] if m else [g]
def glob_rx(g): return re.compile('|'.join(fnmatch.translate(b.replace('**/', '\0').replace('**', '*')).replace('\0', '(?:.*/)?') for b in braces(g)))
def split(s): return [x for x in re.split(r',(?![^{]*\})', s or '') if x]
def holds(r, src, path):   # r: a rules.tsv row, or a T2 row with its own scope / ignores columns
    if not r or not r.get('scope'): return True
    base, ok = os.path.dirname(src.rsplit(':', 1)[0]), False
    for s in split(r['scope']):
        ok |= bool(re.search(s, os.path.relpath(path, base or '.').replace(os.sep, "/"))) if s.startswith('^') or '(?' in s else bool(glob_rx(s).match(path))
    return ok and not any(glob_rx(i).match(path) for i in split(r.get('ignores')))
STMT = {}
def names_of(path, line):   # the names an import statement binds: default, * (namespace / export *), {a, b as c}; type-only dropped
    if path not in STMT: STMT[path] = open(path, encoding='utf-8', errors='replace').read().split('\n') if os.path.isfile(path) else []
    L, k = STMT[path], line - 1
    while k > 0 and k > line - 40 and not re.match(r'\s*(?:import|export)\b', L[k] if k < len(L) else ''): k -= 1
    st = ' '.join(L[k:line]); out = set()
    if re.search(r'\*\s+as\b|export\s+\*', st): out.add('*')   # a namespace binds every name; import() / require bind none the rule reads
    if re.match(r'\s*import\s+(?!type\b)[\w$]+\s*(?:,|from\b)', st): out.add('default')
    for b in re.findall(r'\{([^}]*)\}', st):
        for sp in b.split(','):
            sp = sp.strip()
            if sp and not sp.startswith('type '): out.add(re.split(r'\s+as\s+', sp)[0].strip())
    return out
def name_hit(spec, names):  # wrappers.tsv import_names: a,b (banned) · /re/ · !a,b (only these allowed) · !/re/
    if not spec: return True
    if '*' in names: return True
    neg = spec.startswith('!'); spec = spec[1:] if neg else spec
    m = (lambda n: re.search(spec[1:-1], n)) if spec.startswith('/') else (lambda n: n in spec.split(','))
    return any((not m(n)) if neg else m(n) for n in names)
def switched_off(rule, path):   # the same tool's rule set `off` by a config whose scope holds the file
    t1 = scope.get(rule['source'])
    if not t1: return ''
    name = t1['rule']
    for r in cfg:
        if r['tool'] == t1['tool'] and r['severity'] == 'off' and r['source'] != rule['source'] and \
           (r['rule'] == name or name.startswith(r['rule'] + ':') or r['rule'] == name.split(':')[0]) and holds(r, r['source'], path):
            return r['source']
    return ''
sites = {}
for hit in sorted(set(open(os.path.join(wa, 'hits.raw'), encoding='utf-8'))):   # a module in both lists greps twice
    path, line, text = hit.rstrip('\n').split(':', 2)
    m = (re.search(r'["\']((?:@[\w.-]+/)?[\w.-][\w./-]*)["\']', text) or
         re.match(r'\s*(?:from|import|using|use)\s+(?:static\s+)?([\w.\\]+)', text)); spec = m.group(1).replace('\\', '.') if m else ''
    for rule in rules:
        raw, wrapper = rule.get('raw', ''), rule.get('wrapper', '')
        hit_mod = (re.search(r'(?<![\w$.])' + re.escape(raw) + r'\s*\(', text) if rule.get('kind') == 'global' else
                   spec == raw if rule.get('kind') == 'path' and re.match(r'(?:.*/)?(?:eslint\.config|\.eslintrc)', rule.get('source', '')) else   # ESLint `paths`: exact
                   fnmatch.fnmatch(spec, raw) or spec == raw or spec.startswith(raw.rstrip('*') + '/') or spec.replace('/', '.').startswith(raw + '.'))
        if not hit_mod or not holds(scope.get(rule['source']) or rule, rule['source'], path) or \
           (wrapper and (path == wrapper or path.startswith(own.get(wrapper, '\0') + '/'))): continue
        if any(fnmatch.fnmatch(spec, x) or spec == x or spec.startswith(x + '/') for x in split(rule.get('except'))): continue   # `!x` in the group
        if rule.get('import_names') and not name_hit(rule['import_names'], names_of(path, int(line))): continue   # importNames / importNamePattern
        s = sites.setdefault((path, int(line)), {'cls': set(), 'src': [], 'off': [], 'text': text.strip()[:110]})
        off = switched_off(rule, path)
        if off: s['off'].append('%s off here (%s)' % (rule['source'], off)); continue
        s['cls'].add('AL-14' if not wrapper and DEEP.search(raw) else 'AL-11' if wrapper else 'AL-22')
        if rule['source'] not in s['src']: s['src'].append(rule['source'])
n_off = 0
for k, s in sites.items():
    if not s['cls']: n_off += 1; continue   # every oracle for the site is switched off: AL-31 input, not a site row
    cls = next(c for c in ('AL-14', 'AL-22', 'AL-11') if c in s['cls'])
    note = '; '.join(sorted(set(s['off'])) + (['also ' + '/'.join(sorted(s['cls'] - {cls}))] if len(s['cls']) > 1 else []))
    print('%s:%d\t%s\t%s\t%s%s' % (k[0], k[1], cls, ' + '.join(s['src']), s['text'], '\t' + note if note else ''))
print('scope filter: %d sites in scope · %d with every oracle switched off (convention-ratchet-scan §3)' % (len(sites) - n_off, n_off), file=sys.stderr)
PY
say '2. AL-13: a named helper defined outside its canonical file.'
if [ -s "$WA/helpers.tsv" ]; then H=$(rg -v '^#' "$WA/helpers.tsv" | cut -f1 | paste -sd'|' -)
  G '(?:^|[\s;])(?:export\s+)?(?:default\s+)?(?:async\s+)?function\s*\*?\s*(?:'"$H"')\b|\b(?:const|let|var)\s+(?:'"$H"')\s*(?::[^=\n]+)?=\s*(?:async\s*)?(?:\(|function\b|[\w$]+\s*=>)|^\s*(?:async\s+)?def\s+(?:'"$H"')\s*\(|^func\s+(?:\([^)]*\)\s*)?(?:'"$H"')\s*\(' "${X[@]}" "${T[@]}" \
    | "${NC[@]}" | rg -v -F -f <(rg -v '^#' "$WA/helpers.tsv" | cut -f2 | sed 's/$/:/') | sed 's/^/AL-13\t/'
fi
say '3. AL-14: a deep import past a workspace package entry, or a hop into another package src.'
# Workspace packages only (exports.tsv names them; a third-party deep import such as
#    `@nestjs/schedule/dist/…` is the dependency's business, /upgrade-dep's, never align's), or a relative hop into another
#    package's src. Each is checked against exports.tsv: an exported subpath is not a finding.
WS=$(awk -F'\t' 'NR>1 && $4!="alias" && $1!="" {print $1}' "$OM/exports.tsv" | sort -u | python3 -I -c 'import re,sys; print("|".join(re.escape(l.strip()) for l in sys.stdin if l.strip()) or "(?!)")')
G '\bfrom\s+["\x27](?:'"$WS"')/(?:src|dist|lib|internal|esm|cjs|build)(?:/[^"\x27]*)?["\x27]|\b(?:require|import)\(\s*["\x27](?:'"$WS"')/(?:src|dist|lib|internal|esm|cjs)/|\bfrom\s+["\x27](?:\.\./)+(?:packages|libs|modules)/[\w.-]+/(?:src|lib|internal)/' "${J[@]}" "${X[@]}" "${T[@]}" | "${NC[@]}" \
  | rg -v -F -f <(awk -F'\t' '$2=="AL-14" {print $1":"}' "$WA/rows.tsv") | sed 's/^/AL-14\t/'   # a site the scope filter printed as AL-14 prints once
say '4. AL-15: a wrapper without its required prop; a trigger outside its gate.'
# A spread is read, not trusted. The gate check
#    counts unclosed <Gate> elements above the hit in the same file.
if [ -s "$WA/props.tsv" ]; then rg -v '^#' "$WA/props.tsv" | while IFS=$'\t' read -r W P _; do
  G -U '<'"$W"'\b(?!'"$TB"'(?:\b'"$P"'\s*=|\{\s*\.\.\.))'"$TB"'/?>' -g '*.{jsx,tsx,vue,svelte,astro}' "${X[@]}" "${T[@]}" | rg --pcre2 '^[^:]+:\d+:' | sed "s/^/AL-15 $W.$P\t/"; done; fi
if [ -s "$WA/gates.tsv" ]; then rg -v '^#' "$WA/gates.tsv" | while IFS=$'\t' read -r TR GT _; do
  G "$TR" -g '*.{jsx,tsx,vue,svelte,astro}' "${X[@]}" "${T[@]}" | python3 -I -c '
import re, sys
gt = sys.argv[1]
for hit in sys.stdin:
    p, n = hit.split(":", 2)[:2]
    pre = "".join(open(p, encoding="utf-8", errors="replace").readlines()[: int(n) - 1])
    if len(re.findall(r"<%s\b(?![^>]*/>)" % gt, pre)) <= len(re.findall(r"</%s\s*>" % gt, pre)): sys.stdout.write("AL-15 ungated " + gt + "\t" + hit)' "$GT"; done; fi
exit 0
