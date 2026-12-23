#!/usr/bin/env bash
# platform-conventions-audit.sh [root]: back handling, insets, keyboard, navigation and platform divergence
# Every row is a candidate, never a finding. The number that opens a group is the class (§) in SKILL.md.
# An rg error on stderr means that search did not run: count it NOT-RUN, never zero hits. Reads only. bash 3.2 and later.
cd "${1:-.}" 2>/dev/null || { echo "NOT-RUN: no such folder: $1" >&2; exit 2; }
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: ripgrep (rg) is not installed. Nothing was searched: read the files with the questions in SKILL.md."; exit 2; }

# Mobile roots: RN/Expo package.json dirs, Flutter pubspec dirs, Android modules, Xcode project dirs; nested roots folded.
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
   -g '!**/{test,tests,__tests__,__mocks__,mocks,fixtures,__fixtures__,testdata,e2e,integration_test,.maestro,docs,ai,storybook,.storybook,tool}/**'
   -g '!**/*{Tests,UITests}/**' -g '!**/*.{test,spec,stories}.*' -g '!**/*_test.dart' -g '!**/*.{g,freezed,mocks}.dart' -g '!**/*.{md,mdx,lock,snap,map}')
NC=(rg -v --pcre2 '^(?:\[[^]]*\]\s)?[^:]+:\d+:\s*(//|/\*|\*(\s|/|$)|#(?!\{)|<!--)')
JS=(-g '*.{js,jsx,ts,tsx}'); KT=(-g '*.{kt,java}'); DA=(-g '*.dart'); SW=(-g '*.swift'); RES=(-g '**/res/values*/*.xml')
TB='(?:[^>{]|\{(?:[^{}]|\{[^{}]*\})*\})*'
# tsdk FILE — the targetSdk that governs FILE: nearest build.gradle(.kts) or Expo app.json above it carrying a number;
# a Flutter root without one prints `flutter` (3.27+ targets 35 by default); nothing found prints `?`.
tsdk() { d=$(dirname "$1"); while :; do
  for g in "$d"/build.gradle "$d"/build.gradle.kts "$d"/app.json "$d"/android/build.gradle "$d"/android/build.gradle.kts "$d"/android/app/build.gradle "$d"/android/app/build.gradle.kts; do
    [ -f "$g" ] || continue; n=$(rg -o --no-filename --pcre2 '\btargetSdk(?:Version)?\b\W{0,6}\K\d{2}\b' "$g" | sort -n | tail -1); [ -n "$n" ] && { echo "$n"; return; }; done
  [ -f "$d/pubspec.yaml" ] && { echo flutter; return; }
  case "$d" in .|/|'') echo '?'; return ;; esac; d=$(dirname "$d"); done; }
# gate N — keep an `rg -H -n` hit when its targetSdk is >= N (or unknown), tagged with the target it read.
gate() { while IFS=: read -r f l r; do t=$(tsdk "$f"); case "$t" in *[!0-9]*) echo "[target $t] $f:$l:$r" ;; *) [ "$t" -ge "$1" ] && echo "[target $t] $f:$l:$r" ;; esac; done; }
win() { while IFS=: read -r f l r; do s=$((l > $1 ? l - $1 : 1)); if sed -n "${s},$((l + $2))p" "$f" | rg -q -U --pcre2 "$3" -; then [ "$4" = has ] && echo "$f:$l:$r"; else [ "$4" = lacks ] && echo "$f:$l:$r"; fi; done; }

# 0. Versions and gates: targetSdk per Android module / Expo config, RN, Flutter, the predictive-back opt-in or opt-out, RN edge-to-edge.
echo '# 0 Versions and gates: targetSdk per Android module / Expo config, RN, Flutter, the predictive-back opt-in or opt'
rg -n --pcre2 '\btargetSdk(?:Version)?\b\W{0,6}(?:\d{2}|flutter\.\w+)' -g '*.{gradle,kts}' -g 'app.json' "${X[@]}" "${ROOTS[@]}"; rg -n --pcre2 '"(?:react-native|expo|react-native-safe-area-context|react-native-edge-to-edge)"\s*:' -g 'package.json' "${X[@]}" "${ROOTS[@]}"
rg -n --pcre2 '^\s+flutter:\s*["^>=]' -g 'pubspec.yaml' "${ROOTS[@]}"; rg -n --pcre2 'enableOnBackInvokedCallback|edgeToEdgeEnabled' -g 'AndroidManifest.xml' -g 'gradle.properties' -g 'app.json' "${X[@]}" "${ROOTS[@]}"

# 1. iOS: system back and swipe-to-go-back removed; full-screen modal where a sheet is the idiom (read).
echo '# 1 iOS: system back and swipe-to-go-back removed; full-screen modal where a sheet is the idiom (read).'
rg -n --pcre2 '\.navigationBarBackButtonHidden\(\s*true\s*\)|interactivePopGestureRecognizer\??\.isEnabled\s*=\s*false|\bgestureEnabled\s*:\s*false\b|\.interactiveDismissDisabled\(\s*\)' "${SW[@]}" "${JS[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -n --pcre2 '\.fullScreenCover\(|modalPresentationStyle\s*=\s*\.fullScreen\b|presentation\s*:\s*["\x27]fullScreenModal["\x27]' "${SW[@]}" "${JS[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"

# 2. Android Material: press feedback removed (ripple off, no-feedback touchable on an action).
echo '# 2 Android Material: press feedback removed (ripple off, no-feedback touchable on an action).'
rg -n --pcre2 '\bindication\s*=\s*null\b|\bsplashFactory\s*:\s*NoSplash\b' "${KT[@]}" "${DA[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -n --pcre2 '<TouchableWithoutFeedback\b(?!'"$TB"'\bonPress=\{\s*Keyboard\.dismiss\s*\})' "${JS[@]}" "${X[@]}" "${ROOTS[@]}"

# 4-6. Drift is measured against the convention the code already shows, per root: the minority side is printed, a
#      root with no adaptive site at all is one line (a single-look app is a design decision, not drift).
AD='\bIcons\.adaptive\.|\b\w+\.adaptive\(|\bshowAdaptiveDialog\b|\bshowCupertino\w+\(|\bCupertino(?:Switch|Slider|ActivityIndicator|AlertDialog|DatePicker|SliverRefreshControl)\(|Platform\.select\(\s*\{\s*ios\s*:'
MT='\b(?:Switch|Slider|Checkbox|Radio|CircularProgressIndicator|RefreshIndicator|AlertDialog)\((?!\s*\))|\bshow(?:Date|Time)Picker\(|\bIcons\.(?:arrow_back|share|more_vert|more_horiz)\b|<(?:Ionicons|Icon|MaterialIcons|Feather)\b[^>]*\bname=["\x27](?:arrow-back|share-social|share-outline|ellipsis-vertical)["\x27]'
for r in "${ROOTS[@]}"; do a=$(rg -c --pcre2 "$AD" "${DA[@]}" "${JS[@]}" "${X[@]}" "$r" | awk -F: '{ s += $NF } END { print s + 0 }'); m=$(rg -c --pcre2 "$MT" "${DA[@]}" "${JS[@]}" "${X[@]}" "$r" | awk -F: '{ s += $NF } END { print s + 0 }')
  [ "$m" -gt 0 ] || continue; [ "$a" -gt 0 ] || { echo "4-6 $r: $m single-look site(s), 0 adaptive — convention, not drift"; continue; }
  if [ "$a" -ge "$m" ]; then rg -H -n --pcre2 "$MT" "${DA[@]}" "${JS[@]}" "${X[@]}" "$r"; else rg -H -n --pcre2 "$AD" "${DA[@]}" "${JS[@]}" "${X[@]}" "$r"; fi | "${NC[@]}" | sed "s#^#[minority $a adaptive : $m single-look] #"; done
rg -n --pcre2 '\bfontFamily\s*[:=]\s*["\x27]|\bGoogleFonts\.\w+\(|\bFontFamily\(\s*Font\(|\.font\(\s*\.custom\(' "${JS[@]}" "${DA[@]}" "${KT[@]}" "${SW[@]}" -g '!**/{theme,themes,tokens,design-system,styles}/**' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"

# 7. Haptics: only when the app already uses them (its own wrapper counts); an inline long-press or a raw refresh control
echo '# 7 Haptics: only when the app already uses them (its own wrapper counts); an inline long-press or a raw refresh c'
#    with no haptic within the handler window. A pass-through parameter (`onLongPress: onLongPress`) is not a handler.
H=$(rg -l --pcre2 '\w*Haptic\w*\.\w+\(|expo-haptics|react-native-haptic-feedback|UI(?:Impact|Notification|Selection)FeedbackGenerator|\.sensoryFeedback\(|performHapticFeedback' "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' ')
echo "convention: haptics in $H file(s)"; [ "$H" -gt 0 ] && rg -H -n --pcre2 '\bonLongPress\s*(?::|=(?!=))\s*+(?!(?:\w+\s*\?\s*)?onLongPress\b|null\b)|\bonLongClick\s*=\s*\{|\.onLongPressGesture\b|<RefreshControl\b|\bRefreshIndicator\(' "${DA[@]}" "${JS[@]}" "${KT[@]}" "${SW[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | win 2 6 '[hH]aptic|sensoryFeedback|FeedbackGenerator' lacks

# 8. Safe area: RN core SafeAreaView (deprecated 0.81); SwiftUI safe-area ignored on a container that holds controls.
echo '# 8 Safe area: RN core SafeAreaView (deprecated 0.81); SwiftUI safe-area ignored on a container that holds control'
rg -n --pcre2 '^import\s*\{[^}]*\bSafeAreaView\b[^}]*\}\s*from\s*["\x27]react-native["\x27]' "${JS[@]}" "${X[@]}" "${ROOTS[@]}"
rg -H -n --pcre2 '^\s*\.(?:ignoresSafeArea|edgesIgnoringSafeArea)\(' "${SW[@]}" "${X[@]}" "${ROOTS[@]}" | win 12 0 '\bButton\b|\bTextField\b|\bToggle\b|\.onTapGesture\b' has

# 9. Elevation / shadow literals outside the token source (gate on a token source existing: read).
echo '# 9 Elevation / shadow literals outside the token source (gate on a token source existing: read).'
rg -n --pcre2 'defaultElevation\s*=\s*\d+(?:\.\d+)?\.dp|\bModifier\.shadow\(\s*\d+(?:\.\d+)?\.dp|\.shadow\(\s*\d+(?:\.\d+)?\.dp|\belevation\s*:\s*\d+\s*[,}]|\bshadow(?:Opacity|Radius)\s*:\s*\d|\.shadow\(\s*(?:color:[^)]*)?radius:\s*\d' "${KT[@]}" "${JS[@]}" "${DA[@]}" "${SW[@]}" -g '!**/{theme,themes,tokens,design-system}/**' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"

# 10. Navigation: 10a navigate during composition / build (not in an effect or a callback); 10b sign-in that pushes onto the
echo '# 10 Navigation: 10a navigate during composition / build (not in an effect or a callback); 10b sign-in that pushes '
#     stack (back returns to the login screen); 10c drawer as primary navigation (read against the iOS idiom).
rg -l '@Composable' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -H -n --pcre2 '^\s*(?:if\s*\([^)]*\)\s*)?\w*[nN]av\w*\.navigate\(' "$f"; done | win 0 0 'LaunchedEffect|onClick|clickable|SideEffect|DisposableEffect|->' lacks
rg -H -n --pcre2 '^\s*(?:if\s*\([^)]*\)\s*)?(?:Navigator\.(?:of\(context\)\.)?push\w*|context\.(?:go|push)\w*)\(' "${DA[@]}" "${X[@]}" "${ROOTS[@]}" | win 6 0 '\bWidget\s+build\(' has
rg -l -i --pcre2 '\b(?:async\s+)?(?:function|fun|func|Future<\w+>)\s+(?:log_?in|sign_?in)\w*\b|\breturn\s+async\s+function\s+(?:log_?in|sign_?in)\b' "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q --pcre2 'popUpTo|\breset\(|pushAndRemoveUntil|pushReplacement|\.go\(|\breplace\(|CommonActions\.reset|clearBackStack|navigateAndClear|setViewControllers|rootViewController\s*=' "$f" || rg -H -n --pcre2 '\b(?:navigate|push|pushNamed)\(' "$f"; done
rg -n --pcre2 '\bcreateDrawerNavigator\(|\bModalNavigationDrawer\(|\bdrawer\s*:\s*Drawer\(' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"

# 11. Edge-to-edge (enforced at targetSdk 35 on Android 15; opt-out ignored at 36 on Android 16): 11a the opt-out; 11b bar
echo '# 11 Edge-to-edge (enforced at targetSdk 35 on Android 15; opt-out ignored at 36 on Android 16): 11a the opt-out; 1'
#     colours that no longer apply; 11c Compose Scaffold that drops its content padding, setContent with no insets handling;
#     11d Flutter bottom-pinned content with no inset.
rg -H -n --pcre2 'windowOptOutEdgeToEdgeEnforcement' "${RES[@]}" "${X[@]}" "${ROOTS[@]}" | gate 35
rg -H -n --pcre2 '\bwindow\.(?:statusBarColor|navigationBarColor)\s*=|\bset(?:StatusBar|NavigationBar)Color\(|name="android:(?:statusBarColor|navigationBarColor)"|<StatusBar\b'"$TB"'\b(?:backgroundColor|translucent)\b|\bStatusBar\.set(?:BackgroundColor|Translucent)\(|\bsystemNavigationBarColor\s*:|\bstatusBarColor\s*:' "${KT[@]}" "${RES[@]}" "${JS[@]}" "${DA[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | gate 35
rg -H -n -U --pcre2 '\bScaffold\((?:[^()]|\((?:[^()]|\([^()]*\))*\))*\)\s*\{\s*_\s*->' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | gate 35
rg -l --pcre2 '\bsetContent\s*\{' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q --pcre2 'Scaffold\(|WindowInsets|safeDrawing|systemBars|statusBars|navigationBars|safeContent|imePadding|enableEdgeToEdge' "$f" || echo "11c $f: setContent with no Scaffold or insets"; done
rg -H -n --pcre2 '\bPositioned\([^)]*\bbottom:\s*0\b' "${DA[@]}" "${X[@]}" "${ROOTS[@]}" | win 12 2 'SafeArea\(|MediaQuery|viewPadding|padding\.bottom' lacks | gate 35

# 12. Predictive back (targetSdk 36 on Android 16: onBackPressed not called, KEYCODE_BACK not dispatched); Flutter
echo '# 12 Predictive back (targetSdk 36 on Android 16: onBackPressed not called, KEYCODE_BACK not dispatched); Flutter'
#     just-in-time back APIs (deprecated since 3.16); PopScope that blocks with no handler.
rg -H -n --pcre2 '\boverride\s+fun\s+onBackPressed\s*\(|\bpublic\s+void\s+onBackPressed\s*\(|\bKEYCODE_BACK\b' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | gate 36
rg -n --pcre2 '\bWillPopScope\(|\bonWillPop\s*:|\bNavigator\.(?:of\(context\)\.)?willPop\(|\.willPop\(\)' "${DA[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -H -n --pcre2 '\bPopScope\(' "${DA[@]}" "${X[@]}" "${ROOTS[@]}" | win 0 3 'canPop:\s*false' has | win 0 4 'onPopInvoked' lacks
:
