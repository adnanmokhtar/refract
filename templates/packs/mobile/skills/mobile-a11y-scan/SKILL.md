---
name: mobile-a11y-scan
description: "Checks a native mobile app for TalkBack, VoiceOver, large text and switch use: controls with no name or role, small tap areas, text that does not grow, gesture-only actions, silent errors, contrast. Not for web pages (a11y-code-scan)."
kind: skill
pack: mobile
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: mobile-a11y-scan

A candidate is a finding when the screen ships, a real user meets it, **nothing already supplies it** (a wrapper, a library component, a merged parent), and the platform's checker fails or the fault is plain in the source. "The labels were added" is not proof; a checker run is.

`bash scripts/mobile-a11y-scan.sh <root>` from this skill's folder: group `0` versions, checkers and UI kits, `1` to `8` the classes. Then `bash scripts/rn-a11y-lint.sh <each app root>` for the React Native lint. Read each project wrapper (`AppButton`, `IconAction`) once: one that forwards `onPress` to a bare `Pressable` opens every call site, and that is one finding with its sites. Without Bash: read every screen and shared component, find each thing that can be pressed, swiped or that appears by itself, and put the classes to it. A row often has two faults: no name and too small are two lines.

## Classes

### 1. No name (WCAG 4.1.2, 1.1.1)
Missed: `IconButton` with no `tooltip`, `Icon(contentDescription = null)` inside a button, `ImageButton`, a SwiftUI button with a custom image, a label such as "icon" or a file name. Safe: a child `Text`, a merged parent with text, an SF Symbol with a fair name. High on a main or destructive action, else medium.

### 2. No role or state (4.1.2)
A `Pressable` with no `accessibilityRole`; `GestureDetector(onTap:)` or `InkWell` with no button semantics; `clickable` with no `role`; `pointerInput` as the only handler (the reader cannot press it at all: high); `onTapGesture` with no `.isButton`; a touch listener with no `performClick()`; a hand-made tab, checkbox or switch that never says it is selected. Medium.

### 3. Target too small (2.5.8; `THR-A11Y`: 44 pt on iOS, 48 dp on Android)
Also a size set in a style sheet entry, `shrinkWrap`, `BoxConstraints()` with zero padding, `LocalMinimumInteractiveComponentSize` set to 0. Safe: a Material control that pads itself; a link inside text. `hitSlop` enlarges the touch area, not the frame the checker reads: `unconfirmed` until it runs. Medium; high on a main action or beside a destructive one.

### 4. Text that does not grow (1.4.4)
`allowFontScaling={false}`, `maxFontSizeMultiplier` below 2, `withNoTextScaling`, `fontScale = 1f`, text in `dp`, `.system(size:)`, `fixedSize:`, a `dynamicTypeSize` cap, a fixed-height box around text. Safe: one small mark such as a badge. High when set for the whole app, medium for one element.

### 5. Hidden or badly grouped (1.3.1, 1.3.2)
`accessible={true}`, `ExcludeSemantics`, `clearAndSetSemantics` or `children: .ignore` around something that can be pressed: it is gone for the reader (high). A decorative image read aloud (low). A merged label that says less than its parts. Order that differs from what is seen.

### 6. Only by gesture (2.5.1, 2.1.1)
`Swipeable`, `Dismissible`, `SwipeToDismissBox`, `ItemTouchHelper`, a `DragGesture` with no accessibility action. Safe: a button or menu does the same; SwiftUI `.swipeActions`. High when it is the only way, else medium.

### 7. Never announced (4.1.3)
A home-made toast, banner, inline error after sending, or a count that changes, with no live region. Safe: `SnackBar`, Material `Snackbar`. Medium; high for an error on submit or a lost connection while writing.

### 8. Contrast (1.4.3, 1.4.11)
In both themes. Two literal colours in the source can be computed; anything themed or over a picture needs a render: `blocked (no render)`, never "checked".

## Prove it

Checkers, by stack: [`references/checkers.md`](references/checkers.md). Shapes: [`mobile-a11y.md`](../../../../snippets/proof-oracles/mobile-a11y.md). Settled cases: [`precedents/mobile.md`](../../../../snippets/precedents/mobile.md) § 37, § 60 to § 66.

- React Native Testing Library and Flutter tests run with no device; the rest needs one. No device: those rows stay `unconfirmed`, never a pass.
- Each screen in each state (loading, empty, error, content), at the largest text, in dark theme, on both platforms.
- A clean run is the automated floor. The walk with TalkBack and VoiceOver stays a person's: say so. Web tools (axe, Lighthouse) prove nothing here.
- `@ux-reviewer` (ui-ux) judges when installed; else a high finding needs a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)).

Label text and right-to-left: `i18n-scan` (frontend). Missing states: `ui-state-scan` (ui-ux).

## Output

```
<file:line>  high  §1 name  <the control, the screen, what the user hears or cannot do>. WCAG 4.1.2. Fix: <change in the project's component>. Proof: <checker | plain in source | unconfirmed: test>
§1 2 found · §2 none · … · §8 blocked (no render)
```
