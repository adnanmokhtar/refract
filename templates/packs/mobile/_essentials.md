---
track: mobile
purpose: Mobile app architecture (iOS / Android / cross-platform) — screens + features + native bridges + offline + deep-links + bundle hygiene.
essentials:
  agents: [mobile-architect, app-store-reviewer, offline-sync-auditor, device-performance-auditor]
  commands: [add-screen, add-feature, optimize-bundle, mobile-audit, mobile-fix]
  skills: [mobile-lifecycle-scan, mobile-a11y-scan, mobile-perf-scan, offline-sync-scan, store-compliance-scan, app-size-scan, native-bridge-audit, platform-conventions-audit, device-harness]
  rules: [mobile-principles, render-discipline]
  ai-patterns: [app-lifecycle, permissions, offline-sync, native-storage, deep-linking, push-notifications, release-pipeline]
---

# Mobile: essentials

What `/setup-project --minimal` copies; standard mode copies the whole pack.

- `/mobile-audit` opens any of the eight detectors for proof; `device-harness` runs what needs a phone; the three judging agents grade its high rows and those of `/mobile-fix`. `@mobile-architect` designs for `/add-screen` and the delivery `lane-mobile` skill.
- The two rules are the only pages loaded every session. What belongs to one framework is in `references/<framework>.md`, copied for the framework found.

## Left out of minimal on purpose

- `ota-updates`: a native Swift or Kotlin app has nothing to update this way. Add it for Expo, React Native and Capacitor.
- `mobile-api-contract`: needed once a second app version is in use.
- `refactor`: an overlay on the shared `/refactor`.

## Other packs

APIs: `backend`. Web and mobile web: `frontend`. Storage, transport and WebView security on the device: `security` (`mobile-security-scan`); without it `/mobile-audit` is at best GO-UNVERIFIED. The server side of a slow screen: `performance`. States and the accessibility judge: `ui-ux`.

**When you edit this list:** a command that waits for an agent or skill needs that agent or skill here too.
