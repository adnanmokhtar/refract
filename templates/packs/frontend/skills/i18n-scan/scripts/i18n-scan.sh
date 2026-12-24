#!/usr/bin/env bash
# i18n-scan.sh: the searches of i18n-scan, one group per shape. Group N feeds class N of the page. Classes 2 and 9 (catalogs) are scripts/catalog-parity.py.
# Usage: i18n-scan.sh [repo-root] [--only=<group prefix>] [--max=<lines per group, default 60>]
# A group prints its hits, `0 hits`, or NOT-RUN with the reason. A hit is a candidate, never a finding.
# Exit: 0 ran · 2 usage · 3 ripgrep missing (nothing ran). Works on bash 3.2.
export LC_ALL=C
ROOT=.; MAX=60; ONLY=''
for a in "$@"; do
  case "$a" in
    --max=*) MAX="${a#*=}" ;;
    --only=*) ONLY="${a#*=}" ;;
    -h|--help) sed -n '2,5p' "$0"; exit 0 ;;
    -*) echo "unknown flag: $a" >&2; exit 2 ;;
    *) ROOT="$a" ;;
  esac
done
cd "$ROOT" || exit 2
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN: every group (ripgrep is not installed). Search by hand with the words on the page.'; exit 3; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/i18n-scan.XXXXXX")" || exit 2
trap 'rm -f "$WORK"/*; rmdir "$WORK"' EXIT
O="$WORK/out"; E="$WORK/err"
g() { GID="$1"; GT="$2"; case "$1" in "$ONLY"*) return 0 ;; *) return 1 ;; esac; }
show() {
  n=$(wc -l < "$O" | tr -d ' ')
  if [ -s "$E" ] && [ "$n" = 0 ]; then printf '\n== %s  NOT-RUN (%s)  %s\n' "$GID" "$(head -1 "$E")" "$GT"; return; fi
  printf '\n== %s  %s hits  %s\n' "$GID" "$n" "$GT"
  [ -s "$E" ] && printf 'PARTIAL (%s)\n' "$(head -1 "$E")"
  head -n "$MAX" "$O" | cut -c1-400
  [ "$n" -gt "$MAX" ] && printf '... %s more: --only=%s --max=%s\n' "$((n-MAX))" "$GID" "$n"
  return 0
}
ROOTS=( $(rg -l --pcre2 '"(?:react|react-dom|react-native|vue|svelte|@angular/core|solid-js|preact|astro|next|nuxt|@builder\.io/qwik)"\s*:' -g '**/package.json' -g '!**/node_modules/**' . | xargs -n1 dirname | sort -u) ); [ ${#ROOTS[@]} -eq 0 ] && ROOTS=(.)
X=(-g '!**/node_modules/**' -g '!**/{dist,build,out,coverage,.next,.nuxt,.output,.svelte-kit,.angular,storybook-static,DerivedData,Pods,.dart_tool}/**' -g '!**/*.min.*'
   -g '!**/{test,tests,__tests__,spec,e2e,__mocks__,mocks,__fixtures__,fixtures,stories,playwright,cypress,scripts,tools,generated,__generated__}/**'
   -g '!**/*.{test,spec,e2e,stories,story,mock}.*' -g '!**/*.{test-data,fixture,fixtures}.*' -g '!ai/**' -g '!docs/**')
C=(-g '!**/{locales,locale,i18n,l10n,lang,translations}/**')      # catalogs and i18n plumbing: never a hard-coded-string site
UI=(-g '*.{js,jsx,ts,tsx,mjs,vue,svelte,html,astro}'); CSS=(-g '*.{css,scss,sass,less,vue,svelte,astro}')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/?\*|<!--|#)')            # drop comment-only lines

if g 0a 'i18n libraries and lint plugins'; then {
rg -n --no-heading '"(i18next|react-i18next|next-intl|next-i18next|vue-i18n|@nuxtjs/i18n|@angular/localize|@ngx-translate/core|@jsverse/transloco|@lingui/core|react-intl|@formatjs/intl|svelte-i18n|@inlang/paraglide-js|typesafe-i18n|i18n-js|expo-localization|react-native-localize|eslint-plugin-i18next|@intlify/eslint-plugin-vue-i18n|eslint-plugin-lingui|eslint-plugin-formatjs|@angular-eslint/eslint-plugin-template|eslint-plugin-vue|eslint-plugin-better-tailwindcss|stylelint-use-logical|stylelint-plugin-logical-css|pseudo-localization|tailwindcss)"\s*:' -g '**/package.json' -g '!**/node_modules/**' "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 0b 'declared locales'; then {
rg -n --pcre2 '\b(?:supportedLngs|supportedLocales|SUPPORTED_(?:LANGS|LOCALES)|availableLocales|locales)\s*[:=]\s*\[|\b(?:defaultLocale|fallbackLng|sourceLocale)\s*:|createI18n\(|\bi18n\s*:\s*\{' "${UI[@]}" -g '*.json' -g '!**/package*.json' "${X[@]}" "${ROOTS[@]}" | head -20
} > "$O" 2> "$E"; show; fi

if g 0c 'an in-house t() layer'; then {
rg -l --pcre2 '^\s*(?:export\s+)?(?:function\s+(?:t|translate|__)\s*\(|const\s+(?:t|translate)\s*=\s*(?:\(|function))' "${UI[@]}" "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 0d 'right-to-left shipped anywhere'; then {
rg -n --pcre2 '\bdir\s*=\s*["\x27]rtl|\bdir\s*[:=]\s*["\x27]rtl|\bisRTL\b|forceRTL|supportsRtl|\brtl:' "${UI[@]}" -g '*.xml' "${X[@]}" "${ROOTS[@]}" | head -5
} > "$O" 2> "$E"; show; fi

if g 1a 'text between tags on one line'; then {
rg -n --pcre2 '^(?!.*<(?:Trans|T|FormattedMessage|i18n-t|Plural|Select)\b).*?<(?!(?:code|pre|kbd|samp|script|style|Code|CodeBlock|Kbd)\b)([A-Za-z][\w.-]*)(?![^>]*\bi18n\b)(?:\s[^<>]*)?>(?=(?:[^<>{}]|\{(?:[^{}]|\{[^{}]*\})*\})*?\p{L}{2})(?:[^<>{}]|\{(?:[^{}]|\{[^{}]*\})*\})+</\1>' "${UI[@]}" "${X[@]}" "${C[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 1b 'text on a line of its own'; then {
rg -n -U --pcre2 '(?<![=>-])>[ \t]*\n[ \t]*\K(?=[^<>{}\n]*\p{L}{2})(?![ \t]*(?://|/?\*|\}|\)|return\b|import\b|export\b|const\b|let\b|if\b|else\b))[^<>{}\n;=()]+(?=\n[ \t]*</?[A-Za-z{])' -g '*.{jsx,tsx,vue,svelte,html,astro}' "${X[@]}" "${C[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 1c 'alt, title, placeholder, aria-label and label written as text'; then {
rg -n --pcre2 '(?<![:\[\w.-])(alt|title|placeholder|aria-label|aria-description|aria-placeholder|label)=(["\x27])(?![\w.+-]*@|https?:|[^"\x27\s]*\d[^"\x27\s]*\2)(?=[^"\x27{}]*\p{L}{2})[^"\x27{}]+\2(?![^>]*\bi18n-\1\b)' "${UI[@]}" "${X[@]}" "${C[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 1d 'toast, alert, confirm or page title written as text'; then {
rg -n --pcre2 '\b(?:toast|notify|notification|enqueueSnackbar|snackbar|Swal\.fire|alert|confirm|prompt)(?:\s*\.\s*(?:success|error|info|warn(?:ing)?|show|open|loading|promise|message))?\s*\(\s*(["\x27\x60])(?=(?:[^"\x27\x60$]|\$(?!\{)|\$\{[^}]*\})*?\p{L}{2})|\bdocument\.title\s*=\s*(["\x27\x60])(?=[^"\x27\x60]*\p{L}{2})' "${UI[@]}" "${X[@]}" "${C[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 1e 'a validation message written as text'; then {
rg -n --pcre2 '\b(?:message|required_error|invalid_type_error)\s*:\s*(["\x27\x60])(?=[^"\x27\x60]*\p{L}{2}[^"\x27\x60]*\s)|\.(?:min|max|length|email|url|uuid|regex|nonempty|required|matches|oneOf|typeError|refine)\((?:[^()"\x27\x60]*,\s*)?(["\x27\x60])(?=[^"\x27\x60]*\p{L}{2}[^"\x27\x60]*\s)' "${UI[@]}" "${X[@]}" "${C[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 1f 'native text (Android XML, Compose, Flutter)'; then {
rg -n --pcre2 'android:(?:text|hint|contentDescription)="(?!@)[^"]*\p{L}{2}|\bText\(\s*"(?=[^"]*\p{L}{2})[^"]*"\s*[,)]|\bText\(\s*\x27(?=[^\x27]*\p{L}{2})' -g '*.{xml,kt,dart}' "${X[@]}" .
} > "$O" 2> "$E"; show; fi

if g 1g 'a label map in one language'; then {
rg -n --pcre2 '\b(?:label|title|header|heading|placeholder|description|hint|tooltip|emptyText)\s*:\s*(["\x27\x60])[A-Z][a-z]+(?:[ -][A-Za-z]+)*[.:!?]?\1' -g '*.{ts,tsx,js,jsx,mjs}' "${X[@]}" "${C[@]}" "${ROOTS[@]}" | rg -v --pcre2 '\b(?:labelAr|nameAr|titleAr|_ar)\b|@Api\w*\(' | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 3a 'words chosen by comparing a count with 1'; then {
rg -n --pcre2 '\b(?:count|length|total|n|num\w*|qty|quantity|size|\w+Count)\s*(?:[!=]==?\s*1|>\s*1|<=\s*1|>=\s*2)\s*\?\s*(?:(["\x27\x60])(?=[^"\x27\x60]*\p{L}{2})|(?:t|\$t)\()' "${UI[@]}" "${X[@]}" "${C[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 3b 'a plural "s" added by hand'; then {
rg -n --pcre2 '\?\s*(["\x27\x60])s\1\s*:\s*(["\x27\x60])\2|\?\s*(["\x27\x60])\3\s*:\s*(["\x27\x60])s\4|\}\s*\+\s*["\x27\x60]s["\x27\x60]' "${UI[@]}" "${X[@]}" "${C[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 3c 'translated pieces joined together'; then {
rg -n --pcre2 '\b(?:t|\$t|i18n\.t|translate|intl\.formatMessage)\([^()]*\)\s*\+\s*(?:["\x27\x60]|\w)|(?:["\x27\x60]|\w)\s*\+\s*(?:t|\$t|i18n\.t)\(\s*["\x27\x60]|\$\{\s*(?:t|\$t)\([^}]*\}[^\x60]*\$\{\s*(?:t|\$t)\(' "${UI[@]}" "${X[@]}" "${C[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 4a 'a date or number formatted with no locale, or a fixed one'; then {
rg -n --pcre2 '^(?!.*(?:padStart|toISOString|getFullYear\(\)\}-|getMonth\(\)\s*\+\s*1\s*,))(?:.*?)(?:\.toLocale(?:Date|Time)?String\(\s*\)|\.toLocale(?:Date|Time)?String\(\s*(?:undefined|["\x27][a-z]{2}(?:-[A-Z]{2})?["\x27])|new\s+Intl\.(?:DateTimeFormat|NumberFormat|RelativeTimeFormat|PluralRules|ListFormat|Collator|DisplayNames)\(\s*(?:\)|["\x27][a-z]{2}(?:-[A-Z]{2})?["\x27])|\.get(?:UTC)?Month\(\)\s*\+\s*1|\bformat\([^,()]+,\s*["\x27][dDMyYHhms/.: -]+["\x27]\s*\)|\bdayjs\([^)]*\)\.format\()' "${UI[@]}" "${X[@]}" "${C[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 4b 'money and currency symbols built by hand'; then {
rg -n --pcre2 '(?<![\w$])[$€£¥₹]\$\{|(["\x27\x60])[$€£¥₹]\1\s*\+|\.toFixed\(2\)|\$\{[^}]+\}\s*(?:USD|EUR|SAR|AED|EGP|GBP|KWD)\b' "${UI[@]}" "${X[@]}" "${C[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 5a 'left and right in CSS'; then {
rg -n --pcre2 '^(?!.*(?:\[dir|:dir\(|\bleft\s*:[^;]*;\s*right\s*:|\bright\s*:[^;]*;\s*left\s*:))[^\n]*?(?:(?<![\w-])(?:margin|padding|border)-(?:left|right)(?:-\w+)?\s*:|(?<![\w-])(?:left|right)\s*:\s*(?!auto\b)|(?<![\w-])(?:text-align|float|clear)\s*:\s*(?:left|right)\b|(?<![\w-])border-(?:top|bottom)-(?:left|right)-radius\s*:|background-position\s*:\s*(?:left|right)\b)' "${CSS[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | while IFS=: read -r f n rest; do awk -v n="$n" 'NR<=n && /[{]/ {s=$0} NR>=n {exit (s ~ /\[dir|:dir\(/)}' "$f" && printf '%s:%s:%s\n' "$f" "$n" "$rest"; done
} > "$O" 2> "$E"; show; fi

if g 5a4 'a four-value margin, padding or inset whose sides differ'; then {
rg -n --pcre2 '^(?!.*(?:\[dir|:dir\())[^\n]*\b(?:margin|padding|inset)\s*:\s*(\S+)\s+(\S+)\s+(\S+)\s+(?!\2\s*[;!}])\S+\s*[;!}]' "${CSS[@]}" "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 5b 'left and right in inline styles'; then {
rg -n --pcre2 '^(?!.*\btop\s*:.*\bbottom\s*:|.*\bleft\s*:[^;,]*[;,]\s*right\s*:)(?:.*?)(?:\b(?:margin|padding|border)(?:Left|Right)\w*\s*:|\b(?:textAlign|float)\s*:\s*["\x27](?:left|right)|\b(?:left|right)\s*:\s*-?\d)' -g '*.{jsx,tsx,js,ts}' "${X[@]}" "${C[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 5c 'left and right Tailwind classes'; then {
rg -n --pcre2 '(?:\bclass(?:Name)?\s*=\s*\{?\s*["\x27\x60]|\b(?:clsx|cn|cva|twMerge|twJoin|classnames|tw)\s*\((?:[^()"\x27\x60]|["\x27\x60][^"\x27\x60]*["\x27\x60])*?["\x27\x60]|\btw\x60)[^"\x27\x60]*?(?<![\w-])(?<!rtl:)(?<!ltr:)-?(?:m[lr]|p[lr]|left|right|scroll-[mp][lr]|border-[lr]|rounded-(?:[lr]|[tb][lr])|text-(?:left|right)|float-(?:left|right)|clear-(?:left|right))(?:-[\w./\[\]#%()-]+)?(?![\w-])' "${UI[@]}" "${X[@]}" "${C[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 5d 'arrow icons with no flip'; then {
rg -n --pcre2 '<(?!\w*(?:RightLeft|LeftRight))(?:\w*(?:Chevron|Arrow|Caret)(?:Right|Left|Forward|Back)\w*|\w*(?:Right|Left)Arrow\w*)\b(?![^>]*(?:rtl:|scale-x-|rotate-180|mirror|flip))' "${UI[@]}" "${X[@]}" "${C[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 5e 'left and right in native layout'; then {
rg -n --pcre2 'android:(?:layout_)?(?:margin|padding)(?:Left|Right)\b|android:(?:layout_)?gravity="(?:left|right)|absolute(?:Padding|Offset)\(|AbsoluteAlignment|Arrangement\.Absolute|TextAlign\.(?:Left|Right)\b|EdgeInsets\.(?:only|fromLTRB)\(|Alignment\.(?:centerLeft|centerRight|topLeft|topRight|bottomLeft|bottomRight)\b|Positioned\(\s*(?:left|right)\s*:|NSTextAlignment\.(?:left|right)|\.textAlignment\s*=\s*\.(?:left|right)|\.(?:left|right)Anchor\b' -g '*.{xml,kt,dart,swift}' "${X[@]}" .
} > "$O" 2> "$E"; show; fi

if g 6a 'a fixed width, or cut text on a translated label'; then {
rg -n --pcre2 '\b(?:w|min-w|max-w)-\[\d{2,}px\]|(?<![\w-])(?:width|max-width)\s*:\s*\d{2,}px|^(?=.*(?:\{\s*t\(|\$t\(|\|\s*translate\b))(?!.*\btitle=)(?=.*\b(?:truncate|line-clamp-\d|whitespace-nowrap|text-ellipsis)\b)' "${UI[@]}" "${CSS[@]}" "${X[@]}" "${C[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 7a 'a fixed <html lang>'; then {
rg -n --pcre2 '<html\b(?![^>]*\blang=\{)[^>]*\blang=["\x27][a-z]{2}|htmlAttrs\s*:\s*\{[^}]*lang\s*:\s*["\x27]' -g '*.{html,tsx,jsx,vue,svelte,astro,ts,js}' "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 7b 'where lang and dir follow the locale: none, with an RTL locale shipped, is the fault'; then {
rg -n --pcre2 'documentElement\.(?:dir|lang)\b|documentElement\.setAttribute\(\s*["\x27](?:dir|lang)|<html[^>]*\bdir=\{|:dir=|\[dir\]=|htmlAttrs[^}]*\bdir\b|useHead\([^)]*\bdir\b|<Html[^>]*\bdir=' "${UI[@]}" "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 8a 'sorting or matching names with no locale'; then {
rg -n --pcre2 '\.sort\(\s*\(\s*(\w+)\s*,\s*(\w+)\s*\)\s*=>\s*\1(?:\.\w+)+\s*[<>]|\.sort\(\s*\(\s*(\w+)\s*,\s*(\w+)\s*\)\s*=>\s*\3(?:\??\.\w+)*\.localeCompare\(\s*\4(?:\??\.\w+)*\s*\)|\.(?:\w*[Nn]ame|title|label|city|country|description)\??\.localeCompare\(\s*[^,()]+\)|\.toLocale(?:Lower|Upper)Case\(\s*\)|\.(?:\w*[Nn]ame|title|label|city)(?:\.trim\(\))?\.toLowerCase\(\)\s*===' "${UI[@]}" "${X[@]}" "${C[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 10a 'a server or exception message shown as it came'; then {
rg -n --pcre2 '(?:\{\{?\s*|\(\s*)(?:e|err|error|ex|exception)\??\.(?:message|response\??\.data\??\.(?:message|error|detail))\s*\}|toast\.error\(\s*(?:e|err|error)\??\.message' "${UI[@]}" "${X[@]}" "${C[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 10b 'the helpers that turn an error into text: read each once'; then {
rg -n --pcre2 '(?:export\s+)?(?:async\s+)?(?:function\s+\w*(?:[Ee]rror[Mm]essage|[Nn]otify[Ee]rror|[Tt]oast[Ee]rror|[Ss]how[Ee]rror|[Ee]rror[Tt]ext)\w*\s*[(<]|const\s+\w*(?:[Ee]rror[Mm]essage|[Nn]otify[Ee]rror|[Tt]oast[Ee]rror|[Ss]how[Ee]rror|[Ee]rror[Tt]ext)\w*\s*=\s*(?:async\s*)?\()' "${UI[@]}" "${X[@]}" "${C[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi
BW=$(rg -o -U --no-filename --pcre2 'export\s+(?:default\s+)?(?:function\s+([A-Z]\w*)|const\s+([A-Z]\w*)\s*=)[^\n]*\n(?:(?![ \t]*export\s)[^\n]*\n){0,30}?[^\n]*<(?:bdi\b|\w+\b[^>]*\bdir=["\x27{]+auto)[^>]*>\s*\{\s*(?:props\.)?children\s*\}' -r '$1$2' "${UI[@]}" "${X[@]}" "${ROOTS[@]}" | sort -u | paste -sd'|' -); echo "11 isolation wrappers: ${BW:-none}"

if g 11a 'a user value beside other text'; then {
rg -n --pcre2 '(?:\p{L}[^<>{}\n=]*|\}\s*)\{\{?\s*\w+\??\.(?:name|fullName|firstName|lastName|title|comment|description|username|email|displayName|phone)\s*\}\}?|\{\{?\s*\w+\??\.(?:name|fullName|firstName|lastName|title|comment|description|username|email|displayName|phone)\s*\}\}?(?:\s*\{|[^<>{}\n]*\p{L})' -g '*.{jsx,tsx,vue,svelte,html,astro}' "${X[@]}" "${C[@]}" "${ROOTS[@]}" | rg -v --pcre2 '<bdi|dir="auto"|unicode-bidi|\b(?:key|alt|src|href|value|id)=\{'"${BW:+|<(?:$BW)\\b}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 11b 'a user value passed into a sentence'; then {
rg -n --pcre2 '\b(?:t|\$t|i18n\.t)\(\s*["\x27\x60][^"\x27\x60]+["\x27\x60]\s*,\s*\{[^}]*\b\w+\s*:\s*\w+\??\.(?:name|fullName|firstName|lastName|title|username|displayName)\b' "${UI[@]}" "${X[@]}" "${C[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 11c 'isolation already in place, per file'; then {
rg -c --pcre2 '<bdi\b|dir="auto"|dir=\{["\x27]auto|unicode-bidi\s*:\s*isolate'"${BW:+|<(?:$BW)\\b}" "${UI[@]}" "${CSS[@]}" "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi
