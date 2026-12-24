# Accessibility checkers, by stack

Read the block for the stack found. Each test fails before the fix.

| Stack | Checker | Needs |
|---|---|---|
| React Native, Expo | `@testing-library/react-native` 14: `await render(<Screen/>); screen.getByRole('button', { name: 'Add to cart' })`. Action: `fireEvent(row, 'accessibilityAction', { nativeEvent: { actionName: 'delete' } })` | no device |
| Flutter | `final h = tester.ensureSemantics(); await expectLater(tester, meetsGuideline(androidTapTargetGuideline));` also `iOSTapTargetGuideline`, `labeledTapTargetGuideline`, `textContrastGuideline`; then `h.dispose()`. Large text: `TextScaler.linear(2.0)` | no device |
| Compose | `ui-test-junit4-accessibility` (Compose 1.8 and later): `composeTestRule.enableAccessibilityChecks(); composeTestRule.onRoot().tryPerformAccessibilityChecks()` | device, or Robolectric where the project runs it |
| Android Views | `espresso-accessibility`: `AccessibilityChecks.enable().setRunChecksFromRootView(true)` | device |
| SwiftUI, UIKit | `XCUIApplication().performAccessibilityAudit(for: [.sufficientElementDescription, .hitRegion, .trait, .action, .parentChild, .dynamicType, .textClipped, .contrast, .elementDetection])` (iOS 17, Xcode 15 and later) | simulator |

Largest text on a device: `adb shell settings put system font_scale 2.0`; `xcrun simctl ui booted content_size accessibility-extra-extra-extra-large`. Put both back after the run.

What each stack uses for the fix:

| Stack | Name | Role | Size | Action | Announce |
|---|---|---|---|---|---|
| React Native | `accessibilityLabel` | `accessibilityRole` | `minWidth`, `minHeight` | `accessibilityActions` + `onAccessibilityAction` | `accessibilityLiveRegion`, `AccessibilityInfo.announceForAccessibility` |
| Flutter | `tooltip`, `Semantics(label:)` | `Semantics(button: true)` | `MaterialTapTargetSize.padded` | `customSemanticsActions` | `liveRegion: true`, `SemanticsService.sendAnnouncement` |
| Compose | `contentDescription` | `clickable(role = Role.Button)` | `minimumInteractiveComponentSize()` | `semantics { customActions = … }` | `liveRegion = LiveRegionMode.Polite` |
| Android Views | `android:contentDescription` | `performClick()` | `minWidth`, `minHeight` 48 dp | `ViewCompat.addAccessibilityAction` | `accessibilityLiveRegion` |
| SwiftUI, UIKit | `.accessibilityLabel` | a real `Button`, `.accessibilityAddTraits(.isButton)` | `.frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())` | `.accessibilityAction(named:)` | `AccessibilityNotification.Announcement(…).post()` |
