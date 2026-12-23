#!/usr/bin/env bash
# mobile-security-scan: prints candidate lines per group. A hit is a candidate to read, never a finding.
# Usage: bash mobile-security-scan.sh [root]    (default: the current directory)
# The last line lists the groups that ran and found nothing. NOT-RUN = that lane was not searched.
cd "${1:-.}" || exit 2
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: every group. ripgrep (rg) is not installed; search by hand from the skill page."; exit 3; }
echo x | command rg -q --pcre2 x 2>/dev/null || { echo "NOT-RUN: every group. This rg has no PCRE2 support; search by hand from the skill page."; exit 3; }
_g=setup
h() { _g="$1"; printf '\n== %s  %s\n' "$1" "$2"; }
rg() { command rg "$@"; local r=$?; [ "$r" -le 1 ] || echo "NOT-RUN: $_g (rg exit $r; its error is above, hits shown are partial)" >&3; return "$r"; }

{ exec 3>&1
# Mobile trees: RN/Expo package.json dirs, Flutter pubspec dirs, Android modules, Xcode projects; nested roots folded.
ROOTS=(); while IFS= read -r d; do ROOTS+=("$d"); done < <(
  { rg -l --pcre2 '"(?:react-native|expo)"\s*:' -g 'package.json' -g '!**/{node_modules,test,tests,fixtures,__fixtures__,e2e}/**' .
    rg -l --pcre2 '^\s+sdk:\s*flutter\b' -g 'pubspec.yaml' -g '!**/{.dart_tool,test,tests,fixtures,__fixtures__,e2e}/**' .
    rg --files -g '**/src/main/AndroidManifest.xml' -g '!**/{build,node_modules,.gradle,test,tests,fixtures,__fixtures__,e2e}/**' . | sed 's#/src/main/AndroidManifest\.xml$#/x#'
    rg --files -g '**/*.xcodeproj/project.pbxproj' -g '!**/{Pods,node_modules,DerivedData,test,tests,fixtures,__fixtures__,e2e}/**' . | sed 's#/[^/]*\.xcodeproj/project\.pbxproj$#/x#'
  } | while IFS= read -r f; do dirname "$f"; done | sort -u | awk 'p != "" && index($0, p "/") == 1 { next } { print; p = $0 }')
[ ${#ROOTS[@]} -gt 0 ] || { echo 'no mobile tree (android/, ios/, React Native, Flutter): every class N/A'; exit 0; }
# Never shipped in a release build: deps, build output, tests, debug source sets, generated code, docs.
X=(-g '!**/{node_modules,Pods,build,.gradle,.dart_tool,.expo,DerivedData,dist,vendor,.cxx}/**' -g '!**/src/{test,androidTest,debug}/**'
   -g '!**/{test,tests,__tests__,__mocks__,mocks,fixtures,__fixtures__,testdata,e2e,integration_test,.maestro,docs,ai}/**'
   -g '!**/*{Tests,UITests}/**' -g '!**/*.{test,spec,stories}.*' -g '!**/*_test.dart' -g '!**/*.{g,freezed,mocks}.dart' -g '!**/*.{md,mdx,lock,snap,map}')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(//|/\*|\*(\s|/|$)|#(?!\{)|<!--)')
DBG=(rg -v --pcre2 '__DEV__|kDebugMode|BuildConfig\.DEBUG|#if\s+DEBUG|isDebuggable')
JS=(-g '*.{js,jsx,ts,tsx}'); KT=(-g '*.{kt,java}'); DA=(-g '*.dart'); SW=(-g '*.{swift,m,mm}'); SRC=(-g '*.{js,jsx,ts,tsx,kt,java,dart,swift,m,mm}')
S='(?:token|jwt|bearer|secret|passw(?:or)?d|passcode|\bpin\b|otp|session|cookie|credential|api_?key|private_?key|\bssn\b|iban|card_?number|cvv)'
printf 'root %s\n' "${ROOTS[@]}"
# Per root: the manifests that are the truth (the release merged manifest when a build left one, else every source
# main manifest), the Info.plists, and whether Expo regenerates the native folders (CNG: fixes go to app config).
AM=(); PL=()
h 0 'the manifests and plists read, per app'
for r in "${ROOTS[@]}"; do M=$(rg --files --no-ignore -g '**/intermediates/merged_manifests/release/**/AndroidManifest.xml' "$r" | head -1)
  if [ -n "$M" ]; then AM+=("$M"); echo "manifest $r: merged $M"; else
    while IFS= read -r f; do AM+=("$f"); echo "manifest $r: source $f"; done < <(rg --files -g '**/src/main/AndroidManifest.xml' "${X[@]}" "$r"); fi
  while IFS= read -r f; do PL+=("$f"); done < <(rg --files -g 'Info.plist' "${X[@]}" "$r")
  rg -q --pcre2 '"expo"\s*:' -g 'package.json' "$r" && for d in android ios; do [ -d "$r/$d" ] || echo "cng $r: $d/ absent — expo prebuild generates it; read app.json / app.config.* and config plugins"; done; done
NSC=(); while IFS= read -r f; do NSC+=("$f"); done < <(rg -l '<network-security-config' -g '*.xml' "${X[@]}" "${ROOTS[@]}")

# 1. Sensitive-named values written to plain stores (1a); MMKV with no key or a literal key, and Hive / Realm / Room /
#    sqflite / persisted state in a file that names a credential (1b); external or world-readable locations, file
#    protection off, Keychain classes readable while locked or migrating to a new device (1c); clipboard writes in files
#    with no sensitive-clip flag (1d); sensitive screens in a root with no capture guard anywhere (1e, L2).
h 1a 'sensitive names written to plain storage'
rg -n -i --pcre2 "(?:AsyncStorage|\bstorage|mmkv|cache|prefs|preferences)\.(?:setItem|multiSet|mergeItem|set|setString|setStringList)\(\s*['\"\x60][^'\"\x60]*$S|put(?:String|StringSet)\(\s*\"[^\"]*$S|(?:string|byteArray)PreferencesKey\(\s*\"[^\"]*$S|(?:UserDefaults(?:\.standard|\(suiteName:[^)]*\))\.set\(|NSUbiquitousKeyValueStore|@AppStorage\(\s*\")[^\n]*$S" "${SRC[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
h 1b 'unencrypted databases in files that name a credential'
rg -l -i --pcre2 "$S" "${SRC[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -H -n --pcre2 'createMMKV\(\s*\)|createMMKV\(\{(?![^}]*encryptionKey)|new MMKV\(\s*(?:\{(?![^}]*encryptionKey)[^}]*\})?\s*\)|encryptionKey\s*:\s*[\x27"\x60]|Hive\.openBox(?:<[^>]*>)?\((?![^)]*encryptionCipher)|Realm\.Configuration\((?![^)]*encryptionKey)|Room\.databaseBuilder\(|\bopenDatabase\(|persistReducer\(|createJSONStorage\(' "$f"; done | "${NC[@]}"
h 1c 'external or weakly protected storage'
rg -n --pcre2 'getExternal(?:FilesDir|StorageDirectory|StoragePublicDirectory|CacheDir)\(|MODE_WORLD_(?:READABLE|WRITEABLE)|setReadable\(true,\s*false\)|ExternalDirectoryPath|getExternalStorageDirector(?:y|ies)\(|getDownloadsDirectory\(|NSFileProtectionNone|FileProtectionType\.none|\.noFileProtection|kSecAttrAccessible(?:Always(?:ThisDeviceOnly)?|AfterFirstUnlock)\b|KeychainAccessibility\.first_unlock\b|\bAFTER_FIRST_UNLOCK\b' "${SRC[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
h 1d 'clipboard writes with no sensitive flag'
rg -l --pcre2 'Clipboard\.(?:setString|setStringAsync|setData)\(|setPrimaryClip\(|UIPasteboard\.general\.(?:string\s*=|setValue|setItems|items\s*=)' "${SRC[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do
  rg -q --pcre2 'IS_SENSITIVE|\.localOnly|expirationDate' "$f" || rg -H -n --pcre2 'Clipboard\.(?:setString|setStringAsync|setData)\(|setPrimaryClip\(|UIPasteboard\.general\.' "$f"; done | "${NC[@]}"
h 1e 'sensitive screens with no capture guard'
for r in "${ROOTS[@]}"; do SC=$(rg --files "${SRC[@]}" "${X[@]}" "$r" | rg -i --pcre2 '(?:pin|otp|passcode|card|seed|wallet|recovery)[\w-]*(?:screen|view|page|activity|fragment|sheet)\.\w+$' | head -3 | tr '\n' ' ')
  [ -n "$SC" ] && ! rg -q --pcre2 'FLAG_SECURE|SecureFlagPolicy|setRecentsScreenshotEnabled|preventScreenCapture|usePreventScreenCapture|privacySensitive|screenguard|capture-protection|no_screenshot|screen_protector|flutter_windowmanager|ScreenProtector' "${SRC[@]}" "${X[@]}" "$r" && echo "1e $r: sensitive screens ($SC) and no capture protection in the root"; done

# 2. Cleartext and trust. 2a manifest cleartext; network-security-config cleartext (local hosts and <debug-overrides>
#    dropped) and user-installed CAs trusted; 2b ATS opened (inert when a sibling key is set — not printed); 2c code that
#    accepts any certificate or host; 2d http:// literals in shipped code.
h 2a 'manifest allows plain HTTP'
[ ${#AM[@]} -eq 0 ] || rg -H -n 'android:usesCleartextTraffic="true"' "${AM[@]}"
h 2a2 'Expo config allows plain HTTP'
rg -n --pcre2 '"?(?:usesCleartextTraffic|NSAllowsArbitraryLoads)"?\s*:\s*true' -g 'app.{json,config.js,config.ts}' "${X[@]}" "${ROOTS[@]}"
h 2a3 'network security config: plain HTTP or user certificates'
[ ${#NSC[@]} -eq 0 ] || perl -0777 -ne 's{<debug-overrides\b.*?</debug-overrides>}{ (my $m = $&) =~ s/[^\n]//g; $m }gse;
  while (/<(base-config|domain-config)\b([^>]*)>(.*?)<\/\1>/gs) { my ($t, $a, $b, $p) = ($1, $2, $3, $-[0]); my $l = 1 + (substr($_, 0, $p) =~ tr/\n//);
    my @d = $b =~ /<domain\b[^>]*>\s*([^<\s]+)/g; my $loc = @d && !grep { !/^(?:localhost|10\.0\.2\.2|127\.0\.0\.1)$/ } @d;
    print "$ARGV:$l: $t cleartextTrafficPermitted=true @d\n" if $a =~ /cleartextTrafficPermitted="true"/ && !$loc;
    print "$ARGV:$l: $t trusts user-installed CAs\n" if $b =~ /<certificates\s+src="user"/ }' "${NSC[@]}"
h 2b 'iOS transport security opened'
[ ${#PL[@]} -eq 0 ] || perl -0777 -ne 'next unless /<key>NSAppTransportSecurity<\/key>\s*<dict>(.*?)<\/dict>/s; my ($a, $p) = ($1, $-[1]); my $l = 1 + (substr($_, 0, $p) =~ tr/\n//);
  my $inert = $a =~ /<key>NSAllows(?:ArbitraryLoadsInWebContent|ArbitraryLoadsForMedia|LocalNetworking)<\/key>\s*<true\s*\/>/;
  print "$ARGV:$l: ATS NSAllowsArbitraryLoads=YES (global)\n" if $a =~ /<key>NSAllowsArbitraryLoads<\/key>\s*<true\s*\/>/ && !$inert;
  print "$ARGV:$l: ATS exception allows insecure HTTP\n" if $a =~ /<key>NS(?:ThirdParty)?ExceptionAllowsInsecureHTTPLoads<\/key>\s*<true\s*\/>/;
  print "$ARGV:$l: ATS exception allows TLS 1.0/1.1\n" if $a =~ /MinimumTLSVersion<\/key>\s*<string>TLSv1\.[01]</' "${PL[@]}"
h 2c 'code that accepts any certificate'
rg -n --pcre2 'checkServerTrusted\([^)]*\)\s*(?::\s*Unit\s*)?(?:=\s*Unit|\{\s*\}|\{\s*return;?\s*\})|HostnameVerifier\s*\{\s*_?\w*\s*,\s*_?\w*\s*->\s*true|\bverify\([^)]*\)\s*(?::\s*Boolean\s*)?=\s*true|ALLOW_ALL_HOSTNAME_VERIFIER|NoopHostnameVerifier|SSLCertificateSocketFactory\.getInsecure|handler\??\.proceed\(\)|DisabledTrustEvaluator|DisabledEvaluator|allHostsMustBeEvaluated:\s*false|badCertificateCallback\s*=\s*\([^)]*\)\s*(?:=>\s*true|\{\s*return\s+true;?\s*\})|ServerTrustAuthResponseAction\.PROCEED|rejectUnauthorized\s*:\s*false' "${SRC[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
h 2c2 'iOS trust accepted with no check'
rg -l --pcre2 '\.useCredential\s*,\s*URLCredential\(trust:' "${SW[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q 'SecTrustEvaluate' "$f" || rg -H -n 'useCredential' "$f"; done
h 2d 'http:// addresses'
rg -n --pcre2 '["\x27\x60]http://(?!localhost|127\.0\.0\.1|10\.0\.2\.2|0\.0\.0\.0|schemas\.android\.com|www\.w3\.org|www\.apple\.com|ns\.adobe\.com|xmlpull\.org)[\w.-]+' "${SRC[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | "${DBG[@]}"

# 3. IPC. 3a components exported with no permission (launcher activities dropped — precedent § 46); 3b FileProvider and
#    grant paths over the root; 3c a received Intent relaunched (intent redirection); 3d PendingIntent with no IMMUTABLE
#    flag on the line; 3e runtime receivers registered with no exported flag.
h 3a 'exported components with no permission'
[ ${#AM[@]} -eq 0 ] || perl -0777 -ne 'while (/<(activity|activity-alias|service|receiver|provider)\b([^>]*?)(?:\/>|>(.*?)<\/\1>)/gs) { my ($k, $a, $b, $p) = ($1, $2, $3 // "", $-[0]);
    next unless $a =~ /android:exported="true"/; next if $a =~ /android:(?:read|write)?[pP]ermission="/; next if $b =~ /category\.LAUNCHER/;
    my $l = 1 + (substr($_, 0, $p) =~ tr/\n//); my ($n) = $a =~ /android:name="([^"]+)"/; my @act = $b =~ /<action\s+android:name="([^"]+)"/g;
    print "$ARGV:$l: $k $n exported, no permission", (@act ? " (actions: @act)" : ""), ($b =~ /category\.BROWSABLE/ ? " — link entry, see 4" : ""), "\n" }' "${AM[@]}"
h 3b 'file provider over the root'
rg -n --pcre2 '<root-path\b|<(?:files|cache|external|external-files|external-cache|external-media)-path\b[^>]*\bpath="(?:\.|/|)"|<grant-uri-permission\b[^>]*android:path(?:Prefix)?="/"' -g '*.xml' "${X[@]}" "${ROOTS[@]}"
h 3c 'a received Intent started again'
rg -l --pcre2 'getParcelableExtra|getParcelable<Intent>|IntentCompat\.getParcelableExtra|Intent\.parseUri\(' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q --pcre2 '\b(?:startActivity|startActivities|startService|startForegroundService|sendBroadcast|setResult|bindService)\(' "$f" && rg -H -n --pcre2 'getParcelableExtra|getParcelable<Intent>|Intent\.parseUri\(|\b(?:startActivity|startService|sendBroadcast|setResult)\(' "$f"; done | "${NC[@]}"
h 3d 'mutable PendingIntent, receivers with no exported flag'
rg -n --pcre2 'PendingIntent\.get(?:Activity|Activities|Service|Broadcast|ForegroundService)\((?![^;\n]*FLAG_IMMUTABLE)|registerReceiver\((?![^;\n]*RECEIVER_(?:NOT_)?EXPORTED)' "${KT[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"

# 4. Links. 4a https/http VIEW filters without autoVerify, and every custom scheme the app claims (manifest, Info.plist,
#    Expo config); 4b a custom scheme carrying a credential or an auth / reset / payment return; 4c link entry points.
h 4a 'links not verified, custom schemes'
[ ${#AM[@]} -eq 0 ] || perl -0777 -ne 'while (/<intent-filter\b([^>]*)>(.*?)<\/intent-filter>/gs) { my ($a, $b, $p) = ($1, $2, $-[0]); next unless $b =~ /action\.VIEW/ && $b =~ /category\.BROWSABLE/;
    my $l = 1 + (substr($_, 0, $p) =~ tr/\n//); my @s = $b =~ /android:scheme="([^"]+)"/g;
    print "$ARGV:$l: app link not verified (no autoVerify) @s\n" if grep({ /^https?$/ } @s) && $a !~ /autoVerify="true"/;
    my @c = grep { !/^https?$/ } @s; print "$ARGV:$l: custom scheme @c\n" if @c }' "${AM[@]}"
h 4a2 'iOS custom schemes'
[ ${#PL[@]} -eq 0 ] || perl -0777 -ne 'while (/<key>CFBundleURLSchemes<\/key>\s*<array>(.*?)<\/array>/gs) { my ($b, $p) = ($1, $-[0]); my $l = 1 + (substr($_, 0, $p) =~ tr/\n//); my @s = $b =~ /<string>([^<]+)<\/string>/g; print "$ARGV:$l: custom scheme @s\n" }' "${PL[@]}"
h 4a3 'Expo custom schemes'
rg -n --pcre2 '"scheme"\s*:\s*(?:"[^"]+"|\[)' -g 'app.{json,config.js,config.ts}' "${X[@]}" "${ROOTS[@]}"
SCH=$( { [ ${#AM[@]} -eq 0 ] || rg -o --no-filename --pcre2 'android:scheme="\K(?!https?")[^"$]+' "${AM[@]}"; [ ${#PL[@]} -eq 0 ] || perl -0777 -ne 'while (/<key>CFBundleURLSchemes<\/key>\s*<array>(.*?)<\/array>/gs) { print "$_\n" for $1 =~ /<string>([^<\$]+)<\/string>/g }' "${PL[@]}"
  rg -o --no-filename --pcre2 '"scheme"\s*:\s*"\K[^"]+' -g 'app.{json,config.js,config.ts}' "${X[@]}" "${ROOTS[@]}"; } | sort -u | paste -sd '|' -)
h 4b 'custom scheme carrying a login, reset or payment'
[ -z "$SCH" ] || rg -n -i --pcre2 "\b(?:$SCH)://[^\s'\"\x60]*(?:auth|oauth|callback|redirect|login|signin|token|code|reset|verify|magic|pay|checkout|session)" "${SRC[@]}" -g '*.{json,plist,xml}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
h 4c 'where links enter'
rg -n --pcre2 '\bgetInitialURL\(|Linking\.addEventListener\(\s*["\x27]url|\buseURL\(|\bgetInitialLink\(|\buriLinkStream\b|\.onOpenURL\b|openURLContexts|application\(_[^)]*open url:|\bonNewIntent\(|getIntent\(\)\.getData\(|\bintent\??\.data\b' "${SRC[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"

# 5. WebViews. 5a native bridges, file / universal access, debugging, a URL loaded from an Intent; 5b RN WebViews that
#    expose a bridge (onMessage / injectedJavaScript) — every risky prop in those files; 5c WKScriptMessageHandlers with
#    no frame-origin check.
h 5a 'native bridges and file access'
rg -n --pcre2 'addJavascriptInterface\(|setAllowFileAccess(?:FromFileURLs)?\(\s*true|setAllowUniversalAccessFromFileURLs\(\s*true|allow(?:FileAccess|FileAccessFromFileURLs|UniversalAccessFromFileURLs|ContentAccess)\s*=\s*true|setAllowContentAccess\(\s*true|setWebContentsDebuggingEnabled\(\s*true|loadUrl\([^)\n]*(?:getStringExtra|getQueryParameter|intent\b|\.data\b)|isInspectable\s*=\s*true|\bUIWebView\b|addJavaScriptChannel\(|JavascriptChannel\(|addJavaScriptHandler\(|allow(?:FileAccessFromFileURLs|UniversalAccessFromFileURLs):\s*true' "${SRC[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
h 5b 'React Native web views with a bridge'
rg -l --pcre2 'react-native-webview' "${JS[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q --pcre2 'onMessage=|injectedJavaScript' "$f" || continue
  rg -q 'nativeEvent\.url' "$f" || echo "$f: onMessage acts with no nativeEvent.url check"
  rg -H -n --pcre2 'originWhitelist=\{\[\s*["\x27]\*["\x27]\s*\]\}|allow(?:FileAccess|FileAccessFromFileURLs|UniversalAccessFromFileURLs)=\{true\}|mixedContentMode=["\x27](?:always|compatibility)|webviewDebuggingEnabled=\{true\}|setSupportMultipleWindows=\{false\}|injectedJavaScript(?:BeforeContentLoaded)?=|onMessage=|source=\{\{\s*uri:\s*(?![\x27"\x60]https://)' "$f"; done
h 5c 'iOS message handlers with no origin check'
rg -l --pcre2 'WKScriptMessageHandler|didReceive message:|addScriptMessageHandler|\.add\(self,\s*name:' "${SW[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q --pcre2 'frameInfo|securityOrigin' "$f" || rg -H -n --pcre2 'didReceive message:' "$f"; done

# 6. Release config. 6a debuggable, and backup left on with no extraction rules (a rules file is printed to read);
#    6b release signed with the debug key, debuggable or unminified release, literal store passwords, committed keys;
#    6c get-task-allow in an entitlements file; 6d credentials in device logs and wire loggers outside a debug guard.
h 6a 'debuggable, backup'
[ ${#AM[@]} -eq 0 ] || perl -0777 -ne 'next unless /<application\b([^>]*)>/s; my ($a, $p) = ($1, $-[0]); my $l = 1 + (substr($_, 0, $p) =~ tr/\n//);
  print "$ARGV:$l: android:debuggable=true\n" if $a =~ /android:debuggable="true"/; next if $a =~ /android:allowBackup="false"/;
  my ($r) = $a =~ /android:(?:dataExtractionRules|fullBackupContent)="([^"]+)"/;
  print "$ARGV:$l: backup ", ($a =~ /allowBackup="true"/ ? "on" : "on by default"), ($r ? " — rules $r: read for sharedpref/database/file includes" : ", no extraction rules — the whole sandbox is backed up"), "\n"' "${AM[@]}"
h 6b 'release build settings'
rg -n -U --pcre2 '\brelease\s*\{[^}]*?\b(?:signingConfig\s*=?\s*signingConfigs\.(?:getByName\(\s*"debug"\s*\)|debug)\b|isDebuggable\s*=\s*true|debuggable\s+true|minifyEnabled\s+(?:false|enableProguardInReleaseBuilds)|isMinifyEnabled\s*=\s*false)' -g '*.gradle*' "${X[@]}" "${ROOTS[@]}"
h 6b2 'store passwords'
rg -n --pcre2 '(?:storePassword|keyPassword)\s*=?\s*\(?\s*["\x27](?!android["\x27])[^"\x27$]+["\x27]|^\s*(?:\w+_)?(?:STORE|KEY)_PASSWORD\s*=\s*\S' -g '*.gradle*' -g 'gradle.properties' -g 'local.properties' "${X[@]}" "${ROOTS[@]}"
h 6b3 'key files in the tree'
rg --files -g '*.{jks,keystore,p12,p8,mobileprovision}' -g '!**/debug.keystore' "${X[@]}" "${ROOTS[@]}" | sed 's/$/: key material in the tree (secret-scan-method owns rotation)/'
h 6c 'get-task-allow'
rg -n -U --pcre2 '<key>get-task-allow</key>\s*<true\s*/>' -g '*.entitlements' "${X[@]}" "${ROOTS[@]}"
h 6d 'credentials in device logs'
{ rg -n -i --pcre2 "console\.(?:log|info|debug|warn|error)\([^\n]*$S" "${JS[@]}" "${X[@]}" "${ROOTS[@]}"
  rg -n -i --pcre2 "\b(?:Log\.[vdiwe]|Timber\.[vdiwe]|println)\([^\n]*$S" "${KT[@]}" "${X[@]}" "${ROOTS[@]}"
  rg -n -i --pcre2 "\b(?:print|NSLog|debugPrint|os_log)\([^\n]*$S|privacy:\s*\.public" "${SW[@]}" "${X[@]}" "${ROOTS[@]}"
  rg -n -i --pcre2 "\b(?:print|debugPrint|log)\([^\n]*$S" "${DA[@]}" "${X[@]}" "${ROOTS[@]}"
  rg -n --pcre2 'HttpLoggingInterceptor\.Level\.(?:BODY|HEADERS)|LogInterceptor\([^)\n]*(?:requestHeader|requestBody|responseBody):\s*true|\bredux-logger\b|\breactotron\b' "${SRC[@]}" "${X[@]}" "${ROOTS[@]}"; } | "${NC[@]}" | "${DBG[@]}"
h 6d2 'console output kept in release'
for r in "${ROOTS[@]}"; do rg -q --pcre2 '"react-native"\s*:' -g 'package.json' "$r" || continue
  rg -q 'transform-remove-console' -g 'babel.config.*' -g '.babelrc*' "$r" || echo "6d $r: console.* reaches the device log in release (no transform-remove-console)"; done

# 7. Secrets and crypto. 7a key shapes in shipped source and config (Firebase config files listed apart — precedent
#    § 44); 7b secret-named build-time values compiled into the app, and .env shipped as an asset; 7c broken crypto and
#    literal keys; 7d a non-cryptographic RNG in a file that mints OTPs, nonces, salts or tokens; 7e the shipped artifact.
h 7a 'key shapes in shipped source'
rg -n --hidden --no-ignore --pcre2 '\b(?:sk_live_[0-9A-Za-z]{16,}|rk_live_[0-9A-Za-z]{16,}|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_\-]{35}|xox[baprs]-[\w-]{10,}|ghp_[0-9A-Za-z]{30,}|sk-(?:ant|proj)-[\w-]{20,})|-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----' -g '!google-services.json' -g '!GoogleService-Info.plist' -g '!.git/**' "${X[@]}" "${ROOTS[@]}"
h 7a2 'Firebase config files'
rg --files --hidden -g 'google-services.json' -g 'GoogleService-Info.plist' "${X[@]}" "${ROOTS[@]}" | sed 's/$/: Firebase config — a project identifier, not a secret (precedent § 44); check API-key restrictions/'
h 7b 'secret names compiled into the app'
rg -n --pcre2 'buildConfigField\s*\(?\s*["\x27]String["\x27]\s*,\s*["\x27]\w*(?:SECRET|PRIVATE|PASSWORD|TOKEN|API_?KEY)|String\.fromEnvironment\(\s*["\x27]\w*(?:SECRET|PRIVATE|PASSWORD|TOKEN|KEY)|\bConfig\.\w*(?:SECRET|PRIVATE|PASSWORD)\w*|EXPO_PUBLIC_\w*(?:SECRET|PRIVATE|SERVICE_?ROLE|ADMIN|PASSWORD|SIGNING|WEBHOOK)|<key>\w*(?:Secret|SECRET|Password|PASSWORD|PrivateKey)\w*</key>' "${SRC[@]}" -g '*.{plist,xcconfig,gradle,kts,json}' -g '.env*' --hidden "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
h 7b2 '.env shipped as an asset'
rg -n --pcre2 '^\s*-\s*(?:\./)?(?:[\w/]*/)?\.env[\w.]*\s*$' -g 'pubspec.yaml' "${ROOTS[@]}"
h 7c 'broken crypto and literal keys'
rg -n --pcre2 'Cipher\.getInstance\(\s*"(?:AES|DES|DESede|RC4|Blowfish|[^"]*/ECB/[^"]*)"|SecretKeySpec\(\s*"|IvParameterSpec\(\s*(?:"|byteArrayOf|ByteArray\(\d)|MessageDigest\.getInstance\(\s*"(?:MD5|SHA-?1)"|\bInsecure\.(?:MD5|SHA1)\b|kCCOptionECBMode|\bCC_MD5\(|AESMode\.ecb|IV\.fromLength\(' "${SRC[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
h 7d 'weak randomness beside secrets'
rg -l -i --pcre2 'otp|nonce|salt|secret|passw|token|verifier|\biv\b|\bpin\b' "${SRC[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -H -n --pcre2 'Math\.random\(\)|\bnew Random\(|java\.util\.Random\b|kotlin\.random\.Random\b|(?<![.\w])Random\.next\w+\(|(?<![.\w])Random\(\)(?!\.secure)|(?<![.\w])Random\(\d+\)' "$f"; done | "${NC[@]}"
h 7e 'secret shapes in a built app'
rg --files --no-ignore -g '*.{apk,aab,ipa}' -g 'index.android.bundle' -g 'main.jsbundle' -g 'libapp.so' -g '!**/node_modules/**' "${ROOTS[@]}" | head -5 | while IFS= read -r a; do
  case "$a" in *.apk|*.aab|*.ipa) H=$(unzip -p "$a" 2>/dev/null | strings -n 12 | rg -c --pcre2 'sk_live_|AKIA[0-9A-Z]{16}|PRIVATE KEY-----|EXPO_PUBLIC_\w*SECRET') ;; *) H=$(strings -n 12 "$a" | rg -c --pcre2 'sk_live_|AKIA[0-9A-Z]{16}|PRIVATE KEY-----|EXPO_PUBLIC_\w*SECRET') ;; esac
  echo "7e $a: ${H:-0} secret-shaped strings in the artifact"; done

# 8. Pinning and resilience posture (inventory, not findings). 8a every pin-set (pins, expiry); 8b pinning code per root;
#    8c root / jailbreak / integrity checks per root; 8d a declared MASVS L2 posture anywhere in the repo's docs.
h 8a 'pin sets'
[ ${#NSC[@]} -eq 0 ] || TODAY=$(date +%F) perl -0777 -ne 'while (/<pin-set\b([^>]*)>(.*?)<\/pin-set>/gs) { my ($a, $b, $p) = ($1, $2, $-[0]); my $l = 1 + (substr($_, 0, $p) =~ tr/\n//);
    my $n = () = $b =~ /<pin\b/g; my ($e) = $a =~ /expiration="([^"]+)"/;
    print "$ARGV:$l: pin-set $n pin(s), ", (!$e ? "no expiration" : $e lt $ENV{TODAY} ? "EXPIRED $e — pinning is off" : "expires $e"), ($n < 2 ? ", no backup pin" : ""), "\n" }' "${NSC[@]}"
h 8b 'pinning and integrity checks per app'
for r in "${ROOTS[@]}"; do P=$(rg -l --pcre2 'CertificatePinner|<pin-set|NSPinnedDomains|TrustKit|react-native-ssl-(?:public-key-)?pinning|SecurityContext\(\s*withTrustedRoots:\s*false|setTrustedCertificatesBytes|http_certificate_pinning|PinnedCertificatesTrustEvaluator|PublicKeysTrustEvaluator' "${SRC[@]}" -g '*.{xml,plist,json,yaml}' "${X[@]}" "$r" | head -3 | tr '\n' ' ')
  I=$(rg -l --pcre2 'RootBeer|JailMonkey|jail-monkey|flutter_jailbreak_detection|safe_device|IOSSecuritySuite|freerasp|IntegrityManager|PlayIntegrity|DCAppAttestService|DCDevice\b' "${SRC[@]}" -g '{package.json,pubspec.yaml,Podfile}' -g '*.{gradle,kts}' "${X[@]}" "$r" | head -3 | tr '\n' ' ')
  echo "8 $r: pinning ${P:-none} · integrity checks ${I:-none}"; done
L2=$(rg -l -i --pcre2 '\bMASVS\b|\bMASWE\b|\bMAS-?L2\b|\bPCI[ -]DSS\b|\bHIPAA\b' -g '{ai,docs}/**/*.md' -g 'README*' -g 'SECURITY*' -g '.claude/rules/*.md' -g '!**/node_modules/**' . | head -3 | tr '\n' ' ')
if [ -n "$L2" ]; then echo "8d posture: read ${L2}for a declared L2 profile"; else echo "8d posture: none declared — L1, so L2-only classes are Hardening"; fi
} | awk '/^rg [A-Za-z0-9]+ exit [01]$/{next} /^== /{if(t!="")z=z" "id; t=$0; id=$2; next} $0==""&&t!=""{next} {if(t!=""){print "\n" t; t=""} print} END{if(t!="")z=z" "id; print "\nRan, no hits:" (z==""?" none":z)}'
