# mobile-security-scan: iOS

- **Truth:** `codesign -d --entitlements :-` on the signed app; `Info.plist`; the entitlements file the Release configuration names in the `.pbxproj`.
- `AfterFirstUnlock` without `ThisDeviceOnly` moves to a new phone: ask whether that was decided. Keychain items stay after uninstall.
- **ATS:** `NSAllowsArbitraryLoads` has no effect beside `…InWebContent`, `…ForMedia` or `NSAllowsLocalNetworking`.
- `.useCredential` with no `SecTrustEvaluateWithError` before it. `WKScriptMessageHandler` must read `message.frameInfo.securityOrigin`.
- Clipboard: `setItems(_:options:)` with `.localOnly` and `.expirationDate`. Logs: `privacy: .public` around a credential.
