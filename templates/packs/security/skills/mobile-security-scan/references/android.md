# mobile-security-scan: Android

- **Truth:** `apkanalyzer manifest print`, `bundletool dump manifest`, `res/xml/`.
- **Defaults that protect:** plain HTTP is off from `targetSdk` 28; user certificates are not trusted from 24; task hijack does not apply at `minSdk` 30.
- `security-crypto` is deprecated: advice only.
- A `normal` permission is no control. A receiver for a protected system broadcast must check the action. Fix a nested Intent by resolving it inside the app's own package.
- **Backup:** `allowBackup="false"`, or `dataExtractionRules` (31 and later) and `fullBackupContent` (30 and earlier) that leave out the token files.
- A rule CI's Android lint already fails (`TrustAllX509TrustManager`, `ExportedReceiver`, `MutableImplicitPendingIntent`, `PinSetExpiry`) is not reported again.
- `mobsfscan --sarif -o <out> <root>` if installed: candidates only.
