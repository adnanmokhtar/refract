#!/usr/bin/env bash
# a11y-code-scan.sh: the searches of a11y-code-scan, one group per shape. Group N feeds class N of the page; `lint` runs the a11y lint rules.
# Usage: a11y-code-scan.sh [repo-root] [--only=<group prefix>] [--max=<lines per group, default 60>]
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
WORK="$(mktemp -d "${TMPDIR:-/tmp}/a11y-code-scan.XXXXXX")" || exit 2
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
ROOTS=( $(rg -l --pcre2 '"(?:react|react-dom|vue|svelte|@angular/core|solid-js|preact|astro|@builder\.io/qwik|lit)"\s*:' -g '**/package.json' -g '!**/node_modules/**' . | xargs -n1 dirname | sort -u) ); [ ${#ROOTS[@]} -eq 0 ] && ROOTS=(.)
X=(-g '!**/node_modules/**' -g '!**/{dist,build,out,.next,.nuxt,.output,.svelte-kit,.angular,coverage,storybook-static}/**'
   -g '!**/{test,tests,__tests__,__mocks__,mocks,e2e,fixtures,__fixtures__,playwright,cypress}/**' -g '!**/*.{test,spec,stories,story,e2e}.*'
   -g '!*.{md,mdx,snap,map,lock,json}' -g '!**/{locales,locale,i18n,translations}/**' -g '!**/docs/**' -g '!/ai/**' -g '!**/*.min.*')
M=(-g '*.{jsx,tsx,vue,svelte,astro,html}'); C=(-g '*.{css,scss,sass,less,pcss,vue,svelte,astro}'); J=(-g '*.{js,jsx,ts,tsx,mjs,vue,svelte,astro,html}')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|\{/\*|<!--|#(?!\{))')   # drops comment-only lines
TB='(?:[^>{]|\{(?:[^{}]|\{[^{}]*\})*\})*'
BTN='button|Button|IconButton|a|Link|NavLink|(?!SelectTrigger\b)[A-Z]\w*Trigger'   # + the project's icon-button wrappers (_extracted-idioms.md); SelectTrigger holds a SelectValue
ICON='(?:<(?:[A-Z][\w.]*|svg|i)\b(?!'"$TB"'\b(?:aria-label|alt\s*=\s*(?!["\x27]{2}|\{\s*["\x27]{2}\s*\})))'"$TB"'/>|<(?:svg|i|mat-icon)\b(?!'"$TB"'\baria-label)'"$TB"'>(?:[^<]|<(?!/?(?:button|svg|i|mat-icon|title)\b)[^>]*>)*</(?:svg|i|mat-icon)>)'

if g 0a 'lanes and versions'; then {
rg -n --no-heading --pcre2 '"(?:eslint|eslint-plugin-jsx-a11y|eslint-plugin-vuejs-accessibility|@angular-eslint/template|angular-eslint|svelte|svelte-check|html-validate|@double-great/stylelint-a11y|@axe-core/playwright|@storybook/addon-a11y|react|vue|@angular/core|next|nuxt|@sveltejs/kit|react-router(?:-dom)?|vue-router|tailwindcss)"\s*:' -g '**/package.json' -g '!**/node_modules/**' "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 0b 'headless libraries and form wrappers: they already give role, name, focus'; then {
rg -n --no-heading --pcre2 '"(?:@radix-ui/react-[\w-]+|react-aria(?:-components)?|@headlessui/\w+|@ark-ui/\w+|reka-ui|bits-ui|@angular/cdk|@angular/material|vaul|focus-trap(?:-react)?|sonner|react-hot-toast|react-toastify|vue-sonner|ngx-toastr|@dnd-kit/core|react-hook-form|formik|vee-validate)"\s*:' -g '**/package.json' -g '!**/node_modules/**' "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 0c 'a11y lint rules switched off'; then {
rg -n --pcre2 'svelte-ignore\s+a11y[_-]|eslint-disable(?:-next-line|-line)?\b[^\n]*(?:jsx-a11y|vuejs-accessibility|@angular-eslint/template/(?:alt-text|click-events|elements-content|interactive-supports|label-has|mouse-events|no-autofocus|role-has|valid-aria|table-scope|no-positive-tabindex))' "${J[@]}" "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 1 'a click handler on something that is not a control'; then {
rg -n -U --pcre2 '<(?:div|span|li|td|tr|p|img|section|article|label)\b(?='"$TB"'\s(?:onClick|@click|v-on:click|on:click|onclick|\(click\))\s*=)(?!'"$TB"'\srole\s*=)(?!'"$TB"'\s(?:onClick|\(click\))\s*=\s*["{]\s*(?:\(\s*\$?\w*\s*\)\s*=>\s*)?\$?\w+\.stopPropagation\(\)\s*["}])'"$TB"'>' "${M[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 2a 'an icon-only button or link (^ = named by its parent)'; then {
rg -n -U --pcre2 '<('"$BTN"')\b(?!'"$TB"'\b(?:aria-label|aria-labelledby|title|label)\]?\s*=)(?!'"$TB"'\{\s*\.\.\.)'"$TB"'>\s*(?:'"$ICON"'\s*)+</\1>' "${M[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | awk -F: '{ print } $3 ~ /^[ \t]*<(a|Link|NavLink)([ \t>]|$)/ { c = "sed -n " ($2 > 8 ? $2 - 8 : 1) "," ($2 - 1) "p \"" $1 "\""; s = ""; while ((c | getline x) > 0) s = s " " x; close(c); if (s ~ /asChild/ && s ~ /aria-label/) print "  ^ 2a: child of an asChild parent with aria-label: read the parent (gate 4), it likely names this link" }'
} > "$O" 2> "$E"; show; fi

if g 2b 'a button holding only a sign'; then {
rg -n -U --pcre2 '<button\b(?!'"$TB"'\b(?:aria-label|aria-labelledby|title)\]?\s*=)'"$TB"'>\s*(?:[^\w\s<{}]{1,2}|&\w+;)\s*</button>' "${M[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 2c 'an image with no alt'; then {
rg -n -U --pcre2 '<(?:img|Image|NuxtImg|NuxtPicture)\b(?!'"$TB"'(?:\balt|\{\s*\.\.\.)\]?\s*=?)'"$TB"'/?>' "${M[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 2d 'an input with only a placeholder'; then {
rg -n -U --pcre2 '<(?:input|textarea)\b(?='"$TB"'\bplaceholder\]?\s*=)(?!'"$TB"'\b(?:id|aria-label|aria-labelledby)\]?\s*=)(?!'"$TB"'\{\s*\.\.\.)(?!'"$TB"'\btype=["\x27](?:hidden|submit|button|reset|checkbox|radio|file)["\x27])'"$TB"'/?>' "${M[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 2e 'an alt that says "image of"'; then {
rg -n -i --pcre2 '\balt=["\x27](?:(?:an?\s+)?(?:image|picture|photo|graphic|icon)(?:\s+of)?\b[^"\x27]*|[^"\x27]*\.(?:png|jpe?g|svg|webp|gif|avif))["\x27]' "${M[@]}" "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 2f 'a <label> that names nothing'; then {
rg -n -U --pcre2 '<label\b(?!'"$TB"'\b(?:htmlFor|for)\]?\s*=)(?!'"$TB"'\{\s*\.\.\.)'"$TB"'>\s*(?:[^<{]|\{[^{}]*\})*</label>' "${M[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 2g 'an id built from label text'; then {
rg -n --pcre2 '\b(?:id|\w+Id)\s*[=:]\s*\{?\s*`[^`\n]*\$\{\s*(?:props\.)?(?:label|title|heading|text|caption|placeholder)\b' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 3a 'focus outline removed in CSS'; then {
rg -n -U --pcre2 '(?m)^(?![^{\n]*:not\(:focus-visible\))[^{}\n]*\{[^{}]*\boutline(?:-style)?\s*:\s*(?:none|0)\s*(?:!important\s*)?[;}]' "${C[@]}" "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 3b 'outline-none with no focus style on the line'; then {
rg -n --pcre2 '^(?!.*\b(?:focus-visible|focus|focus-within):(?:ring|outline-(?!none\b)|shadow|border|underline|bg-)).*(?<![.\w-])(?:focus:)?outline-none\b(?!-)' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 4 'a dialog file with no focus handling and no dialog library'; then {
rg -n --pcre2 'role=["\x27](?:alert)?dialog["\x27]|aria-modal' "${M[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | cut -d: -f1 | sort -u | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 '\.focus\(|showModal\(|FocusTrap|focus-trap|useFocusTrap|FocusScope|cdkTrapFocus|\binert\b|@radix-ui/react-(?:dialog|alert-dialog)|@headlessui/|react-aria|vaul|@ark-ui/|reka-ui|bits-ui|@angular/cdk|@angular/material'
} > "$O" 2> "$E"; show; fi

if g 5a 'a router with no announcer'; then {
rg -l --pcre2 'createBrowserRouter|createHashRouter|<BrowserRouter|createRouter\(|provideRouter\(|RouterModule\.forRoot|@tanstack/react-router|from\s+["\x27]wouter' "${J[@]}" "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 5b 'where titles are set'; then {
rg -n --pcre2 'document\.title\s*=|useDocumentTitle|useHead\(|useSeoMeta\(|TitleStrategy|NuxtRouteAnnouncer|RouteAnnouncer|export\s+(?:const|function)\s+meta\b|<title>' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi
LIVE=$(rg -l0 --pcre2 'role=["\x27](?:status|alert|log)|aria-live' -g '*.{jsx,tsx,vue,svelte}' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -o -N --no-filename -r '$1' --pcre2 'export\s+(?:default\s+)?(?:function|const|class)\s+([A-Z]\w*)' | sort -u)

if g 6a 'a toast with no live region'; then {
rg -l0 --pcre2 '(?:function|const|class)\s+\w*(?:Toast|Toaster|Snackbar|Flash|Notice)\w*\b' -g '*.{jsx,tsx,vue,svelte}' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 'role=["\x27](?:status|alert|log)|aria-live|from\s+["\x27](?:sonner|react-hot-toast|react-toastify|vue-sonner|vue-toastification|ngx-toastr|svelte-french-toast|@radix-ui/react-toast)' | while IFS= read -r f; do h=$(rg -o -N --no-filename -r '$1' '<([A-Z]\w*)' "$f" | sort -u | grep -Fx -- "${LIVE:-__none__}" | head -1); [ -n "$h" ] && echo "6a renders <$h>, a live-region component (one hop: read it): $f" || echo "$f"; done
} > "$O" 2> "$E"; show; fi

if g 6b 'a live region mounted together with its text'; then {
rg -n -U --pcre2 '(?:&&\s*\(?\s*<[^>]*|v-if=[^>]*|\*ngIf=[^>]*|@if\s*\([^)]*\)\s*\{\s*<[^>]*|\{#if[^}]*\}\s*<[^>]*)(?:aria-live=|role=["\x27](?:status|log)["\x27])' "${M[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 6c 'a live region created together with its text'; then {
rg -n -U --pcre2 'setAttribute\(\s*["\x27]aria-live["\x27][^;]*;[^\n]*(?:textContent|innerText|innerHTML)\s*=[^\n]*appendChild' "${J[@]}" "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 6d 'error text with no role and no id'; then {
rg -n --pcre2 '\{\s*!?!?\s*(?:\w+\.)*\w*(?:[eE]rror|[pP]roblem)\w*\??\s*&&\s*\(?\s*<[a-z][\w-]*\b(?![^>]*\b(?:role=|aria-live=|id=))' "${M[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 6e 'files with field errors tied to no input'; then {
rg -l0 --pcre2 '(?<![=\w])\{\s*(?:formState\.)?errors(?:\??\.\w+|\[[^\]]+\])+\s*(?:&&|\?\.message\s*\}|\.message\s*\})|v-if="[^"]*errors|@if\s*\([^)]*(?:errors|invalid)|\*ngIf="[^"]*(?:errors|invalid)|\{#if\s+[^}]*errors' "${M[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 'aria-invalid|aria-describedby|aria-errormessage|mat-error|FormMessage|FormErrorMessage'
} > "$O" 2> "$E"; show; fi

if g 7 'a colour chosen by a condition'; then {
rg -n --pcre2 '\b(?:color|backgroundColor|background|borderColor)\s*:\s*[^,}\n]*\?\s*["\x27](?:#[0-9a-fA-F]{3,8}|rgb|hsl|var\()' "${M[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 8a 'positive tabindex'; then {
rg -n --pcre2 '\btab[iI]ndex\]?\s*=\s*(?:\{\s*|"\s*|\x27\s*)?[+]?0*[1-9]\d*\b' "${M[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 8b 'a role or aria-hidden that contradicts the element'; then {
rg -n --pcre2 '<a\b(?=[^>]*\bhref=)[^>]*\brole=["\x27]button["\x27]|<(?:button|input|select|textarea|a\b(?=[^>]*\bhref=))[^>]*\brole=["\x27](?:presentation|none)["\x27]|<(?:button|a|input|select|textarea)\b[^>]*\baria-hidden=(?:"true"|\x27true\x27|\{true\})' "${M[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 8c 'aria-label on a plain div, span or p'; then {
rg -n --pcre2 '<(?:div|span|p)\b(?![^>]*\brole=)[^>]*\baria-label=' "${M[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 8d 'visual order that differs from the source'; then {
rg -n --pcre2 'flex-direction\s*:\s*(?:row|column)-reverse|(?<![\w-])order\s*:\s*-?\d|\b(?:flex-row-reverse|flex-col-reverse|-?order-(?:first|last|\d+))\b|grid-auto-flow\s*:\s*[^;]*dense|\bgrid-flow-(?:row-|col-)?dense\b' "${C[@]}" "${M[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 9a 'a composite role with no key handler in the file'; then {
rg -n --pcre2 '(?<![\[\w"\x27`-])role=["\x27](?:tablist|menu|menubar|listbox|combobox|grid|treegrid|tree|radiogroup)["\x27]' "${M[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | cut -d: -f1 | sort -u | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 'onKeyDown|onKeyUp|@keydown|@keyup|\(keydown|\(keyup|on:keydown|onkeydown|addEventListener\(\s*["\x27]key|aria-activedescendant'
} > "$O" 2> "$E"; show; fi

if g 9b 'a stateful role with no state'; then {
rg -n -U --pcre2 '<[\w.-]+\b(?='"$TB"'\srole=["\x27](?:tab|combobox|checkbox|switch|radio|menuitemcheckbox|menuitemradio)["\x27])(?!'"$TB"'\b(?:aria-selected|aria-expanded|aria-checked|aria-pressed)\b)(?!'"$TB"'\{\s*\.\.\.)'"$TB"'>' "${M[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 10a 'drag and drop in use'; then {
rg -l --pcre2 '@dnd-kit/|react-beautiful-dnd|@hello-pangea/dnd|react-dnd\b|vuedraggable|vue-draggable-plus|svelte-dnd-action|cdkDrag|sortablejs|\bdraggable=' "${J[@]}" "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 10b 'a pointer sensor with no keyboard sensor'; then {
rg -l0 --pcre2 'useSensor\(\s*PointerSensor' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match 'KeyboardSensor'
} > "$O" 2> "$E"; show; fi

if g 11a 'paste blocked'; then {
rg -n --pcre2 'on[Pp]aste\s*=\s*\{[^}]*preventDefault|@paste\.prevent|\(paste\)\s*=\s*"[^"]*preventDefault|on:paste\|preventDefault|onpaste\s*=\s*["\x27]\s*return\s+false|addEventListener\(\s*["\x27]paste["\x27][^)]*preventDefault' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi
PN='e-?mail|phone|tel|username|given-?name|family-?name|first_?name|last_?name|postal|zip|address\w*|organization|company(?:_?name)?|business_?name'

if g 11b 'password or personal field with no autocomplete'; then {
rg -n -U --pcre2 '<[iI]nput\b(?='"$TB"'\btype=["\x27]password["\x27])'"$TB"'\bauto[cC]omplete=["\x27](?:off|false)["\x27]|<[iI]nput\b(?='"$TB"'(?:\btype=["\x27](?:email|tel)["\x27]|\bname=["\x27](?:'"$PN"')["\x27]|\{\s*\.\.\.(?:\w+\.)*register\(\s*["\x27](?:'"$PN"')["\x27]))(?!'"$TB"'\bauto[cC]omplete=)'"$TB"'/?>' "${M[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 11c 'CAPTCHA'; then {
rg -n --pcre2 '<ReCAPTCHA\b|grecaptcha\.|hcaptcha|<HCaptcha\b|data-sitekey=|recaptcha/api\.js' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 12a 'video with no captions track'; then {
rg -l0 --pcre2 '<video\b' "${M[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 '<track\b[^>]*kind=["\x27](?:captions|subtitles)'
} > "$O" 2> "$E"; show; fi

if g 12b 'media that starts by itself with no controls'; then {
rg -n --pcre2 '<(?:video|audio)\b(?=[^>]*\bauto[pP]lay\b)(?![^>]*\bcontrols\b)[^>]*>' "${M[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 13a 'content shown on hover, with no Escape'; then {
rg -l0 --pcre2 '(?:onMouseEnter|onPointerEnter|onMouseOver|@mouseenter|@mouseover|\(mouseenter\)|on:mouseenter|onmouseenter)\s*=\s*["{][^"}]*(?:set\w*(?:Open|Show|Shown|Visible|Hover\w*|Tooltip|Popover|Tip)\w*\(\s*(?:true|!0)|\b(?:show|open)\w*\(|(?:open|show|visible|hovered|isOpen)\w*\s*=\s*true)' "${M[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 'Escape|keydown\.esc|@radix-ui/react-(?:tooltip|hover-card|popover)|@floating-ui/|useDismiss|matTooltip|v-tooltip'
} > "$O" 2> "$E"; show; fi

if g 13b 'a tooltip on something that takes no focus'; then {
rg -n -U --pcre2 '<(?:TooltipTrigger|HoverCardTrigger)\b(?='"$TB"'\basChild\b)'"$TB"'>\s*<(?!(?:Button|button|a|Link|NavLink|input|select|textarea|summary|Toggletip)\b)[A-Za-z][\w.]*' "${M[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 14a 'a change that navigates or submits'; then {
rg -n --pcre2 '(?:onChange|@change|\(change\)|onchange|on:change)\s*=\s*[{"\x27][^}"\x27]*(?:navigate\(|router\.push|\.submit\(\)|requestSubmit\(|location\.(?:href|assign))' "${M[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 14b 'sign-out by timer, meta refresh'; then {
rg -n --pcre2 'setTimeout\(\s*(?:\(\)\s*=>|function)[^;]*\b(?:sign[oO]ut|log[oO]ut|logout|endSession|expireSession)\b|react-idle-timer|useIdle\(|@ng-idle/|http-equiv=["\x27]refresh' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

# Lint lanes: a toolchain the user installed once, never by this script. A lane that did not run says so.
case lint in "$ONLY"*)
printf '\n== lint  a11y rules per stack\n'
T="${REFRACT_A11Y_LINT:-$HOME/.cache/refract/a11y-lint}"; L="$WORK/lint"; mkdir "$L"
trap 'rm -f "$L"/* "$WORK"/* 2>/dev/null; rmdir "$L" "$WORK" 2>/dev/null' EXIT
if [ -x "$T/node_modules/.bin/eslint" ]; then ln -s "$T/node_modules" "$L/node_modules"
else echo "a11y lint lanes NOT-RUN (toolchain not installed — to enable: mkdir -p \"$T\" && cd \"$T\" && echo '{\"private\":true}' > package.json && npm i --no-audit --no-fund eslint@9 eslint-plugin-jsx-a11y@6.10.2 eslint-plugin-vuejs-accessibility@2.6.0 typescript-eslint @angular-eslint/eslint-plugin-template@22.5.0 @angular-eslint/template-parser@22.5.0 html-validate@11.16.2)"; fi
cat > "$L/react.mjs" <<'EOF'
import jsxA11y from 'eslint-plugin-jsx-a11y'; import tseslint from 'typescript-eslint';
export default [{ ignores: ['**/node_modules/**', '**/dist/**', '**/build/**', '**/.next/**', '**/*.{test,spec,stories}.*', '**/{test,tests,__tests__,e2e}/**'] },
  { files: ['**/*.{jsx,tsx}'], languageOptions: { parser: tseslint.parser, parserOptions: { ecmaFeatures: { jsx: true } } },
    plugins: { 'jsx-a11y': jsxA11y },
    settings: { 'jsx-a11y': { polymorphicPropName: 'as', components: { /* the project's wrappers: Button: 'button', Link: 'a', TextField: 'input' */ } } },
    rules: { ...jsxA11y.flatConfigs.strict.rules, 'jsx-a11y/control-has-associated-label': 'error', 'jsx-a11y/no-aria-hidden-on-focusable': 'error',
      'jsx-a11y/prefer-tag-over-role': 'off', 'jsx-a11y/no-autofocus': 'off' } }];   // advice, not SC failures (precedents/ui.md § 3, ui § 23)
EOF
cat > "$L/vue.mjs" <<'EOF'
import vueA11y from 'eslint-plugin-vuejs-accessibility'; import tseslint from 'typescript-eslint';
export default [{ ignores: ['**/node_modules/**', '**/dist/**', '**/.nuxt/**', '**/.output/**', '**/*.{test,spec,stories}.*'] }, ...vueA11y.configs['flat/recommended'],
  { files: ['**/*.vue'], languageOptions: { parserOptions: { parser: tseslint.parser } },
    rules: { 'vuejs-accessibility/no-aria-hidden-on-focusable': 'error', 'vuejs-accessibility/no-role-presentation-on-focusable': 'error' } }];
EOF
cat > "$L/ng.mjs" <<'EOF'
import tpl from '@angular-eslint/eslint-plugin-template'; import parser from '@angular-eslint/template-parser';
const R = ['alt-text', 'click-events-have-key-events', 'elements-content', 'interactive-supports-focus', 'label-has-associated-control', 'mouse-events-have-key-events',
  'no-autofocus', 'no-distracting-elements', 'role-has-required-aria', 'table-scope', 'valid-aria', 'no-positive-tabindex'];
export default [{ ignores: ['**/node_modules/**', '**/dist/**', '**/.angular/**'] }, { files: ['**/*.html'], languageOptions: { parser }, plugins: { '@angular-eslint/template': tpl },
  rules: Object.fromEntries(R.map((r) => ['@angular-eslint/template/' + r, 'error'])) }];
EOF
# Run from the repo root (with -c, ESLint 9 resolves file globs against the cwd). One lane per stack present.
[ -e "$L/node_modules" ] && "$L/node_modules/.bin/eslint" --no-config-lookup -c "$L/react.mjs" -f json "${ROOTS[@]}" > "$L/react.json"
[ -e "$L/node_modules" ] && "$L/node_modules/.bin/eslint" --no-config-lookup -c "$L/vue.mjs" -f json "${ROOTS[@]}" > "$L/vue.json"
[ -e "$L/node_modules" ] && "$L/node_modules/.bin/eslint" --no-config-lookup -c "$L/ng.mjs" -f json "${ROOTS[@]}" > "$L/ng.json"
for f in "$L"/{react,vue,ng}.json; do [ -s "$f" ] && node -e 'const r=JSON.parse(require("fs").readFileSync(process.argv[1]));const c={};for(const f of r)for(const m of f.messages){c[m.ruleId]=(c[m.ruleId]||0)+1;console.log(f.filePath+":"+m.line+"  "+m.ruleId)}console.error(JSON.stringify(c))' "$f"; done
for r in "${ROOTS[@]}"; do (cd "$r" && npx --no-install svelte-check --output machine --threshold warning 2>&1 | grep -o '"[^"]*" [0-9]*:[0-9]* .*svelte.dev/e/a11y_[a-z_]*'); done   # Svelte: the project's own svelte
[ -e "$L/node_modules" ] && "$L/node_modules/.bin/html-validate" --preset a11y --formatter json 'dist/**/*.html'   # plain HTML / SSG output, after a production build
;; esac
exit 0
