#!/usr/bin/env bash
# motion-audit.sh: the search lanes of motion-audit. Read the hits, not this file.
#
# Usage:  motion-audit.sh [root]
# Prints: one "== §N" heading per class, then its hits. A heading with nothing under it was searched and is empty;
#         a lane that could not run prints NOT-RUN or BLOCKED. A hit is a candidate, never a finding.
# Exit:   0 ran · 2 bad root or a blocked lane · 3 ripgrep with PCRE2 absent (nothing was searched)
# Needs:  rg built with PCRE2. Shell: bash 3.2 and later.
export LC_ALL=C
exec 2>&1
command -v rg >/dev/null 2>&1 && rg --pcre2-version >/dev/null 2>&1 || { echo "NOT-RUN: every lane (ripgrep with PCRE2 is not installed)"; exit 3; }
cd "${1:-.}" || { echo "NOT-RUN: no such root: $1"; exit 2; }
rg() { command rg "$@"; local rc=$?; [ $rc -gt 1 ] && echo "NOT-RUN: a search in this section failed (rg exit $rc)" >&2; return $rc; }
say() { printf '\n== %s\n' "$1"; }

ROOTS=( $(rg -l --pcre2 '"(?:react|react-dom|vue|svelte|@angular/core|solid-js|preact|astro|lit|react-native)"\s*:' -g '**/package.json' -g '!**/node_modules/**' . | xargs -n1 dirname | sort -u) ); [ ${#ROOTS[@]} -eq 0 ] && ROOTS=(.)
X=(-g '!**/node_modules/**' -g '!**/{dist,build,out,.next,.nuxt,.output,.svelte-kit,.angular,coverage,storybook-static,generated,__generated__}/**'
   -g '!**/{test,tests,__tests__,__mocks__,mocks,e2e,fixtures,__fixtures__,playwright,cypress,scripts,tools}/**' -g '!**/*.{test,spec,stories,story,e2e,cy,mock}.*' -g '!**/*.{test-data,fixture,fixtures}.*'
   -g '!*.{md,mdx,snap,map,lock,json,yml,yaml,svg}' -g '!**/{locales,locale,i18n,translations,docs,vendor}/**' -g '!/ai/**' -g '!**/*.min.*')
U=(-g '*.{css,scss,sass,less,pcss,js,jsx,ts,tsx,mjs,vue,svelte,astro,html}'); S=(-g '*.{css,scss,sass,less,pcss,vue,svelte,astro}'); J=(-g '*.{js,jsx,ts,tsx,vue,svelte,astro}')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|\{/\*|<!--)')   # drops comment-only lines
LP='width|height|min-width|max-width|min-height|max-height|top|right|bottom|left|inset[\w-]*|margin[\w-]*|padding[\w-]*|font-size|line-height|letter-spacing|border(?:-[\w-]+)?-width|gap|grid-template[\w-]*|flex-basis'
say '§0a lanes and versions'
# 0a lanes and versions; 0b reduced-motion handling (a global CSS reset covers CSS only); 0c the project's motion tokens.
rg -n --no-heading --pcre2 '"(?:motion|framer-motion|@react-spring/\w+|react-spring|gsap|animejs|@formkit/auto-animate|lottie-web|lottie-react|@lottiefiles/[\w-]+|@rive-app/[\w-]+|tw-animate-css|tailwindcss-animate|@angular/animations|react-native-reanimated|moti|swiper|embla-carousel[\w-]*|@splidejs/[\w-]+|keen-slider|react-slick|vue3-carousel|recharts|chart\.js|echarts|@nivo/[\w-]+|victory|apexcharts|highcharts|tailwindcss)"\s*:' -g '**/package.json' -g '!**/node_modules/**' "${ROOTS[@]}"
say '§0b reduced-motion handling (a CSS reset does not stop JavaScript)'
rg -n --pcre2 'prefers-reduced-motion|\buseReducedMotion\w*\b|<MotionConfig\b[^>]*reducedMotion|\breducedMotion\s*[:=]|\bmotion-(?:reduce|safe):|gsap\.matchMedia|isReduceMotionEnabled|reduceMotionChanged|disableAnimations|accessibilityReduceMotion|ReduceMotion\.' "${U[@]}" -g '*.{dart,swift,kt}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
say '§0c motion tokens'
rg -n --pcre2 -e '^\s*--(?:duration|ease|easing|motion|animate|transition)[\w-]*\s*:' "${S[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
say '§1 transition: all'
# 1. transition: all, a bare duration (whose property defaults to all), Tailwind transition-all.
rg -n --pcre2 '(?<![\w-])transition\s*:\s*(?:all\b|[\d.]+m?s\b)|\btransition\s*:\s*["\x27\x60](?:all\b|[\d.]+m?s\b)|(?<![\w-])transition-all\b' "${U[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
say '§2a layout or paint property in a transition, permanent will-change'
# 2. A layout or paint property animated: 2a transitions and permanent will-change; 2b @keyframes that move one; 2c JS libraries.
rg -n --pcre2 '(?<![\w-])transition(?:-property)?\s*:[^;{}]*?(?<![\w-])(?:'"$LP"'|box-shadow|filter|backdrop-filter)\b|(?<![\w-])transition-\[[^\]]*(?:'"$LP"'|box-shadow|filter)|\bwill-change\s*:\s*(?!auto\b)|(?<![\w-])will-change-(?!auto\b)[\w-]+' "${U[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
say '§2b keyframes that move a layout or paint property'
rg -n -U --pcre2 '@keyframes\s+[\w-]+\s*\{(?:\s*(?:from|to|[\d.]+%)(?:\s*,\s*(?:from|to|[\d.]+%))*\s*\{[^{}]*\})*?\s*(?:from|to|[\d.]+%)(?:\s*,\s*(?:from|to|[\d.]+%))*\s*\{[^{}]*?(?<![\w-])(?:'"$LP"'|box-shadow|filter|backdrop-filter)\s*:' "${S[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '@keyframes'
say '§2c JavaScript animation of a layout property'
rg -n --pcre2 '\b(?:animate|initial|exit|whileHover|whileTap|whileInView)\s*=\s*\{\{[^}]*\b(?:width|height|top|left|right|bottom|margin\w*|padding\w*|fontSize|filter|boxShadow)\s*:|\bgsap\.(?:to|from|fromTo)\([^)]*\b(?:width|height|top|left|margin\w*|padding\w*|fontSize|filter)\s*:|\.animate\(\s*\[?\s*\{[^}]*\b(?:width|height|top|left|margin\w*|padding\w*)\s*:' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
say '§3 files with JavaScript or scroll motion and no reduced-motion branch'
# 3. Files that drive motion from JS or scroll and read no reduced-motion signal (a CSS reset does not reach these).
#    Chart libraries animate in JS by default (Recharts on mount and on every data change); an explicit animation switch
#    in the file (`isAnimationActive`, `animation: false`, `animate={false}`) is read as handled.
rg -l0 --pcre2 'from\s+["\x27](?:motion/react|framer-motion|motion|gsap[\w/]*|@react-spring/\w+|react-spring|animejs|lottie-react|lottie-web|@lottiefiles/[\w-]+|@rive-app/[\w-]+|recharts|chart\.js[\w/]*|react-chartjs-2|echarts[\w/-]*|@nivo/[\w-]+|victory[\w-]*|(?:react-)?apexcharts|highcharts[\w/-]*)["\x27]|\.animate\(\s*[\[{]|\bScrollTrigger\b|\buseScroll\b|animation-timeline\s*:|\bscroll-timeline' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 'prefers-reduced-motion|useReducedMotion|reducedMotion|motion-reduce:|motion-safe:|gsap\.matchMedia|\bisAnimationActive\b|\banimation\s*:\s*false\b|\banimate=\{false\}|\banimations\s*:\s*\{\s*enabled\s*:\s*false'
say '§4 literal duration, delay or easing'
# 4. A literal duration, delay or easing outside a token definition; then the spread of Tailwind durations in use.
rg -n --pcre2 '(?<![\w-])(?:transition|animation)(?:-duration|-delay)?\s*:(?![^;{}]*var\(--)[^;{}]*?(?<![\w.-])(?!0?\.0\d*m?s\b)(?!0m?s\b)\d*\.?\d+m?s\b|cubic-bezier\(|(?<![\w-])(?:duration|delay|ease)-\[[^\]]+\]' "${U[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | rg -v --pcre2 '^[^:]+:\d+:.*--[\w-]+\s*:\s*(?:[\d.]+m?s|cubic-bezier)'
say '§4b spread of Tailwind durations in use'
rg -o --no-filename --pcre2 '(?<![\w-])duration-(?:\d+|\[[^\]]+\])' -g '*.{jsx,tsx,js,ts,vue,svelte,astro,html}' "${X[@]}" "${ROOTS[@]}" | sort | uniq -c | sort -rn
say '§5 content that moves on its own'
# 5. Content that moves on its own: autoplay carousels and video, marquee, infinite CSS animation, endless JS repeats;
#    5b a hand-rolled carousel (`setInterval` stepping an index modulo the count) or an AUTOPLAY/AUTO_ADVANCE constant.
rg -n --pcre2 '\bauto[pP]lay\b\s*(?:[:=]\s*(?:\{|true|\d|["\x27])|(?=[\s>/]))|\bAutoplay\(|\bAutoScroll\(|<marquee\b|\banimation(?:-iteration-count)?\s*:[^;{}]*\binfinite\b|\brepeat\s*:\s*(?:Infinity|-1)\b|\banimate-(?:marquee|scroll|ticker)\b' "${U[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
say '§5b hand-rolled carousel or auto-advance constant'
rg -n -U --pcre2 'setInterval\(\s*(?:\([^)]*\)\s*=>|function\s*\([^)]*\))\s*\{?\s*\w*\(\s*\(?\s*(\w+)\s*\)?\s*=>\s*\(?\s*\1\s*[+-]\s*1\s*\)?\s*%|\b[A-Z_]*AUTO_?(?:PLAY|ADVANCE|ROTATE|SLIDE)[A-Z_]*\b' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
say '§6 over the frequent-action ceiling'
# 6. Over the frequent-action ceiling: CSS > 400 ms, Tailwind duration-500 and up, JS durations 0.41–9 s or 401–2999 ms
#    (toast display times of 3 s and more are not animation; read the call).
rg -n --pcre2 '(?<![\w-])(?:transition|animation)(?:-duration)?\s*:[^;{}]*?(?<![\w.-])(?:(?:[5-9]\d\d|4\d[1-9]|4[1-9]\d|\d{4,})ms|(?:0?\.(?:4[1-9]|4\d[1-9]|[5-9]\d*)|[1-9]\d*(?:\.\d+)?)s)\b|(?<![\w-])duration-(?:500|700|1000|\[(?:(?:[5-9]\d\d|4[1-9]\d|\d{4,})ms|[\d.]+s)\])\b|\bduration\s*:\s*(?:0?\.(?:4[1-9]|[5-9])\d*|[1-9](?:\.\d+)?|(?:4[1-9]\d|[5-9]\d\d|[12]\d{3}))\b' "${U[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
say '§7 endless animation'
# 7. Infinite animation (read: does it stop when its content loads or its view hides?).
rg -n --pcre2 '(?<![\w-])animate-(?:spin|ping|pulse|bounce)\b|\bloop\s*(?:=\s*\{?\s*true|:\s*true)\b|\brepeat\s*:\s*Infinity\b' -g '*.{jsx,tsx,js,ts,vue,svelte,astro,html}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
exit 0
