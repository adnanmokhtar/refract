---
purpose: What a build lane (backend, frontend, mobile) adds when the feature was built from a written spec, and the shape of its release note. Opened only for a spec or a release note.
imported-by: templates/packs/delivery/skills/lane-backend/SKILL.md, lane-frontend/SKILL.md, lane-mobile/SKILL.md
---

# Built from a spec: what goes in comes out checked

## Before code

Read the spec whole: it is the contract, so do not ask again what it states. Its sizing sets the first tier, and a stronger signal in the code only raises it. **An open question left in it is a HALT before any code:** get an answer written into the spec, or a person's explicit "assume this". The prior-art gate, the sibling-shape halt and the new-dependency gate still run.

## Spec-conformance gate

One row per item the spec declares, `met` or **HALT**. "Mostly met" is not a state. Print the table and the map from `python3 .claude/scripts/trace-matrix.py <run_id> --phase=build`.

| Spec section | Met only when |
|---|---|
| Acceptance criteria | each id has a named test in a named file that asserts it and ran green (mobile: on both platforms). Rebuild the map from the tests, not from the spec's own table |
| Budget, NFR | it is built **and measured**: which metric, load test or bundle report, against the spec's number (mobile: cold start, size, time to use, on a named device) |
| Access rules | a test asserts the **refusal** for each role that may not |
| Personal or sensitive fields | a test shows it is absent from logs, analytics and crash reports; mobile: stored in Keychain or Keystore only |
| Observability | each declared signal is matched to one the change emits. The project has no such layer: HALT and say so |
| Accessibility | an axe assertion **and** a keyboard and focus test |
| Languages | every string resolves in every declared language at the same key, seen rendered |
| Native ability, parity | checked on iOS and on Android |
| Rollout | the release note is copied from the spec and agrees with the code |
| Success metric | its event is wired, or it is deferred with a reason in the PR |

`Spec: <Spec-ID>` goes in `ai/status.md`, the commit, the PR and the output, at every size.

## Release note

`ai/runs/<run_id>/release.md` at T3, one PR paragraph below it:

- **Flag:** behind which flag, or why none is needed. Mobile: a remote switch, because a store review takes days.
- **Order:** expand, migrate, contract, with old and new code running together.
- **Back out:** one sentence: flag off, revert or down migration. "Cannot" needs an ADR.
- **Rollout, mobile:** the phased or staged percentages, and the store's privacy and permission texts.
- **Staging:** what is looked at before production.

## When the code left the spec

1. In the spec, under the section: `Deviation: <section>: <what the code does and why>`, or `Resolved: <question>: <answer>`.
2. A line in `ai/dynamic/feedback-learned.md`.
3. The same lines in the PR.
