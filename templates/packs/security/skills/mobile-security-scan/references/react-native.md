# mobile-security-scan: React Native and Expo

- **Truth:** merged manifest, `ios/*/Info.plist`, `babel.config.js`. Expo: `app.json`, `app.config.*`, config plugins and the prebuild output. When `android/` and `ios/` are generated, the fix goes into the app config.
- **Secure store:** `expo-secure-store` (`keychainAccessible: WHEN_UNLOCKED_THIS_DEVICE_ONLY`), `react-native-keychain`, MMKV with a key from the Keystore. Check that `whitelist` or `partialize` keeps the login slice out of persisted state.
- **Links:** `scheme`, `intentFilters`, `associatedDomains`; `Linking`, `useURL`.
- **Web view:** `originWhitelist={['*']}` with `onMessage`, `allowFileAccessFromFileURLs`, `setSupportMultipleWindows={false}`, `source={{ uri: params.url }}`. Fixed bundled HTML with no bridge is fine.
- **Ships:** the JS bundle (Hermes can be decompiled). Every `EXPO_PUBLIC_*` read by client code is public, also when EAS calls it secret.
- **Logs:** `console.*` reaches the device log unless `transform-remove-console` is on.
- The template's `debug.keystore` is fine until `release` uses it.
- mobsfscan does not read JavaScript, TypeScript or Dart: a clean run says nothing here.
