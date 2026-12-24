# SwiftUI reference (native iOS)

> **Framework**: SwiftUI and Swift. Read three things in the project first: the Xcode version, `IPHONEOS_DEPLOYMENT_TARGET`, and `SWIFT_VERSION`.
> **Official docs**: https://developer.apple.com/documentation/swiftui/

## Check the API before you emit it

Old SwiftUI still compiles, so memory is not enough. Apple's pages are empty to a fetcher; their JSON twin is not:

```
https://developer.apple.com/tutorials/data/documentation/swiftui/<symbol>.json     # deprecated, since when, use what
```

It covers symbols, not the design guidelines. A deprecation warning in the build is a finding. Do not call something deprecated because a style guide says so: `@StateObject` and `ObservableObject` are not.

## What moved

- `NavigationView` → `NavigationStack`, `NavigationSplitView`. `foregroundColor` → `foregroundStyle`. Both deprecated.
- `onChange(of:perform:)` → `onChange(of:) { old, new in }`. The old closure captured the state **before** the change, the new one after: do not copy the body unread.
- **Observation** (iOS 17): `@Observable` with `@State`. `@Observable` with `@StateObject` silently stops updating. Below iOS 17: `ObservableObject`, `@Published`, `@StateObject`.
- **Swift 6** checks data races fully. Move in two steps: `SWIFT_STRICT_CONCURRENCY = complete` as warnings, clear them, then the language mode. Read `-default-isolation`: with `MainActor` a hand-written `@MainActor` is noise, with `nonisolated` a missing one is a bug.

## Structure and rules

`Features/<Name>/{Views,Model}`, `Shared/DesignSystem`, `Resources/`, `PrivacyInfo.xcprivacy`. Follow the project's own if it differs.

- Work for a screen starts in `.task`, which stops when it goes. Main-thread work is `@MainActor`, not `DispatchQueue.main.async`.
- What the user typed: `@SceneStorage` for a key or short text, a stored draft for more. `@State` dies with the process.
- Split a large `body` into `View` types, not computed properties.
- `ForEach` over real ids, never the index. `List` or `LazyVStack` for data that grows.
- No `!` or `try!` on a value from outside. A stored closure or a delegate does not hold `self` strongly.

```swift
struct NoteEditor: View {
    @SceneStorage("noteDraft") private var text = ""          // back after the system ends the app
    let save: (String) async throws -> Void
    var body: some View { TextEditor(text: $text).accessibilityLabel("Note") }
}
```

## Background

Apple publishes no number of seconds. `beginBackgroundTask(expirationHandler:)`: always write the handler. Work that must survive goes to `BGTaskScheduler`, its id in `BGTaskSchedulerPermittedIdentifiers` and registered before launch ends. `ai/patterns/app-lifecycle.md`.

## Privacy manifest

`PrivacyInfo.xcprivacy` lists collected data, tracking domains and a reason for each required-reason API ([Apple](https://developer.apple.com/documentation/bundleresources/privacy-manifest-files)). Listed SDKs bring their own, signed when binary: [the list](https://developer.apple.com/support/third-party-SDK-requirements/) includes Flutter, Capacitor and many plugins. A purpose text names the user's reason, not the API. Store dates: `store-compliance-scan` § The dated store gates.

## Biometrics

- `LAContext.evaluatePolicy` answers yes or no: it guards a screen. Read `biometryType` only after `canEvaluatePolicy`.
- A `SecAccessControl` flag on the keychain item guards the **secret**. `.biometryCurrentSet`: a new finger or face makes it unreadable, the safe choice for tokens. `.biometryAny`: a newly added one opens it.
- After too many failures the system asks for the passcode (`LAError.biometryLockout`). Apple gives no number.
- Keychain items outlive the app's removal: `ai/patterns/native-storage.md`.

## Accessibility

44 × 44 points ([Apple](https://developer.apple.com/design/tips/)): enlarge the control, not only the picture. Text styles, not fixed sizes; look at the largest size. `.accessibilityLabel`, `.accessibilityElement(children: .combine)` for a row, `.accessibilityHidden(true)` for decoration only. `onTapGesture` needs `.accessibilityAddTraits(.isButton)`: use a `Button`. Check: `performAccessibilityAudit()` in XCUITest, then VoiceOver on a phone.

## Release

Debug format "DWARF with dSYM File", symbols uploaded in the build. TestFlight and size limits: `ai/patterns/release-pipeline.md`, `/optimize-bundle`.

## Render-discipline fingerprints

| # | Detector | In SwiftUI |
|---|---|---|
| 1 | oversized-state-scope | `@State` on a container for one leaf |
| 2 | side-effect-in-build | a request or a change inside `body` |
| 3 | missing-stable-subtree | a computed property where a `View` type could be skipped |
| 4 | unstable-list-item-props | a closure per row that holds the whole parent |
| 5 | unvirtualized-list | `ScrollView` with `VStack` and `ForEach` over data that grows |
| 6 | animation-rebuilds-subtree | a timer changing `@State` each frame; use `withAnimation`, `TimelineView` |
| 7 | store-overinvalidation | a whole `ObservableObject` observed for one field |
| 8 | logic-in-view | parsing, error mapping or rules in the view |

Evidence: `Self._printChanges()` and the Instruments SwiftUI template, before and after.
