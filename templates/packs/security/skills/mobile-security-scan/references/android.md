# mobile-security-scan: Android

- **Truth:** `apkanalyzer manifest print`, `bundletool dump manifest`, `res/xml/`.
- **Defaults that protect:** plain HTTP is off from `targetSdk` 28; user certificates are not trusted from 24; task hijack does not apply at `minSdk` 30.
- **Secure store:** Android Keystore with AES-GCM. `security-crypto` is deprecated: advice only.
- **Trust:** an empty `checkServerTrusted`, a `HostnameVerifier` that returns true, `handler.proceed()`.
- **Components:** a `normal` permission is no control. A receiver for a protected system broadcast must check the action. Fix a nested Intent by resolving it inside the app's own package.
- **Web view:** `addJavascriptInterface`, `loadUrl(intent.getStringExtra(…))`, `setAllowUniversalAccessFromFileURLs(true)`.
- **Backup:** `allowBackup="false"`, or `dataExtractionRules` (31 and later) and `fullBackupContent` (30 and earlier) that leave out the token files.
- **Ships:** dex, `BuildConfig`, `resValue`. **Randomness:** `SecureRandom`, never `java.util.Random`.
- **Lint ids:** `TrustAllX509TrustManager`, `BadHostnameVerifier`, `WebViewClientOnReceivedSslError`, `AddJavascriptInterface`, `ExportedReceiver`, `ExportedService`, `UnsafeIntentLaunch`, `MutableImplicitPendingIntent`, `HardcodedDebugMode`, `DataExtractionRules`, `PinSetExpiry`. A rule CI already fails is not reported again.
- `mobsfscan --sarif -o <out> <root>` if installed: candidates only.
