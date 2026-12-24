# `_examples/` fallback-integrity baseline

A file in `templates/packs/<pack>/_examples/` is what a project receives when its own code gives no signal for a topic: a new project, `--lightweight`, a weak track. It is copied word for word into `.claude/` (`templates/phases/phase-4.2-apply.md` § 4.2-AUTHOR). So an example that says something wrong ships something wrong.

Check 8b of `scripts/validate-pack-consistency.sh` compares each example with the source it shortens. Being shorter is allowed. It flags:

1. **Something the example says and its source does not:** a number framed as a limit, an agent to dispatch, a `model:` value.
2. **Something the source has and the example lost:** a section nearly every pair keeps, the section order, a `> **Hard rule:` line, a halt, a `## Premise`, an agent's trigger or boundary, the closing verdict.
3. **An exact copy that does not say it is one** (`UNDECLARED-COPY`).

**A green run is a floor.** The check compares text; it understands neither file. A rule deleted or reversed in the source, and still stated in the example, passes. The full list is under "WHAT THIS CHECK DOES NOT CATCH" in the script.

Each line in § Backlog is a finding a person read and accepted. It is suppressed and counted. A finding not listed fails the build. **The backlog is 0 lines.** The check reads that sentence and fails when it does not match the entries.

## Working with this file

- **Example repaired:** delete its line here. The check warns about a line that no longer matches anything.
- **New line:** only for a finding you read and judged right as it is. The reason after `#` is required: without it the line suppresses nothing.
- Format: `<pack>/<example-name>  <RULE>  # reason`. Rules:
  `COPY-DRIFT` · `UNDECLARED-COPY` · `UNSOURCED-MAGNITUDE` · `DANGLING-DISPATCH` ·
  `FRONTMATTER-LOSS` · `NOT-AN-ARTIFACT` · `SECTION-LOSS` · `SECTION-ORDER` · `SIGNAL-LOSS` ·
  `BOUNDARY-LOSS` · `CLOSING-SIGNAL-LOSS` · `VERDICT-DEGRADED`.
  The script's check 8b comment says what each one means.
- Whether a topic's `fallback:` can deliver anything at all is check 3b, with its own list: `_topics-strategy-baseline.md`.

## Backlog

```
(empty)
```

## Not in the ratchet, deliberately

- **Length ratio.** No threshold separates a good short example from a drifted one: a fair example can be a quarter of its source, and a drifted one the same length. Only an exact copy is checked, because that is a fact.
- **The `kind:` value, and a missing `severity:` on rule examples.** These differ across the whole class, so they are a convention, not drift.
- **A lost boundary outside agents.** Every agent source has one, so there it fails. Elsewhere it is common but not universal: it is counted, `--fallback-report` lists it, and [`_greenfield-budget.md`](_greenfield-budget.md) caps it per pack.
- **A source with no closing verdict.** The closing rules only look at pairs whose source has one. They do not vouch for the others.

## Source-as-fallback is a trade, not a pure win

A topic may name the pack's own command or `SKILL.md` as its `fallback:` instead of an `_examples/` file. The project then receives the finished file in full, and nothing can drift. Most packs now do this. But check 8b reads `_examples/` only, so such a file is out of its reach: read it as moved away from the check, not as verified by it.
