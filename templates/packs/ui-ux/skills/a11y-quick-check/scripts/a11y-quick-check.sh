#!/usr/bin/env bash
# a11y-quick-check.sh: the search lanes of a11y-quick-check. Read the hits, not this file.
#
# Usage:  a11y-quick-check.sh [folder | file ...]   (no argument: the changed files)
# Prints: one "== §N" heading per class, then its hits. A heading with nothing under it was searched and is empty;
#         a lane that could not run prints NOT-RUN or BLOCKED. A hit is a candidate, never a finding.
# Exit:   0 ran · 2 bad root or a blocked lane · 3 ripgrep with PCRE2 absent (nothing was searched)
# Needs:  rg built with PCRE2. Shell: bash 3.2 and later.
export LC_ALL=C
exec 2>&1
command -v rg >/dev/null 2>&1 && rg --pcre2-version >/dev/null 2>&1 || { echo "NOT-RUN: every lane (ripgrep with PCRE2 is not installed)"; exit 3; }
UI='**/*.{jsx,tsx,vue,svelte,astro,html,css,scss}'
SKIP=(-g '!**/node_modules/**' -g '!**/{dist,build,out,.next,.nuxt,.output,.svelte-kit,.angular,coverage,storybook-static}/**' -g '!**/{test,tests,__tests__,__mocks__,mocks,e2e,fixtures,__fixtures__,playwright,cypress}/**' -g '!**/*.{test,spec,stories,story,e2e}.*')
PATHS=(); ROOTED=
if [ $# -eq 0 ]; then while IFS= read -r p; do PATHS+=("$p"); done < <(git diff --name-only --diff-filter=AMR HEAD -- '*.jsx' '*.tsx' '*.vue' '*.svelte' '*.astro' '*.html' '*.css' '*.scss')
elif [ $# -eq 1 ] && [ -d "$1" ]; then cd "$1" || exit 2; ROOTED=1; while IFS= read -r p; do PATHS+=("$p"); done < <(rg --files -g "$UI" "${SKIP[@]}" .)
else PATHS=("$@"); for p in "${PATHS[@]}"; do [ -e "$p" ] || { echo "NOT-RUN: no such file: $p"; exit 2; }; done; fi
[ ${#PATHS[@]} -eq 0 ] && { echo 'NOT-RUN: scope empty (name a folder or the screen files)'; exit 2; }
SRC=("${PATHS[@]}"); [ $# -eq 1 ] && [ -n "$ROOTED" ] && while IFS= read -r p; do SRC+=("$p"); done < <(rg --files -g '**/*.{ts,js,mjs}' "${SKIP[@]}" .)
SHELLS=(/dev/null); for p in "${PATHS[@]}"; do case "$p" in *[Ll]ayout*|*[Ss]hell*|*[Hh]eader*|*[Ff]ooter*|*[Ss]idebar*) SHELLS+=("$p") ;; esac; done
rg() { command rg "$@"; local rc=$?; [ $rc -gt 1 ] && echo "NOT-RUN: a search in this section failed (rg exit $rc)" >&2; return $rc; }
say() { printf '\n== %s\n' "$1"; }

NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|\{/\*|<!--|#(?!\{))')
TB='(?:[^>{]|\{(?:[^{}]|\{[^{}]*\})*\})*'
ICON='(?:<(?:[A-Z][\w.]*|svg|i)\b(?!'"$TB"'\baria-label)'"$TB"'/>|<(?:svg|i|mat-icon)\b(?!'"$TB"'\baria-label)'"$TB"'>(?:[^<]|<(?!/?(?:button|svg|i|mat-icon|title)\b)[^>]*>)*</(?:svg|i|mat-icon)>)'
say '§1 click handler on a plain element with no role'
# §1 non-interactive element with a click handler and no role (a stopPropagation-only wrapper is excluded)
rg -n -U --pcre2 '<(?:div|span|li|td|tr|p|img|section|article|label)\b(?='"$TB"'\s(?:onClick|@click|v-on:click|on:click|onclick|\(click\))\s*=)(?!'"$TB"'\srole\s*=)(?!'"$TB"'\s(?:onClick|\(click\))\s*=\s*["{]\s*(?:\(\s*\$?\w*\s*\)\s*=>\s*)?\$?\w+\.stopPropagation\(\)\s*["}])'"$TB"'>' "${PATHS[@]}" | "${NC[@]}"
# §2 icon-only and glyph-only buttons; images with no alt; placeholder-only inputs
say '§2a icon-only button with no name'
rg -n -U --pcre2 '<(button|Button|IconButton)\b(?!'"$TB"'\b(?:aria-label|aria-labelledby|title|label)\]?\s*=)(?!'"$TB"'\{\s*\.\.\.)'"$TB"'>\s*(?:'"$ICON"'\s*)+</\1>' "${PATHS[@]}" | "${NC[@]}"
say '§2b symbol-only button with no name'
rg -n -U --pcre2 '<button\b(?!'"$TB"'\b(?:aria-label|aria-labelledby|title)\]?\s*=)'"$TB"'>\s*(?:[^\w\s<{}]{1,2}|&\w+;)\s*</button>' "${PATHS[@]}" | "${NC[@]}"
say '§2c image with no alt'
rg -n -U --pcre2 '<(?:img|Image|NuxtImg|NuxtPicture)\b(?!'"$TB"'(?:\balt|\{\s*\.\.\.)\]?\s*=?)'"$TB"'/?>' "${PATHS[@]}" | "${NC[@]}"
say '§2d input whose only words are its placeholder'
rg -n -U --pcre2 '<(?:input|textarea)\b(?='"$TB"'\bplaceholder\]?\s*=)(?!'"$TB"'\b(?:id|aria-label|aria-labelledby)\]?\s*=)(?!'"$TB"'\{\s*\.\.\.)(?!'"$TB"'\btype=["\x27](?:hidden|submit|button|reset|checkbox|radio|file)["\x27])'"$TB"'/?>' "${PATHS[@]}" | "${NC[@]}"
say '§3 focus outline removed'
# §3 outline removed outside :focus:not(:focus-visible); Tailwind outline-none with no focus replacement on the line
rg -n -U --pcre2 '(?m)^(?![^{\n]*:not\(:focus-visible\))[^{}\n]*\{[^{}]*\boutline\s*:\s*(?:none|0)\s*(?:!important\s*)?[;}]' "${PATHS[@]}"
rg -n --pcre2 '^(?!.*\b(?:focus-visible|focus|focus-within):(?:ring|outline-(?!none\b)|shadow|border|underline|bg-)).*(?<![.\w-])(?:focus:)?outline-none\b(?!-)' "${PATHS[@]}" | "${NC[@]}"
say '§4a every field: name what labels each one (a list to answer, not hits)'
rg -n -o --no-heading --pcre2 '<(?:input|textarea|select|Input|Textarea|Select|TextField|SearchField)\b' "${PATHS[@]}" | "${NC[@]}"
say '§4b field with no id and no aria name (safe only inside a wrapping label)'
rg -n -U --pcre2 '<(?:input|textarea|select)\b(?!'"$TB"'\s:?\[?(?:id|aria-label|aria-labelledby)\]?\s*=)(?!'"$TB"'\{\s*\.\.\.)(?!'"$TB"'\btype=["\x27](?:hidden|submit|button|reset|image)["\x27])'"$TB"'/?>' "${PATHS[@]}" | "${NC[@]}"
say '§4c label that names no control and wraps none'
rg -n -U --pcre2 '<label\b(?!'"$TB"'\b(?:htmlFor|for)\]?\s*=)(?!'"$TB"'\{\s*\.\.\.)'"$TB"'>\s*(?:[^<{]|\{[^{}]*\})*</label>' "${PATHS[@]}" | "${NC[@]}"
say '§5a error text drawn with no role, live region or id'
rg -n --pcre2 '\{\s*!?!?\s*(?:\w+\.)*\w*(?:[eE]rror|[pP]roblem)\w*\??\s*&&\s*\(?\s*<[a-z][\w-]*\b(?![^>]*\b(?:role=|aria-live=|id=))' "${PATHS[@]}" | "${NC[@]}"
say '§5b field errors with no aria-invalid or aria-describedby in the file'
rg -l0 --pcre2 '(?<![=\w])\{\s*(?:formState\.)?errors(?:\??\.\w+|\[[^\]]+\])+\s*(?:&&|\?\.message\s*\}|\.message\s*\})|v-if="[^"]*errors|@if\s*\([^)]*(?:errors|invalid)|\*ngIf="[^"]*(?:errors|invalid)|\{#if\s+[^}]*errors' "${PATHS[@]}" | xargs -0 -r rg --files-without-match --pcre2 'aria-invalid|aria-describedby|aria-errormessage|mat-error|FormMessage|FormErrorMessage'
say '§5c live region that mounts together with its text'
rg -n -U --pcre2 '(?:&&\s*\(?\s*<[^>]*|v-if=[^>]*|\*ngIf=[^>]*|@if\s*\([^)]*\)\s*\{\s*<[^>]*|\{#if[^}]*\}\s*<[^>]*)(?:aria-live=|role=["\x27](?:status|log)["\x27])' "${PATHS[@]}" | "${NC[@]}"
say '§5d home-made toast with no live region'
rg -l0 --pcre2 '(?:function|const|class)\s+\w*(?:Toast|Toaster|Snackbar|Flash|Notice)\w*\b' "${PATHS[@]}" | xargs -0 -r rg --files-without-match --pcre2 'role=["\x27](?:status|alert|log)|aria-live|from\s+["\x27](?:sonner|react-hot-toast|react-toastify|vue-sonner|vue-toastification|ngx-toastr|svelte-french-toast|@radix-ui/react-toast)'
say '§6 file with a dialog and no focus handling'
rg -n --pcre2 'role=["\x27](?:alert)?dialog["\x27]|aria-modal' "${PATHS[@]}" | "${NC[@]}" | cut -d: -f1 | sort -u | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 '\.focus\(|showModal\(|FocusTrap|focus-trap|useFocusTrap|FocusScope|cdkTrapFocus|\binert\b|@radix-ui/react-(?:dialog|alert-dialog)|@headlessui/|react-aria|vaul|@ark-ui/|reka-ui|bits-ui|@angular/cdk|@angular/material'
say '§7a composite role with no key handler in the file'
rg -n --pcre2 '(?<![\[\w"\x27`-])role=["\x27](?:tablist|menu|menubar|listbox|combobox|grid|treegrid|tree|radiogroup)["\x27]' "${PATHS[@]}" | "${NC[@]}" | cut -d: -f1 | sort -u | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 'onKeyDown|onKeyUp|@keydown|@keyup|\(keydown|\(keyup|on:keydown|onkeydown|addEventListener\(\s*["\x27]key|aria-activedescendant'
say '§7b stateful role with no state attribute'
rg -n -U --pcre2 '<[\w.-]+\b(?='"$TB"'\srole=["\x27](?:tab|combobox|checkbox|switch|radio|menuitemcheckbox|menuitemradio)["\x27])(?!'"$TB"'\b(?:aria-selected|aria-expanded|aria-checked|aria-pressed)\b)(?!'"$TB"'\{\s*\.\.\.)'"$TB"'>' "${PATHS[@]}" | "${NC[@]}"
say '§7c positive tabindex'
rg -n --pcre2 '\btab[iI]ndex\]?\s*=\s*(?:\{\s*|"\s*|\x27\s*)?[+]?0*[1-9]\d*\b' "${PATHS[@]}" | "${NC[@]}"
say '§7d role or aria-hidden that breaks a native control'
rg -n --pcre2 '<a\b(?=[^>]*\bhref=)[^>]*\brole=["\x27]button["\x27]|<(?:button|input|select|textarea|a\b(?=[^>]*\bhref=))[^>]*\brole=["\x27](?:presentation|none)["\x27]|<(?:button|a|input|select|textarea)\b[^>]*\baria-hidden=(?:"true"|\x27true\x27|\{true\})' "${PATHS[@]}" | "${NC[@]}"
say '§8a paste blocked'
rg -n --pcre2 'on[Pp]aste\s*=\s*\{[^}]*preventDefault|@paste\.prevent|\(paste\)\s*=\s*"[^"]*preventDefault|on:paste\|preventDefault|onpaste\s*=\s*["\x27]\s*return\s+false|addEventListener\(\s*["\x27]paste["\x27][^)]*preventDefault' "${PATHS[@]}" | "${NC[@]}"
say '§8b field change that navigates or submits'
rg -n --pcre2 '(?:onChange|@change|\(change\)|onchange|on:change)\s*=\s*[{"\x27][^}"\x27]*(?:navigate\(|router\.push|\.submit\(\)|requestSubmit\(|location\.(?:href|assign))' "${PATHS[@]}" | "${NC[@]}"
say '§8c shown on hover, no Escape'
rg -l0 --pcre2 '(?:onMouseEnter|onPointerEnter|onMouseOver|@mouseenter|@mouseover|\(mouseenter\)|on:mouseenter|onmouseenter)\s*=\s*["{][^"}]*(?:set\w*(?:Open|Show|Shown|Visible|Hover\w*|Tooltip|Popover|Tip)\w*\(\s*(?:true|!0)|\b(?:show|open)\w*\(|(?:open|show|visible|hovered|isOpen)\w*\s*=\s*true)' "${PATHS[@]}" | xargs -0 -r rg --files-without-match --pcre2 'Escape|keydown\.esc|@radix-ui/react-(?:tooltip|hover-card|popover)|@floating-ui/|useDismiss|matTooltip|v-tooltip'
say '§8d video with no captions track'
rg -l0 --pcre2 '<video\b' "${PATHS[@]}" | xargs -0 -r rg --files-without-match --pcre2 '<track\b[^>]*kind=["\x27](?:captions|subtitles)'
say '§8e drag: is there a one-pointer way to do the same? A keyboard sensor is not one (2.5.7)'
rg -n --pcre2 '\bdraggable(?:=["\x27{]|\s*[/>])|\bonDragStart\s*=|@dragstart|\(dragstart\)|\b(?:useDraggable|useSortable|useDrag)\(|<(?:DndContext|Draggable|draggable|VueDraggable)\b|\bnew Sortable\(|\bcdkDrag\b' "${SRC[@]}" | "${NC[@]}"
say '§8f control drawn under 24 px (2.5.8)'
rg -n -U --pcre2 '<(?:button|a|Button|IconButton|Link|input)\b(?='"$TB"'(?<![\w:-])(?:h|w|size)-(?:3|3\.5|4|5|\[(?:1\d|2[0-3])px\])(?![\w.]))'"$TB"'>' "${PATHS[@]}" | "${NC[@]}"
rg -n -U --pcre2 '(?m)^[^{}\n]*(?:btn|button|icon|close|toggle|action|chip|remove|dismiss)[^{}\n]*\{[^{}]*\b(?:width|height|inline-size|block-size)\s*:\s*(?:1\d|2[0-3])px' "${PATHS[@]}"
say '§9a zoom blocked (1.4.4)'
rg -n --pcre2 'user-?[sS]calable["\x27]?\s*[=:]\s*["\x27]?(?:no|0|false)\b|maximum-?[sS]cale["\x27]?\s*[=:]\s*["\x27]?(?:1(?:\.0)?|0?\.\d+)(?![\d.])' "${SRC[@]}"
say '§9b html element with no lang (3.1.1)'
rg -n -U --pcre2 '<html\b(?!'"$TB"'\blang\]?\s*=)(?!'"$TB"'\{\s*\.\.\.)'"$TB"'>' "${PATHS[@]}"
say '§9c sticky or fixed bars: can one cover the focused control? Look for scroll-padding or scroll-margin (2.4.11)'
rg -n --pcre2 '\bposition\s*:\s*(?:sticky|fixed)\b|(?<![\w-])(?:sticky|fixed)(?=[^"\x27`]*\b(?:top|bottom)-)|\bscroll-(?:padding|margin)|(?<![\w-])scroll-[mp][tbxy]?-' "${PATHS[@]}" | "${NC[@]}"
say '§9d client router: after a navigation does focus move, or is the new page announced? (2.4.3, 4.1.3)'
rg -n --pcre2 '\bcreate(?:Browser|Hash|Memory)?Router\(|<(?:BrowserRouter|HashRouter|RouterProvider)\b|\bprovideRouter\(|\.afterEach\(|RouteAnnouncer|\bscrollBehavior\b' "${SRC[@]}" | "${NC[@]}"
say '§10a single-key shortcut: needs a modifier, a setting or focus scope (2.1.4)'
rg -n --pcre2 '\b(?:e|ev|evt|event)\.key\s*===?\s*["\x27][A-Za-z0-9?/]["\x27]|\b(?:useHotkeys|hotkeys|Mousetrap\.bind|onKeyStroke)\(\s*["\x27][A-Za-z0-9?/]["\x27]' "${SRC[@]}"
say '§10b path or multi-finger gesture: is there a one-finger way? (2.5.1)'
rg -n --pcre2 '\bon(?:TouchMove|Swipe\w*|Pinch\w*)\s*=|@use-gesture|\buseGesture\(|\bnew Hammer\(|["\x27]hammerjs["\x27]' "${SRC[@]}"
say '§10c acts on press down, not on release (2.5.2)'
rg -n --pcre2 '(?:onMouseDown|onPointerDown|@mousedown|@pointerdown|\(mousedown\)|\(pointerdown\)|onmousedown|onpointerdown)\s*=\s*["{][^"}]*(?:submit|delete|remove|navigate|router\.push|save|confirm|pay)' "${SRC[@]}"
say '§10d motion of the device (2.5.4)'
rg -n --pcre2 '\bdevice(?:motion|orientation)\b|DeviceMotionEvent|DeviceOrientationEvent|\bAccelerometer\(' "${SRC[@]}"
say '§10e help in shared layouts: same order on each page (3.2.6)'
rg -n -i --pcre2 'href=["\x27{][^"\x27}]*(?:help|support|contact|faq)|\b(?:Intercom|tawk\.to|zendesk|HelpButton|SupportLink|ChatWidget)\b|\$crisp' "${SHELLS[@]}"
exit 0
