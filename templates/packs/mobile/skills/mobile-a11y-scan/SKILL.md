---
name: mobile-a11y-scan
description: "Use when asked whether a mobile app works with TalkBack, VoiceOver, large text or switch access, or to check a screen, icon button, tap area, swipe row, toast or theme before release. React Native, Expo, Flutter, Compose, Android Views, SwiftUI, UIKit. Native apps only, not web pages."
kind: skill
pack: mobile
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: mobile-a11y-scan

A screen reader sees the accessibility tree, not the pixels: a name, a role, a state and actions per node, in order. A candidate is a finding when the screen ships, a real user meets it (screen reader, switch, largest text, dark theme), **nothing already supplies it** (a wrapper, a library component, a merged parent), and the platform's checker fails or the fault is plain in the source.

"The labels were added" is not proof. A checker run is.

## Run it

`bash scripts/mobile-a11y-scan.sh <root>` from this skill's folder: group `0` versions, checkers and UI kits, `1` to `8` the classes. Then `bash scripts/rn-a11y-lint.sh <each app root>` for the React Native lint. Read each project wrapper (`AppButton`, `IconAction`) once: one that forwards `onPress` to a bare `Pressable` opens every call site, and that is one finding with its sites.

Without Bash: read every screen and shared component, find each thing that can be pressed, swiped or that appears by itself, and put the classes to it one at a time. A row often has two faults: no name and too small are two lines.

## Classes

### 1. No name (WCAG 4.1.2, 1.1.1)
An icon alone in a `Pressable`, `IconButton` with no `tooltip`, `Icon(contentDescription = null)` inside a button, `ImageButton` with no description, a SwiftUI button with a custom image. Safe: a child `Text`, a merged parent with text, an SF Symbol with a fair name. A label such as "icon" or a file name fails too. High on a main or destructive action, else medium.

### 2. No role or state (4.1.2)
A `Pressable` or `Touchable*` with no `accessibilityRole`; `GestureDetector(onTap:)` or `InkWell` with no button semantics; `clickable` with no `role`; `pointerInput` as the only handler (the reader cannot press it at all: high); `onTapGesture` with no `.isButton`; a touch listener with no `performClick()`. A tab, checkbox or switch built by hand that never says it is selected. Medium.

### 3. Target too small (2.5.8; `THR-A11Y`: 44 pt on iOS, 48 dp on Android)
A fixed `width`/`height` below that on something pressed, also in a style sheet entry the control uses; `shrinkWrap`; `BoxConstraints()` with zero padding; `LocalMinimumInteractiveComponentSize` set to 0. Safe: a Material control that pads itself; a link inside text. `hitSlop` enlarges the touch area, not the frame the checker reads: `unconfirmed` until it runs. Medium; high on a main action or beside a destructive one.

### 4. Text that does not grow (1.4.4)
`allowFontScaling={false}`, `maxFontSizeMultiplier` below 2, `withNoTextScaling`, `fontScale = 1f`, text sized in `dp`, `.system(size:)`, `fixedSize:`, a `dynamicTypeSize` cap, a fixed-height box around text. Safe: one small mark such as a badge or initials. High when set for the whole app, medium for one element.

### 5. Hidden or badly grouped (1.3.1, 1.3.2)
`accessible={true}`, `ExcludeSemantics`, `clearAndSetSemantics` or `children: .ignore` around something that can be pressed: it is gone for the reader (high). A decorative image read aloud (low). A merged label that says less than its parts. Order that differs from what is seen.

### 6. Only by gesture (2.5.1, 2.1.1)
`Swipeable`, `Dismissible`, `SwipeToDismissBox`, `ItemTouchHelper`, a `DragGesture` with no accessibility action. Safe: a button or menu does the same; SwiftUI `.swipeActions`. High when it is the only way, else medium.

### 7. Never announced (4.1.3)
A home-made toast, banner, inline error after sending, or a count that changes, with no live region or announcement. Safe: `SnackBar`, Material `Snackbar`; a banner there from the start. Medium; high for an error on submit or a lost connection while writing.

### 8. Contrast (1.4.3, 1.4.11)
Text under 4.5 : 1, large text and icons under 3 : 1, in both themes. Group `8` lists colours written outside the theme. Two literal colours in the source can be computed; anything themed or over a picture needs a render: `blocked (no render)`, never "checked".

## Prove it

Checkers, by stack: [`references/checkers.md`](references/checkers.md). Shapes: [`mobile-a11y.md`](../../../../snippets/proof-oracles/mobile-a11y.md). Settled cases: [`precedents/mobile.md`](../../../../snippets/precedents/mobile.md) § 37, § 60 to § 66.

- React Native Testing Library and Flutter tests run with no device; the rest needs one. No device: those rows stay `unconfirmed`, never a pass.
- Each screen in each state (loading, empty, error, content), at the largest text, in dark theme, on both platforms.
- A clean run is the automated floor. The walk with TalkBack and VoiceOver stays a person's: say so. Web tools (axe, Lighthouse) prove nothing here.
- `@ux-reviewer` (ui-ux) judges when installed; else a high finding is read again by someone else ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)).

Neighbours: web pages `a11y-code-scan`; label text and right-to-left `i18n-scan` (frontend); insets and back `platform-conventions-audit`; missing states `ui-state-scan` (ui-ux).

## Output

```
<file:line>  high  §1 name  <the control, the screen, what the user hears or cannot do>. WCAG 4.1.2. Fix: <change in the project's component>. Proof: <checker | plain in source | unconfirmed: test>
§1 2 found · §2 none · … · §8 blocked (no render)
```
