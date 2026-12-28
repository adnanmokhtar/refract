# mobile-security-scan: Flutter

- **Truth:** the merged manifest under `build/app/intermediates`; `ios/Runner/Info.plist`.
- A Hive box is plain without `encryptionCipher` and its key in the secure store.
- Every `String.fromEnvironment` value is compiled into `libapp.so`. `flutter_dotenv` ships `.env` as an asset.
- `print` and `debugPrint` reach the device log in release unless guarded.
- Web view: `JavaScriptChannel`, `addJavaScriptHandler`, a token placed into `runJavaScript`.
