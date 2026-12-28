# mobile-security-scan: React Native and Expo

- **Truth:** merged manifest, `ios/*/Info.plist`. Expo: `app.json`, config plugins and the prebuild output. When `android/` and `ios/` are generated, the fix goes into the app config.
- Check that `whitelist` or `partialize` keeps the login slice out of persisted state. MMKV needs a key from the Keystore.
- **Web view:** `originWhitelist={['*']}` with `onMessage`, `setSupportMultipleWindows={false}`, `source={{ uri: params.url }}`. Fixed bundled HTML with no bridge is fine.
- Every `EXPO_PUBLIC_*` read by client code is public, also when EAS calls it secret. Hermes can be decompiled.
- `console.*` reaches the device log unless `transform-remove-console` is on.
- The template's `debug.keystore` is fine until `release` uses it.
- mobsfscan does not read JavaScript, TypeScript or Dart: a clean run says nothing here.
