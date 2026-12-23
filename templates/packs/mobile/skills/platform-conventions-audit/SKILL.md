---
name: platform-conventions-audit
description: "Use when asked whether an app feels right on iPhone and on Android, why content sits under the status or gesture bar, or why back leaves, loops or loses input, or to check a navigator, screen layout, back handler or theme before release. React Native, Expo, Flutter, Android, iOS."
kind: skill
pack: mobile
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: platform-conventions-audit

Android 15 draws every app that targets API 35 behind the system bars. Android 16 ignores the opt-out at target 36, and there it no longer calls `onBackPressed`. iOS users leave a screen with an edge swipe that a hidden back button removes. This skill finds code that still assumes the old platform, or one platform's look on the other.

A candidate is a finding when it ships and is reachable, the version makes it true (**the merged `targetSdk` of that module**), no wrapper already handles it, and a user sees it. Style classes (§4 to §7, §9) count only against the habit the app itself shows, or a decision it wrote down. An app with one look on both platforms has made a brand choice: no finding.

## Run it

`bash scripts/platform-conventions-audit.sh <root>` from this skill's folder. `[target N]` on a line is the target of that module; `?` means unknown: read it. A library's theme or manifest can set a bar colour or the opt-out: read the merged one when a build exists. Read `AppScaffold`-like wrappers before the screens.

Without Bash: read the manifests, themes, navigator files, shared scaffold, every screen with a bottom action, and every back handler, and put each class to it, per platform.

## Classes

| § | Look for | Safe when | Severity | Verb |
|---|---|---|---|---|
| 1 iOS back | `navigationBarBackButtonHidden`, `interactivePopGestureRecognizer` off, `gestureEnabled: false`; a full-screen cover for a short page | a payment in flight, with a visible way out; camera, first-run | medium; high with no other exit | `apply-platform-spec` |
| 2 Android press | `indication = null`, `NoSplash`, `TouchableWithoutFeedback` on an action | another pressed state; it only closes the keyboard | low | `apply-platform-spec` |
| 3 Target size | routed to `mobile-a11y-scan` §3 | | | none |
| 4 Icons, 5 Fonts, 6 Controls | the minority side of the app's own habit: a Material switch, date picker, share or back glyph in an app that adapts elsewhere | a brand control or a mark | low | `unify-platform-icon`, `apply-platform-typography`, `apply-platform-spec` |
| 7 Haptics | a long press or refresh with none, in an app that uses them | it fires one call deeper | low | `add-haptic-feedback` |
| 8 Safe area | `SafeAreaView` from `react-native` (deprecated in 0.81, iOS only); `ignoresSafeArea` on something that holds controls | only a background ignores it | medium; high for a control under the notch or home bar | `respect-safe-area` |
| 9 Elevation | a literal shadow beside a token source | no token source | low | `apply-platform-spec` |

### 10. Navigation
Navigating during composition or `build` (`if (saved) nav.navigate(…)`): it runs again on each redraw. Sign-in that pushes, so back returns to the form; logout that leaves private screens in the stack. Safe: inside an effect, listener or callback; `reset`, `replace`, `popUpTo … inclusive`, `pushAndRemoveUntil`. High. This is a code fault: `routed_to: /mobile-fix`, no verb.

### 11. Edge to edge (target 35 and later)
`windowOptOutEdgeToEdgeEnforcement` (ignored at target 36 on Android 16: a deadline, not a fix); a `Scaffold` whose padding is not used (`{ _ ->`); a button at `bottom: 0`; a bottom bar with no inset; no `imePadding` under a form; `statusBarColor` or `StatusBar backgroundColor` (no effect; the prop is gone in React Native 0.87: low). Safe: `safeDrawingPadding`, `SafeArea`, `useSafeAreaInsets`, a wrapper that applies them. High when a main action is under a bar; else medium. Verb `respect-safe-area`.

### 12. Predictive back (target 36 on Android 16)
`onBackPressed()` or `KEYCODE_BACK` overrides are never called: **what did they guard?** Unsaved input or a payment: high. `WillPopScope` (replaced by `PopScope`); `canPop: false` with no `onPopInvokedWithResult` traps the user; `enableOnBackInvokedCallback="false"` is a delay (low). Safe: `OnBackPressedCallback`, Compose `BackHandler`, React Native `BackHandler`. Verb `apply-platform-spec`.

## Verbs and `/polish`

Only these five: `apply-platform-spec`, `unify-platform-icon`, `apply-platform-typography`, `add-haptic-feedback`, `respect-safe-area`. Anything else carries `routed_to:` and no verb.

Under `/polish`, write `ai/polish/_platform-decisions.md` with four headings, by these names: **Per-platform UI tree evidence** (the `device-harness` captures, or `not captured: <reason>`), **iOS HIG conformance evidence**, **Material 3 conformance evidence**, **Per-screen findings**. A finding there carries `class: platform-conventions`, `subclass`, `platform`, `gate`, `screen`, `file`, `canonical`, `divergence`, `closure_verb` or `routed_to`, `risk`.

## Prove it

Shapes: [`mobile-platform-and-store.md`](../../../../snippets/proof-oracles/mobile-platform-and-store.md). Settled cases: [`precedents/mobile.md`](../../../../snippets/precedents/mobile.md) § 3, § 37, § 38, § 52, § 84 to § 88.

- §8, §11: `device-harness` at API 35 and 36, gesture and three-button navigation, keyboard up and down, a notched simulator. §12: the back gesture on a screen with unsaved input. §10: redraw, then count the stack; back after sign-in.
- No device: `unconfirmed` with the capture to take. Never describe a screen from its source. A high finding is read again by someone else ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)).

Neighbours: state lost when the process dies `mobile-lifecycle-scan`; the store's target date `store-compliance-scan`; type scale, rhythm and tokens ui-ux.

## Output

```
<file:line>  high  §11 edge to edge  android  <the control, the bar, the device>. Gate: targetSdk <n> (<file:line>). Fix: <verb or change>. Proof: <capture | unconfirmed: steps>
§1 none · §2 1 found · … · convention: <per root: adapts | one look> · not run: <why>
```
