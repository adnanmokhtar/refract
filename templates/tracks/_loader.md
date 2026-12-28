---
artifact: track-loader
purpose: How the orchestrator finds, scores, and selects tracks at runtime.
imported-by: Phase 2 (profile / detect) and Phase 4 (apply).
---

# Track loader

A track answers "what stack?". It composes with the three other axes, and none of them is a track:

| Axis | Question | Where |
|---|---|---|
| Track | what stack? | `templates/tracks/<name>/`; its long reference is in `templates/packs/<name>/` |
| Technical signal | what cross-cutting tech? | `templates/domains/<signal>/` |
| Business domain | what is the product? | `templates/business-domains/<domain>/` |
| Regulatory overlay | what regulation? | `templates/regulatory-overlays/<reg>.md` |

Every directory here whose name does not begin with `_` is a candidate.

## `detect.md`

```yaml
---
track: web-backend-django
signals:
  - { kind: file, glob: "**/manage.py",         weight: 10 }
  - { kind: dep,  ecosystem: pip, name: django, weight: 8 }
threshold: 10
exclusive-with: []
---
```

| Kind | Matches |
|---|---|
| `file` | a glob against the repo's tracked files |
| `dep` | a dependency declared in that ecosystem's manifest (pip, npm, gomod, gemfile, cargo, composer) |
| `command` | a shell command that exits 0; expensive, use rarely |
| `negative` | takes its weight off: a more specific track would handle this repo |

**Selection.** Add up the matched weights and drop what is under `threshold`. Of two tracks that exclude each other keep the higher; a tie
is an uncertainty for `templates/decision-engine.md`, not a pick. Apply the rest highest first. In a monorepo exclusion holds per
subdirectory, not per repo.

## `pack.md`

```yaml
---
track: web-backend-django
emits:
  - path: ai/conventions/<track>.md
    from: conventions.md
    merge: managed-block
  - path: CLAUDE.md
    section: "## Stack: <track>"
    section-id: stack-<track>
    from: claude-md-section.md
    merge: managed-section
emits-conditional:
  - when: dep.has(celery)
    path: ai/patterns/background-jobs.md
    from: patterns/celery.md
    merge: managed-block
---
```

- Merge modes: `templates/idempotency.md`. `scripts/apply-pack.sh` writes `managed-block` only and skips `managed-section`.
- `when:` takes `dep.has(<name>)` or `detected.<flag>`, a flag Phase 2 raised. The script does not evaluate it: it treats every
  conditional emit as wanted.
- A `from:` that does not exist is recorded as a gap; the run goes on.

## `conventions.md`

MUST / MUST NOT rules in the format of `templates/governance/hard-rules.md`, each with its reason only where the reason is not obvious.

## Adding a track

1. `templates/tracks/<name>/{detect.md,pack.md,conventions.md,meta.yaml}`, then `scripts/lint-track.sh <name>`.
2. A fixture in `tests/setup-project/fixtures/<name>/`; run the snapshot suite and commit the snapshot when the change was meant.
3. `./scripts/sync-to-global.sh --apply && ./scripts/verify-sync.sh`.
