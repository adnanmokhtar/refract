#!/usr/bin/env bash
# mobile-lifecycle-scan.sh [root]: process death, background work, permissions, timeouts, links, push and OTA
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
# Never shipped in a release build: deps, build output, tests, debug source sets, generated code, docs.
X=(-g '!**/{node_modules,Pods,build,.gradle,.dart_tool,.expo,DerivedData,dist,vendor,.cxx}/**' -g '!**/src/{test,androidTest,debug}/**'
   -g '!**/{test,tests,__tests__,__mocks__,mocks,fixtures,__fixtures__,testdata,e2e,integration_test,.maestro,docs,ai}/**'
   -g '!**/*{Tests,UITests}/**' -g '!**/*.{test,spec,stories}.*' -g '!**/*_test.dart' -g '!**/*.{g,freezed,mocks}.dart' -g '!**/app_localizations*.dart' -g '!**/*.{md,mdx,lock,snap,map}')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(//|/\*|\*(\s|/|$)|#(?!\{)|<!--)')
JS=(-g '*.{js,jsx,ts,tsx}'); KT=(-g '*.{kt,java}'); DA=(-g '*.dart'); SW=(-g '*.swift'); MF=(-g 'AndroidManifest.xml')

# 0. Version gates (every rule below is gated on one of these lines) and the CNG check.
echo '# 0 Version gates (every rule below is gated on one of these lines) and the CNG check.'
rg -n --pcre2 '"(?:react-native|expo|react-native-screens|expo-updates|expo-notifications|expo-background-(?:fetch|task)|@react-native-firebase/messaging|@notifee/react-native|react-native-code-push|axios)"\s*:' -g 'package.json' "${X[@]}" "${ROOTS[@]}"
rg -n --pcre2 '^\s+(?:flutter|dio|http|firebase_messaging|workmanager|go_router|permission_handler):\s*["^>=]*\d' -g 'pubspec.yaml' "${ROOTS[@]}"
rg -n --pcre2 '\b(?:targetSdk(?:Version)?|compileSdk(?:Version)?)\b\s*[=:]?\s*(?:\d+|flutter\.\w+)|IPHONEOS_DEPLOYMENT_TARGET|SWIFT_VERSION|"targetSdkVersion"' -g '*.{gradle,kts,pbxproj,xcconfig,json}' "${X[@]}" "${ROOTS[@]}"
rg -n --hidden --pcre2 '^/?(?:android|ios)/?\s*$' -g '.gitignore' "${ROOTS[@]}"

# 1. Process death, restoration, owner-scoped work. 1a Compose input in remember; 1b ViewModel without SavedStateHandle;
echo '# 1 Process death, restoration, owner-scoped work. 1a Compose input in remember; 1b ViewModel without SavedStateHa'
#    1c fragment add in onCreate without a restore guard; 1d RN MainActivity without the screens fragment factory;
#    1e Flutter app without restorationScopeId; 1f setState after await with no mounted check; 1g SwiftUI input
#    with no scene storage; 1h collect without repeatOnLifecycle; 1i GlobalScope.
rg -n --pcre2 '\bremember\s*\{\s*mutableStateOf\(\s*(?:""|TextFieldValue\()' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -n -U --pcre2 'class\s+\w+\s*(?:@Inject\s+constructor\s*)?(?:\((?![^)]*SavedStateHandle)[^)]*\))?\s*:\s*(?:Android)?ViewModel\(' "${KT[@]}" "${X[@]}" "${ROOTS[@]}"
rg -n -U --pcre2 '(?s)\bonCreate\([^)]*Bundle[^)]*\)\s*\{(?:(?!(?i:override)\b|\bfun\s|savedInstanceState\s*[!=]=\s*null).)*?\bbeginTransaction\(\)' "${KT[@]}" "${X[@]}" "${ROOTS[@]}"
rg -l 'ReactActivity\b' -g 'MainActivity.{kt,java}' "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q 'RNScreensFragmentFactory|onCreate\(null\)' "$f" || echo "1d $f"; done
rg -n -U --pcre2 '\b(?:MaterialApp|CupertinoApp|WidgetsApp)(?:\.router)?\((?![^;]*\brestorationScopeId\b)' "${DA[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -n -U --pcre2 'await [^;]+;\s*\n\s*setState\(' "${DA[@]}" "${X[@]}" "${ROOTS[@]}"
rg -l --pcre2 '\b(?:TextField|TextEditor|SecureField)\(' "${SW[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q '@SceneStorage|NavigationPath|stateRestorationActivity|restorationIdentifier' "$f" || rg -H -n --pcre2 '@State\s+(?:private\s+)?var\s+\w+\s*(?::\s*String\s*)?=\s*""' "$f"; done
rg -n --pcre2 'lifecycleScope\.launch(?:When\w+)?\s*\{(?!.*(?:repeatOnLifecycle|flowWithLifecycle)).*\.collect\b' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -n --pcre2 '\bGlobalScope\.(?:launch|async)\b' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"

# 2. Background work. 2a <service> with no FGS type; 2b dataSync/mediaProcessing FGS class with no onTimeout;
echo '# 2 Background work. 2a <service> with no FGS type; 2b dataSync/mediaProcessing FGS class with no onTimeout;'
#    2c FGS started from BOOT_COMPLETED; 2d exact alarm with no capability check; 2e wake lock with no timeout;
#    2f iOS BGTask ids, plist vs register (constants resolved; duplicates kill the app); 2g Expo task API;
#    2h Flutter background entry points without @pragma('vm:entry-point').
rg -o --no-filename --pcre2 '<service\b(?![^>]*foregroundServiceType)[^>]*?android:name="[\w.]*?\K\w+(?=")' "${MF[@]}" "${X[@]}" "${ROOTS[@]}" | sort -u | while IFS= read -r c; do
  rg -l --pcre2 "\bclass\s+$c\b" "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q -U --pcre2 "(?s)\bclass\s+$c\b(?:(?!\n(?:[\w@]+\s+)*class\s).)*?\bstartForeground\(" "$f" && echo "2a $c $f"; done; done
rg -o --no-filename -U --pcre2 '<service\b(?=[^>]*foregroundServiceType="[^"]*(?:dataSync|mediaProcessing))[^>]*?android:name="[\w.]*?\K\w+(?=")' "${MF[@]}" "${X[@]}" "${ROOTS[@]}" | sort -u | while IFS= read -r c; do
  rg -l --pcre2 "\bclass\s+$c\b" "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q -U --pcre2 "(?s)\bclass\s+$c\b(?:(?!\n(?:[\w@]+\s+)*class\s).)*?\bonTimeout\(" "$f" || echo "2b $c $f"; done; done
rg -l 'BOOT_COMPLETED' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -H -n 'startForegroundService\(' "$f"; done
rg -l --pcre2 '\bset(?:Exact(?:AndAllowWhileIdle)?|AlarmClock)\(' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q 'canScheduleExactAlarms' "$f" || echo "2d $f"; done
rg -l --pcre2 '\bnewWakeLock\(|\bWakeLock\b' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -H -n --pcre2 '\.acquire\(\s*\)' "$f"; done
P=$(rg -o --no-filename -U --pcre2 '(?s)BGTaskSchedulerPermittedIdentifiers</key>\s*<array>.*?</array>' -g 'Info.plist' "${X[@]}" "${ROOTS[@]}" | rg -o --pcre2 '(?<=<string>)[^<]+' | sort -u)
R=$( { rg -o --no-filename --pcre2 'forTaskWithIdentifier:\s*"\K[^"]+' "${SW[@]}" "${X[@]}" "${ROOTS[@]}"
      rg -o --no-filename --pcre2 'forTaskWithIdentifier:\s*(?:\w+\.)*\K[a-z]\w*(?=\s*,)' "${SW[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r n; do
        rg -o --no-filename --pcre2 "\b(?:let|var)\s+$n\s*(?::\s*String\s*)?=\s*\"\K[^\"]+" "${SW[@]}" "${X[@]}" "${ROOTS[@]}"; done; } | sort)
comm -3 <(printf '%s\n' "$P") <(printf '%s\n' "$R" | sort -u) | awk -F'\t' '$1 != "" { print "2f permitted-no-handler " $1; next } { print "2f registered-not-permitted " $2 }'; printf '%s\n' "$R" | uniq -d | sed 's/^/2f registered-twice /'
rg -n --pcre2 '"expo-background-fetch"\s*:' -g 'package.json' "${ROOTS[@]}"; rg -n --pcre2 '^\s+TaskManager\.defineTask\(' "${JS[@]}" "${X[@]}" "${ROOTS[@]}"
rg -o --no-filename --pcre2 '(?:Workmanager\(\)\.initialize|onBackgroundMessage|onStart:)\(?\s*\K[a-zA-Z_]\w*(?=\s*[,)])' "${DA[@]}" "${X[@]}" "${ROOTS[@]}" | sort -u | while IFS= read -r n; do
  rg -q -U --pcre2 "@pragma\(\s*'vm:entry-point'\s*\)\s*\n(?:[\w<>?,]+\s+)*$n\s*\(" "${DA[@]}" "${X[@]}" "${ROOTS[@]}" || echo "2h $n has no @pragma('vm:entry-point')"; done

# 3. Permissions. 3a iOS purpose string missing for an API in use (Info.plist, build settings, Expo config);
echo '# 3 Permissions. 3a iOS purpose string missing for an API in use (Info.plist, build settings, Expo config);'
#    3b request in an entry file at launch; 3c roots with requests and no permanently-denied path;
#    3d permission state persisted; 3e Android POST_NOTIFICATIONS / partial-photo declarations.
while IFS='~' read -r api key; do for r in "${ROOTS[@]}"; do   # per root: one app's Info.plist never covers another's API use
  rg -q --pcre2 "$api" -g '*.{swift,m,mm}' "${X[@]}" "$r" || continue
  rg -q "$key" -g 'Info.plist' -g '*.{pbxproj,xcconfig}' -g 'app.{json,config.js,config.ts}' "${X[@]}" "$r" || echo "3a $r: $key missing; used at $(rg -l --pcre2 "$api" -g '*.{swift,m,mm}' "${X[@]}" "$r" | head -3 | tr '\n' ' ')"
done; done <<'MAP'
\bAVCaptureDevice\b~NSCameraUsageDescription
\brequestWhenInUseAuthorization\(~NSLocationWhenInUseUsageDescription
\brequestAlwaysAuthorization\(~NSLocationAlwaysAndWhenInUseUsageDescription
\bPHPhotoLibrary\.(?:requestAuthorization|authorizationStatus)~NSPhotoLibraryUsageDescription
\bCNContactStore\b~NSContactsUsageDescription
\bAVAudio(?:Recorder|Session\.sharedInstance\(\)\.requestRecordPermission)~NSMicrophoneUsageDescription
\bLAContext\b~NSFaceIDUsageDescription
\bCBCentralManager\b~NSBluetoothAlwaysUsageDescription
\bATTrackingManager\b~NSUserTrackingUsageDescription
\bEKEventStore\b~NSCalendarsFullAccessUsageDescription
\bSFSpeechRecognizer\b~NSSpeechRecognitionUsageDescription
\bCMMotionActivityManager\b~NSMotionUsageDescription
MAP
RQ='\b(?:requestPermissions?|request(?:Foreground|Background)?Permissions(?:Async)?|requestAuthorization|requestWhenInUseAuthorization|requestAlwaysAuthorization|requestAccess|PermissionsAndroid\.request(?:Multiple)?|request(?=\(PERMISSIONS\.)|Permission\.\w+\.request)\s*\('
rg -n --pcre2 "$RQ" -g '{MainActivity,*Application,AppDelegate,SceneDelegate}.{kt,java,swift}' -g '{App,_layout}.{js,jsx,ts,tsx}' -g 'main.dart' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
for r in "${ROOTS[@]}"; do n=$(rg -n --pcre2 "$RQ" "${X[@]}" "$r" | "${NC[@]}" | wc -l | tr -d ' ')
  [ "$n" -gt 0 ] && ! rg -q --pcre2 'shouldShowRequestPermissionRationale|ACTION_APP(?:LICATION_DETAILS|_NOTIFICATION)_SETTINGS|open(?:App|System|Notification)?Settings|AppSettings\.open|canAskAgain|[pP]ermanentlyDenied|RESULTS\.BLOCKED|open(?:Notification)?SettingsURLString' "${X[@]}" "$r" && echo "3c $r: $n request line(s), no permanently-denied path"; done
rg -n -i --pcre2 '(?:permission|granted|authori[sz])\w*.{0,40}(?:putBoolean|setBool|AsyncStorage\.setItem|UserDefaults|prefs\.set)|(?:putBoolean|setBool|AsyncStorage\.setItem|UserDefaults\.standard\.set|\.set(?:Bool|String)?)\(\s*["\x27]\w*(?:permission|granted|authori[sz])' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -l --pcre2 'READ_MEDIA_(?:IMAGES|VIDEO)' "${MF[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q 'READ_MEDIA_VISUAL_USER_SELECTED' "$f" || echo "3e partial-photo $f"; done
rg -l --pcre2 '\bNotification(?:Compat)?\.Builder\(|FirebaseMessagingService\b' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do m=${f%%/src/main/*}; rg -q 'POST_NOTIFICATIONS' "${X[@]}" "$m" || echo "3e no POST_NOTIFICATIONS in $m ($f)"; done | sort -u

# 4. Network timeouts. 4a axios instance with no timeout; 4b fetch with no signal; 4c dio / http with no timeout;
echo '# 4 Network timeouts. 4a axios instance with no timeout; 4b fetch with no signal; 4c dio / http with no timeout;'
#    4d a timeout set to zero (OkHttp, URLSession) and HttpURLConnection / Ktor with none; 4e .then with no .catch.
rg -n -U --pcre2 '\baxios\.create\(\s*(?:\)|\{(?![^}]*\btimeout\b)[^}]*\}\s*\))' "${JS[@]}" "${X[@]}" "${ROOTS[@]}"; rg -n --pcre2 '\bdefaults\.timeout\b' "${JS[@]}" "${X[@]}" "${ROOTS[@]}"
rg -n -U --pcre2 '(?<![.\w])fetch\((?![^)]*\bsignal\b)' "${JS[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -n -U --pcre2 '\bDio\(\s*(?:\)|BaseOptions\((?![^;]*(?:connectTimeout|receiveTimeout)))|\bhttp\.(?:get|post|put|patch|delete|head|read)\((?![^;]*\.timeout\()' "${DA[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -n --pcre2 '\b(?:connect|read|write|call)Timeout\(\s*(?:0L?\s*,|Duration\.ZERO\b|0\.(?:seconds|milliseconds)\b)|\btimeoutIntervalFor(?:Request|Resource)\s*=\s*0\b' "${KT[@]}" "${SW[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -l --pcre2 '\bopenConnection\(\)|\bHttpClient\(' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q --pcre2 'setConnectTimeout|setReadTimeout|connectTimeout\s*=|readTimeout\s*=|HttpTimeout|OkHttpClient' "$f" || echo "4d $f"; done
rg -n -U --pcre2 '\b(?:fetch\w*|\w*[aA]pi\.\w+)\([^;]*?\)\s*\.then\((?![^;]*\.catch\()' "${JS[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"

# 5. Deep-link payloads. 5a link params parsed with a throwing call; 5b Expo +native-intent with no try;
echo '# 5 Deep-link payloads. 5a link params parsed with a throwing call; 5b Expo +native-intent with no try;'
#    5c link entry points and routers with no redirect (read against auth hydration); 5d routed to security.
rg -n --pcre2 'getQueryParameter\([^)]*\)!!|getStringExtra\([^)]*\)!!|getQueryParameter\([^)]*\)\S*\.to(?:Int|Long|Double)\(\)|\bint\.parse\([^)]*(?:pathParameters|queryParameters)|(?:pathParameters|queryParameters)\[[^\]]+\]!|JSON\.parse\([^)]*(?:url|params|query|link)|\bInt\([^)]*(?:queryItems|url|components)[^)]*\)!|queryItems\?\.first\([^)]*\)\??!' -i "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -l . -g '+native-intent.{js,jsx,ts,tsx}' "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q '\btry\s*\{' "$f" || echo "5b $f"; done
rg -n --pcre2 '\bgetInitialURL\(|Linking\.addEventListener\(\s*["\x27]url|\buseURL\(|\.onOpenURL\b|openURLContexts|\bonNewIntent\(|\bgetInitialLink\(|\buriLinkStream\b' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -n -U --pcre2 '\bGoRouter\((?![^;]*\bredirect\s*:)' "${DA[@]}" "${X[@]}" "${ROOTS[@]}"
rg -n -U --multiline-dotall --pcre2 '<intent-filter(?![^>]*autoVerify="true")[^>]*>(?:(?!</intent-filter>).)*?android:scheme="https?"' "${MF[@]}" "${X[@]}" "${ROOTS[@]}"; rg -n -U --multiline-dotall --pcre2 '<intent-filter\b(?:(?!</intent-filter>).)*?\K<data\b[^>]*android:scheme="(?!https?")[^"]+"' "${MF[@]}" "${X[@]}" "${ROOTS[@]}"; rg -n --pcre2 '<key>CFBundleURLSchemes</key>|"scheme"\s*:' -g 'Info.plist' -g 'app.json' "${X[@]}" "${ROOTS[@]}"

# 6. Push. 6a roots with a push SDK and no token-refresh hook; 6b logout with no token delete; 6c tap handler with no
echo '# 6 Push. 6a roots with a push SDK and no token-refresh hook; 6b logout with no token delete; 6c tap handler with '
#    cold-start read; 6d RNFB background handler outside index; 6e no Android channel; 6f iOS delegate with no
#    willPresent / Expo with no handler; 6g aps-environment per entitlements file; 6h legacy FCM error codes.
for r in "${ROOTS[@]}"; do rg -q --pcre2 '^\s+firebase_messaging:|"(?:@react-native-firebase/messaging|expo-notifications)"\s*:' -g 'pubspec.yaml' -g 'package.json' "$r" || rg -q --pcre2 'FirebaseMessagingService|registerForRemoteNotifications\(' "${KT[@]}" "${SW[@]}" "${X[@]}" "$r" || continue
  rg -q --pcre2 'onNewToken|onTokenRefresh|addPushTokenListener|didReceiveRegistrationToken|didRegisterForRemoteNotificationsWithDeviceToken' "${X[@]}" "$r" || echo "6a $r: no token-refresh hook"
  rg -q --pcre2 'onNotificationOpenedApp|onMessageOpenedApp|addNotificationResponseReceivedListener' "${X[@]}" "$r" && ! rg -q --pcre2 'getInitialNotification|getInitialMessage|useLastNotificationResponse|getLastNotificationResponse' "${X[@]}" "$r" && echo "6c $r: tap handler with no cold-start read"
  rg -q --pcre2 '\bNotification(?:Compat)?\.Builder\(|expo-notifications|@notifee' "${X[@]}" "$r" && ! rg -q --pcre2 'createNotificationChannel|NotificationChannel(?:Compat)?\(|setNotificationChannelAsync|createChannel\(|AndroidNotificationChannel' "${X[@]}" "$r" && echo "6e $r: notifications posted, no channel created"
  rg -q '"expo-notifications"' -g 'package.json' "$r" && ! rg -q 'setNotificationHandler' "${X[@]}" "$r" && echo "6f $r: expo-notifications with no setNotificationHandler"
  rg -l -i --pcre2 '\b(?:fun|func|function|Future<void>|const|def)\s+(?:log_?out|sign_?out)\b' "${X[@]}" "$r" | while IFS= read -r f; do rg -q -i --pcre2 'deleteToken|unregisterForNotificationsAsync|unregisterForRemoteNotifications|DELETE[^\n]*(?:device|push)[-_]?token|remove(?:Device|Push)Token' "$f" || echo "6b $f"; done; done
rg -l 'setBackgroundMessageHandler' "${JS[@]}" -g '!index.{js,ts}' "${X[@]}" "${ROOTS[@]}"; rg -n --pcre2 'onBackgroundMessage\(\s*(?:\(|async\b|\w+\s*=>)' "${DA[@]}" "${X[@]}" "${ROOTS[@]}"
rg -l 'UNUserNotificationCenterDelegate' "${SW[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q 'willPresent' "$f" || echo "6f $f"; done; rg -n '\bshouldShowAlert\b' "${JS[@]}" "${X[@]}" "${ROOTS[@]}"
rg -n -A1 'aps-environment' -g '*.entitlements' "${ROOTS[@]}"; rg -n 'CODE_SIGN_ENTITLEMENTS' -g '*.pbxproj' "${ROOTS[@]}"
rg -n --pcre2 '\b(?:NotRegistered|InvalidRegistration|MismatchSenderId)\b|fcm\.googleapis\.com/fcm/send\b' "${X[@]}" .

# 7. OTA. 7a expo-updates with no runtimeVersion; 7b self-hosted updates with no code signing; 7c launch policy;
echo '# 7 OTA. 7a expo-updates with no runtimeVersion; 7b self-hosted updates with no code signing; 7c launch policy;'
#    7d CodePush with no self-hosted server.
for r in "${ROOTS[@]}"; do rg -q '"expo-updates"' -g 'package.json' "$r" || continue; c=$(rg --files -g 'app.{json,config.js,config.ts}' "$r" | head -1)
  [ -n "$c" ] || { echo "7a $r: expo-updates, no app config"; continue; }
  rg -q 'runtimeVersion' "$c" || echo "7a $c: no runtimeVersion"
  rg -q --pcre2 '"url"\s*:\s*"https://(?!u\.expo\.dev)' "$c" && ! rg -q 'codeSigningCertificate' "$c" && echo "7b $c: self-hosted updates url, no codeSigningCertificate"
  rg -H -n --pcre2 '"checkAutomatically"\s*:\s*"(?:NEVER|ON_ERROR_RECOVERY)"|"fallbackToCacheTimeout"\s*:\s*[1-9]' "$c"; done
rg -n --pcre2 '\b(?:checkForUpdateAsync|fetchUpdateAsync|reloadAsync)\(' "${JS[@]}" "${X[@]}" "${ROOTS[@]}"
for r in "${ROOTS[@]}"; do rg -q '"react-native-code-push"' -g 'package.json' "$r" && ! rg -q --pcre2 'CodePushServerUrl|CodePushServerURL' "$r" && echo "7d $r: react-native-code-push, no self-hosted server URL"; done; rg --files -g 'shorebird.yaml' "${ROOTS[@]}"
