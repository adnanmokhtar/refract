#!/usr/bin/env bash
# native-bridge-audit.sh [root]: New Architecture interop, sync calls, threads, lifecycle and Flutter channels
# Every row is a candidate, never a finding. The number that opens a group is the class (§) in SKILL.md.
# An rg error on stderr means that search did not run: count it NOT-RUN, never zero hits. Reads only. bash 3.2 and later.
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
X=(-g '!**/{node_modules,Pods,build,.gradle,.dart_tool,.expo,DerivedData,dist,vendor,.cxx}/**' -g '!**/src/{test,androidTest,debug}/**'
   -g '!**/{test,tests,__tests__,__mocks__,mocks,fixtures,__fixtures__,testdata,e2e,integration_test,.maestro,docs,ai,tool}/**'
   -g '!**/*{Tests,UITests}/**' -g '!**/*.{test,spec,stories}.*' -g '!**/*_test.dart' -g '!**/*.{g,freezed,mocks}.dart' -g '!**/*.{md,mdx,lock,snap,map}')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(//|/\*|\*(\s|/|$)|#(?!\{)|<!--)')
JS=(-g '*.{js,jsx,ts,tsx}'); KT=(-g '*.{kt,java}'); DA=(-g '*.dart'); SW=(-g '*.swift'); NT=(-g '*.{kt,java,swift,m,mm}')

# 0. Versions and architecture flags: react-native / expo / webview / pigeon; flags that pretend the legacy architecture is on.
echo '# 0 Versions and architecture flags: react-native / expo / webview / pigeon; flags that pretend the legacy archite'
rg -n --pcre2 '"(?:react-native|expo|expo-modules-core|react-native-webview)"\s*:|"codegenConfig"\s*:' -g 'package.json' "${X[@]}" "${ROOTS[@]}"
rg -n --pcre2 '^\s+(?:flutter|pigeon):\s*["^>=]*\d|^\s+flutter:\s*["^>=]' -g 'pubspec.yaml' "${ROOTS[@]}"
rg -n --pcre2 '^\s*newArchEnabled\s*=\s*false\b|RCT_NEW_ARCH_ENABLED\W+0\b|"newArchEnabled"\s*:\s*false|\buseTurboModules\b|\bRCT(?:Enable|)TurboModule(?:Enabled)?\(' -g 'gradle.properties' -g 'Podfile' -g 'app.json' -g '*.{kt,java,m,mm,swift}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"

# 1. Legacy bridge surface. 1a JS reaching modules through NativeModules (untyped, resolved at run time); 1b native modules with
echo '# 1 Legacy bridge surface. 1a JS reaching modules through NativeModules (untyped, resolved at run time); 1b native'
#    no codegen spec; 1c legacy view interop.
rg -n --pcre2 '\bNativeModules\.\w+|\{[\w\s,]+\}\s*=\s*NativeModules\b' "${JS[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -l --pcre2 '\bextends\s+(?:ReactContextBaseJavaModule|BaseJavaModule)\b|:\s*(?:ReactContextBaseJavaModule|BaseJavaModule)\(|\bRCT_EXPORT_MODULE\(|\bRCTBridgeModule\b' "${NT[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q --pcre2 '\bNative\w+Spec\b|\bTurboModule\b|getTurboModule\b' "$f" || echo "1b $f: native module with no codegen spec"; done
rg -n --pcre2 '\brequireNativeComponent\(|\bUIManager\.dispatchViewManagerCommand\(|\bcodegenNativeComponent\b' "${JS[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | rg -v 'codegenNativeComponent'

# 2. Contract set-difference — what one side calls minus what the other side answers, per root, module or channel, and
echo '# 2 Contract set-difference — what one side calls minus what the other side answers, per root, module or channel, '
#    platform. A platform folder that is absent (Expo CNG, single-platform) is said once, never compared.
#    2a RN: methods called on a NativeModules module minus @ReactMethod / RCT_EXPORT_METHOD / RCT_REMAP_METHOD / @objc names.
for r in "${ROOTS[@]}"; do [ -f "$r/package.json" ] || continue
 for m in $(rg -o --no-filename --pcre2 '\bNativeModules\.\K\w+|\{\s*\K[\w\s,]+(?=\}\s*=\s*NativeModules\b)' "${JS[@]}" "${X[@]}" "$r" | tr ',' '\n' | tr -d ' ' | sort -u); do
  called=$(rg -o --no-filename --pcre2 "\\b(?:NativeModules\\.)?$m\\??\\.\\K\\w+(?=\\()" "${JS[@]}" "${X[@]}" "$r" | sort -u)
  for plat in android ios; do
    [ -d "$r/$plat" ] || { echo "2a $m: no $r/$plat folder (CNG or single-platform) — read the dependency or config plugin"; continue; }
    [ "$plat" = android ] && G=(-g '*.{kt,java}') || G=(-g '*.{m,mm,swift}')
    files=$(rg -l --pcre2 "getName\\(\\)\\s*(?::\\s*String\\s*)?(?:=|\\{\\s*return)\\s*\"$m\"|RCT_EXPORT_MODULE\\(\\s*$m?\\s*\\)|@objc\\(\\s*$m\\s*\\)|RCT_EXTERN_MODULE\\(\\s*$m\\b" "${G[@]}" "${X[@]}" "$r/$plat")
    [ -n "$files" ] || { echo "2a $m: called from $r, no $plat implementation in the repo (a dependency, or undefined at run time)"; continue; }
    have=$(printf '%s\n' "$files" | while IFS= read -r f; do rg -A2 --no-filename '@ReactMethod' "$f" | rg -o --pcre2 '\b(?:fun|void|[A-Z]\w*|boolean|double|int)\s+\K\w+(?=\s*\()'
      rg -o --no-filename --pcre2 'RCT_EXPORT_METHOD\(\s*\K\w+|RCT_REMAP_METHOD\(\s*\w*\s*,\s*\K\w+|RCT_EXTERN_METHOD\(\s*\K\w+|@objc\s+(?:func\s+)?\K\w+(?=[(:])' "$f"; done | sort -u)
    comm -23 <(printf '%s\n' "$called") <(printf '%s\n' "$have") | sed "s#^#2a $m.#; s#\$# called in JS, not exported on $plat#"; done; done; done
#    2b Flutter: MethodChannel methods invoked from Dart minus the methods the native handler for that channel name answers.
for r in "${ROOTS[@]}"; do [ -f "$r/pubspec.yaml" ] || continue
 rg -o --no-filename --pcre2 '\b\w+\s*=\s*(?:const\s+)?MethodChannel\(\s*["\x27]\K[^"\x27]+' "${DA[@]}" "${X[@]}" "$r" | sort -u | while IFS= read -r ch; do
  called=$(rg -l -F "'$ch'" "${DA[@]}" "${X[@]}" "$r" | while IFS= read -r f; do v=$(rg -o --no-filename --pcre2 "\\b\\w+(?=\\s*=\\s*(?:const\\s+)?MethodChannel\\(\\s*[\"']${ch}[\"'])" "$f" | head -1)
    [ -n "$v" ] && rg -o --no-filename --pcre2 "\\b$v\\.invoke(?:List|Map)?Method(?:<[^>]*>)?\\(\\s*[\"']\\K\\w+" "$f"; done | sort -u)
  for plat in android ios; do [ -d "$r/$plat" ] || continue
    [ "$plat" = android ] && G=(-g '*.{kt,java}') || G=(-g '*.{swift,m,mm}')
    files=$(rg -l -F "\"$ch\"" "${G[@]}" "${X[@]}" "$r/$plat")
    [ -n "$files" ] || { echo "2b $ch: no $plat handler in $r/$plat (a plugin, or MissingPluginException at run time)"; continue; }
    have=$(printf '%s\n' "$files" | while IFS= read -r f; do rg -o --no-filename --pcre2 '(?:\bcase\s+|call\.method\s*==\s*|^\s*)"\K\w+(?="\s*(?::|->|\{|\)|$))' "$f"; done | sort -u)
    comm -23 <(printf '%s\n' "$called") <(printf '%s\n' "$have") | sed "s#^#2b $ch.#; s#\$# invoked from Dart, not handled on $plat#"; done; done; done

# 3. Errors that never reach the caller. 3a a catch in a promise-taking RN method with no reject (the JS await never settles);
echo '# 3 Errors that never reach the caller. 3a a catch in a promise-taking RN method with no reject (the JS await neve'
#    3b a Flutter handler that can fall through without notImplemented (the Dart future never completes).
rg -l --pcre2 '@ReactMethod|RCTPromiseRejectBlock' "${NT[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -H -n -U --pcre2 '\bcatch\s*(?:\([^)]*\))?\s*\{(?=(?:(?!\breject\b|\bthrow\b)[^{}]|\{[^{}]*\})*\})' "$f"; done
rg -l --pcre2 '\bsetMethodCallHandler\b' "${NT[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do h=$(rg -c 'setMethodCallHandler' "$f"); n=$(rg -c --pcre2 'FlutterMethodNotImplemented|\bnotImplemented\(\)' "$f"); [ "$h" -gt "${n:-0}" ] && echo "3b $f: $h handler(s), ${n:-0} notImplemented"; done

# 4. Threading. 4a synchronous native methods (block the JS thread for their whole duration: read the body); 4b modules pinned to
echo '# 4 Threading. 4a synchronous native methods (block the JS thread for their whole duration: read the body); 4b mod'
#    the main queue; 4c Flutter handlers doing I/O on the platform main thread with no task queue; 4d Android UI from a module.
rg -n --pcre2 'isBlockingSynchronousMethod\s*=\s*true|\bRCT_EXPORT_BLOCKING_SYNCHRONOUS_METHOD\b|requiresMainQueueSetup[^\n]*\b(?:YES|true)\b|methodQueue[^\n]*(?:dispatch_get_main_queue|DispatchQueue\.main)' "${NT[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -l --pcre2 '\bextends\s+TurboModule\b' -g 'Native*.{ts,js}' "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -H -n --pcre2 '^\s+\w+\([^)]*\)\s*:\s*(?!Promise\b|void\b)\w' "$f"; done
rg -l --pcre2 '\bsetMethodCallHandler\b' "${NT[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q --pcre2 'makeBackgroundTaskQueue|taskQueue' "$f" || rg -H -n --pcre2 '\bData\(contentsOf|\bFileManager\b|\breadText\(|\breadBytes\(|\bFile\(|\bSQLite|\bJSONDecoder\(\)\.decode|\bBitmapFactory\.' "$f"; done
rg -l --pcre2 '\bReactContextBaseJavaModule\b' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q --pcre2 'runOnUiThread|UiThreadUtil|Dispatchers\.Main|Handler\(Looper\.getMainLooper' "$f" || rg -H -n --pcre2 '\.(?:setText|addView|removeView|setVisibility)\(|\bToast\.makeText\(|\.show\(\)' "$f"; done

# 5. Lifecycle. 5a Android modules that acquire listeners, sensors or threads with no invalidate(); 5b iOS emitters with no
echo '# 5 Lifecycle. 5a Android modules that acquire listeners, sensors or threads with no invalidate(); 5b iOS emitters'
#    stopObserving / invalidate; 5c Flutter stream handlers whose onCancel releases nothing onListen acquired.
rg -l --pcre2 '\bReactContextBaseJavaModule\b|\bTurboModule\b' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q --pcre2 '\b(?:registerListener|addListener|registerReceiver|requestLocationUpdates|Executors\.new\w+|HandlerThread\(|scheduleAtFixedRate)\b' "$f" && ! rg -q --pcre2 '\boverride\s+fun\s+invalidate\(|\bpublic\s+void\s+invalidate\(' "$f" && echo "5a $f: acquires, no invalidate()"; done
rg -l --pcre2 '\bRCTEventEmitter\b' -g '*.{m,mm,swift}' "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q --pcre2 'stopObserving|invalidate' "$f" || echo "5b $f: emitter with no stopObserving / invalidate"; done
rg -H -n -U --pcre2 'func\s+onCancel\([^)]*\)\s*->\s*FlutterError\?\s*\{(?=\s*return\s+nil\s*\})|override\s+fun\s+onCancel\([^)]*\)\s*\{(?=\s*\})' "${NT[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS=: read -r f l r; do rg -q --pcre2 'addObserver|\.listen\(|register\w*\(|addListener' "$f" && echo "$f:$l:$r"; done

# 6. Runtime APIs removed or deprecated at the boundary (gate on grep 0): InteractionManager (no deferral 0.80, removed 0.87);
echo '# 6 Runtime APIs removed or deprecated at the boundary (gate on grep 0): InteractionManager (no deferral 0.80, rem'
#    deep imports into react-native/Libraries (inaccessible under the 0.87 Strict API); UI blocks; legacy teardown hook.
rg -n --pcre2 '\bInteractionManager\.\w+|from\s+["\x27]react-native/Libraries/|require\(\s*["\x27]react-native/Libraries/|\b(?:add|prepend)UIBlock\(|\bonCatalystInstanceDestroy\b|\bNativeMethodsMixin\b|\bAppState\.removeEventListener\(' "${JS[@]}" "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"

# 7. WebView bridges: routed to the security pack's mobile-security-scan when installed.
echo '# 7 WebView bridges: routed to the security packs mobile-security-scan when installed.'
rg -n --pcre2 '\baddJavascriptInterface\(|<WebView\b[^>]*\bonMessage=|\bWKScriptMessageHandler\b|\bJavaScriptChannel\(|\baddJavaScriptHandler\(|\bjavascriptChannels\s*:' "${JS[@]}" "${NT[@]}" "${DA[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
:
