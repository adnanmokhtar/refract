# mobile pack — changelog

Release history for `templates/packs/mobile/`, newest first.

Hard rule **A27** requires every pack source to ship `_version.json` + `CHANGELOG.md`.
`_version.json` holds the machine-readable stamp (`version`, `released`, `min_setup_command`,
`deprecated`) plus a one-line `summary` of the current release; this file holds the prose record. It
was previously the `changelog` object inside `_version.json` — history buried in JSON string
literals, neither diffable nor greppable. Every entry below is reproduced verbatim; nothing was
condensed.

## 3.1.1 — 2026-12-30

The scripts run on Windows (Git Bash) as on macOS and Linux. They find a `python3` that runs, read and write UTF-8, and end their lines with LF.

## 3.1.0 — 2026-12-29

Every page holds what a strong model does not know: the goal, the limits and the facts, shorter than before. 28,361 words before, 25,486 now.

- Rewritten: `STACK`, `_essentials`, `_topics`, `agents/app-store-reviewer`, `agents/device-performance-auditor`, `agents/mobile-architect`, `agents/offline-sync-auditor`, `ai-patterns/app-lifecycle`, `ai-patterns/deep-linking`, `ai-patterns/mobile-api-contract`, `ai-patterns/native-storage`, `ai-patterns/offline-sync`, `ai-patterns/ota-updates`, `ai-patterns/permissions`, `ai-patterns/push-notifications`, `ai-patterns/release-pipeline`, `commands/add-feature`, `commands/add-screen`, `commands/mobile-audit`, `commands/mobile-fix`, `commands/optimize-bundle`, `commands/refactor`, `references/expo`, `references/flutter`, `references/jetpack-compose`, `references/react-native`, `references/swiftui`, `rules/mobile-principles`, `rules/render-discipline`, `skills/app-size-scan`, `skills/device-harness`, `skills/mobile-a11y-scan`, `skills/mobile-a11y-scan/references/checkers`, `skills/mobile-lifecycle-scan`, `skills/mobile-perf-scan`, `skills/native-bridge-audit`, `skills/offline-sync-scan`, `skills/platform-conventions-audit`, `skills/store-compliance-scan`, `skills/store-compliance-scan/references/gate-pages`.

## 3.0.1 — 2026-12-24

Every page read whole against the scripts, the other pages and a real project; wrong commands, dead links and examples that could not work are fixed.

- Changed: the topic list, `agents/mobile-architect`, `ai-patterns/ota-updates`, `commands/mobile-audit`, `commands/optimize-bundle`, `commands/refactor`, `rules/mobile-principles`, `rules/render-discipline`, `skills/mobile-perf-scan`.

## 3.0.0 — 2026-12-23

Long pages were not read whole, and a plain request often found as much. The method is now short and reads first.

- `/mobile-audit` reads every source and config file whole, app by app, notes what is wrong, then puts one page of questions to each kind of file. Every confirmed finding is printed with its `path:line`. Flags, class families, the two severity scales, the device lane and the verdict words are unchanged.
- Search patterns moved from the nine skill pages into each skill's `scripts/`; the pages say how to read the hits and how to work without a shell. Section numbers are unchanged.
- `store-compliance-scan` still holds the only table of store dates; the addresses of the pages are in its `references/gate-pages.md`. The lint lane and checker versions of `mobile-a11y-scan` are in its `references/checkers.md`.
- `rn-a11y-lint.sh` runs Android's `lintRelease` only with `ANDROID_LINT=1`, because it writes to the build folder.
- The four agents, the patterns, the framework references and both rules are a fraction of their old length. Agent contracts are unchanged.

## 2.1.0 — 2026-12-21

- **askPolicy.** The pack's "asks the user / STOPS and asks" lead-ins now name the project's `askPolicy` (`templates/snippets/ask-policy.md`): it decides which of the listed points are asked, and when — at the start, or parked with their piece mid-run. Each line keeps the decision it is about; what that snippet's § 6 reserves (data deleted, production, money moved, a live migration, a one-way door) is asked under any policy.
- **askPolicy, review round.** Mid-run technical stops in this pack (a first-of-its-kind shape, a gap-count halt, a name collision, an undetectable field) now follow the policy: asked under `technical: ask`, decided from the documented default and listed under `technical: decide`; a § 6 item (data deleted, production, money, a live migration, a one-way door, a target that may be production) is asked under any policy.

## 2.0.4 — 2026-12-21

- **`/refactor` under `/task`:** the pack overlay cites [`card-run-record.md`](../../snippets/card-run-record.md) like `/fix-bug` and `/enhance-ui` do, so a card routed to this copy writes its run record. Without it `/task` stopped every refactor card as a stale install, and a refresh installed a copy that still failed.

## 2.0.3 — 2026-12-20

- **Routing descriptions:** every agent description in this pack now says when to use the agent AND when not to, naming the agent or command that owns the neighbouring ask (`Not for … (@other)`). The harness picks an agent by its description alone; a description that only said what the agent does let two agents claim one ask. `lint-description-budget.sh` § AGENT ROUTING now fails an agent description with no when-not clause, or an unquoted one YAML would cut.

## 2.0.2 — 2026-12-10

- **Installed paths:** pack-source paths in this pack's files (`<pack>/rules/x.md`, `ai-patterns/x.md`) now read as the project sees them (`.claude/rules/x.md`, `ai/patterns/x.md`), so a citation resolves after install. `lint-pack-source-paths.py` keeps it so.

## 2.0.1 — 2026-10-10

**Grep gaps the `mobile-defects` benchmark fixture found (its `DEFECTS.md` IR-1–IR-7), and citations switched to the merged oracles.** Every fix was re-measured on the fixture (94/94 seeds still printed, 18 false and 6 duplicate lines gone) and on the program's multi-stack sample (same lines as before).

- `mobile-a11y-scan` 2a / 3a run with `-U` and the JSX-aware tag body, so a multi-line `<Pressable` whose `accessibilityRole` or `hitSlop` sits on a later line is no longer role-less (IR-1).
- `mobile-perf-scan` 2a runs with `-U` and needs `<FlatList` to start a JSX element, not the generic in `useRef<FlatList<…>>` (IR-2); 7d skips the React Native template's owned `var reactNativeDelegate` (IR-3).
- `offline-sync-scan` 3c reads `void` as a declaration only with a body, and a name ending in `On…` as a trigger — JS `void flush();` and a Dart `drainOnNetworkChange` listener are not drains (IR-4).
- `app-size-scan` adds an `…/app` root's parent only when it is the Gradle build root (`settings.gradle*`), so an Expo root named `app` never adds `.`; roots are folded; greps 0–2 carry the exclusions; § 6 says `not compared` when every source file is under an excluded path (IR-5). § 1 skips a root build file that declares `com.android.application` with `apply false` (IR-6).
- `store-compliance-scan` 8a inventories SDKs written as Gradle coordinates, scoped npm names and `react-native-` wrappers (`firebase-analytics`, `sentry-android`, `dd-sdk-android`, `react-native-appsflyer`) (IR-7); 4a sorts the files it names, so the line is stable run to run.
- The pre-flight measurements no longer say every `benchmarks/fixtures/*` prints `N/A`: they name `mobile-defects` and its counts; `/mobile-audit`'s context-map measurement adds it.
- `/mobile-audit`, `/mobile-fix` and `offline-sync-scan` cite `proof-oracles.md` § Mobile (V152–V179) instead of the unmerged oracle draft.

## 2.0.0 — 2026-10-10

**The pack could describe a mobile defect and could prove almost none.** Its classes lived in
prose — four agents, nine patterns with path-less greps — and one oracle (process death, Android
only). Batch 3 (Track A) turned it into detectors, an audit, a fixer and a device harness with both
halves. Major, because a skill was renamed and three agents changed their tools and contracts.

- **Five new detector skills**, each a single pre-flight script (every `rg` names its path, release
  exclusions, version gates read from the lockfile), a class-coverage block, a 3,000-hit path and a
  failing-first device oracle: `mobile-lifecycle-scan` (§ 1–§ 7: process death, background and FGS
  limits, permissions, timeouts, deep-link payloads, push, OTA), `mobile-a11y-scan` (§ 1–§ 8: name,
  role, target size, text scaling, reading order, actions, announcements, contrast — judged by
  `@ux-reviewer` when ui-ux is installed), `mobile-perf-scan` (§ 1–§ 7: lists, identity, rebuild
  waste, thread blocking, image decode, startup, leaks), `offline-sync-scan` (§ 1–§ 6: queue
  durability, replay identity, ordering and poison, conflict policy, identity bleed, reachability),
  `store-compliance-scan` (§ 1–§ 9, holding the pack's **single** dated store-gate table, G1–G18).
- **Three rewrites.** `platform-conventions-audit` no longer halts on an input nothing produced; it
  reads conventions from the code and adds edge-to-edge insets (targetSdk 35/36) and predictive back.
  `native-bridge-audit` stops offering the legacy bridge as a peer: New Architecture only from RN
  0.82. **`bundle-analyze` is renamed `app-size-scan`** — the old name collided with the frontend
  pack's skill, and `/perf-audit` dispatched by bare name; size is proved by a release-artifact delta.
- **`/mobile-audit` and `/mobile-fix`.** A read-only audit with static, artifact and device lanes,
  a fixed class ledger, two severity axes (engineering, store release-blocker) and a GO /
  GO-UNVERIFIED / NO-GO verdict; and a fixer that re-verifies, reproduces each finding failing first
  at its tier on a device, fixes the root, runs the class variants and never closes a row without a
  device.
- **`device-harness` gained its iOS half** (launch metric and `xctrace`, the accessibility tree,
  the backgrounded `kill -9` restore with its proof line), and § 7 now relaunches from **Recents**
  after `am kill`, not from the launcher or `monkey`.
- **Agents.** `device-performance-auditor`, `offline-sync-auditor`, `app-store-reviewer` and
  `mobile-architect` carry `## Contract` blocks. The three judges name the detector whose rows they
  grade (`mobile-perf-scan` with `device-harness`, `offline-sync-scan`, `store-compliance-scan`) and
  hold Bash and Skill to run them; `device-performance-auditor` had no shell yet was told to run the
  harness or stop. `app-store-reviewer` § 1 now points at the dated table instead of keeping a copy
  that lacked four of its rows. Their `_examples/` abridgements were deleted (stale routing, no
  Contract) and `_topics` falls back to the sources.
- **Precedents.** The skill-local false-positive lists (a11y a–g, perf a–f, offline O1–O7, store
  S1–S4, platform, bridge, size) are numbered in `precedents/mobile.md` § 60–97 and cited by number.
- **Defects fixed in place.** `_essentials` claimed the security pack covered keychain and pinning
  and that `a11y-quick-check` ran on mobile (both false; now `mobile-security-scan` and
  `mobile-a11y-scan`), and lists the detectors and the audit and fix commands; permissions, push and
  release-pipeline greps gained paths and lost `2>/dev/null`; `native-storage` no longer recommends
  Realm Sync (end of life 2025-09-30); `deep-linking` replaces the discontinued `uni_links` and a
  nonexistent `expo push` command; `push-notifications` prunes on FCM v1 `UNREGISTERED` and Expo
  `DeviceNotRegistered`; `optimize-bundle` stops reading size from `xcodebuild -showBuildSettings`;
  the 16 KB and target-API dates in `release-pipeline`, `optimize-bundle` and `jetpack-compose` point
  at the one table; `references/react-native.md` and `flutter.md` gain Accessibility sections and
  stop framing the New Architecture as opt-in; pointers into the old `/add-feature` sections now
  resolve in the delivery pack's `lane-mobile`; `mobile-lifecycle-scan` grep 3a checks a purpose
  string per root (one app's `Info.plist` no longer hides another's missing key).

## 1.10.0 — 2026-10-05

**The pack's `/add-feature` became a lane of the one delivery run (architecture proposal Phase 4).**

`commands/add-feature.md` is now a thin lane preset (installed as `/add-feature.mobile`) that hands the ask to the delivery pack's cross-stack `/add-feature` with `--lane=mobile`. The mobile procedure was CUT, not rewritten, into `delivery/skills/lane-mobile/SKILL.md`; `/add-screen` now overlays that skill (its `§ Phase 3`, `§ Phase 6`, `§ Hard rules` citations resolve there) and reads the run tiers T1–T3 instead of the removed closure-verb table. The reviewer cascade became a lens set the orchestrator fans out in parallel (read-only lenses parallelise safely).

## 1.9.2 — 2026-10-02

**A missing reviewer no longer turns into the builder reviewing itself.** `/add-feature`'s
Phase 4 cascade said "perform that review inline" when `@security-auditor`, `@app-store-reviewer`,
`@offline-sync-auditor`, `@device-performance-auditor` or `@ux-reviewer` was not installed — the
builder graded its own change. Now the axis is reported `UNREVIEWED(<axis>) — <agent> not installed
(<pack> pack)` and the run ends **INCOMPLETE**, naming `/setup-project --include=<pack>`.
`/add-screen` (which inherits the cascade) and `_essentials.md` name the new contract.
`scripts/lint-self-review.sh` fails the build if the old phrasing returns.

## 1.9.1 — 2026-08-22

**`references/expo.md` was a delta on a base file the installer does not guarantee.** The file
opened with "Read `references/react-native.md` first" and closed by telling the reader that "the
React Native fingerprint column applies unchanged". Both are true statements about a file that may
not be there. `phase-4.2-apply.md` installs references with
`for fw in <detected-frameworks>; do cp .../references/${fw}.md`, `<detected-frameworks>` is defined
nowhere in `templates/phases/` or `scripts/`, and nothing in the repo pairs `expo` with
`react-native`. An Expo-only detection therefore installs `expo.md` alone, whose first instruction
points at an absent file.

1.9.0 made that gap more expensive. Moving the per-framework fingerprints out of
`rules/render-discipline.md` and into `references/<framework>.md § Render-discipline fingerprints`
was the right call for the always-loaded budget, but `expo.md` was the one reference of five that
never got the section (`flutter`, `jetpack-compose`, `react-native`, `swiftui` all have it). So an
Expo project lost the base layer *and* the entire fingerprint layer that `render-discipline.md`
sends it to read — while `_essentials.md` stated the fingerprints had "moved into
`references/<framework>.md`", which for Expo was not true of any installed file.

`expo.md` now carries `## Render-discipline fingerprints`. It **routes** rather than duplicates:
Expo runs the React Native renderer, so all 8 detector signals are the React Native column, named as
canonical and deliberately not restated — copying the 8 rows would create exactly the multi-copy
drift the ui-ux pack spent 1.25.2 removing from its duration scale. What the section adds is the two
deltas that are genuinely Expo's, and neither is in the React Native column:

- Detectors 1 (`oversized-state-scope`) and 8 (`logic-in-view`) land in `app/`, because a file in the
  router tree *is* a screen component — and state held in a `_layout.tsx` re-renders every route that
  layout wraps, which is detector 1 at the widest scope the app has. Audit `app/` before
  `src/features/`.
- Closing detectors 5 and 6 means adding a package, and in Expo that is `npx expo install`, never
  `npm install` — `@shopify/flash-list` and `react-native-reanimated` must resolve to the version the
  installed SDK was built against.

The header now states the dependency as an instruction ("if it is not installed beside this file,
install it too") rather than an assumption, and says why it holds — an Expo app *is* a React Native
app, SDK 57 pairing with RN 0.86 per the version table already cited at the top of the file.

This is a containment fix, not a repair of the root cause. The installer still has no rule pairing
`expo` with `react-native`, and `<detected-frameworks>` is still undefined; both live in
`templates/phases/phase-4.2-apply.md` and are raised as integrator requests.

## 1.9.0 — 2026-08-22

**The pre-1.7.0 layer, graded for the first time.** 1.7.0 and 1.8.0 added four patterns, three
references and two auditors under a sourcing discipline — cite the URL or say what determines the
answer. Everything authored before that had never been held to it. This release holds it: all four
commands, all four skills, five patterns and the two oldest references.

**`/add-screen` is now a scope-narrowing overlay on `/add-feature`** (250 → ~140 lines, and the
duplicated 60% is gone). It was the weaker of two near-identical commands and was missing every
safety mechanism the stronger one has: the reviewer precondition table, `@security-auditor`,
`@app-store-reviewer`, the BLOCKER halt rule, and the not-installed inline-review fallback. The
consequence was concrete — a Heavy tier *defined by* "biometric / Keychain / secrets touch"
dispatched no security review at all, and a saved-payment-methods screen shipped with no store
review, no durability audit, and three unreadable file paths in Phase 3 (`components.md`,
`navigation.md`, `data-fetching.md` are frontend pattern names and were never installed here). The
overlay keeps what a *screen* actually adds — screen-level mirror axes, the Phase 2 design, the
deep-link registration — and inherits the rest.

**The dispatch graph is closed.** `@offline-sync-auditor` and `@device-performance-auditor` shipped
at 1.8.0 with nothing that called them, while `/add-feature` already defined its Heavy tier by
"write-path mutation" (the first agent's exact domain) and its Standard tier by "bundle / cold-start
delta check" (the second's). Both now have precondition rows in the Phase 4 cascade.

**A sensitive-entity gate, by reference and not by re-derivation.** A screen collecting a payment
instrument, credential, government or health identifier is refused the generic scaffold on those
fields. The rule and its surface-by-surface branch table live in `frontend/commands/add-crud-page.md`
§ Data-sensitivity gate and are cited there rather than copied — two versions of that rule would
drift. What mobile adds is the two consequences the web branch does not have: where the token lands
(Keychain / Keystore) and the biometric unlock in front of it.

**Biometric guidance, which the pack did not have.** A grep for `LAContext`, `BiometricPrompt`,
`LocalAuthentication` or `kSecAccessControlBiometryCurrentSet` across the whole pack returned
nothing; the deepest content was one matrix cell. `native-storage.md` § Biometric-gated secrets now
carries the mechanism (biometry constrains the *item*, it does not store anything — a boolean
checked after a callback is a UI gesture in front of an unprotected item), the enrollment-change
invalidation contract on both platforms with the sentence each publishes, the passcode-fallback
decision, and the re-provision path an invalidated key requires.

Above that mechanism sits the decision the pack was also missing, and it is an architecture
decision rather than a storage one: `mobile-architect.md` § **Biometric gates** now forces the
choice between **biometry gating the UI** (an evaluate call returns true; whoever can read the
storage still reads it) and **biometry gating the key** (the Keystore / Keychain refuses to use the
key without a fresh authentication), with a halt condition on any proposal that names neither. It
carries the three consequences a design stopping at "we'll add Face ID" discovers in production —
the enrollment-change decision (Apple's `.biometryCurrentSet` vs `.biometryAny`, Android's
`setInvalidatedByBiometricEnrollment`, which is **true by default** on API 24+), the four-way
failure set that makes the fallback a design rather than a `catch`, and the iOS keychain surviving
uninstall. The per-platform API surface went where hard rule 7 puts platform specifics —
`references/swiftui.md` (`LAPolicy`, `LAError.biometryLockout`, the `SecAccessControl` flag table)
and `references/jetpack-compose.md` (`BiometricPrompt`, the `canAuthenticate()` status codes,
`setUserAuthenticationRequired` + `CryptoObject`) — with short, version-checked pointers in
`react-native.md`, `flutter.md` and `expo.md` naming which mechanism each ecosystem's package
actually exposes, because the common wrappers expose only the UI gate.

**`app-store-reviewer` gained the three things a 12/12-verified agent was still missing.** The
16 KB page-size row now sits in § 1 as a dated machine gate with both quoted sentences and the NDK
trigger. § 7 gained the one battery finding that is a store finding: excessive partial wake locks
carry a Play visibility consequence at a *different rate* from the 2-hour measurement figure —
"more than 5% of app sessions across all devices in a 28-day period" — and `device-performance-auditor`
[P6] now says explicitly that the two numbers must never be merged into one claim. The
closed-testing row was universal and is conditional: the requirement applies to "personal Google
Play Console accounts created after November 13, 2023", and dropping that qualifier turned a
two-week schedule dependency into one every publisher appeared to owe. Finally, the target-API row
now states what satisfying it costs: raising `targetSdk` to 36 opts the app into behaviour changes,
and `references/jetpack-compose.md` gained the three that break apps — predictive back replacing
`onBackPressed` ("`onBackPressed` is not called and `KeyEvent.KEYCODE_BACK` is not dispatched
anymore"), the removal of the edge-to-edge opt-out, and orientation / resizability / aspect-ratio
restrictions ceasing to apply at `sw600dp`, whose opt-out is documented as temporary and gone at
API 37. The pack held that deadline in three files and none of the breakages.

**`references/swiftui.md` now states the limit of its own best technique.** The JSON-twin
mechanism resolves for `/documentation/<framework>/<symbol>` and **404s** for Human Interface
Guidelines pages — verified both ways on 2026-08-22. Recording the boundary matters because a
failed HIG fetch otherwise reads either as "the technique is broken" or as licence to write the
figure from memory, which is the exact defect the same file exists to prevent.

**`_examples/mobile-architect.md` was the one mobile fallback that dropped a boundary.** Its
heading read `### Sibling agent in this pack` — singular — and named only `@app-store-reviewer`,
while all four agents share `triggers: { mobile_framework_detected: true }` and ship together on
greenfield. The two it dropped are the two whose entire premise is that this agent's output is
their input ("**Its input is your classification**"; "**A budget you never set is its finding, not
its licence to invent one**"). Restored, along with the two state-restoration sources behind the
pack's most-corrected error, the biometric decision, and a real § Deliberately absent list.

**Six fabrications removed.** Each is replaced by what determines the answer, per
`mobile-principles.md` § Must not:

- `native-bridge-audit`: "TypeScript types … eliminate **~80% of bridge bugs**" — no source exists.
- `references/react-native.md`: "`react-native-mmkv` — fast key-value (**10x AsyncStorage**)", the
  exact figure `native-storage.md` forbids by name one file away; and "**Lists > 100 items** =
  FlashList", a threshold nothing publishes.
- `bundle-analyze`: WebP conversion "**50-70% size cut**".
- `platform-conventions-audit`: a HIG tab-bar maximum, a Material 3 bottom-nav maximum and a
  Material elevation level scale, all three uncited in a file whose detector 3 is a model of
  citation discipline. The HIG pages are client-rendered and have **no JSON twin** (the technique
  `references/swiftui.md` documents works for framework symbols, not HIG pages) — so the skill now
  says that, and asks for a read-and-cite or an observed behaviour instead.
- `ota-updates.md`: "**React Native (built-in `Updates`)**" — React Native core ships no update
  module and never has. That row is now honestly labelled as a bundle host and code you wrote.
- `native-bridge-audit` § Output format shipped **five fully-worked invented findings**, the exact
  hazard `/optimize-bundle` names about its own template. Replaced with a placeholder table.

**Dead tooling retired, each with the page that retired it.** Hosted CodePush — Visual Studio App
Center "is scheduled for retirement on March 31, 2025", and Microsoft's own migration row points at
the self-hostable `microsoft/code-push-server`, so every `appcenter codepush …` command in the
provider table was calling a dead service. Flipper (decoupled from RN core and removed from the app
template). `react-native-background-task` (last published 8 years ago; it was the only concrete
package name in `/add-feature`'s offline-queue line). `react-native-fast-image` (nothing published
since 8.6.3 on 2022-10-31). `peek-and-pop` (3D Touch, replaced by long-press context menus).
`SafeAreaView` from RN core (deprecated in favour of `react-native-safe-area-context`) — it was the
*GOOD* signal in a detector. `Settings.System.ANIMATOR_DURATION_SCALE` (the `Settings.Global` name
has been correct since API 17). Android Slices, listed as a live voice-assistant entry point while
Google's own guide is titled "(deprecated)".

**`device-harness` produced a false PASS on the pack's load-bearing test.** The process-death step
ran `adb shell am kill` with no instruction to background the app first — and `am kill` "kills only
processes that are safe to kill and that will not impact the user experience", so on a foregrounded
app it is a no-op and the relaunch resumes the live process. The harness then reported a restoration
for a test that never ran. Since `@offline-sync-auditor` caps every `durable` verdict at `unproven`
without a real kill, that no-op laundered an unproven write into a proven one. Fixed with a
`KEYCODE_HOME` first, and a `ps` check that is now the evidence the kill landed.

**`offline-sync.md` published the three numbers its own auditor HALTs on** ("exponential backoff
(1m, 5m, 30m)") while the auditor states "This agent recommends no numbers, because no platform
publishes any for this." The write path is rewritten to state what is *structural* — backoff exists
and grows, there is a terminal state, every terminal state reaches a human — and to carry the
auditor's failure-catalogue labels (`schema-lock`, `identity-bleed`, `poison-head`,
`revalidate-clobbers-pending`, `temp-id-orphan`, `clock-as-authority`, `skip-on-failure-reorder`,
`blanket-policy`, `reachability-as-truth`, `full-resync-on-reconnect`) so the design and the audit
speak one vocabulary. Timestamp-ordered conflict resolution is corrected to a server-issued version.

**`native-storage.md` invented a Keychain deletion mechanism.** "Delete on app uninstall via Keychain
Sharing entitlement if needed" — Keychain Sharing is an app-group *sharing* entitlement, iOS exposes
no uninstall hook, and keychain items survive uninstall. Replaced with the behaviour Expo documents
for the wrapper most RN apps use (iOS persists, Android does not) and the actual remedy: a
first-launch sweep keyed off a flag in a store that *is* removed at uninstall.

**Two subjects the pack owned and never stated.** `push-notifications.md` owns notification
permission by delegation from `permissions.md`, and `POST_NOTIFICATIONS` appeared exactly once in
the file — as a grep string. It now carries the Android 13 (API 33) runtime permission in prose: the
manifest declaration, the in-context request, "All notification channels are blocked" on denial, and
the `targetSdk`-32 trap where the dialog fires at launch and one tap is permanent. Separately,
Play's **16 KB page size** requirement appeared nowhere in the pack: it binds every app targeting
API 35+, blocks updates from **2027-02-01**, and reaches every React Native, Flutter, Expo and
Capacitor build because they all carry NDK libraries transitively. Added to `release-pipeline.md`
and `/optimize-bundle`.

**Always-loaded rule cost: 18,232 → ~14,120 characters (4,558 → ~3,530 tokens, −23%).** The
`render-discipline` per-framework fingerprint table was 4 columns × 8 rows of which 3 columns are
dead weight in every session forever, since a project is exactly one framework. Both it and the
per-framework lint/profiler enforcement moved into `references/flutter.md`, `react-native.md`,
`jetpack-compose.md` and `swiftui.md` § Render-discipline fingerprints — which
`phase-4.2-apply.md` copies **only for the detected framework**, so the depth arrives without the
cost, and each reference now carries the full fingerprint rather than a table cell. This also
removes four platforms' API specifics from a universal always-loaded rule. Both § Review checklists
merged into § Must (pure restatement). `mobile-principles.md` gained a per-platform correction it
had backwards: it asserted the permission dialog is one-shot on both platforms, which is iOS-precise
and wrong on Android, where the first denial is recoverable — the on-demand pattern had this sourced
and right while the always-loaded rule did not.

**Two deletions.** `_examples/mobile-principles.md` — a 96% copy of its source (71 vs 74 lines,
4 trivial elisions), which made the `_examples/` premise ("the artifacts a project rewrites in its
own voice") fiction and created a second lockstep site for eight source URLs; it was still asserting
the retracted iOS one-shot model for Android after the source was corrected, which check 8b cannot
see. `_examples/refactor.md` — a six-line anecdote already disowned as a fallback behind a 16-line
comment that cost more than the file. Both `_topics.md` entries re-pointed at their sources.

**Two references were 13 and ~28 releases stale.** `react-native.md` was headed "0.74+" against a
current 0.87.0 and recommended Flipper; `flutter.md` was headed "3.19+ / 3.22 / 3.24" against a
current 3.47.1, called Impeller "opt-in Android" when it is default on API 29+, and stated that
`debugPrint` is "stripped in release" — a mechanism the foundation library does not have. Its
documented property is *throttling*; what removes a log from a release build is the compile-time
constant `kDebugMode`. A developer following that line shipped logs to production believing they
were gone. Both files are now version-scoped like their `swiftui.md` / `jetpack-compose.md`
siblings, with the check-before-you-emit mechanism each platform actually offers.

## 1.8.0 — 2026-08-22

The two audits nobody owned. The pack could **plan** a mobile app (`mobile-architect`) and **judge
its submission** (`app-store-reviewer`), and between those two sat the entire question of whether
the built app is any good on a real phone. Both gaps have the same shape: the failure is invisible
to a passing test suite, invisible to a store reviewer, and only reproduces on a device that is not
the one on the developer's desk. Agents 2 → 4.

**New agent: `offline-sync-auditor`.** The pack has described offline sync since 1.0 — the strategy
table, the queue components, the conflict options are all in `ai-patterns/offline-sync.md`, and
`mobile-architect` classifies every screen works / degrades / blocks. Nothing read the code and said
whether the classification was true. This agent audits **the distance between what the screen told
the user and what the device can honour**: every "Saved", every dismissed sheet, every optimistically
moved row is a durability promise, and the verdict per entity is `durable` / `lossy` / `unproven`
with `<file:line>` for the persisted queue, the idempotency key and the conflict policy. It runs the
write path against process death, duplicate delivery, reordering, poison failures, account switch and
a local schema migration — the six cases no ordinary test exercises. Its poles are `optimistic-lie`
(the UI acknowledges what the device cannot honour) and `sync-engine-cosplay` (version vectors and a
merge UI over a read-only catalogue); both are rejected by name, and `sync-engine-cosplay` is a
finding at the same severity as a missing key. `unproven` is a first-class verdict, so "the code
looks careful" can never quietly become "durable". It recommends **no numbers at all** — no retry
ceiling, no backoff curve, no TTL, no queue cap — because no platform publishes one, and every
number in its report is read at a `<file:line>` or labelled the project's own budget.

**New agent: `device-performance-auditor`.** The pack could measure size (`bundle-analyze`), find
rebuild waste (`render-discipline`) and boot a device (`device-harness`, which by design captures
evidence and judges nothing). Nothing owned **what the app costs the person holding the phone**.
This agent takes the four costs — startup, responsiveness, memory, battery — and refuses any figure
not measured on a **named device, in a release build, more than once**. Its poles are
`simulator-truth` (a debug build, a simulator, or the newest flagship reported as user experience —
three lies that compound) and `micro-optimization-theater` (blanket memoization with no profile and
no post-fix metric). Its premise is a three-way split that most mobile performance advice collapses:
a PLATFORM THRESHOLD is published and cited, a PROJECT BUDGET is chosen and measured, and an
UNMEASURED claim is not a finding.

**Every figure in it was fetched and quoted verbatim on 2026-08-22, and the absences were fetched
too.** Six sources, `[P1]`–`[P6]`: Android vitals excessive startup (cold 5s / warm 2s / hot 1.5s),
slow rendering (16ms at 60fps, 11ms at 90fps, 8ms at 120fps; "Frozen frames are UI frames that take
longer than 700ms to render"), low-memory killers ("An LMK rate above 1% indicates a critical need
for immediate action"), excessive partial wake locks ("2 or more hours in a 24-hour period"), and
two Apple pages read through the JSON twin the pack documented at 1.7.0 — hangs ("exceeds 250 ms",
"less than 100 ms … is rarely noticeable") and launch time. The Apple launch-time page is the reason
the § Deliberately absent list exists and is load-bearing: **Apple publishes a method, not a target**
(the Xcode Organizer Launch Time pane, read at the 50th and 90th percentile), so an Apple launch
figure would have to be invented to fill the cell the Android column occupies. Also declared absent
and never to be written: an Apple per-app memory ceiling, an Apple battery or thermal threshold, a
Play bad-behaviour threshold for slow or frozen frames (the 16ms/700ms figures are rendering
definitions, not store-visibility thresholds), and the pack-wide background-window duration. The
crash and ANR thresholds and the **store consequence** of any vital are deliberately *not* restated
here — `app-store-reviewer` already carries them, cited, and one number in two places is how a
figure drifts.

**Both agents refuse a floor they delegate**, which is the discipline `creative-director` (ui-ux)
established and the one this pack's 1.7.0 rewrite adopted. `device-performance-auditor` measures the
frame and hands the *cause* to `render-discipline` by detector number, emitting no ninth detector and
no competing closure verb; it consumes `bundle-analyze`'s size number and is HALTed from producing
one; it reads `device-harness` artifacts and is HALTed from describing a run that did not happen; it
names no background-window duration and picks no scheduler (`app-lifecycle`); it quotes no store
consequence (`app-store-reviewer`); it routes a slow endpoint to `performance-optimizer` with the
client measurement attached. `offline-sync-auditor` takes `mobile-architect`'s works/degrades/blocks
as **input** and is HALTed from re-picking it, routes the offline copy out by axis name, and states
the client's requirement on server-side dedupe rather than designing the endpoint.

**The seam between them is the point.** A user-perceived low-memory kill *is* process death: Android
publishes that such a termination "looks like the app crashed, often bypassing standard lifecycle
state-saving mechanisms and resulting in lost user progress" `[P3]`. So the performance agent's kill
measurement converts every `lossy` entity in the sync agent's ledger from a theoretical risk into an
active data-loss bug, and both files carry that hand-off explicitly. Two agents that compose beat
five that overlap.

**What was evaluated and rejected**, recorded so the next pass does not re-litigate it:

- **A release / store-submission agent beyond `app-store-reviewer`.** The verdict and the eight
  dated machine gates are already its; the pipeline discipline — identity separation, signing
  material, symbol upload, beta track, staged rollout with a written halt criterion — is already
  `ai-patterns/release-pipeline.md` (229 lines, detectors, closure verbs, sources); what may ship
  without a review round-trip is `ai-patterns/ota-updates.md`. The residue was one decision the
  staged-rollout halt criterion already owns.
- **A native-module + permissions agent.** Bridge code is `skills/native-bridge-audit/SKILL.md` (a
  9-step procedure covering type safety, error propagation, threading, lifecycle, retain cycles,
  permissions, versioning and tests); the permission model is `ai-patterns/permissions.md` (four-state
  model, detectors, eight closure verbs); the declaration reconciliation is `app-store-reviewer` § 2
  and § 3; the degraded path is `mobile-architect` power 2. An agent there would have been a router
  over four existing owners with no point of view of its own.

**Manifest, in the same change** — the failure mode 1.7.0 nearly shipped and repaired:

- `_topics.md` +2 entries, both `kind: agent`, `cite_evidence: strict`, each with an `_examples/`
  fallback and a declared section list. `device-performance-auditor` carries a comment making
  `sources` non-optional for the same reason the 1.7.0 patterns do: an AUTHOR-mode rewrite that drops
  it leaves six numbers standing with nothing behind them and loses the "Deliberately absent" list.
- `_topics.md` header updated: four entries now point at `_examples/`, not two, and the paragraph
  states what the two new abridgements keep, in countable form — every halt condition (11 and 14),
  every invariant (9 each), both poles, every row of the delegated-floor table (9 and 10), and every
  figure with its URL. Exactly one § Failure modes bullet per file is dropped, each because its
  substance is restated elsewhere in the same abridgement (`reachability-as-truth` as a § Failure
  catalogue row; "a metric with no budget is a finding, not a blank" as an output heading). Nothing
  dropped from either is a number, a citation, a halt, or a boundary. Note what check 8b does and
  does not cover: it polices a fallback ASSERTING what its source does not say, so a fallback that
  silently DROPS a halt passes it — the counts above are the check for that, and they are the reason
  this bullet carries numbers instead of adjectives. `validate-pack-consistency.sh` check 8b reports
  295 pairs, 0 new findings.
- `_essentials.md`: both agents added to the minimal set, with the four-agent boundary written out
  (plan → submission verdict → data promises → device cost) and the seam between the two auditors
  named. The `performance` cross-pack row was corrected in the same edit: cold start, frame rate,
  memory and battery are owned here, and `performance-optimizer` owns the **server** side of a slow
  screen and receives the client measurement rather than re-deriving it.

Measured against 2e77692 — `git ls-tree -r 2e77692 templates/packs/mobile` for the before,
`find templates/packs/mobile -name '*.md' | xargs wc -l` for the after: mobile `agents/` 2 → 4
files, `_examples/` 3 → 5, pack markdown 4,936 → 5,962 lines (this entry counts itself, so the
after-figure moves whenever this file does — re-run the command rather than trusting it).

**Two files outside the pack change with it, and the release is not complete without them.**
`assets/pack-matrix.svg`, regenerated by `scripts/gen-pack-matrix.py`: the `mobile` agents cell
2 → 4, its bar width, the TOTAL 86 → 88, and the `<desc>` line's "Totals: 86 agents" → "88 agents"
— every hunk in the file, and nothing else. And `README.md`'s agent-count row, **86 agents** →
**88 agents**; `scripts/verify-readme-stats.sh` fails the repo until that cell is updated, which is
the gate that makes the coupling non-optional. Nothing else outside `templates/packs/mobile/` is
touched by this release.

## 1.7.0 — 2026-08-21

Native depth, and a fabrication repair on the numbers already shipped. The pack covered Flutter and
React Native and nothing else — a native iOS or native Android project got cross-platform guidance
and no reference at all. It also carried five platform figures that no source publishes, which is
the failure mode that matters most here, because mobile advice is mostly numbers and the reader acts
on them.

**New references (+3).** `swiftui.md` (native iOS), `jetpack-compose.md` (native Android),
`expo.md`. Every dated gate, limit and threshold in the three carries the URL that publishes it,
read on 2026-08-21 and quoted verbatim rather than paraphrased. `swiftui.md` additionally documents
the *mechanism* for checking an Apple API before emitting it — the JSON twin at
`developer.apple.com/tutorials/data/documentation/<framework>/<symbol>.json` — because this is the
platform where a model most reliably writes code that compiles and is three API generations stale.
The two deprecations it asserts (`NavigationView`, `foregroundColor(_:)`, both 27.0 on every
platform) now each carry their own JSON-twin URL, so an auditor can pull the exact claim rather than
the file's general promise that it checked.

**New ai-patterns (+4).**

- `app-lifecycle` — the OS state machine including process death, choosing between deferrable
  scheduled work / foreground services / ordinary async, and state restoration. Its § "Execution
  windows are budgeted, not published" states only what Android publishes (`shortService` 3 minutes,
  the 10-minute interruption guidance, Doze and the Standby buckets, each quoted and cited) and says
  plainly that **Apple publishes no fixed duration this pack can cite, so it states none** — listing
  what determines the window instead. Owns *when* the OS lets you run; `offline-sync` owns *what*
  you replay in the window.
- `permissions` — the four-state model, the one-shot dialog and why priming exists,
  re-check-on-every-use, degrade-don't-crash, and the declaration surface (purpose strings, privacy
  manifest, data-safety form, foreground-service types). The notification grant stays with
  `push-notifications`; everything else moved here.
- `release-pipeline` — identity separation across dev/beta/prod, signing material CI holds and the
  repository never contains, symbol upload as a build step, beta track before production, staged
  rollout with a **written halt criterion**. Platform file names stay in `references/`; the
  discipline here is platform-neutral.
- `mobile-api-contract` — designing a server contract for clients you cannot redeploy:
  additive-only, tolerant client parsing, version negotiation, the minimum-supported-version gate as
  a product decision, kill switches, and a sunset protocol that measures the installed-version
  distribution before removing anything.

**New skill (+1): `device-harness`.** The pack could describe what a screen should do on two
platforms and had no way to look at either. This boots a **named** simulator or emulator, installs
the build, drives it to a screen, and captures evidence — screenshots, the UI tree, cold start, a
deep-link open, a process-death restore. Every artifact names the device, the build variant and the
commit; a run with no device available reports `SKIPPED` rather than describing a screen it did not
see. It produces evidence, it does not judge conformance — that stays with
`platform-conventions-audit`, the `ui-ux` floor, and a human.

**Fabrication repair — five figures removed, one miscitation corrected.** Each was a specific number
a reader would have acted on:

- **Apple "§ 3.3.2"** cited as an App Review Guideline in `ota-updates` and `app-store-reviewer`.
  3.3.2 is a Developer Program License Agreement clause; the Review Guidelines contain no § 3.3 at
  all. The downloaded-code rule is **2.5.2**, now quoted from the live Guidelines. A finding citing
  3.3.2 to a reviewer cites a document the reviewer is not reading.
- **"crash rate > 5% is review-rejection territory"** (`app-store-reviewer`). Apple publishes no
  crash-rate figure. Google publishes user-perceived thresholds — 1.09% overall / 8% per device
  model, ANR 0.47% / 8% — and the consequence is **reduced discoverability, not rejection**. Both
  now cited to `developer.android.com/topic/performance/vitals/`.
- **"MMKV is 10-30x faster than AsyncStorage"** (`native-storage`). A vendor benchmark, not a
  property of your app. Replaced with the qualitative claim plus an instruction to measure on the
  read pattern the app actually has, on a named device.
- **"iOS gives ~2–3 silent pushes/hr"** (`push-notifications`). Neither platform publishes a
  delivery rate. Replaced with the signals that actually govern a background wake-up, cross-linked
  to the sourced Android side in `app-lifecycle`.
- **"persistent cache with size cap (e.g., 100MB)"** (`native-storage`). A project budget presented
  as a platform figure. The finding is a cache with *no* cap, not one with a different number.
- **Staged-rollout ladder "5% → 25% → 100%"** (`ota-updates`) demoted from prescription to house
  convention: Play documents that the developer selects the percentage and prescribes no ladder.

Backing this, `rules/mobile-principles.md` now carries a MUST that any platform threshold, limit or
window quoted anywhere carries the URL that publishes it — and names the four places this pack has
got it wrong before (background windows, review turnaround, crash-rate thresholds, install-base
statistics). `commands/optimize-bundle.md` ships its report template with **no** worked numbers, for
the same reason: a plausible size in a template is the easiest thing for an agent to reproduce as a
finding.

**Android storage correction.** `EncryptedSharedPreferences` is deprecated —
`androidx.security:security-crypto` 1.1.0-beta01 (2025-06-04) "Deprecated all APIs in favour of
existing platform APIs and direct use of Android Keystore", and that stands in 1.1.0 (2025-07-30).
The `native-storage` decision matrix now routes Android secrets to the Keystore directly, with the
release page cited and re-check instructions, because this is a versioned status rather than a
permanent fact.

**FCM endpoint correction.** The `deep-linking` test-command table used the retired legacy
`/fcm/send` endpoint with `Authorization: key=<server-key>`. Replaced with HTTP v1
(`/v1/projects/<id>/messages:send`, OAuth bearer). A test script still using the legacy form is a
finding, not a working test.

**Agents and detectors rewritten around their poles.** `mobile-architect` now runs on "a mobile app
is a guest process on hardware that owes it nothing" — five OS powers (suspend/kill · deny ·
throttle · reject · the installed copy you cannot reach), with `web-app-in-a-shell` and
`platform-cargo-cult` as the two failure poles, and an explicit greenfield branch that names a
decision as new instead of presenting an invention as a sibling mirror. `app-store-reviewer` splits
HARD-BLOCK (a dated machine gate at upload) from REJECTION (a cited guideline) from PENALTY (a
post-publish store consequence), and names `policy-cosplay` as its own characteristic failure.
`platform-conventions-audit` gained a closed closure-verb vocabulary: `touch-target-drift` is now
ROUTED to `ui-ux`'s `expand-tap-target` and emits no verb of its own (it was emitting
`expand-touch-target`, which nothing downstream recognises), and the icon-set and typography
detectors now fire only against a **declared** convention — a single cross-platform icon set or one
brand typeface is a legitimate design decision, not a spec violation.

**Manifest repair — the reason the above nearly did not ship.** All five new artifacts were absent
from `_topics.md`, so `phase-4.2-apply` AUTHOR mode would have generated none of them and a
greenfield mobile app — the common case for this pack — would have received nothing. Fixed:

- `_topics.md` +6 entries: the five new artifacts, plus `refactor`, whose overlay has never had one.
  The `refactor` entry points at `commands/refactor.md`, not at `_examples/refactor.md` — that file
  is a six-line usage anecdote carrying none of the overlay's navigation / lifecycle / bundle-size /
  platform-API gates, and a no-signal install pointed at it would have received two bullets about a
  Dart rename in their place. Frontend hit the identical shape and deleted its anecdote; mobile's is
  kept as documentation and disowned as a fallback in the entry itself.
- `_topics.md` header now states the pack's fallback convention and why: the source IS the fallback
  for everything except `mobile-architect` and `mobile-principles`. These files carry dated store
  gates, cited limits and cite-or-halt detectors, and an abridgement of one is a shorter document
  that has quietly dropped a safety signal.
- `_essentials.md`: `device-harness` added to skills; `app-lifecycle`, `permissions` and
  `release-pipeline` added to ai-patterns, ordered as a build reads them. A new § "Deliberately NOT
  in minimal" records why `ota-updates` (stack-conditional — a native app cannot ship a JS OTA),
  `mobile-api-contract` (a problem acquired after v1 is in the wild) and the `refactor` overlay are
  excluded. `_essentials.md` is a curation and no gate can distinguish a considered exclusion from
  drift, which is how `ota-updates` went missing silently at 1.6.0; the omissions are now auditable.

## 1.6.0 — 2026-07-10

- ai-patterns +1: ota-updates (JS/asset-only OTA lifecycle, staged rollout, mandatory-update
  min-version gate, rollback; store-policy conformant).

## 1.5.0 — 2026-07-09

- ai-patterns +1: push-notifications — the send/receive lifecycle (permission-UX timing, token
  registration+server-sync+410 invalidation, Android channels / iOS categories, foreground
  presentation, silent/rich payloads, badge). Owns everything except routing, which hands off to
  deep-linking. Backing MUST in mobile-principles.

## 1.4.0 — 2026-06-16

- add-feature: NEW prior-art gate (Phase 1, all tiers) — searches by behavior for an already-shipped
  screen/flow and HALTs to the user on a near-duplicate; on mobile a duplicate means a second
  offline queue / permission prompt / native-config block drifting independently.
- add-feature: NEW new-dependency gate (Phase 4, all tiers) — a JS package / Pod / Gradle dep no
  sibling uses halts for a dependency review (maintenance / license / bundle + binary-size /
  supply-chain / forced native permissions). HALTs on a dep that silently adds a permission outside
  the declared native surface. Added matching invariant.
- add-feature: standard-tier closure-verb row now requires a bundle / cold-start delta check against
  the Phase 2 budget (any new screen or heavy import).

## 1.3.2 — 2026-06-14

- platform-conventions-audit skill: added `name:` frontmatter field (was missing).

## 1.3.1 — 2026-06-13

- add-feature P0 FIX: trivial-tier deliverable changed from 'Code only.' to 'Code + tests.' — it
  previously allowed untested feature code to ship, contradicting its own Phase 6 'tests pass on iOS +
  Android' gate and diverging from the backend/frontend packs. Added a 'tests ship every tier'
  invariant.
- add-feature: wired the universal --plan handoff flag (templates/snippets/plan-flag.md).
- add-feature: sibling-shape halt BLOCKER:<axis> output now maps onto the shared drifted verdict
  (templates/snippets/sibling-shape-halt.md).

## 1.3.0 — 2026-06-10

- add-feature Phase 6: NEW observability sign-off — crash reporting covers new screens,
  screen-view/perf signal mirrors siblings, offline-queue failures surface to telemetry (not just
  local logs); projects with no observability layer report 'observability: none configured'
  explicitly.
- add-feature Phase 6: NEW release note (heavy tier) — feature flag / remote-config kill switch
  (store review latency makes a flag the only same-day rollback), staged rollout plan (iOS phased /
  Android staged %), store-metadata changes, rollback path.
- add-feature Phase 7: /learn-from-task dispatch added (was the only add-feature variant without it
  — learning loop now closes).
- add-feature Phase 4: missing-agent fallback — uninstalled reviewers in the serial cascade are
  performed inline against their pack/domain checklist, never silently skipped.
- add-feature: 'Phases applied' now tier-scoped (heavy = all 7; trivial/standard run their
  ceremony's subset) — matches the closure-verb table instead of contradicting it.

## 1.2.0 — 2026-06-06

- NEW rule: rules/render-discipline.md — rebuild / re-render waste discipline. 8 shape-based
  detectors (oversized-state-scope, side-effect-in-build, missing-stable-subtree,
  unstable-list-item-props, unvirtualized-list, animation-rebuilds-subtree, store-overinvalidation,
  logic-in-view) with per-framework fingerprint tables for Flutter / React Native / Jetpack Compose
  / SwiftUI. Promotes the setState/rebuild guidance previously buried in references/flutter.md into
  an enforceable rule.
- Closure verbs: scope-state-down, move-to-lifecycle, extract-const-subtree, memoize,
  virtualize-list, scope-animation, select-store-slice; logic-in-view routes to /align (layer
  violation). Every fix requires a before/after rebuild-count or frame-time measurement; blanket
  defensive memoization is itself flagged (over-abstraction).
- Wired into /optimize (Performance class — render/rebuild waste detectors + verbs for
  frontend-*/mobile-*) and /audit (runtime-perf axis, stack-routed via PROJECT_KIND).
- _essentials.md rules list + _topics.md topic spec updated in the same change.

## 1.1.0 — 2026-05-03

- Adds platform-conventions-audit skill (backs /polish on mobile stacks).
