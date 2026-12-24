---
description: "Use after /mobile-audit, to close its findings: each is shown failing on a device first, fixed at its shared cause, and proved again on every platform. Not for finding faults (/mobile-audit), app size (/optimize-bundle) or a new screen (/add-screen)."
kind: command
pack: mobile
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /mobile-fix [audit-report-path | finding-id ... | --all] [--device=<name>]

A finding is closed when the check that proved it fails before the fix and passes after it, on a named device, on every platform the app ships to, for every form of the same fault. A test on the computer that imitates the phone proves nothing about a kill, a refusal, a link or a push.

## 1. What to fix

- A report path, or the newest `ai/audits/<date>-mobile*.md`: read its `## What to do next`. Several reports: confirm which.
- Finding ids, looked up in it. Or one finding the user states with its place, platform and evidence.
- None of these: stop and name `/mobile-audit`. Never invent a list.
- `git status --porcelain` must be empty, or the user says which changes are theirs. Then `FIX_BASE=$(git rev-parse HEAD)`.
- **The device**: `--device`, or the one running per platform. None: write the check, mark the row `open (<platform>: no device)`, never closed.

**Sent on:** app size `/optimize-bundle`; an upgrade `/upgrade-dep`; device security `/security-fix` when that pack is installed, else closed here tagged `(owner pack not installed)`.

**Order:** MUST FIX, SHOULD FIX, OPTIONAL. Inside each, shared parts first: the HTTP client, base screen, navigator, push service, queue, app config.

## 2. Ask before these

Asked or parked as the project's `askPolicy` says; what [`ask-policy.md`](../../../snippets/ask-policy.md) § 6 names is always asked. List the item and go on with the others.

- **What the store reads**: a privacy manifest, a data form, purchase or sign-in options, account deletion, `targetSdk`, an SDK that collects data.
- **A permission**: added or removed, a purpose text, a service type, background modes.
- **An OTA `runtimeVersion`**, update URL or certificate: installed apps stop receiving updates until a new build ships.
- **Signing and entitlements. A higher minimum OS**, which drops users.
- **An existing test's expected value**, a skipped test, a new recorded baseline. A new dependency. A design token.

## 3. Each finding, one at a time

1. **Check it again** with [`refute-before-report.md`](../../../snippets/refute-before-report.md) and [`precedents/mobile.md`](../../../snippets/precedents/mobile.md). Refuted: leave it, say why. Unconfirmed: settle it first.
2. **See it fail**, on the check and not on its setup. Keep the failing line. Use a release build when timing, shrinking or background entry points matter.
3. **Fix the shared cause**, copying the sibling that does it right. With generated `android/` and `ios/` folders (Expo), the change goes in app config or a plugin; read the generated result.
4. **See it pass, in every form of the fault, on each platform.** What else uses the changed part still works.
5. **Run the detector again** on the changed files: quiet, and nothing new.
6. **Check your own diff** (§ 4).
7. **Look for the same cause elsewhere**: `N_found == N_fixed + N_explained + N_followup` ([`fix-bug-core.md`](../../../snippets/fix-bug-core.md)).

| Fault | Check that must fail first | Fix, and never |
|---|---|---|
| Input lost on a kill | type, Home, `adb shell am kill <id>`, `ps` shows nothing, reopen from Recents. iOS: background, stop from Xcode, reopen | saved state or a stored draft. Never force-stop, `stopApp`, `recreate()` or `terminate()` as the proof |
| Background work | the scheduler triggered by hand, then a kill in the middle | the platform's scheduler, a service type with a time-out handler |
| Permission | deny, deny twice, revoke while running | ask on the action, a way to Settings, check at each use |
| No timeout | a server that never answers | a timeout in the shared client and an error with Retry. Never a longer test wait |
| Link | cold and warm × signed in, out, expired × valid, broken, someone else's | a parse that cannot throw, the session check before the route |
| Push | open, background, closed × each kind of message | token sent at each launch, deleted at logout here **and** on the server |
| OTA | an update made for another native build | a runtime version tied to native code, signed updates |
| Name, role, gesture | the platform's checker on that screen; keep its count | the shared control. Never hide the node |
| Size, text scaling | the largest font | the minimum on the wrapper. Never `hitSlop` alone, never scaling switched off |
| Lists, redraws | render count or frame trace, with 200 rows | a `render-discipline` verb |
| Main thread, images, start, leaks | StrictMode or Main Thread Checker, decode log, start-up metric, leak check | move the work, decode at display size, defer, release |
| Offline write | kill while saving, while sending, after the server saved; the lost answer sent again; another account | store before "saved", one key kept across tries, a final state the user sees, logout clears all |
| Store | the probe on the built file, then the flow | the declaration. Always § 2 |
| Platform, bridge | the back gesture and insets; the contract on both sides | the platform's own part |

Names and variants of these checks: [`proof-oracles.md`](../../../snippets/proof-oracles.md) § Mobile, V152 to V179. `device-harness` runs them.

**Accessibility:** the checker's count for that fault and for the screen both go down, and no new kind appears. **Cost:** same device, same release build, 10 runs a side; `@device-performance-auditor` judges. A difference inside the spread is `NO-CHANGE`.

## 4. Your own diff

```bash
for t in test-integrity oracle-check; do
  p=.claude/scripts/$t.py; [ -f "$p" ] || p="$HOME/.claude/templates/repo-baseline/.claude/scripts/$t.py"
  python3 "$p" --base="$FIX_BASE" --json
done
git diff -U0 "$FIX_BASE" | rg -n --pcre2 '^\+(?!\+\+).*(?:force-stop|stopApp|\.recreate\(\)|\.terminate\(\)|accessible=\{\s*false|no-hide-descendants|accessibilityElementsHidden|\.accessibilityHidden\(\s*true|ExcludeSemantics|clearAndSetSemantics|allowFontScaling=\{\s*false|maxFontSizeMultiplier=\{\s*1\b|TextScaler\.noScaling|withNoTextScaling|hitSlop=|@SuppressLint|tools:(?:ignore|node="remove")|//\s*ignore(?:_for_file)?:|swiftlint:disable|eslint-disable|@ts-(?:expect-error|ignore)|retryTimes\(|\bit\.skip\(|\bxit\(|@Ignore\b|XCTSkip|(?:targetSdk|minSdk)|IPHONEOS_DEPLOYMENT_TARGET|runtimeVersion)'
git diff --name-only "$FIX_BASE" | rg 'AndroidManifest\.xml|Info\.plist|\.entitlements|PrivacyInfo|app\.(json|config)|eas\.json|build\.gradle|\.pbxproj|\.xcconfig|network_security_config|data_extraction_rules'
```

Exit 1 from a script: the finding stays open. Exit 2 or no script: `self-check: blocked`, read the diff by hand. Every line the searches print is explained in the closure row (a decoration hidden on purpose), has the user's yes, or is reverted.

A swallowed error, a sleep, a retry, a skipped test or a silenced lint rule is never a fix.

## 5. After the last finding

- Tests, typecheck, lint, and a **release build on each platform**. A tool that did not run is `blocked`, never green.
- The judge of that class reads the fix without your reasoning: `@ux-reviewer`, `@offline-sync-auditor` (durable only after a real kill), `@app-store-reviewer`, else `@verifier` (`refute`).
- One finding, one commit, where the repository allows it: `fix(mobile): <what the user lost> (<finding id>)`. Otherwise leave it staged and say so.
- Mark each finding in the report or a `-fix.md` beside it, with the closure table. One line in `ai/dynamic/changelog.md`; decisions owed and rows waiting for a device in `ai/status.md`.
- Run `/mobile-audit` again on what was touched. The verdict must not get worse.

## 6. Output

```
## /mobile-fix: <N closed · M staged · O open (no device) · E waiting for you · K later>
Input: <report> (<total> findings; sent on: <command n, …>)   Devices: <android …, ios … | none>
| Finding | Class | Platform, device, build | Check: before → after | Forms | Checker count | Own diff | Detector | State |
Waiting for you: <finding: the decision, the change, whom it affects>
Tools: <each: PASS | blocked (why)>
Audit again: <was → now>
Status: COMPLETE | INCOMPLETE
```

One row per finding **per platform**. COMPLETE only when every MUST FIX is closed on every platform, or waiting for the user.

End with `## What to do next`: one numbered list, MUST FIX, SHOULD FIX, OPTIONAL, each with `<file:line>`, platform, the fix and its check; for a waiting item the decision; for an open one the device; then `/mobile-audit`, `/learn-from-task`, the pull request ([`review-action-plan.md`](../../../snippets/review-action-plan.md)). Nothing left: one line.
