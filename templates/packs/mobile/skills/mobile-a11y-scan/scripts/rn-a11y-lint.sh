#!/usr/bin/env bash
# rn-a11y-lint.sh [app-root ...]: the React Native accessibility lint lane, and Android lint where a gradlew exists.
# Pass each app root that mobile-a11y-scan.sh printed as "root". The eslint toolchain is installed once by the user, never by this
# script. Config and output stay in a folder under $TMPDIR; Android lint writes only to the module's build folder. bash 3.2 and later.
# Rule to class: has-valid-accessibility-descriptors §1/§2 · -role, -state, -value §2 · -actions §6 · no-nested-touchables §5 · -live-region §7
[ $# -gt 0 ] || set -- .
T="${REFRACT_RN_A11Y_LINT:-$HOME/.cache/refract/rn-a11y-lint}"; L="$(mktemp -d "${TMPDIR:-/tmp}/mobile-a11y-lint.XXXXXX")" || exit 2
if [ -x "$T/node_modules/.bin/eslint" ]; then ln -s "$T/node_modules" "$L/node_modules"
else echo "NOT-RUN: react-native-a11y lint (toolchain not installed). To enable: mkdir -p \"$T\" && cd \"$T\" && echo '{\"private\":true}' > package.json && npm i --no-audit --no-fund eslint@8 eslint-plugin-react-native-a11y@3.5.1 @typescript-eslint/parser@7 typescript@5"; fi
printf '%s\n' '{ "root": true, "parser": "@typescript-eslint/parser", "parserOptions": { "ecmaVersion": "latest", "sourceType": "module", "ecmaFeatures": { "jsx": true } },' \
  '  "plugins": ["react-native-a11y"], "extends": ["plugin:react-native-a11y/all"],' \
  '  "rules": { "react-native-a11y/has-accessibility-hint": "off", "react-native-a11y/has-valid-accessibility-ignores-invert-colors": "off" },' \
  '  "ignorePatterns": ["**/node_modules/**", "**/__tests__/**", "**/*.test.*", "**/*.stories.*", "android/**", "ios/**"] }' > "$L/rn.json"
for r in "$@"; do
  if [ -e "$L/node_modules" ] && [ -f "$r/package.json" ]; then
    ESLINT_USE_FLAT_CONFIG=false "$L/node_modules/.bin/eslint" --no-eslintrc --resolve-plugins-relative-to "$L" -c "$L/rn.json" --ext .js,.jsx,.ts,.tsx -f unix "$r"; fi
  g="$r"; [ -x "$g/gradlew" ] || g="$r/android"
  if [ "${ANDROID_LINT:-0}" = 1 ] && [ -x "$g/gradlew" ]; then
    (cd "$g" && ./gradlew -q lintRelease) || echo "NOT-RUN or failing: lintRelease in $g"
    echo "Read app/build/reports/lint-results-release.xml in $g; keep ContentDescription, ClickableViewAccessibility, KeyboardInaccessibleWidget, SpUsage, SmallSp"
  elif [ -x "$g/gradlew" ]; then echo "NOT-RUN: Android lint in $g (it runs the project's build: set ANDROID_LINT=1 in a scratch copy)"; fi
done
