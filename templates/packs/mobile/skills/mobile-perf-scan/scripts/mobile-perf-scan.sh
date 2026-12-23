#!/usr/bin/env bash
# mobile-perf-scan.sh [root]: lists, identity, render waste, blocking calls, image decode, startup and leaks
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
X=(-g '!**/{node_modules,Pods,build,.gradle,.dart_tool,.expo,DerivedData,dist,vendor,.cxx}/**' -g '!**/src/{test,androidTest,debug,benchmark}/**'
   -g '!**/{test,tests,__tests__,__mocks__,mocks,fixtures,__fixtures__,testdata,e2e,integration_test,.maestro,docs,ai,storybook,.storybook,tool,bin}/**'
   -g '!**/*{Tests,UITests}/**' -g '!**/*.{test,spec,stories,perf-test}.*' -g '!**/*_test.dart' -g '!**/*.{g,freezed,mocks}.dart' -g '!**/app_localizations*.dart' -g '!**/*.{md,mdx,lock,snap,map}')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(//|/\*|\*(\s|/|$)|#(?!\{)|<!--)')
JS=(-g '*.{js,jsx,ts,tsx}'); KT=(-g '*.{kt,java}'); DA=(-g '*.dart'); SW=(-g '*.swift'); OC=(-g '*.{m,mm}')
TB='(?:[^>{]|\{(?:[^{}]|\{[^{}]*\})*\})*'; BAL='(\((?:[^()]++|(?1))*\))'
# win B A PAT has|lacks — keep an `rg -H -n` hit when lines l-B..l+A of its file do / do not match PAT (multi-line aware).
win() { while IFS=: read -r f l r; do s=$((l > $1 ? l - $1 : 1)); if sed -n "${s},$((l + $2))p" "$f" | rg -q -U --pcre2 "$3" -; then [ "$4" = has ] && echo "$f:$l:$r"; else [ "$4" = lacks ] && echo "$f:$l:$r"; fi; done; }

# 0. Version gates: React Compiler, FlashList major, Reanimated, Kotlin (strong skipping from 2.0.20), Compose compiler
echo '# 0 Version gates: React Compiler, FlashList major, Reanimated, Kotlin (strong skipping from 2.0.20), Compose comp'
#    flags, Flutter, Swift language mode and default isolation, baseline-profile / benchmark wiring, Reassure.
rg -n --pcre2 '"(?:react-native|expo|react|@shopify/flash-list|react-native-reanimated|babel-plugin-react-compiler|react-native-fast-image|expo-image|reassure)"\s*:\s*"' -g 'package.json' "${X[@]}" "${ROOTS[@]}"
rg -n --pcre2 '"reactCompiler"\s*:\s*true|babel-plugin-react-compiler|\breactCompiler\s*:\s*true' -g 'app.json' -g 'app.config.*' -g 'babel.config.*' "${X[@]}" "${ROOTS[@]}"
rg -n --pcre2 'org\.jetbrains\.kotlin[\w.:-]*"?\)?\s*version\s*"[\d.]+"|^\s*kotlin\s*=\s*"[\d.]+"|StrongSkipping|strongSkipping|ComposeFeatureFlag|reportsDestination|metricsDestination|androidx\.baselineprofile|profileinstaller|benchmark-macro' -g '*.{gradle,kts,toml}' "${ROOTS[@]}"
rg -n --pcre2 '^\s+flutter:\s*["^>=]' -g 'pubspec.yaml' "${ROOTS[@]}"; rg -n --pcre2 'SWIFT_VERSION|SWIFT_DEFAULT_ACTOR_ISOLATION|SWIFT_STRICT_CONCURRENCY|defaultIsolation' -g '*.{pbxproj,xcconfig}' -g 'Package.swift' "${ROOTS[@]}"

# 1. Unvirtualized list over data. 1a RN ScrollView + .map (UPPER_CASE constant arrays skipped); 1b Flutter ListView(children:)
echo '# 1 Unvirtualized list over data. 1a RN ScrollView + .map (UPPER_CASE constant arrays skipped); 1b Flutter ListVie'
#    and a scroll view around a Column built from data; 1c Compose Column/Row + forEach in a scroll; 1d SwiftUI eager stack.
rg -n -U --pcre2 '<ScrollView\b(?='"$TB"'>(?:(?!</ScrollView>|<(?:FlatList|FlashList|SectionList|VirtualizedList)\b)[\s\S]){0,400}?\{\s*(?![A-Z][A-Z0-9_]*\.map\b)[\w.?]+\.map\()' "${JS[@]}" "${X[@]}" "${ROOTS[@]}"
rg -n -U --pcre2 '\bListView\((?=(?:[^()]|'"$BAL"')*?\bchildren\s*:\s*(?!const\b)[^()]{0,60}?(?:\.map\(|\bfor\s*\())|\bSingleChildScrollView\((?=(?:[^()]|'"$BAL"')*?\bchild\s*:\s*(?:Column|Row|Wrap)\((?:[^()]|'"$BAL"')*?\bchildren\s*:\s*(?!const\b)[^()]{0,60}?(?:\.map\(|\bfor\s*\())' "${DA[@]}" "${X[@]}" "${ROOTS[@]}"
rg -n --pcre2 '\bshrinkWrap:\s*true\b' "${DA[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -n -U --pcre2 '\b(?:Column|Row)\s*(?=\((?:[^()]|\((?:[^()]|\([^()]*\))*\))*\b(?:vertical|horizontal)Scroll\b(?:[^()]|\((?:[^()]|\([^()]*\))*\))*\)\s*\{(?:[^{}]|\{[^{}]*\})*?\b(?![A-Z][A-Z0-9_]*\.)[\w.]+\.forEach(?:Indexed)?\s*\{)' "${KT[@]}" "${X[@]}" "${ROOTS[@]}"
rg -n -U --pcre2 '\bScrollView\b(?=\s*(?:\([^)]*\))?\s*\{\s*(?:VStack|HStack)\b\s*(?:\([^)]*\))?\s*\{\s*ForEach\()' "${SW[@]}" "${X[@]}" "${ROOTS[@]}"

# 2. List identity. 2a FlatList / SectionList with no keyExtractor; 2b FlashList item with its own key (breaks recycling);
echo '# 2 List identity. 2a FlatList / SectionList with no keyExtractor; 2b FlashList item with its own key (breaks recy'
#    2c FlashList estimatedItemSize (a dead prop on v2, required on v1 — grep 0 decides); 2d Compose items() with no
#    key over rows that hold state; 2e SwiftUI index or \.self identity; 2f Flutter reorderable / animated children.
rg -n -U --pcre2 '(?<![\w.<])<(?:FlatList|SectionList)\b(?!'"$TB"'\bkeyExtractor=)' "${JS[@]}" "${X[@]}" "${ROOTS[@]}"
rg -n --pcre2 '<FlashList\b(?='"$TB"'\brenderItem=\{(?:[^{}]|\{[^{}]*\})*?\bkey=\{)' "${JS[@]}" "${X[@]}" "${ROOTS[@]}"
rg -n --pcre2 '<FlashList\b(?='"$TB"'\bestimatedItemSize=)' "${JS[@]}" "${X[@]}" "${ROOTS[@]}"
rg -H -n --pcre2 '\bitems(?:Indexed)?\(\s*[\w.]+\s*\)\s*\{' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | win 0 12 '\A[^{]*\{(?:[^{}]|\{(?:[^{}]|\{[^{}]*\})*\})*?\b(?:remember(?:Saveable)?|animate\w*AsState|LaunchedEffect)\b' has
rg -n --pcre2 '\bForEach\(\s*(?:0\s*\.\.<\s*[\w.]+\.count|[\w.]+\.indices)\b|\bForEach\([^)]*\bid:\s*\\\.self\b' "${SW[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -H -n --pcre2 '\b(?:ReorderableListView|AnimatedList|SliverAnimatedList)\(' "${DA[@]}" "${X[@]}" "${ROOTS[@]}" | win 0 3 '\bkey\s*:' lacks

# 3. Re-render / rebuild / recompose waste. 3a RN context value built inline (noise when the React Compiler is on);
echo '# 3 Re-render / rebuild / recompose waste. 3a RN context value built inline (noise when the React Compiler is on);'
#    3b Flutter setState from a scroll or animation listener, animated Opacity; 3c Compose frequently-changing reads and
#    allocation or sorting in composition without remember; 3d SwiftUI observed object created in place, formatter in body.
rg -n --pcre2 '\.Provider\b[^>]*\bvalue=\{\{' "${JS[@]}" "${X[@]}" "${ROOTS[@]}"
rg -n --pcre2 '\.addListener\(\s*\(\)\s*(?:=>|\{)\s*setState\(|\bOpacity\(\s*opacity:\s*[\w.]*\.value\b' "${DA[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -l '@Composable' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do
  rg -H -n --pcre2 '^\s*(?:val|var)\s+\w+\s*=\s*(?!remember\b)[^\n]*\b(?:firstVisibleItem(?:Index|ScrollOffset)|layoutInfo)\b|^\s*(?:val|var)\s+\w+\s*=\s*(?!remember\b)[^\n]*(?:\.sorted(?:By|With|Descending|ByDescending)?\b|\.filter\s*\{|\bSimpleDateFormat\(|DateTimeFormatter\.ofPattern\(|\bRegex\()' "$f"; done | rg -v --pcre2 'derivedStateOf|remember\s*[({]'
rg -n --pcre2 '@ObservedObject\s+(?:(?:private|public|internal)\s+)?var\s+\w+\s*(?::\s*\w+\s*)?=\s*\w+\(' "${SW[@]}" "${X[@]}" "${ROOTS[@]}"
rg -H -n --pcre2 '\b(?:let|var)\s+\w+\s*=\s*(?:Date|Number|ISO8601Date|ByteCount|DateComponents|Measurement)Formatter\(\)' "${SW[@]}" "${X[@]}" "${ROOTS[@]}" | win 3 0 '\bvar\s+body\s*:' has

# 4. Main- or JS-thread blocking. 4a RN animation off the native driver, InteractionManager (gated);
echo '# 4 Main- or JS-thread blocking. 4a RN animation off the native driver, InteractionManager (gated);'
#    4b Android blocking calls outside a Worker or IO dispatcher; 4c iOS sync IO and main-queue sync; 4d Flutter *Sync IO and
#    jsonDecode outside an isolate.
rg -n --pcre2 '\buseNativeDriver\s*:\s*false\b|\bInteractionManager\.runAfterInteractions\b' "${JS[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -H -n --pcre2 '\brunBlocking\s*[({]|\ballowMainThreadQueries\(\)|\bedit\(\)[^\n]*\.commit\(\)|\bedit\(\s*commit\s*=\s*true|\.execute\(\)\s*(?:$|\.body)|\bThread\.sleep\(|\bpermit(?:All|DiskReads|DiskWrites|Network)\(\)' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | win 10 0 '\bfun\s+doWork\b|withContext\(\s*Dispatchers\.(?:IO|Default)|Dispatchers\.IO\)|Executors\.' lacks
rg -H -n --pcre2 '\b(?:Data|String|NSData|NSString|NSDictionary|NSArray)\(contentsOf(?:URL|File)?:|\bDispatchQueue\.main\.sync\b|\.wait\(\s*\)|\bDispatchSemaphore\(value:\s*0\)|\bsendSynchronousRequest\b' "${SW[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | rg -v --pcre2 'Task\.detached|DispatchQueue\.global' | win 3 0 '(?:Task\.detached|DispatchQueue\.global\([^)]*\)\.async|Task\s*\(priority:[^)]*\))\s*\{[^}\n]*$|@concurrent\b|\bnonisolated\b' lacks
rg -n --pcre2 '\b(?:readAs(?:String|Bytes|Lines)Sync|writeAs(?:String|Bytes)Sync|existsSync|listSync|statSync|copySync|deleteSync)\(|\bjsonDecode\((?![^\n]*\b(?:Isolate\.run|compute)\b)' "${DA[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | rg -v --pcre2 'Isolate\.run|\bcompute\('

# 5. Image decode. 5a Flutter without cacheWidth/Height; 5b RN core Image from a remote uri (files not on expo-image)
echo '# 5 Image decode. 5a Flutter without cacheWidth/Height; 5b RN core Image from a remote uri (files not on expo-imag'
#    and the unmaintained fast-image; 5c Android original-size decode; 5d iOS full decode in cells, unbounded NSCache.
rg -n -U --pcre2 '\bImage\.(?:network|file|memory)\((?!(?:[^()]|'"$BAL"')*?\bcache(?:Width|Height)\s*:)|\bCachedNetworkImage\((?!(?:[^()]|'"$BAL"')*?\bmemCache(?:Width|Height)\s*:)' "${DA[@]}" "${X[@]}" "${ROOTS[@]}"
rg -l --pcre2 '<Image\b'"$TB"'\bsource=\{\{\s*uri\s*:' "${JS[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q --pcre2 'from\s+["\x27]expo-image["\x27]' "$f" || rg -H -n --pcre2 '<Image\b' "$f"; done
rg -n --pcre2 'from\s+["\x27]react-native-fast-image["\x27]' "${JS[@]}" "${X[@]}" "${ROOTS[@]}"
rg -n --pcre2 '\boverride\(\s*(?:Target\.)?SIZE_ORIGINAL\b|\bSize\.ORIGINAL\b|\b(?:HashMap|mutableMapOf|LinkedHashMap)<String,\s*Bitmap>' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -l --pcre2 '\bBitmapFactory\.decode(?:File|Stream|Resource|ByteArray)\(' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q --pcre2 'inSampleSize|inJustDecodeBounds' "$f" || rg -H -n --pcre2 '\bBitmapFactory\.decode\w*\(' "$f"; done
rg -H -n --pcre2 '\bUIImage\((?:data|contentsOfFile):' "${SW[@]}" "${X[@]}" "${ROOTS[@]}" | win 2 2 'preparingThumbnail|byPreparingThumbnail|CGImageSourceCreateThumbnailAtIndex' lacks
rg -H -n --pcre2 '\bNSCache<[^>]*>\(\)' "${SW[@]}" "${X[@]}" "${ROOTS[@]}" | rg -v 'countLimit|totalCostLimit' | while IFS=: read -r f l r; do n=$(printf '%s' "$r" | rg -o --pcre2 '\b(?:let|var)\s+\K\w+' | head -1); rg -q --pcre2 "\\b$n\\.(?:countLimit|totalCostLimit)" "$f" || echo "$f:$l:$r"; done

# 6. Startup. 6a Android Application.onCreate with 3+ SDK starts; 6b app modules with no baseline profile; 6c RN/Expo
echo '# 6 Startup. 6a Android Application.onCreate with 3+ SDK starts; 6b app modules with no baseline profile; 6c RN/Ex'
#    inline requires off, whole-library imports; 6d iOS / ObjC static initializers; 6e Flutter 3+ awaits before runApp.
rg -H -n --pcre2 '\bclass\s+\w+\s*:\s*(?:Multidex)?Application\(\)' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | win 0 15 '(?s)(?:\.(?:init|initialize|start|setup|configure)\w*\(.*?){3}' has
rg -l --pcre2 'com\.android\.application|android\.application' -g 'build.gradle*' "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do m=$(dirname "$f"); rg -q --pcre2 'baselineprofile|profileinstaller|dev\.flutter\.flutter-gradle-plugin|com\.facebook\.react\b' "$f" || [ -n "$(rg --files -g 'baseline-prof.txt' "$m")" ] || echo "6b $f: no baseline profile / profileinstaller"; done
rg -n --pcre2 '\binlineRequires\s*:\s*false\b' -g 'metro.config.*' "${X[@]}" "${ROOTS[@]}"; rg -n --pcre2 '^import\s+(?:\w+|\*\s+as\s+\w+)\s+from\s+["\x27](?:lodash|moment|date-fns|rxjs|ramda)["\x27]' "${JS[@]}" "${X[@]}" "${ROOTS[@]}"
rg -n --pcre2 '^\s*\+\s*\(void\)\s*load\b|__attribute__\(\(constructor' "${OC[@]}" "${X[@]}" "${ROOTS[@]}"
rg -H -n --pcre2 '\brunApp\(' "${DA[@]}" "${X[@]}" "${ROOTS[@]}" | win 12 0 '(?s)(?:\bawait\b.*?){3}' has

# 7. Leaks — retained after the owner dies. 7a RN listener / interval in an effect with no release nearby; 7b Flutter
echo '# 7 Leaks — retained after the owner dies. 7a RN listener / interval in an effect with no release nearby; 7b Flutt'
#    controller, subscription or timer field never disposed or cancelled; 7c Android binding not cleared, Context or View
#    in a static, receiver never unregistered; 7d iOS timer target, strong delegate, stored closure or sink on self,
#    discarded block observer token.
rg -l --pcre2 '\buse(?:Layout)?Effect\(|\buseFocusEffect\(|\bcomponentDidMount\b' "${JS[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do
  rg -H -n --pcre2 '(?<!return )\b(?:AppState|Keyboard|Dimensions|Linking|NetInfo|BackHandler|DeviceEventEmitter|AccessibilityInfo|\w+Emitter)\.add(?:Event)?Listener\(|(?<!return )\bnavigation\.addListener\(|\bsetInterval\(' "$f" | win 0 8 '\.remove\(\)|\bclear(?:Interval|Timeout)\(|\bunsubscribe\b|\breturn\s*\(\)\s*=>|\breturn\s+\w+\s*;?\s*$' lacks; done
rg -l --pcre2 '\bextends\s+State<' "${DA[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do
  rg -o --no-filename --pcre2 '\b_\w+(?=\s*=\s*(?:(?:widget\.)?[\w.]+\.listen\(|(?:Text\w*Controller|AnimationController|ScrollController|PageController|TabController|FocusNode|Timer\.periodic)\b))' "$f" | sort -u | while IFS= read -r n; do
    rg -q --pcre2 "\\b$n\\??\\.(?:dispose|cancel)\\(" "$f" || rg -H -n --pcre2 "\\b$n\\s*=\\s*" "$f" | head -1; done; done
rg -H -n --pcre2 '\bprivate\s+var\s+_binding\b' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | win 0 60 '\A(?:(?!\n(?:[\w@]+\s+)*class\s)[\s\S])*?_binding\s*=\s*null' lacks
rg -H -n --pcre2 '^\s*(?:(?:private|internal|public|lateinit)\s+)*(?:var|val)\s+\w+\s*:\s*(?:Activity|Context|View|Fragment|\w+Activity|\w+Fragment)\??\s*(?:=|$)' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | win 8 0 '\bobject\s+\w+|\bcompanion\s+object\b' has
rg -l --pcre2 '\bregisterReceiver\(' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q 'unregisterReceiver' "$f" || rg -H -n --pcre2 '\bregisterReceiver\(' "$f"; done
rg -l --pcre2 '\b(?:Timer\.scheduledTimer\([^)]*target:\s*self|CADisplayLink\(target:\s*self)' "${SW[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q 'invalidate()' "$f" || rg -H -n --pcre2 'target:\s*self' "$f"; done
rg -n --pcre2 '^\s*(?!.*\b(?:weak|unowned)\b)(?:(?:private|public|internal|open|fileprivate)\s+)?var\s+(?!reactNativeDelegate\b)\w*[dD]elegate\s*:\s*\w+\??\s*$|\bself\.\w+\s*=\s*\{(?!\s*\[(?:weak|unowned)\s+self\])[^}]*\bself\.|\.sink\s*\{(?!\s*\[(?:weak|unowned)\s+self\])[^}]*\bself\.|^\s*(?:NotificationCenter\.default|\w*[cC]enter)\.addObserver\(forName:' "${SW[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
