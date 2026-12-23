# mobile-security-scan: iOS

- **Truth:** `codesign -d --entitlements :-` on the signed app; `Info.plist`; the entitlements file the Release configuration names in the `.pbxproj`.
- **Secure store:** Keychain, `kSecAttrAccessibleWhenUnlockedThisDeviceOnly` or the strictest that works. `AfterFirstUnlock` without `ThisDeviceOnly` moves to a new phone: ask whether that was decided. Keychain items stay after uninstall.
- **Trust:** `.useCredential` with no `SecTrustEvaluateWithError` before it.
- **ATS:** `NSAllowsArbitraryLoads` has no effect beside `…InWebContent`, `…ForMedia` or `NSAllowsLocalNetworking`. Prefer one domain exception with a reason.
- **Links:** `CFBundleURLSchemes`; universal links with an AASA file.
- **Web view:** `WKScriptMessageHandler` must read `message.frameInfo.securityOrigin`; `loadFileURL` read access to one folder.
- **Clipboard:** `setItems(_:options:)` with `.localOnly` and `.expirationDate`.
- **Logs:** `privacy: .public` around a credential.
- **Randomness:** `SecRandomCopyBytes`.
