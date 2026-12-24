#!/usr/bin/env bash
# mobile-a11y-scan.sh [root]: names, roles, target sizes, text scaling, grouping, gestures, announcements and contrast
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
   -g '!**/{test,tests,__tests__,__mocks__,mocks,fixtures,__fixtures__,testdata,e2e,integration_test,.maestro,docs,ai,storybook,.storybook}/**'
   -g '!**/*{Tests,UITests}/**' -g '!**/*.{test,spec,stories}.*' -g '!**/*_test.dart' -g '!**/*.{g,freezed,mocks}.dart' -g '!**/app_localizations*.dart' -g '!**/*.{md,mdx,lock,snap,map}')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(//|/\*|\*(\s|/|$)|#(?!\{)|<!--)')
JS=(-g '*.{js,jsx,ts,tsx}'); KT=(-g '*.{kt,java}'); DA=(-g '*.dart'); SW=(-g '*.swift'); XL=(-g '**/res/layout*/*.xml')
TB='(?:[^>{]|\{(?:[^{}]|\{[^{}]*\})*\})*'; TG='(?:[^>]|(?<==)>)*?'   # JSX tag body; the same, lazily, for lookaheads
BAL='(\((?:[^()]++|(?1))*\))'                                        # one balanced (...) group (Dart / Kotlin call args)
# win B A PAT has|lacks — keep an `rg -n` hit when lines l-B..l+A of its file do / do not match PAT (stdin: rg -H -n output).
win() { while IFS=: read -r f l r; do s=$((l > $1 ? l - $1 : 1)); if sed -n "${s},$((l + $2))p" "$f" | rg -q -U --pcre2 "$3" -; then [ "$4" = has ] && echo "$f:$l:$r"; else [ "$4" = lacks ] && echo "$f:$l:$r"; fi; done; }

# 0. Lanes, versions and existing oracles. 0a versions; 0b a11y tests already in the repo (tests INCLUDED); 0c suppressions.
echo '# 0 Lanes, versions and existing oracles. 0a versions; 0b a11y tests already in the repo (tests INCLUDED); 0c supp'
rg -n --pcre2 '"(?:react-native|expo|react-native-paper|tamagui|@gluestack-ui/[\w-]+|react-native-gesture-handler|eslint-plugin-react-native-a11y|@testing-library/react-native|@react-native-ama/core)"\s*:' -g 'package.json' "${X[@]}" "${ROOTS[@]}"
rg -n --pcre2 '^\s+(?:flutter|flutter_slidable):\s*["^>=]*\d|^\s+flutter:\s*["^>=]' -g 'pubspec.yaml' "${ROOTS[@]}"; rg -n --pcre2 'compose[-.]bom|material3|ui-test-junit4-accessibility|ui-test-accessibility|espresso-accessibility|accessibility-test-framework|IPHONEOS_DEPLOYMENT_TARGET' -g '*.{gradle,kts,toml,pbxproj,xcconfig}' "${ROOTS[@]}"
rg -l --pcre2 'performAccessibilityAudit|meetsGuideline\(|enableAccessibilityChecks\(|AccessibilityChecks\.enable\(|getByRole\(|toHaveAccessibilityValue|tryPerformAccessibilityChecks' -g '!**/{node_modules,Pods,build,.dart_tool}/**' "${ROOTS[@]}"
rg -n --pcre2 'SuppressLint\("(?:ClickableViewAccessibility|ContentDescription)"|tools:ignore="[^"]*(?:ContentDescription|SpUsage|TouchTargetSizeCheck)|eslint-disable[^\n]*react-native-a11y|swiftlint:disable[^\n]*accessibility' "${X[@]}" "${ROOTS[@]}"

# 1. Interactive element with no accessible name. 1a RN touchable with no label and no text child; 1b Flutter IconButton
echo '# 1 Interactive element with no accessible name. 1a RN touchable with no label and no text child; 1b Flutter IconB'
#    without tooltip; 1c Flutter tap handler around an icon/image with no Semantics; 1d Compose icon with a null description
#    as the only content of a button or a tap target; 1e Android XML image controls; 1f SwiftUI icon-only Button; 1g UIKit.
rg -n -U --pcre2 '<(Pressable|Touchable(?:Opacity|Highlight|WithoutFeedback|NativeFeedback))\b(?!'"$TB"'\b(?:accessibilityLabel|aria-label|aria-labelledby|accessibilityLabelledBy)\b)(?='"$TB"'>(?:(?!</\1>|<\w*(?:Text|Typography|Label)\b)[\s\S])*</\1>)' "${JS[@]}" "${X[@]}" "${ROOTS[@]}"
rg -n -U --pcre2 '\bIconButton(?:\.\w+)?\((?!(?:[^()]|'"$BAL"')*?\btooltip\s*:)' "${DA[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -H -n -U --pcre2 '\b(?:GestureDetector|InkWell)\((?=(?:[^()]|'"$BAL"')*?\bchild\s*:\s*(?:const\s+)?(?:Icon|Image(?:\.\w+)?)\((?![^()]*semanticLabel))' "${DA[@]}" "${X[@]}" "${ROOTS[@]}" | win 3 0 '\bSemantics\(' lacks
rg -n -U --pcre2 '\bIconButton\s*\([^)]*\)\s*\{\s*Icon\([^)]*contentDescription\s*=\s*null|contentDescription\s*=\s*null[^\n]*\.(?:clickable|pointerInput)\b|\.(?:clickable|pointerInput)\b[^\n]*contentDescription\s*=\s*null' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -n --pcre2 '<(?:ImageButton|ImageView|[\w.]*FloatingActionButton)\b(?![^>]*android:(?:contentDescription|importantForAccessibility="no))[^>]*>' "${XL[@]}" "${X[@]}" "${ROOTS[@]}"
rg -n -U --pcre2 '\bButton(?=\s*(?:\([^()]*(?:\([^()]*\)[^()]*)*\))?\s*\{\s*Image\((?:systemName:\s*)?"[^"]*"\)\s*\}|\s*\{(?:[^{}]|\{[^{}]*\})*\}\s*label:\s*\{\s*Image\((?:systemName:\s*)?"[^"]*"\)\s*\})(?!(?:\s*(?:\((?:[^()]|\([^()]*\))*\))?\s*\{(?:[^{}]|\{[^{}]*\})*\}(?:\s*label:\s*\{[^{}]*\})?)(?:\s*\.\w+\((?:[^()]|\([^()]*\))*\))*\s*\.accessibilityLabel\()' "${SW[@]}" "${X[@]}" "${ROOTS[@]}"
rg -l --pcre2 '\bsetImage\(' "${SW[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q --pcre2 '\baccessibilityLabel\s*=|\bsetTitle\(' "$f" || rg -H -n --pcre2 '\bsetImage\(' "$f"; done

# 2. Missing role or trait. 2a RN touchable with no role; 2b Flutter tap handler with no button semantics;
echo '# 2 Missing role or trait. 2a RN touchable with no role; 2b Flutter tap handler with no button semantics;'
#    2c Compose clickable with no role; 2d Compose raw tap detection; 2e Views touch listener with no performClick;
#    2f SwiftUI onTapGesture with no button trait.
rg -n -U --pcre2 '<(?:Pressable|Touchable(?:Opacity|Highlight|WithoutFeedback|NativeFeedback))\b(?!'"$TB"'\b(?:accessibilityRole|role)=)' "${JS[@]}" "${X[@]}" "${ROOTS[@]}"
rg -H -n -U --pcre2 '\b(?:GestureDetector|InkWell)\((?=(?:[^()]|'"$BAL"')*?\bon(?:Tap|DoubleTap)\s*:)' "${DA[@]}" "${X[@]}" "${ROOTS[@]}" | win 3 0 '\bSemantics\(' lacks
rg -n --pcre2 '\.(?:clickable|combinedClickable)\s*(?:\{|\((?![^\n]*\brole\s*=))' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -n --pcre2 '\bpointerInput\([^)]*\)\s*\{\s*detectTapGestures\b' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -l --pcre2 '\bsetOnTouchListener\b|\boverride\s+fun\s+onTouchEvent\(' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q 'performClick' "$f" || rg -H -n --pcre2 '\bsetOnTouchListener\b|\boverride\s+fun\s+onTouchEvent\(' "$f"; done
rg -H -n --pcre2 '\.onTapGesture\b' "${SW[@]}" "${X[@]}" "${ROOTS[@]}" | win 3 3 'accessibilityAddTraits\(\s*\.isButton|\.accessibilityAction\b' lacks

# 3. Touch target below 44 pt / 48 dp. 3a RN touchable sized inline below 44 with no hitSlop; 3b RN style entries
echo '# 3 Touch target below 44 pt / 48 dp. 3a RN touchable sized inline below 44 with no hitSlop; 3b RN style entries'
#    under 44 x 44 (read which touchable uses them); 3c Flutter target shrunk; 3d Compose size < 48.dp on a tap target
#    and the minimum turned off; 3e Android XML; 3f SwiftUI frame < 44 on a tap target.
rg -n -U --pcre2 '<(?:Pressable|Touchable(?:Opacity|Highlight|WithoutFeedback|NativeFeedback))\b(?!'"$TB"'\bhitSlop=)(?='"$TB"'\{[^}]*?\b(?:width|height)\s*:\s*(?:[1-3]?\d|4[0-3])\b)' "${JS[@]}" "${X[@]}" "${ROOTS[@]}"
rg -n --pcre2 '\b\w+\s*:\s*\{[^{}]*\bwidth\s*:\s*(?:[1-3]?\d|4[0-3])\b[^{}]*\bheight\s*:\s*(?:[1-3]?\d|4[0-3])\b[^{}]*\}' "${JS[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -n --pcre2 'MaterialTapTargetSize\.shrinkWrap|\bconstraints:\s*(?:const\s+)?BoxConstraints\(\s*\)|\bminimumSize:\s*(?:const\s+)?Size(?:\.square)?\(\s*(?:[1-3]?\d|4[0-7])(?:\.0)?\b' "${DA[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
E='(?:\s*\.\s*\w+\s*(?:\((?:[^()]|\([^()]*\))*\))?\s*(?:\{[^{}]*\})?)'; SZ='\.\s*size\(\s*(?:[1-3]?\d|4[0-7])\.dp\s*[,)]'; CL='\.\s*(?:clickable|combinedClickable|toggleable|selectable)\b'
rg -n -U --pcre2 "\bModifier(?=(?:$E)*?\s*$SZ(?:[^()]|\([^()]*\))*\)?(?:$E)*?\s*$CL|(?:$E)*?\s*$CL(?:$E)*?\s*$SZ)" "${KT[@]}" "${X[@]}" "${ROOTS[@]}"
rg -n --pcre2 'LocalMinimumInteractiveComponent(?:Size\s+provides\s+(?:0\.dp|Dp\.Unspecified)|Enforcement\s+provides\s+false)' "${KT[@]}" "${X[@]}" "${ROOTS[@]}"
rg -n --pcre2 '<(?:ImageButton|Button|[\w.]*FloatingActionButton|\w[\w.]*(?=[^>]*android:(?:clickable="true"|onClick=)))\b(?=[^>]*android:layout_(?:width|height)="(?:[1-3]?\d|4[0-7])dp")(?![^>]*android:min(?:Width|Height)="(?:4[89]|[5-9]\d|\d{3})dp")' "${XL[@]}" "${X[@]}" "${ROOTS[@]}"
rg -H -n --pcre2 '\.frame\(\s*width:\s*(?:[1-3]?\d|4[0-3])(?:\.\d+)?\s*,\s*height:\s*(?:[1-3]?\d|4[0-3])(?:\.\d+)?\s*\)' "${SW[@]}" "${X[@]}" "${ROOTS[@]}" | win 6 0 '\bButton\b|onTapGesture' has

# 4. Text that does not scale. 4a RN; 4b Flutter (a clamp below 2.0 blocks 200 %); 4c Compose (dp-sized text, fontScale
echo '# 4 Text that does not scale. 4a RN; 4b Flutter (a clamp below 2.0 blocks 200 %); 4c Compose (dp-sized text, fontS'
#    pinned); 4d Android XML and Views; 4e SwiftUI fixed sizes and Dynamic Type caps below the accessibility sizes; 4f UIKit.
rg -n --pcre2 'allowFontScaling(?:=\{|\s*:\s*)false\b|maxFontSizeMultiplier(?:=\{|\s*:\s*)1(?:\.0)?\b(?!\.[1-9])|\.defaultProps\s*(?:\.\s*(?:allowFontScaling|maxFontSizeMultiplier)\b|=\s*\{[^}]*allowFontScaling\s*:\s*false)' "${JS[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -n --pcre2 'TextScaler\.noScaling|\bwithNoTextScaling\(|\btextScaleFactor\s*:|\bTextScaler\.linear\(\s*1(?:\.0)?\s*\)|\bwithClampedTextScaling\((?:[^()]*?)\bmaxScaleFactor:\s*1(?:\.\d+)?\b' "${DA[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -n --pcre2 '\.dp\.toSp\(\)|\bfontScale\s*=\s*1(?:\.0)?f\b' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -n --pcre2 'android:textSize="\d+(?:\.\d+)?(?:dp|dip|px)"|setTextSize\(\s*TypedValue\.COMPLEX_UNIT_(?:DIP|PX)\b' "${XL[@]}" "${KT[@]}" "${X[@]}" "${ROOTS[@]}"
rg -n --pcre2 '\.font\(\s*\.system\(\s*size:|\.font\(\s*\.custom\([^)]*\bfixedSize:|\.dynamicTypeSize\(\s*(?:\.\.\.|\.\.<)?\s*(?:DynamicTypeSize)?\.(?:xSmall|small|medium|large|xLarge|xxLarge|xxxLarge)\b' "${SW[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -l --pcre2 '\bUIFont\.(?:systemFont|boldSystemFont|italicSystemFont|monospacedSystemFont)\(ofSize:|\bUIFont\(name:' "${SW[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q --pcre2 'UIFontMetrics|preferredFont\(forTextStyle' "$f" || rg -H -n --pcre2 '\bUIFont\.\w+\(ofSize:|\bUIFont\(name:' "$f"; done
rg -n --pcre2 '\badjustsFontForContentSizeCategory\s*=\s*false' "${SW[@]}" "${X[@]}" "${ROOTS[@]}"

# 5. Grouping and hiding. 5a RN accessible container with interactive children; 5b Flutter / 5c Compose / 5e SwiftUI
echo '# 5 Grouping and hiding. 5a RN accessible container with interactive children; 5b Flutter / 5c Compose / 5e SwiftU'
#    semantics cleared over interactive children; 5d Views; 5f SwiftUI asset image neither labelled nor hidden.
rg -n -U --pcre2 '<View\b(?='"$TG"'\baccessible(?:=\{true\})?(?=[\s/>]))(?='"$TG"'>(?:(?!</View>)[\s\S])*?<(?:Pressable|Touchable\w*|Switch|TextInput|Button)\b)' "${JS[@]}" "${X[@]}" "${ROOTS[@]}"
rg -n --pcre2 'importantForAccessibility=["{]*["\x27]?no-hide-descendants|\baccessibilityElementsHidden\b(?!=\{false\})' "${JS[@]}" "${X[@]}" "${ROOTS[@]}"
rg -H -n --pcre2 '\bExcludeSemantics\(|\bexcludeSemantics:\s*true|\bBlockSemantics\(' "${DA[@]}" "${X[@]}" "${ROOTS[@]}" | win 0 5 '\bonPressed\s*:|\bonTap\s*:|Button\(|TextField\(|Switch\(|Checkbox\(' has
rg -H -n --pcre2 '\bclearAndSetSemantics\b|\bsemantics\(\s*mergeDescendants\s*=\s*true\s*\)|\binvisibleToUser\(\)|\bhideFromAccessibility\(\)' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | win 0 5 '\bButton\(|\bonClick\b|\.clickable\b|\bSwitch\(|\bCheckbox\(|TextField\(' has
rg -n 'importantForAccessibility="noHideDescendants"' "${XL[@]}" "${X[@]}" "${ROOTS[@]}"
rg -H -n --pcre2 '\.accessibilityElement\(\s*children:\s*\.ignore\s*\)|\.accessibilityHidden\(\s*true\s*\)' "${SW[@]}" "${X[@]}" "${ROOTS[@]}" | win 6 0 '\bButton\b|onTapGesture|\bToggle\(|TextField\(' has
rg -n -U --pcre2 '\bImage\(\s*"[^"]+"\s*\)(?!(?:\s*\.\w+\((?:[^()]|\([^()]*\))*\))*\s*\.accessibility(?:Label|Hidden)\()' "${SW[@]}" "${X[@]}" "${ROOTS[@]}"

# 6. Custom gesture with no accessibility action — per file: a swipe / drag / dismiss gesture and no action API.
echo '# 6 Custom gesture with no accessibility action — per file: a swipe / drag / dismiss gesture and no action API.'
for p in "${JS[*]}~\b(?:Swipeable|ReanimatedSwipeable|PanResponder\.create|Gesture\.(?:Pan|Fling))\b~accessibilityActions|onAccessibilityAction" \
         "${DA[*]}~\b(?:Dismissible|Slidable)\(|\bonHorizontalDrag(?:End|Update)\s*:|\bonPan(?:End|Update)\s*:~customSemanticsActions|CustomSemanticsAction" \
         "${KT[*]}~\bSwipeToDismissBox\b|\banchoredDraggable\b|\bdetect(?:Horizontal)?DragGestures\b|\bItemTouchHelper\b|\bSwipeDismissBehavior\b~customActions|CustomAccessibilityAction|addAccessibilityAction|AccessibilityActionCompat|replaceAccessibilityAction" \
         "${SW[*]}~\bDragGesture\(|\.onLongPressGesture\b|\bUI(?:Swipe|Pan|LongPress)GestureRecognizer\(~\.accessibilityAction\b|accessibilityCustomActions|accessibilityAdjustableAction"; do
  IFS='~' read -r g a r <<<"$p"; g=${g#-g }
  rg -l --pcre2 "$a" -g "$g" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q --pcre2 "$r" "$f" || rg -H -n --pcre2 "$a" "$f" | rg -v --pcre2 '^[^:]+:\d+:\s*(?:import\b|</)'; done; done

# 7. A toast, banner or snackbar the app draws itself, with no announcement or live region — per file.
echo '# 7 A toast, banner or snackbar the app draws itself, with no announcement or live region — per file.'
for p in "${JS[*]}~\b(?:function|const|class)\s+\w*(?:Toast|Snackbar|Banner|Notice|Flash)\b~announceForAccessibility|accessibilityLiveRegion|aria-live" \
         "${DA[*]}~\bclass\s+\w*(?:Toast|Snackbar|Banner|Notice)\b~SemanticsService\.(?:announce|sendAnnouncement)|liveRegion:\s*true" \
         "${KT[*]}~\b(?:fun|class)\s+\w*(?:Toast|Snackbar|Banner|Notice)\b~liveRegion|announceForAccessibility|accessibilityLiveRegion" \
         "${SW[*]}~\b(?:struct|class)\s+\w*(?:Toast|Snackbar|Banner|Notice)\w*\b~AccessibilityNotification|UIAccessibility\.post\(|\.updatesFrequently"; do
  IFS='~' read -r g a r <<<"$p"; g=${g#-g }
  rg -l --pcre2 "$a" -g "$g" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q --pcre2 "$r" "$f" || rg -H -n --pcre2 "$a" "$f"; done; done

# 8. Contrast is decided by the platform checker on a render. This lists literal text colours outside theme and token
echo '# 8 Contrast is decided by the platform checker on a render. This lists literal text colours outside theme and tok'
#    files — the pairs to check first. Never a finding by itself.
T=(-g '!**/{theme,themes,tokens,design-tokens,styles/tokens}/**' -g '!**/*{colors,Colors,tokens,Tokens,theme,Theme}.*' -g '!**/res/values*/**')
rg -n --pcre2 '\bcolor\s*:\s*["\x27]#[0-9A-Fa-f]{3,8}["\x27]|\bTextStyle\([^)]*\bcolor:\s*(?:const\s+)?(?:Color\(0x|Colors\.grey)|\bText\([^\n]*\bcolor\s*=\s*Color(?:\(0x|\.(?:Gray|LightGray))|android:textColor="#|\.foregroundColor\(\s*Color\((?:red|white|hex)' "${JS[@]}" "${DA[@]}" "${KT[@]}" "${XL[@]}" "${SW[@]}" "${T[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
