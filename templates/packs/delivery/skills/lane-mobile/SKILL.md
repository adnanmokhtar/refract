---
name: lane-mobile
description: Mobile build lane of a delivery run. Read by @architect, @implementer and /add-feature for how a screen, native ability or offline flow is designed, built and checked; not run on its own.
kind: skill
pack: delivery
allowed-tools: Read, Grep, Glob, Edit, Write, Bash
---

# lane-mobile: how a mobile change is built

`/add-feature` owns the size, the plan, the contract and the verdict. This page owns how an app builds. Read only your part: the first gates, § Phase 1; design, § Phase 2; code, § Phase 3 to 4; checks, § Phase 6. Names below are examples: use the project's own.

**The sibling screen settles the shape:** how it is registered in navigation, deep links and push; where its state lives; its cache and offline queue; when it asks for a permission; which native files it touches; its languages. Copy it. It never settles a guarantee: a sibling with no timeout or error state is a defect to report, not to copy.

Ask a person ([`ask-policy.md`](../../../../snippets/ask-policy.md)) only when no sibling screen exists, a new native bridge or a new kind of permission is needed, or iOS and Android would differ. A new moving part is a decision card ([`decide-before-change.md`](../../../../snippets/decide-before-change.md) § 1, § 8). Anything else: decide, write one line.

## Phase 1: Understand

### Prior-art gate

Does it exist under another name? Search screens, navigation entries, services and bridges by what they do. A second one means a second queue and a second permission prompt that drift apart. Found: extend it and name it in the plan. Replacing it needs a written reason.

### Inputs

What the user can do, which roles; online only, tolerant of offline, or offline first; one platform or both; native abilities; tablet and foldable; reached by deep link, push or tag; kept per device, user or tenant, and encrypted or not. Read them from the design, spec and siblings; ask only what is left, once.

## Phase 2: Design slice

`@architect` writes it into `design.md` (with `mobile-architect` when installed): navigation, screens, state and where it persists, server calls online and offline, native abilities and when each prompt shows, deep links, push, language keys, accessibility, tests, budget, open questions. The shape: [`references/design-slice.md`](references/design-slice.md). With the ui-ux pack, `@ux-designer` already wrote the flows and `## State matrix` in `ux.md`: leave the matrix out.

## Phase 3: Retrieve

In this order:

1. `CLAUDE.md`: the stack.
2. `ai/architecture.md`: module boundaries.
3. `ai/business-domain.md`: what the feature does.
4. `ai/patterns/`: the ones it touches: `offline-sync.md`, `native-storage.md`, `deep-linking.md`, `permissions.md`, `app-lifecycle.md`, `push-notifications.md`.
5. `.claude/rules/mobile-principles.md`.
6. The sibling feature.
7. Native files: `Info.plist`, `AndroidManifest.xml`, `Podfile`, `build.gradle`.
8. The linking config.
9. The push setup.

## Phase 4: Generate

1. The project's own UI, navigation, state and storage libraries.
2. One pattern per kind of state: server data in the query cache, app state in the store, secrets in Keychain or Keystore. Never mixed.
3. Loading, empty, error, offline and content on every screen with data. Reuse the shared component for each.
4. Reads are cached and shown when offline. Writes go in the queue the siblings use (else the platform's own scheduler), each with a key so a replay does not write twice, and the user is told "saved here, will sync". Check a package is still maintained before you add it.
5. A permission is asked just before the action that needs it, with its reason text, never at launch. A refusal still leaves a way on.
6. A native bridge has an ADR, types at the boundary, and a path for a native failure.
7. Deep links are registered in the linking config **and** the native project. Push opens the right screen from a killed app too.
8. Every string is a key in every language.
9. Input survives the system killing the app.

Readers, sent together (which sizes: `/add-feature`):

| Reader | When |
|---|---|
| `@mobile-architect` | always |
| `@ux-reviewer` over `mobile-a11y-scan` § 1 to § 8, and states | always. Without ui-ux: `UNREVIEWED(a11y)`; the web auditor does not replace it |
| `@i18n-auditor` | the app has languages |
| `@offline-sync-auditor` | a queue, cache or optimistic update changes |
| `@device-performance-auditor` | medium and up, or a launch-path import, long-running listener or background job |
| `/security-audit --working-tree`, once | biometrics, keychain, secrets, login |
| `@app-store-reviewer` | this change ships a store update |

A row that does not apply is `n-a <why>`. Not installed: `UNREVIEWED(<axis>): <name> not installed (<pack> pack)`, INCOMPLETE. Never grade it yourself. A confirmed IMPORTANT finding stops the run; after a fix, run that reader again.

### New-dependency gate

A package, pod or Gradle dependency no sibling uses never lands silently. Check the lockfiles first. Then `security-auditor` reviews it: last release, CVEs, license, bundle and binary size, both platforms, and **the permissions it forces** (each brings a store review). Not installed: record those facts with their commands, report `UNREVIEWED(dependency)`, INCOMPLETE. One that adds a permission the feature did not declare is a HALT. Record the choice in the PR, or an ADR for a bridge, login, biometrics or keychain.

### Sibling-shape mechanical halt

Compare with two sibling screens. It halts on: another state pattern for the same kind of data; a write not queued where siblings queue; a permission asked at launch; a deep link, intent filter or push handler the sibling registers and this does not; a key missing in one language. Verdict words: [`sibling-shape-halt.md`](../../../../snippets/sibling-shape-halt.md); any `BLOCKER:<axis>` is `drifted`.

### Standards gate

[`standards-gate.md`](../../../../snippets/standards-gate.md) with `mobile` and the web rows it shares, plus `data` for a local store. An open row is `INCOMPLETE`.

## Phase 5: Update

`ai/status.md`, `ai/modules.md`, an ADR for a bridge, offline or state decision, the store's privacy and permission texts, `Spec: <Spec-ID>` everywhere when there is one.

## Phase 6: Validate

- Lint, types and tests on iOS and Android; every language complete.
- Cold start and bundle size against the baseline, on a named device. No budget: `/optimize-bundle` sets one. Never invent a number.
- `mobile-a11y-scan` § 1 to § 8 on each touched screen; the TalkBack and VoiceOver walk at the largest text is a person's, `NOT RUN` unless recorded.
- States (G12): `python3 .claude/skills/state-matrix/scripts/state-matrix-lint.py --run=ai/runs/<run_id> --base=<merge-base>`.
- On a device: deep link from cold and warm; push from cold, warm and in front; airplane mode in the middle; permission refused; the app killed and restored on a screen with input (`device-harness` § 7).
- Crashes, screen views and **failed syncs** reach the project's telemetry as the siblings' do. None: `observability: none configured`.

Built from a spec, or it needs a release note: [`lane-spec-full.md`](../../../../snippets/lane-spec-full.md).

## Phase 7: Improve

`/learn-from-task`; a new offline strategy or bridge is proposed as a pattern or ADR.

## Hard rules (lane)

- Online and offline, iOS and Android, are decided in the design. Tests ship at every size.
- Every permission has its reason text.
- **No biometric without secure-enclave / hardware-backed keystore.** Soft-stored auth is not auth.
- No location outside an active task; in the background only when the user turned it on and can see it.
- No personal data in logs.
- Watch battery and data: listeners, polling, large uploads, location accuracy.
- Notch, cut-out and hinge: nothing is hidden under them.
