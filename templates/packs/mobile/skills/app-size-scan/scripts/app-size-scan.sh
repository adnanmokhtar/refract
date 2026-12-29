#!/usr/bin/env bash
# app-size-scan.sh [root]: size settings, assets, dependencies and heavy imports in every mobile root
# Every row is a candidate, never a finding. The number that opens a group is the class (§) in SKILL.md.
# An rg error on stderr means that search did not run: count it NOT-RUN, never zero hits. Reads only. bash 3.2 and later.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
cd "${1:-.}" 2>/dev/null || { echo "NOT-RUN: no such folder: $1" >&2; exit 2; }
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: ripgrep (rg) is not installed. Nothing was searched: read the files with the questions in SKILL.md."; exit 2; }

# Mobile roots (same computation as the other mobile detectors).
ROOTS=()
while IFS= read -r d; do ROOTS+=("$d"); done < <(
  { rg -l --pcre2 '"(?:react-native|expo)"\s*:' -g 'package.json' -g '!**/node_modules/**' .
    rg -l --pcre2 '^\s+sdk:\s*flutter\b' -g 'pubspec.yaml' -g '!**/.dart_tool/**' .
    rg --files -g '**/src/main/AndroidManifest.xml' -g '!**/{build,node_modules,.gradle}/**' . | sed 's#/src/main/AndroidManifest\.xml$#/x#'
    rg --files -g '**/*.xcodeproj/project.pbxproj' -g '!**/{Pods,node_modules,DerivedData}/**' . | sed 's#/[^/]*\.xcodeproj/project\.pbxproj$#/x#'
  } | while IFS= read -r f; do dirname "$f"; done | sort -u | awk 'p != "" && index($0, p "/") == 1 { next } { print; p = $0 }')
[ ${#ROOTS[@]} -gt 0 ] || { echo 'no mobile project marker: every class N/A (no mobile surface)'; exit 0; }
printf 'root %s\n' "${ROOTS[@]}"
# Gradle modules can sit beside an Android root (a library module with no manifest): search the parent of an `…/app` root
# too, only when that parent is the Gradle build root (it holds settings.gradle*) — an Expo root named `app` never adds `.`.
GROOTS=(); while IFS= read -r d; do GROOTS+=("$d"); done < <(for r in "${ROOTS[@]}"; do echo "$r"; p=$(dirname "$r")
  [ "${r##*/}" = app ] && { [ -f "$p/settings.gradle" ] || [ -f "$p/settings.gradle.kts" ]; } && echo "$p"; done | sort -u | awk 'p != "" && index($0, p "/") == 1 { next } { print; p = $0 }')
X=(-g '!**/{node_modules,Pods,build,.gradle,.dart_tool,.expo,DerivedData,dist,vendor,.cxx}/**' -g '!**/src/{test,androidTest,debug}/**'
   -g '!**/{test,tests,__tests__,__mocks__,mocks,fixtures,__fixtures__,testdata,e2e,integration_test,.maestro,docs,ai}/**'
   -g '!**/*{Tests,UITests}/**' -g '!**/*.{test,spec,stories}.*' -g '!**/*_test.dart' -g '!**/*.{g,freezed,mocks}.dart' -g '!**/*.{md,mdx,lock,snap,map}')
JS=(-g '*.{js,jsx,ts,tsx}'); DA=(-g '*.dart'); IMG=(-g '*.{png,jpg,jpeg,gif,webp,bmp,tif,tiff,heic}')

# 0. Versions: AGP (9.3 changes the shrink DSL), Expo build properties, RN, Flutter; the release command CI really runs.
echo '# 0 Versions: AGP (9.3 changes the shrink DSL), Expo build properties, RN, Flutter; the release command CI really '
rg -n --pcre2 'com\.android\.tools\.build:gradle:[\d.]+|id\("com\.android\.application"\)\s*version\s*"[\d.]+"|^\s*agp\s*=\s*"[\d.]+"' -g '*.{gradle,kts,toml}' "${X[@]}" "${GROOTS[@]}"
rg -n --pcre2 '"(?:react-native|expo|expo-build-properties)"\s*:' -g 'package.json' "${X[@]}" "${ROOTS[@]}"; rg -n --pcre2 '^\s+flutter:\s*["^>=]' -g 'pubspec.yaml' "${X[@]}" "${ROOTS[@]}"
rg -n --pcre2 '\b(?:assemble|bundle)Release\b|\bflutter\s+build\s+(?:apk|appbundle|ipa|ios)\b|\beas\s+build\b|\bgradle\(\s*task:' -g '*.{sh,yml,yaml}' -g 'Fastfile' -g 'eas.json' -g 'package.json' "${X[@]}" .

# 1. Release code shrinking off in an APPLICATION module (a library module is exempt: the app shrinks with consumer rules;
echo '# 1 Release code shrinking off in an APPLICATION module (a library module is exempt: the app shrinks with consumer'
#    a root build file that declares the plugin `apply false` is not a module): no minify / optimization in release,
#    minify bound to a variable that is false, the dropped proguard-android.txt.
rg -l --pcre2 '^(?!.*\bapply\s+false\b).*com\.android\.application' -g 'build.gradle*' "${X[@]}" "${GROOTS[@]}" | sort -u | while IFS= read -r f; do
  rg -q --pcre2 'dev\.flutter\.flutter-gradle-plugin' "$f" && continue
  v=$(rg -o --no-filename --pcre2 '\bminifyEnabled\s+\K[a-z]\w*' "$f" | head -1)
  if [ -n "$v" ] && [ "$v" != true ]; then rg -q --pcre2 "\\b$v\\s*=\\s*true\\b" "$f" || rg -H -n --pcre2 "\\bminifyEnabled\\s+$v\\b|\\b$v\\s*=\\s*false\\b" "$f"
  elif ! rg -q --pcre2 'isMinifyEnabled\s*=\s*true|minifyEnabled\s*(?:=\s*)?true|optimization\s*\{[^}]*\benable\s*=\s*true' -U "$f"; then echo "1 $f: application module with no release shrinking"; fi; done
rg -n --pcre2 'proguard-android\.txt' -g 'build.gradle*' "${X[@]}" "${GROOTS[@]}"
rg -n --pcre2 '"enable(?:Proguard|Minify|ShrinkResources)InReleaseBuilds"\s*:\s*false' -g 'app.json' -g 'app.config.*' "${X[@]}" "${ROOTS[@]}"

# 2. Native code and ABIs: emulator ABIs shipped in release, universal APKs, the .so inventory with sizes (16 KB page
echo '# 2 Native code and ABIs: emulator ABIs shipped in release, universal APKs, the .so inventory with sizes (16 KB pa'
#    alignment is store-compliance-scan § 7's).
rg -n --pcre2 '\babiFilters\b[^\n]*\bx86|\buniversalApk\s*(?:=\s*)?true\b|\buseLegacyPackaging\s*(?:=\s*)?true\b' -g 'build.gradle*' "${X[@]}" "${GROOTS[@]}"
rg --files -g '*.so' "${X[@]}" "${GROOTS[@]}" | sort -u | while IFS= read -r f; do printf '2 %s %s KB\n' "$f" "$(( $(wc -c < "$f") / 1024 ))"; done

# 3. Assets. 3a every bundled raster of 256 KB or more (the budget is the project's: read it); 3b assets no file names;
echo '# 3 Assets. 3a every bundled raster of 256 KB or more (the budget is the projects: read it); 3b assets no file na'
#    3c iOS images outside an asset catalog (never sliced by app thinning).
rg --files "${IMG[@]}" -g '!**/{node_modules,build,.gradle,Pods,DerivedData,.dart_tool,ios/Runner/Assets.xcassets/AppIcon.appiconset,res/mipmap-*}/**' -g '!**/{test,tests,__tests__,fixtures,docs,ai}/**' "${ROOTS[@]}" | while IFS= read -r f; do s=$(( $(wc -c < "$f") / 1024 )); [ "$s" -ge 256 ] && echo "3a $f ${s} KB"; done
rg --files "${IMG[@]}" "${X[@]}" "${ROOTS[@]}" | rg '/assets/' | while IFS= read -r f; do b=$(basename "$f"); n=${b%.*}; n=${n%@[23]x}
  rg -q -F "$n" -g '*.{js,jsx,ts,tsx,dart,kt,java,swift,json,yaml,xml,plist}' "${X[@]}" "${ROOTS[@]}" || echo "3b $f: referenced nowhere"; done
for r in "${ROOTS[@]}"; do [ -n "$(rg --files -g '*.pbxproj' "$r" | head -1)" ] || continue
  rg --files "${IMG[@]}" -g '!**/*.xcassets/**' "${X[@]}" "$r" | rg -v --pcre2 '/(?:android|assets|lib|src|web|macos|windows|linux)/' | sed 's#^#3c #'; done

# 4. JS / Dart bundle composition: heavy whole-library dependencies and whole-library imports (measure with the analyzer).
echo '# 4 JS / Dart bundle composition: heavy whole-library dependencies and whole-library imports (measure with the ana'
rg -n --pcre2 '"(?:moment|moment-timezone|lodash|aws-sdk|firebase|@fortawesome/fontawesome-free|crypto-js|core-js|rxjs|date-fns-tz|libphonenumber-js|react-native-vector-icons)"\s*:' -g 'package.json' "${X[@]}" "${ROOTS[@]}"
rg -n --pcre2 '^import\s+(?:\w+|\*\s+as\s+\w+)\s+from\s+["\x27](?:lodash|moment|aws-sdk|firebase|rxjs|ramda)["\x27]|require\(\s*["\x27](?:lodash|moment|aws-sdk)["\x27]\s*\)' "${JS[@]}" "${X[@]}" "${ROOTS[@]}"

# 5. Engine and debug payload in release: Hermes opted out; Flutter release builds without --split-debug-info; iOS Release
echo '# 5 Engine and debug payload in release: Hermes opted out; Flutter release builds without --split-debug-info; iOS '
#    settings that keep symbols or dead code; the stale bitcode flag.
rg -n --pcre2 '^\s*hermesEnabled\s*=\s*false\b|:hermes_enabled\s*=>\s*false|"jsEngine"\s*:\s*"jsc"' -g 'gradle.properties' -g 'Podfile' -g 'app.json' "${X[@]}" "${ROOTS[@]}"
rg -n -U --pcre2 '\bflutter\s+build\s+(?:apk|appbundle|ipa|ios)\b(?!(?:[^\n]*\\\n)*[^\n]*--split-debug-info)' -g '*.{sh,yml,yaml}' -g 'Fastfile' -g 'Makefile' "${X[@]}" . | rg -v --pcre2 '^[^:]+:\d+:\s*#'
rg -n --pcre2 '\bENABLE_BITCODE\s*=\s*YES\b|\bDEAD_CODE_STRIPPING\s*=\s*NO\b|\bSTRIP_INSTALLED_PRODUCT\s*=\s*NO\b|\bASSETCATALOG_COMPILER_OPTIMIZATION\s*=\s*""' -g '*.{pbxproj,xcconfig}' "${X[@]}" "${ROOTS[@]}"

# 6. Dependencies nothing imports (JS: package.json minus import / require specifiers; Dart: pubspec minus package: imports).
echo '# 6 Dependencies nothing imports (JS: package.json minus import / require specifiers; Dart: pubspec minus package:'
#    Native-only and config-plugin packages are read, not reported: autolinking and app.json plugins use them with no import.
for r in "${ROOTS[@]}"; do
  if [ -f "$r/package.json" ]; then used=$(rg -o --no-filename --pcre2 '(?:from\s+|require\(\s*|import\(\s*)["\x27]\K(?:@[\w.-]+/)?[\w.-]+' "${JS[@]}" "${X[@]}" "$r" | sort -u)
    if [ -z "$used" ] && [ -n "$(rg --files "${JS[@]}" "$r" | head -1)" ]; then echo "6 $r: every source file is under an excluded path — not compared"; else
    plug=$(rg -o --no-filename --pcre2 '"plugins"\s*:\s*\[[\s\S]*?\]' -U -g 'app.json' "$r" | rg -o --pcre2 '"\K(?:@[\w.-]+/)?[\w.-]+(?=")' | sort -u)
    python3 -c 'import json,sys; print("\n".join(sorted(json.load(open(sys.argv[1])).get("dependencies",{}))))' "$r/package.json" | while IFS= read -r d; do
      printf '%s\n' "$used" | rg -q -x -F "$d" && continue; printf '%s\n' "$plug" | rg -q -x -F "$d" && continue
      case "$d" in react|react-native|expo|react-dom|react-native-web|react-native-screens|expo-updates|expo-dev-client|expo-build-properties|expo-system-ui|@types/*|*babel*|*eslint*) continue ;; esac; echo "6 $r: $d imported nowhere (read: autolinked native module, peer, or config plugin?)"; done; fi; fi
  if [ -f "$r/pubspec.yaml" ]; then used=$(rg -o --no-filename --pcre2 "^(?:import|export)\\s+['\"]package:\\K\\w+" "${DA[@]}" "$r" | sort -u)
    sed -n '/^dependencies:/,/^[a-z_]*:/p' "$r/pubspec.yaml" | rg -o --pcre2 '^\s{2}\K\w+(?=:)' | while IFS= read -r d; do
      [ "$d" = flutter ] && continue; printf '%s\n' "$used" | rg -q -x -F "$d" || echo "6 $r: $d imported nowhere (read: plugin registered natively?)"; done; fi; done

# 7. Distribution format: an APK uploaded to Play (every ABI and density downloaded) where an App Bundle is the format.
echo '# 7 Distribution format: an APK uploaded to Play (every ABI and density downloaded) where an App Bundle is the for'
rg -n --pcre2 'upload_to_play_store\([^)]*\bapk:|supply\([^)]*\bapk:|\bgradle\(\s*task:\s*["\x27]assemble(?:Release)?["\x27]' -g 'Fastfile' -g '*.{yml,yaml,sh}' "${X[@]}" .
:
