---
name: native-storage
description: "Pattern: where each kind of data lives on a phone. Secrets in Keychain or Keystore, biometrics that protect the key, small preferences, structured data, files, and what happens at logout and reinstall."
kind: ai-pattern
pack: mobile
---

# Pattern: Native storage

> **Hard rule.** Each kind of data has one home, chosen by how secret, how large and how searched it is. Tokens and keys live in Keychain (iOS) or behind Android Keystore. Never in UserDefaults, SharedPreferences or AsyncStorage, never in a plain database.

**Use it** for any token or personal data at rest, a cache you query, or a new kind of data. **Not** for memory that may vanish.

**Cite:** the call, and what protects it.

> **Project-specific block** (Phase 4.6 fills it from `.claude/_extracted-codebase.md § Mobile`)
>
> - **Stores in use**: `<Keychain / Keystore / DataStore / MMKV / SQLite / Room / Core Data / …>`
> - **Encryption**: `<…>`
> - **Sync between devices**: `<iCloud / Firestore / none>`
> - **Helper, keychain group, migrations**: `<file paths>`

## Choose

| Data | iOS | Android | React Native | Flutter |
|---|---|---|---|---|
| Tokens, keys | Keychain, `WhenUnlockedThisDeviceOnly` | Keystore | `react-native-keychain`, `expo-secure-store` | `flutter_secure_storage` |
| Preferences | UserDefaults | DataStore | MMKV | `shared_preferences` |
| Cached answers | files in Caches | cache folder | query persister on MMKV | HTTP cache |
| Queues, drafts, records | SwiftData, Core Data | Room | `expo-sqlite`, `op-sqlite`, WatermelonDB | `drift`, `sqflite` |
| Pictures, documents | files | internal files | file system module | `path_provider` |

One structured store per project. Realm's sync service closed on 2025-09-30. Pictures are files, not database rows.

## Secrets

- Android: `EncryptedSharedPreferences` is deprecated in favour of Keystore ([release notes](https://developer.android.com/jetpack/androidx/releases/security)). Old uses are not urgent; add no new one.
- Not in logs, crash reports or backups. Logout deletes them.
- **iOS keeps keychain items after the app is deleted** (Android does not: [Expo](https://docs.expo.dev/versions/latest/sdk/securestore/)). On the first launch, clear them, or a reinstall opens the last person's session:

```swift
if !UserDefaults.standard.bool(forKey: "hasLaunched") {   // deleted with the app; the keychain is not
    try Keychain.removeAll(service: Bundle.main.bundleIdentifier!)
    UserDefaults.standard.set(true, forKey: "hasLaunched")
}
```

## Biometric-gated secrets

A check that returns true and then opens the screen protects nothing: the token can still be read. Put the condition **on the item**.

| Decide | iOS | Android |
|---|---|---|
| Bind it | `SecAccessControl` on the item | a Keystore key with `setUserAuthenticationParameters()` |
| A new finger or face | `.biometryCurrentSet` makes it unreadable; `.biometryAny` does not ([Apple](https://developer.apple.com/documentation/security/secaccesscontrolcreateflags)) | unreadable by default; `setInvalidatedByBiometricEnrollment(false)` changes it ([Keystore](https://developer.android.com/privacy-and-security/keystore)) |
| Passcode instead | add `.devicePasscode`, or not | allow the device credential, or not |

Each is a decision to write down. When the item becomes unreadable: catch it, clear it, full sign-in. No sensor, locked out, cancelled: three cases, each with another way in.

## The rest

- **Preferences:** measure before claiming one store is faster.
- **Records:** write the migration with the change; index what you search.
- **Files:** Caches when they can be fetched again (the system may delete them), Documents when they are the user's. Keep private files out of backup. Give every cache a size limit and a rule for what goes first.
- **Encrypt** health, money and children's data always; personal data when the law asks; ordinary cached answers are protected by the sandbox.

## Mistakes

- One store for everything. A schema change with no migration: a crash at launch for everyone.
- Sign-out that clears the token and leaves the cache, the queue or the files.
- Private files copied to iCloud without asking.

## Test

Reinstall; upgrade from an old version with data; a full disk; sign out and in as someone else; look inside a backup.

**Next to it:** `offline-sync`, `app-lifecycle`, and `mobile-security-scan` (security pack) for the threat side.
