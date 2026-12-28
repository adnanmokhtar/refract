# Packs — role-based artifact tracks

Each pack ships a curated bundle of agents / commands / skills / rules / patterns / runbooks for one role or concern (e.g. `backend`, `frontend`, `security`, `database`). `/setup-project` selects packs based on detected stack, business domain, and user `--include` flags.

## Pack folder shape

```
templates/packs/<pack-name>/
├── _version.json          # REQUIRED — version stamp (kind: "pack", version, released, summary)
├── _essentials.md         # REQUIRED — load-bearing files in this pack (the minimum-viable subset)
├── _topics.md             # REQUIRED — what topics this pack covers (one section per topic)
├── _examples/             # OPTIONAL — fully-realized example artifacts (cookbook style)
├── agents/*.md            # specialized personas
├── commands/*.md          # slash commands
├── skills/<name>/SKILL.md # scripted procedures
├── rules/*.md             # prose rules / guardrails
├── ai-patterns/*.md       # worked-example patterns (loaded into ai/patterns/ at apply)
├── references/*.md        # reference material (copied into .claude/references/ when the profile shows its name)
└── runbooks/*.md          # step-by-step ops/dev runbooks; no pack has one today
```

### `_essentials.md` vs `_examples/`

`_essentials.md` lists the **always-loaded** subset of the pack (kept tight to control context burn). Everything else in the pack is opt-in via `--include` or auto-included when relevant.

`_examples/` is **optional**. When `/setup-project` Phase 4.2-AUTHOR needs a concrete-shape example to seed an artifact for the project, it falls back in this order:

1. The pack's own file, already copied, stays.
2. Else the file the topic's `fallback:` field in `_topics.md` names, copied word for word; `stub-from-sections` means a stub made from the topic's `sections:`.
3. No `fallback:` field → `_examples/<artifact-name>.md`, then the nearest file of this pack, then a stub.

**Pack authors don't need to fill `_examples/` for every artifact.** If you skip it, the other steps still produce a viable artifact. Half-filling `_examples/` (some artifacts have examples, others don't) is acceptable — the fallback chain handles it cleanly.

### `_version.json`

Every pack MUST have a `_version.json`. Bump the version when:
- A new artifact is added → minor bump.
- An artifact is renamed or removed → major bump (and an entry in `scripts/_agent-merge-map.json`, so `--refresh` leads installs to the new page).
- An artifact's body changes substantively (not just typo fixes) → patch bump.

Phase 5.6 of `/setup-project` and its `--diff` flag compare it with the version stamped in the project. Without a version stamp, drift detection silently skips that pack.

## When pack content changes

Phase 4.6 (STUDY → DECIDE → ACT) is what reconciles new pack content against project-authored files in existing repos. As a pack author, your job is to ship clean templates; Phase 4.6 handles the merge into existing projects.

## Adding a new pack

1. Create `templates/packs/<new-pack>/` with the required files (`_version.json`, `_essentials.md`, `_topics.md`).
2. Add at least one of: `agents/`, `commands/`, `skills/`, `rules/`, `ai-patterns/`.
3. Add its row to `templates/packs/_registry.md`, and any new trigger name to `templates/packs/_trigger-vocabulary.md`.
4. Do the rest of the list in `CONTRIBUTING.md` § "Add a pack": detection, leakage scan, docs, counts.
5. Run `scripts/seed-versions.sh` to confirm the version file is well-formed.

## A rule's `paths:` at source

Claude Code loads a rule without `paths:` in every session, so every pack and domain rule ships a
`paths:` block list at source unless its truth is universal for the projects that install it (the
always-on allowlist, with reasons: `scripts/test-rule-loading.sh` § 5). The default is broad on
purpose — the source and config file shapes of every stack — because a glob that matches no file
in a real project makes the rule load never. It is followed by `paths-origin: pack-default-<sha8>`
(sha1 over the globs, one per line, first 8 hex), which lets `/setup-project` replace it with this
project's tree. Change the globs → recompute the hash (§ 5 prints the command), or the setup will
treat the list as hand-written and never narrow it.

## See also

- `_trigger-vocabulary.md` — auto-detection signals → pack mapping.
- `templates/repo-baseline/` — what every project gets regardless of pack selection.
- `templates/tool-adapters/_registry.md` — capability matrix for tool adapters (orthogonal to packs).
- `commands/setup-project.md` — the orchestrator that consumes everything here.
