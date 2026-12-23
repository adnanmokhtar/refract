---
description: "Use to add ONE mobile screen to an existing flow, tab or modal stack: route, screen, state, links, texts, accessibility and tests, copied from the closest sibling screen. Not for two or more screens (/add-feature) or changing an existing screen."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /add-screen

## Pack overlay — one screen

The procedure is the delivery pack's `lane-mobile` skill (`.claude/skills/lane-mobile/SKILL.md`), run unchanged: prior-art gate, sibling-shape halt, new-dependency gate, standards gate, reviewers, `UNREVIEWED(<axis>)` means INCOMPLETE. This page holds only what a single screen adds. No such skill installed: stop and say `Missing: the delivery pack — run /setup-project --refresh`.

**The closest sibling screen is the truth.** Name its path. None in this stack: ask for the model screen when the project's `askPolicy` says `technical: ask`; otherwise follow the platform's documented conventions and list the shape in the report ([`ask-policy.md`](../../../snippets/ask-policy.md) § 3).

### Copy from the sibling

Any difference is `drifted` ([`sibling-shape-halt.md`](../../../snippets/sibling-shape-halt.md)):

- folder and file names; the screen's outer container; how the route is declared and typed
- where state lives; the query keys; how errors are shown
- loading, error, empty and content, all four
- text keys `<module>.<screen>.<key>`
- native parts: purpose texts, manifest entries, link registration, push route

### How careful

T1 when it mirrors a sibling with no permission, native configuration or write. A new permission, biometrics or secrets, a write, or anything the store may refuse makes it a delivery `/add-feature --lane=mobile` run at T3, with `@security-auditor` and `@app-store-reviewer`.

### Sensitive data, before any form

A payment card, password, government or health number, or someone's access token never gets an ordinary text field: use the provider's own native part. The full rule is [`.claude/commands/add-crud-page.md` § Data-sensitivity gate](../../frontend/commands/add-crud-page.md) (frontend pack). No provider part in the project: stop. A token goes to Keychain or Keystore, and biometrics protect the key, not the screen (`ai/patterns/native-storage.md`).

### Design (`@mobile-architect`)

```
## Screen: <name>          mirrors <sibling path>
Route        stack · name · link path · typed params · modal or push
Parts        | name | path | kind |
Data         | what | source | cache |
State        local or store · what survives the app being killed, and how
Writes       endpoint · confirm · works / degrades / blocks offline
Reached from parent · push · link
Texts        | key | each language |
Access       a name for each control · how loading is announced
Tests        | layer | file |
Open         <question, what settles it>
```

Targets: 44 × 44 pt on Apple, 48 × 48 dp on Android.

### Also read

The navigator file. `native-storage.md` when it stores, `offline-sync.md` when it writes, `permissions.md` when it asks, `deep-linking.md` when a link or push can open it (all in `ai/patterns/`).

### Link registration

Register the route in the link configuration **and** the native project, even when nothing links to it yet. A screen behind sign-in keeps the target, signs in, then opens it (`deep-linking.md` § Defensive patterns).

### Check, besides the lane's own

- Open it from its parent, go back: the state is kept.
- Open it by link with the app closed and open: `xcrun simctl openurl booted "<scheme>://<path>"`, `adb shell am start -W -a android.intent.action.VIEW -d "<url>"`.
- It holds typed text: kill the app and reopen (`device-harness` § 7).
- The largest font, dark theme, right to left.

### Output format

The delivery `/add-feature` output. Always: files; tests on both platforms; text keys per language; permissions, links and push handlers touched; `observability: <what | none configured>`; the tier and what set it; what did not run.
