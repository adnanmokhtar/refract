# Expo reference (read the installed SDK)

> **Framework**: Expo SDK, React Native, TypeScript. Checked 2026-12-28: SDK 58 with React Native 0.88 and Node 22.13 or later.
> **Official docs**: https://docs.expo.dev/ (add the version to the address: `/versions/v58.0.0/`)
> **Read `references/react-native.md` first**: this page holds only what Expo changes. Not installed beside this one: install it too.

## Read the project first

1. `npx expo install --check`: packages the SDK was not built with are the usual cause of "works in Expo Go, crashes in the build". Add packages with `npx expo install`, never plain `npm install`.
2. **Are `ios/` and `android/` in git?** This turns the next rule around.

## Generated native folders (CNG)

- **Not in git:** they are build output. Purpose texts, permissions, schemes, domains, entitlements and background modes go in app config or a config plugin; a hand edit is lost at the next `npx expo prebuild --clean` ([CNG](https://docs.expo.dev/workflow/continuous-native-generation/)). Prefer the library's own plugin.
- **In git:** the project left CNG. EAS does not run prebuild, plugins do nothing, and native edits are the way.

## Choices

- **Routes:** `expo-router` with typed routes on. A project on React Navigation stays there.
- **Development build**, not Expo Go, for anything that ships: Expo Go has no custom native code and follows only the newest SDK.
- **Secrets:** `expo-secure-store`. Small values only (some iOS releases refused more than about 2 KB): a token, not a session. On iOS they can **outlive the app's removal**; on Android they do not ([docs](https://docs.expo.dev/versions/latest/sdk/securestore/)). Clear them on first launch (`ai/patterns/native-storage.md`).
- **Biometrics:** `expo-local-authentication` only answers yes or no. To protect the token, use the store's own `requireAuthentication`.
- **Builds:** server addresses live in the profiles of `eas.json`, not in code.

## Updates

- An update carries JavaScript and assets. In CNG a changed `app.config.ts` is a **native change**: new permission, scheme or native package means a new build.
- `runtimeVersion` policies on 2026-12-28: `appVersion`, `nativeVersion`, `fingerprint` ([docs](https://docs.expo.dev/versions/latest/sdk/updates/)). `fingerprint` works it out itself, so nobody has to remember. The list has changed before: read it for the installed SDK.
- One fix to a share of users: `eas update --rollout-percentage=10`, `eas update:edit`, `eas update:revert-update-rollout`. A body of work: a branch with `eas channel:rollout`. One at a time each ([rollouts](https://docs.expo.dev/eas-update/rollouts/)).

Whole pattern: `ai/patterns/ota-updates.md`.

```ts
// app.config.ts: native configuration, in code
export default { expo: {
  ios: { infoPlist: { NSCameraUsageDescription: 'Scan a parcel label to open its order.' } },
  android: { permissions: ['CAMERA'], blockedPermissions: ['READ_MEDIA_IMAGES'] },
  runtimeVersion: { policy: 'fingerprint' },
} };
```

**Expo's own skills:** `/plugin install expo@claude-plugins-official`, or `npx skills add expo/skills` ([list](https://docs.expo.dev/skills/)). They match the SDK version; where they differ from this page, they win.

## Render-discipline fingerprints

The same table as React Native: `references/react-native.md` § Render-discipline fingerprints. Two notes: state in a `_layout.tsx` redraws every screen under it (detector 1), so look in `app/` first; the lists and animation packages are added with `npx expo install`.
