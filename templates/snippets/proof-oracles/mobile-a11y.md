# Proof oracles: mobile accessibility

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Tier **D** is a booted device or emulator, **I** an instrumented or widget test, **A** the shipped artifact (merged manifest, signed entitlements, bundle), **S** a static trace. **No booted device means `SKIPPED`, never PASS**. Release or profile build. Both platforms the product ships to; one is `PARTIAL`. **[K]** marks a command not re-checked: read the installed version first. Settled questions: [`../precedents/mobile.md`](../precedents/mobile.md).

## Oracles

- **Native a11y checker** (V160, V167): the platform checker reports no new violation at the screen-state
- **Name and role query** (V164, V166): every interactive element on the screen-state is found by role **and** accessible name; the custom action fires through the accessibility API

## Native accessibility checkers

RNTL and Flutter run on the host. Compose, Views and iOS need an emulator or simulator; without one the row is `SKIPPED (no device)`, never PASS.

- React Native: `@testing-library/react-native` 14.0.1: `await render(<Screen />)`, then `screen.getByRole('button', { name })`; a nameless or role-less control throws (I).
- Flutter: `tester.ensureSemantics()` (dispose the handle), then `await expectLater(tester, meetsGuideline(…))` with `androidTapTargetGuideline`, `iOSTapTargetGuideline` (44 × 44), `labeledTapTargetGuideline`, `textContrastGuideline` (I).
- Compose 1.8.0 and later: `androidx.compose.ui:ui-test-junit4-accessibility`, `composeTestRule.enableAccessibilityChecks()`, then `onRoot().tryPerformAccessibilityChecks()` (D; I where the project runs Robolectric).
- Views: `androidx.test.espresso:espresso-accessibility` 3.7.0, `AccessibilityChecks.enable().setRunChecksFromRootView(true)`: without the root flag only the view acted on and its descendants are checked (D).
- iOS 17 / Xcode 15 and later: `XCUIApplication().performAccessibilityAudit(for:_:)`; audit types `contrast`, `elementDetection`, `hitRegion`, `sufficientElementDescription`, `dynamicType`, `textClipped`, `trait`, `action`, `parentChild`, `all` (D, simulator).
- Largest size: `adb shell settings put system font_scale 2.0`; `xcrun simctl ui booted content_size accessibility-extra-extra-extra-large` [K]; Flutter `TextScaler.linear(2.0)` in a `MediaQuery` around the widget.

## Class variants

### V160. Native accessibility: native a11y checker

- the screen in each state (loading, empty, error, content); the largest font scale; dark theme; RTL; both platforms; an open dialog or sheet
- pass: no new checker violation; every interactive element has a name and role; targets meet 48 dp / 44 pt

### V164. Native names and roles: name and role query

- each state of the screen; an open dialog or sheet; icon-only buttons; rows whose name should come from merged text; wrappers (`AppButton`, `Tappable`) and their call sites
- both platforms; RN touchables, Flutter `GestureDetector` / `InkWell`, Compose `pointerInput`, Views touch listeners, SwiftUI `onTapGesture` and icon-only `Button`, UIKit image buttons
- pass: each element is found by role and name; no checker reports a missing name, description or trait

### V165. Target size and text scaling: largest-size render

- **Proof**: at the largest font / display size the text has grown and nothing clips; targets meet 44 pt / 48 dp
- the largest font scale (Android 2.0, iOS AX5) and display size; dark theme; RTL; landscape; both platforms
- every pinned scope: a root builder, a theme density, a global default, each fixed-size text; every small target, `hitSlop`-only enlargement, shrink-wrapped Material target and turned-off minimum
- pass: body text reaches 200 % without clipping; every target meets 44 pt / 48 dp (`THR-A11Y`); fixed-size marks are the only pinned text

### V166. Grouping, gestures and announcements: name and role query + action + announcement

- every container that merges, clears or hides semantics; each swipe, drag or multi-finger action; each toast, banner, inline error and count that changes without focus moving
- pass: no interactive child is hidden; every gesture action is invocable through the accessibility API; every status change is announced or sits in a live region

### V167. Contrast: native a11y checker

- light and dark themes; disabled, pressed and focused states; text over images; the error colour on its surface
- pass: text ≥ 4.5 : 1 (3 : 1 large text and non-text) by the platform checker on a render; no render, no pass
