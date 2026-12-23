# Jetpack Compose reference (native Android)

> **Framework**: Jetpack Compose and Kotlin. Read `compileSdk`, `targetSdk`, `minSdk`, the Kotlin and the Android Gradle plugin versions in the build files first: each rule below hangs on one of them.
> **Official docs**: https://developer.android.com/develop/ui/compose
> With the `android` CLI installed: `android describe`, `android docs search`, `android docs fetch` give the docs for this version, `android layout` and `android screen capture` show what is on the screen ([CLI](https://developer.android.com/tools/agents/android-cli)).

## What moved

- **Kotlin 2.0:** the Compose compiler is the Gradle plugin `org.jetbrains.kotlin.plugin.compose`. **2.0.20:** strong skipping is on, so wrapping every lambda in `remember` and adding `@Stable` everywhere is out of date.
- **BOM:** `platform("androidx.compose:compose-bom:<version>")` once; no version on the other Compose lines.
- **Two navigation libraries**, both stable: Navigation 2 (`NavHost`) and Navigation 3 (you hold the back stack). Read which one the project has; code for one does not compile in the other.
- `EncryptedSharedPreferences` is deprecated: Keystore. `SharedPreferences`: DataStore.
- AGP 9.3: shrinking is `optimization { enable = true }`; before, `isMinifyEnabled` and `isShrinkResources`.

## Raising `targetSdk` is work, not a number

| Target | Turns on |
|---|---|
| 34 | a type and a permission for each foreground service, plus the Play Console form ([types](https://developer.android.com/develop/background-work/services/fgs/service-types)) |
| 35 | edge to edge: content under the system bars unless you handle insets; time limits on `dataSync` services |
| 36 | no opt-out from edge to edge; `onBackPressed` is **not called** any more (predictive back); on screens 600 dp and wider, orientation and size limits are ignored ([changes](https://developer.android.com/about/versions/16/behavior-changes-16)) |

Native code, also inside an SDK, must support 16 KB pages. Store dates: `store-compliance-scan` § The dated store gates.

## Structure and choices

`feature/<name>/{<Name>Screen,<Name>ViewModel,<Name>Repository}.kt`, `core/{data,designsystem,navigation}`. Follow the project's own if it differs.

- One immutable `UiState` as a `StateFlow`, read with `collectAsStateWithLifecycle()`. Screens take `(state, onEvent)`.
- `rememberSaveable` or `SavedStateHandle` for what the user typed: `remember` and a plain ViewModel do not survive a kill.
- Room for records, DataStore for choices, Keystore for secrets. WorkManager for work that may wait.
- Hilt where the project has it; do not add a framework for one screen.

```kotlin
class DraftViewModel(private val saved: SavedStateHandle) : ViewModel() {
    val text: StateFlow<String> = saved.getStateFlow("text", "")
    fun onText(value: String) { saved["text"] = value }        // back after the process is killed
}
```

## Biometrics

`BiometricPrompt` success alone protects nothing. Make a Keystore key with `setUserAuthenticationRequired(true)` and give the prompt its `CryptoObject` ([guide](https://developer.android.com/identity/sign-in/biometric-auth)). A new fingerprint makes the key unusable by default: catch it, full sign-in. Handle each answer of `canAuthenticate()`; none enrolled opens `ACTION_BIOMETRIC_ENROLL`. `setNegativeButtonText()` and `DEVICE_CREDENTIAL` cannot be used together.

## Accessibility

48 dp for each target. `contentDescription` says the purpose ("Submit", not "Submit button"), `Role` says what it is. `Modifier.clickable(role = …)`, never `pointerInput` alone. Contrast 4.5:1, large text 3:1. Tests query the semantics tree, so what TalkBack cannot find a test cannot either: `enableAccessibilityChecks()`.

## Speed

- `key` in `items(…)`. `derivedStateOf` when the source changes more often than the result. Read fast-changing state late, in a lambda for layout or draw.
- A baseline profile: the largest gain at start. Measure with Macrobenchmark.
- Upload `mapping.txt` with each release.
- Play lowers visibility above crash 1.09% or ANR 0.47% of daily users, 8% on one model ([crash](https://developer.android.com/topic/performance/vitals/crash), [ANR](https://developer.android.com/topic/performance/vitals/anr)). It is not a rejection. The main thread must answer input within 5 s.

## Render-discipline fingerprints

| # | Detector | In Compose |
|---|---|---|
| 1 | oversized-state-scope | `mutableStateOf` held above its lowest reader |
| 2 | side-effect-in-build | a suspend call or a change outside `LaunchedEffect` |
| 3 | missing-stable-subtree | unstable parameters that stop skipping: read the compiler report first |
| 4 | unstable-list-item-props | an object or lambda made per row (Kotlin under 2.0.20) |
| 5 | unvirtualized-list | `Column` with `forEach` over data that grows |
| 6 | animation-rebuilds-subtree | animating by recomposition; use `graphicsLayer` |
| 7 | store-overinvalidation | the whole state collected for one field |
| 8 | logic-in-view | parsing, error mapping or rules in the composable |

Evidence: the compiler report (`reportsDestination`) and Layout Inspector counts, before and after.
