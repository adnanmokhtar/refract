# mobile-security-scan: Flutter

- **Truth:** `android/app/src/main/AndroidManifest.xml` and the merged one under `build/app/intermediates`; `ios/Runner/Info.plist`.
- **Secure store:** `flutter_secure_storage`; a Hive box with `encryptionCipher` and its key in the secure store.
- **Trust:** `badCertificateCallback = (c, h, p) => true`; `ServerTrustAuthResponseAction.PROCEED`.
- **Links:** `app_links`, go_router. **Web view:** `JavaScriptChannel`, `addJavaScriptHandler`, a token placed into `runJavaScript`.
- **Ships:** `libapp.so`: every `String.fromEnvironment` value is compiled in. `flutter_dotenv` ships `.env` as an asset.
- **Randomness:** `Random()` is not secure; `Random.secure()` is.
- **Logs:** `print` and `debugPrint` reach the device log in release unless guarded.
