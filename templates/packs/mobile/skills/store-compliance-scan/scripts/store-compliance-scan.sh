#!/usr/bin/env bash
# store-compliance-scan.sh [root]: privacy manifests, purpose strings, tracking, deletion, login, target SDK, 16 KB pages, data forms and purchases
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
SRC=(-g '*.{js,jsx,ts,tsx,kt,java,dart,swift,m,mm}'); NAT=(-g '*.{swift,m,mm}'); CFG=(-g 'package.json' -g 'pubspec.yaml' -g '*.{gradle,kts,toml}' -g '{Podfile,Package.swift}')
IROOTS=(); AROOTS=(); for r in "${ROOTS[@]}"; do E=0; rg -q --pcre2 '"expo"\s*:' -g 'package.json' "$r" && E=1
  { [ $E = 1 ] || [ -d "$r/ios" ] || rg --files -g '**/*.xcodeproj/project.pbxproj' "$r" | rg -q .; } && IROOTS+=("$r")
  { [ $E = 1 ] || [ -d "$r/android" ] || rg --files -g '**/src/main/AndroidManifest.xml' "$r" | rg -q .; } && AROOTS+=("$r"); done
printf 'today %s · ios: %s · android: %s\n' "$(date +%F)" "${IROOTS[*]:-none}" "${AROOTS[*]:-none}"
# The app's merged manifest (release variant, one ABI copy) is git-ignored build output: name it explicitly. None → every
# manifest row is source-only (tier A unreached).
MM=(); while IFS= read -r f; do MM+=("$f"); done < <(rg --files --no-ignore -g '**/intermediates/merged_manifests/**/AndroidManifest.xml' "${ROOTS[@]}" | rg --pcre2 '/release/' | awk -F/intermediates/ '!seen[$1]++')
printf 'merged %s\n' "${MM[@]:-none (source manifests only)}"
AM=("${MM[@]}"); [ ${#MM[@]} -gt 0 ] || while IFS= read -r f; do AM+=("$f"); done < <(rg --files -g '**/src/main/AndroidManifest.xml' "${X[@]}" "${ROOTS[@]}")

# 0. Versions the gates key on (the Gradle project root may sit one level above an app module).
echo '# 0 Versions the gates key on (the Gradle project root may sit one level above an app module).'
GROOTS=(); for r in "${ROOTS[@]}"; do if [ -f "${r%/*}/settings.gradle" ] || [ -f "${r%/*}/settings.gradle.kts" ]; then GROOTS+=("${r%/*}"); else GROOTS+=("$r"); fi; done
rg -n --pcre2 '"(?:expo|react-native|expo-build-properties|react-native-iap|expo-iap|react-native-purchases)"\s*:' -g 'package.json' "${X[@]}" "${ROOTS[@]}"
rg -n --pcre2 '^\s+(?:flutter|in_app_purchase\w*|purchases_flutter):\s*["^>=]*\d' -g 'pubspec.yaml' "${ROOTS[@]}"

# 1. Privacy manifest. 1a an iOS root that uses a required-reason API family and ships no manifest (nor Expo
echo '# 1 Privacy manifest. 1a an iOS root that uses a required-reason API family and ships no manifest (nor Expo'
#    ios.privacyManifests); 1b a family used in native code and absent from every manifest of the root; 1c SDKs on
#    Apple's list declared directly (read the locked version: it must ship its own signed manifest).
for r in "${IROOTS[@]}"; do PM=$(rg --files -g 'PrivacyInfo.xcprivacy' "${X[@]}" "$r"; rg -l 'privacyManifests' -g 'app.{json,config.js,config.ts}' "$r")
  while IFS='~' read -r cat api; do U=$(rg -l --pcre2 "$api" "${NAT[@]}" "${X[@]}" "$r" | head -3 | tr '\n' ' '); [ -n "$U" ] || continue
    if [ -z "$PM" ]; then echo "1a $r: no privacy manifest; $cat used in $U"
    else printf '%s\n' "$PM" | while IFS= read -r m; do rg -q "NSPrivacyAccessedAPICategory$cat" "$m" && echo ok; done | rg -q . || echo "1b $r: $cat used in $U, not declared in $(echo $PM | tr '\n' ' ')"; fi; done <<'MAP'
UserDefaults~\b(?:UserDefaults|NSUserDefaults)\b|@AppStorage\b
FileTimestamp~\.(?:creationDate|modificationDate|fileModificationDate|contentModificationDate)(?:Key)?\b|\b(?:getattrlist\w*|fgetattrlist|fstat|fstatat|lstat)\(|\bstat\(
SystemBootTime~\bsystemUptime\b|\bmach_absolute_time\(
DiskSpace~\bvolume(?:Available|Total)Capacity\w*|\bsystem(?:Free)?Size\b|\b(?:statv?fs|fstatv?fs)\(|NSFileSystem(?:Free)?Size
ActiveKeyboards~\bactiveInputModes\b
MAP
done
rg -n --pcre2 "^\s*pod\s+'(?:Firebase\w*|GoogleSignIn|Google-Mobile-Ads-SDK|FBSDK\w*|Alamofire|AFNetworking|Kingfisher|SDWebImage|RealmSwift|lottie-ios|OneSignal\w*)'|^\s+(?:sqflite|shared_preferences|path_provider|url_launcher|image_picker|webview_flutter|flutter_inappwebview|flutter_local_notifications|device_info_plus|package_info_plus|connectivity_plus|share_plus|file_picker|geolocator|fluttertoast|wakelock\w*|firebase_\w+):\s" -g 'Podfile' -g 'pubspec.yaml' "${IROOTS[@]:-/dev/null}"

# 2. Declarations vs use. 2a purpose strings blank or placeholder (Info.plist, build settings, Expo config); 2b a purpose
echo '# 2 Declarations vs use. 2a purpose strings blank or placeholder (Info.plist, build settings, Expo config); 2b a p'
#    string declared with no API and no plugin that needs it; 2c restricted or declaration-form Android permissions in the
#    merged manifest (else the source), with the remove marker if any; 2d foreground-service types to declare in Play Console.
rg -n -U --pcre2 '<key>(NS\w+UsageDescription)</key>\s*<string>\s*(?:TODO\w*|TBD|FIXME|\$\(PRODUCT_NAME\)[^<]{0,20}|[^<]{0,12})\s*</string>|<key>NS\w+UsageDescription</key>\s*<string/>' -g 'Info.plist' "${X[@]}" "${IROOTS[@]:-/dev/null}"
rg -n --pcre2 '"?(?:INFOPLIST_KEY_)?NS\w+UsageDescription"?\s*[:=]\s*"(?:\s*|TODO[^"]*|TBD|[^"]{0,12})"' -g '*.{pbxproj,xcconfig}' -g 'app.{json,config.js,config.ts}' "${X[@]}" "${IROOTS[@]:-/dev/null}"
for r in "${IROOTS[@]}"; do while IFS='~' read -r key api dep; do rg -q "$key" -g 'Info.plist' -g '*.{pbxproj,xcconfig}' -g 'app.{json,config.js,config.ts}' "${X[@]}" "$r" || continue
  rg -q --pcre2 "$api" "${NAT[@]}" "${X[@]}" "$r" || rg -q --pcre2 "$dep" "${CFG[@]}" "${X[@]}" "$r" || echo "2b $r: $key declared, no API or plugin uses it"; done <<'MAP'
NSCameraUsageDescription~\bAVCaptureDevice\b|UIImagePickerController|\bVNDocumentCamera~\b(?:camera|image_picker|mobile_scanner|qr_code_scanner|expo-camera|expo-image-picker|react-native-vision-camera|react-native-image-picker|expo-barcode-scanner)\b
NSMicrophoneUsageDescription~\bAVAudio(?:Recorder|Session|Engine)\b|SFSpeechRecognizer~\b(?:record|flutter_sound|speech_to_text|camera|expo-av|expo-audio|react-native-vision-camera|react-native-audio-recorder-player)\b
NSPhotoLibraryUsageDescription~\bPHPhotoLibrary\b|PHPicker|UIImagePickerController~\b(?:image_picker|photo_manager|expo-image-picker|expo-media-library|react-native-image-picker|@react-native-camera-roll)\b
NSContactsUsageDescription~\bCNContactStore\b~\b(?:flutter_contacts|contacts_service|expo-contacts|react-native-contacts)\b
NSLocationWhenInUseUsageDescription~\bCLLocationManager\b|requestWhenInUseAuthorization~\b(?:geolocator|location|expo-location|react-native-geolocation-service|@react-native-community/geolocation)\b
NSFaceIDUsageDescription~\bLAContext\b~\b(?:local_auth|expo-local-authentication|react-native-biometrics|react-native-keychain)\b
NSBluetoothAlwaysUsageDescription~\bCBCentralManager\b|CBPeripheralManager~\b(?:flutter_blue\w*|react-native-ble-\w+|react-native-ble-plx)\b
NSUserTrackingUsageDescription~\bATTrackingManager\b~\b(?:app_tracking_transparency|expo-tracking-transparency|react-native-tracking-transparency)\b
NSCalendarsFullAccessUsageDescription~\bEKEventStore\b~\b(?:device_calendar|expo-calendar|react-native-calendar-events)\b
MAP
done
RP='QUERY_ALL_PACKAGES|MANAGE_EXTERNAL_STORAGE|ACCESS_BACKGROUND_LOCATION|READ_MEDIA_(?:IMAGES|VIDEO)|USE_EXACT_ALARM|REQUEST_INSTALL_PACKAGES|(?:READ|RECEIVE|SEND)_SMS|(?:READ|WRITE)_CALL_LOG|PROCESS_OUTGOING_CALLS|BIND_ACCESSIBILITY_SERVICE|BIND_VPN_SERVICE|USE_FULL_SCREEN_INTENT|permission\.health\.\w+|BODY_SENSORS\w*'
[ ${#AM[@]} -eq 0 ] || rg -H -n --no-ignore --pcre2 "<uses-permission[^>]*android:name=\"[\w.]*\.(?:$RP)\"(?![^>]*tools:node=\"remove\")" "${AM[@]}"
[ ${#AM[@]} -eq 0 ] || rg -o --no-ignore --no-filename --pcre2 'foregroundServiceType="\K[^"]+' "${AM[@]}" | tr '|' '\n' | sort | uniq -c | sed 's/^/2d fgs type /'

# 3. Tracking. 3a an iOS root reading the IDFA or linking an ad/attribution SDK with no ATT request; 3b ATT requested
echo '# 3 Tracking. 3a an iOS root reading the IDFA or linking an ad/attribution SDK with no ATT request; 3b ATT request'
#    with no NSUserTrackingUsageDescription; 3c a manifest saying NSPrivacyTracking false beside such an SDK;
#    3d Android code reading the advertising ID while the manifest removes AD_ID.
AD='\bASIdentifierManager\b|\badvertisingIdentifier\b|google_mobile_ads|react-native-google-mobile-ads|Google-Mobile-Ads-SDK|play-services-ads|FBSDKCoreKit|facebook_app_events|react-native-fbsdk-next|appsflyer|react-native-adjust|adjust_sdk|AppLovin|applovin_max|unity_ads'
ATT='ATTrackingManager|requestTrackingAuthorization|app_tracking_transparency|expo-tracking-transparency|react-native-tracking-transparency|requestTrackingPermission'
for r in "${IROOTS[@]}"; do rg -q -i --pcre2 "$AD" "${SRC[@]}" "${CFG[@]}" "${X[@]}" "$r" || continue
  rg -q --pcre2 "$ATT" "${SRC[@]}" "${CFG[@]}" "${X[@]}" "$r" || echo "3a $r: IDFA or ad SDK, no ATT request ($(rg -l -i --pcre2 "$AD" "${SRC[@]}" "${CFG[@]}" "${X[@]}" "$r" | head -2 | tr '\n' ' '))"
  rg -q --pcre2 "$ATT" "${SRC[@]}" "${CFG[@]}" "${X[@]}" "$r" && ! rg -q --pcre2 'NSUserTrackingUsageDescription|userTrackingPermission' -g 'Info.plist' -g '*.{pbxproj,xcconfig}' -g 'app.{json,config.js,config.ts}' "${X[@]}" "$r" && echo "3b $r: ATT requested, no NSUserTrackingUsageDescription"
  rg -l -U --pcre2 'NSPrivacyTracking</key>\s*<false/>|"NSPrivacyTracking"\s*:\s*false' -g 'PrivacyInfo.xcprivacy' -g 'app.{json,config.js,config.ts}' "${X[@]}" "$r" | sed 's/^/3c tracking declared false beside an ad SDK: /'; done
for r in "${AROOTS[@]}"; do rg -q --pcre2 '\bAdvertisingIdClient\b|getAdvertisingIdInfo' "${SRC[@]}" "${X[@]}" "$r" && rg -q --pcre2 'AD_ID"[^>]*tools:node="remove"' "${MF[@]}" "${X[@]}" "$r" && echo "3d $r: advertising ID read, AD_ID removed from the manifest"; done

# 4. Account duties. 4a account creation with no in-app deletion path (Sign in with Apple token revocation is read, not
echo '# 4 Account duties. 4a account creation with no in-app deletion path (Sign in with Apple token revocation is read,'
#    grepped: it is usually server-side); 4c sign-in on Android with no Restore Credentials (Play, from April 2027).
SU='\bsign_?[uU]p\w*\s*\(|\bregister(?:User|Account)\s*\(|\bcreateUserWithEmailAndPassword\b|\bcreate(?:User|Account)\w*\s*\(|["\x27/](?:auth/)?(?:signup|sign-up|register)["\x27/?]'
DEL='(?i)delete_?(?:my_?)?account|delete_?user|remove_?account|close_?account|account/delete|currentUser!?\??\.delete\(|\buser\.delete\(|\.delete\(\s*["\x27`]/(?:me|account|users?)\b|DELETE[^\n]{0,40}/(?:me|account|users?)\b'
for r in "${ROOTS[@]}"; do rg -q --pcre2 "$SU" "${SRC[@]}" "${X[@]}" "$r" || continue
  rg -q --pcre2 "$DEL" "${SRC[@]}" "${X[@]}" "$r" || echo "4a $r: account creation ($(rg -l --pcre2 "$SU" "${SRC[@]}" "${X[@]}" "$r" | sort | head -2 | tr '\n' ' ')), no deletion path"
  done
for r in "${AROOTS[@]}"; do rg -q --pcre2 "$SU|\bsign_?[iI]n\w*\s*\(|\blogin\w*\s*\(" "${SRC[@]}" "${X[@]}" "$r" && ! rg -q --pcre2 'RestoreCredential|createRestoreCredential|GetRestoreCredentialOption' "${SRC[@]}" "${X[@]}" "$r" && echo "4c $r: sign-in, no Restore Credentials (Play requirement from 2027-04)"; done

# 5. Login 4.8. 5a an iOS root offering a third-party login with no Sign in with Apple or other equivalent option (verify).
echo '# 5 Login 4.8. 5a an iOS root offering a third-party login with no Sign in with Apple or other equivalent option ('
for r in "${IROOTS[@]}"; do rg -q --pcre2 '\bGIDSignIn\b|google_sign_in|@react-native-google-signin|FBSDKLoginKit|flutter_facebook_auth|react-native-fbsdk-next|expo-auth-session/providers/(?:google|facebook)|\bLineSDK\b' "${SRC[@]}" "${CFG[@]}" "${X[@]}" "$r" &&
  ! rg -q --pcre2 'ASAuthorizationAppleIDProvider|sign_in_with_apple|expo-apple-authentication|apple-authentication|SignInWithAppleButton|AppleAuthProvider|OAuthProvider\(\s*["\x27]apple\.com' "${SRC[@]}" "${CFG[@]}" "${X[@]}" "$r" && echo "5a $r: third-party login, no Sign in with Apple or equivalent (verify 4.8)"; done

# 6. Target and build SDK. 6a the target per Android root (merged first); 6b the iOS deployment target; 6c the Xcode that
echo '# 6 Target and build SDK. 6a the target per Android root (merged first); 6b the iOS deployment target; 6c the Xcod'
#    builds uploads (CI, Fastlane, EAS); 6d Wear OS / Automotive markers, whose floor is 35, not 36.
[ ${#MM[@]} -eq 0 ] || rg -H -n -o --no-ignore --pcre2 'android:targetSdkVersion="\d+"' "${MM[@]}"
rg -n --pcre2 '\btargetSdk(?:Version)?\b\s*[=:]?\s*(?:\d+|flutter\.\w+|libs\.\S+)|"targetSdkVersion"\s*:\s*\d+' -g '*.{gradle,kts,toml}' -g 'app.{json,config.js,config.ts}' "${X[@]}" "${GROOTS[@]}"
rg -n --pcre2 'IPHONEOS_DEPLOYMENT_TARGET\s*=\s*[\d.]+|^\s*platform\s+:ios\s*,\s*["\x27][\d.]+|"deploymentTarget"\s*:\s*"[\d.]+"' -g '*.{pbxproj,xcconfig}' -g 'Podfile' -g 'app.{json,config.js,config.ts}' "${X[@]}" "${IROOTS[@]:-/dev/null}"
rg -n --hidden --pcre2 'xcode-version:\s*["\x27]?[\d.]+|\bxcodes?\(\s*version:\s*"[\d.]+|\bxcversion\(\s*version:\s*"[\d.]+|Xcode_[\d.]+\.app|"image"\s*:\s*"[^"]*(?:macos|xcode)[^"]*"|^\s*(?:runs-on|xcode):\s*["\x27]?(?:macos-\d+|[\d.]+)' -g '.github/workflows/*.{yml,yaml}' -g '{Fastfile,eas.json,codemagic.yaml,bitrise.yml,.xcode-version}' -g '!**/node_modules/**' .
[ ${#AM[@]} -eq 0 ] || rg -H -n --no-ignore --pcre2 'android\.hardware\.type\.(?:watch|automotive)|com\.google\.android\.gms\.car\.application' "${AM[@]}"

# 7. 16 KB pages. 7a the AGP version (needs >= 8.5.1); 7b the NDK version (r28 aligns by default; older needs the
echo '# 7 16 KB pages. 7a the AGP version (needs >= 8.5.1); 7b the NDK version (r28 aligns by default; older needs the'
#    max-page-size flags); 7c prebuilt .so files shipped from the repo — the probe decides each.
rg -n --pcre2 'com\.android\.tools\.build:gradle:[\d.]+|id\s*\(?\s*["\x27]com\.android\.(?:application|library)["\x27]\s*\)?\s*version\s*["\x27][\d.]+|^\s*(?:agp|androidGradlePlugin|android-gradle-plugin)\s*=\s*["\x27][\d.]+' -g '*.{gradle,kts,toml}' "${X[@]}" "${GROOTS[@]}"
rg -n --pcre2 '\bndkVersion\b\s*[=:]?\s*["\x27]?[\d.]+|max-page-size=16384' -g '*.{gradle,kts,txt,mk,cmake}' "${X[@]}" "${GROOTS[@]}"
rg --files -g '*.so' -g '!**/{node_modules,build,.gradle,.cxx,Pods}/**' "${AROOTS[@]:-/dev/null}" | sed 's/^/7c prebuilt native library: /'

# 8. Data declarations vs SDKs. 8a data-collecting SDKs (the inventory the judge reconciles against App Privacy and Data
echo '# 8 Data declarations vs SDKs. 8a data-collecting SDKs (the inventory the judge reconciles against App Privacy and'
#    safety) — npm / pub names, pods, Gradle coordinates (`group:artifact`), scoped and `react-native-` wrappers; 8b a
#    manifest whose collected-data list is empty beside such an SDK; 8c Data safety exports kept in the repo.
SDK='firebase[_-]?analytics|FirebaseAnalytics|firebase_crashlytics|FirebaseCrashlytics|@react-native-firebase/(?:analytics|crashlytics)|sentry|bugsnag|datadog|instabug|amplitude|mixpanel|segment|posthog|appsflyer|adjust|branch|onesignal|braze|google_mobile_ads|react-native-google-mobile-ads|play-services-ads|Google-Mobile-Ads|FBSDK|facebook_app_events|react-native-fbsdk-next|dd-sdk-android'
rg -n -i --pcre2 "(?:[\"\x27 ]|[:@](?=(?:$SDK)[\"\x27:/-])|-(?=(?:$SDK)[\"\x27:]))(?:$SDK)[\w.:/-]*[\"\x27:]" "${CFG[@]}" "${X[@]}" "${ROOTS[@]}" | sed 's/^/8a /'
for r in "${IROOTS[@]}"; do rg -q -i --pcre2 "$SDK" "${CFG[@]}" "${X[@]}" "$r" || continue
  rg -l -U --pcre2 'NSPrivacyCollectedDataTypes</key>\s*(?:<array/>|<array>\s*</array>)|"NSPrivacyCollectedDataTypes"\s*:\s*\[\s*\]' -g 'PrivacyInfo.xcprivacy' -g 'app.{json,config.js,config.ts}' "${X[@]}" "$r" | sed 's/^/8b no collected data declared beside a data SDK: /'; done
rg --files -g '*{data_safety,data-safety,datasafety}*' -g '!**/node_modules/**' "${ROOTS[@]}"

# 9. Payments. 9a a web checkout opened from the app (digital unlock 3.1.1 vs physical goods 3.1.5: read); 9b IAP with no
echo '# 9 Payments. 9a a web checkout opened from the app (digital unlock 3.1.1 vs physical goods 3.1.5: read); 9b IAP w'
#    restore path; 9c the Play Billing Library version (8+ for new apps and updates from 2026-08-31).
rg -n --pcre2 'buy\.stripe\.com|checkout\.stripe\.com|paypal\.com/checkoutnow|\bredirectToCheckout\b|(?:openURL|launchUrl|open)\([^)]*(?:checkout|subscribe|upgrade|premium|pricing|/pro\b)' "${SRC[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
for r in "${ROOTS[@]}"; do rg -q --pcre2 '\bStoreKit\b|SKPaymentQueue|Product\.products|react-native-iap|expo-iap|\bin_app_purchase\b|purchases_flutter|react-native-purchases|\bBillingClient\b|billingclient' "${SRC[@]}" "${CFG[@]}" "${X[@]}" "$r" || continue
  rg -q --pcre2 'restore(?:Completed)?(?:Transactions|Purchases)\w*|AppStore\.sync|getAvailablePurchases|queryPurchases(?:Async)?|Purchases\.(?:shared\.)?restore' "${SRC[@]}" "${X[@]}" "$r" || echo "9b $r: in-app purchase, no restore path"; done
rg -n --pcre2 'com\.android\.billingclient:billing(?:-ktx)?:[\d.]+' -g '*.{gradle,kts,toml}' "${X[@]}" "${GROOTS[@]}"
