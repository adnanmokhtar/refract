# The mobile part of design.md

Fill every table; "none" is an answer. The rows show the shape only.

```
## Feature: <name>

### Navigation
New stack, tab or modal layer: <yes or no, each>

### Screens (new and changed)
| Name | New or changed | Path | Stack |
|---|---|---|---|

### State
| Concern | Where | Persistence |
|---|---|---|

### Server interactions
| Action | Endpoint | Online | Offline |
|---|---|---|---|
| List items | GET /api/items | cached, refreshed behind | last cached copy |
| Submit | POST /api/items | mutation with a key | queued, sent on reconnect |

### Native capabilities
| Capability | iOS API | Android API | When the prompt shows |
|---|---|---|---|

### Deep links
- app://feature/:id → <screen>

### Push notifications
- <topic> → <screen>; in front: <banner or nothing>; from the background: <where it goes>

### i18n keys (new)
| Key | <one column per language> |
|---|---|

### A11y notes
A label on every control, reading order, reduced motion (`UIAccessibility.isReduceMotionEnabled` / `Settings.Global.ANIMATOR_DURATION_SCALE`), the largest text size. Touch size and contrast: `mobile-principles.md` and `ui-principles.md`.

### Tests
| Layer (unit, component, integration, e2e) | File |
|---|---|

### Performance budget
Cold start, time to use, bundle, memory: <the project's number> on <named device>. No number yet: propose one from a measurement.

### Open questions
<what you had to assume>

## State matrix
Surfaces:
- `feature-detail`: src/screens/FeatureDetailScreen.tsx

| Surface | State | Source | Expected (message · action · focus) | Proof |
|---|---|---|---|---|
| feature-detail | loading | AC-001 | skeleton card, accessibilityState busy · — · — | src/screens/FeatureDetailScreen.test.tsx::shows skeleton while loading |
| feature-detail | offline | AC-005 | cached copy + "Offline, showing saved data" · Retry · focus on banner | src/screens/FeatureDetailScreen.test.tsx::offline shows cached copy |
```

One row per state `THR-UI-STATES` requires, `n-a` with its reason, or the test that forces it (a fake repository or state flow). `## State matrix` stays an h2: `state-matrix-lint.py` reads the first one in `ux.md`, else `design.md`. Lint it with `--phase=design` before the design closes; gate G12 lints it again at the end, when every proof must exist.
