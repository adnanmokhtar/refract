# Packs: one folder per role or concern

`/setup-project` selects packs from the detected stack, the business domain and `--include`.

```
templates/packs/<pack-name>/
├── _version.json          # REQUIRED: kind "pack", version, released, summary
├── _essentials.md         # REQUIRED: the smallest useful subset (`--minimal`)
├── _topics.md             # REQUIRED: one section per topic, with its triggers and fallback
├── _examples/             # OPTIONAL: short finished examples
├── agents/*.md  commands/*.md  rules/*.md
├── skills/<name>/SKILL.md # a flat skills/<name>.md is never loaded
├── ai-patterns/*.md       # installed as ai/patterns/
├── references/*.md        # copied to .claude/references/ when the profile names that framework
└── runbooks/*.md          # allowed; no pack has one
```

## What a topic delivers when the project's code says nothing about it

1. The pack's own file, already copied, stays.
2. Else the file its `fallback:` in `_topics.md` names, word for word; `stub-from-sections` means a stub made from its `sections:`.
3. No `fallback:` → `_examples/<artifact-name>.md`, then the nearest file of the pack, then a stub.

So `_examples/` need not cover every artifact.

## `_version.json`

A new artifact is a minor bump. A changed body, beyond typos, is a patch. A rename or a removal is a major bump **and** an entry in `scripts/_agent-merge-map.json`, so that `--refresh` leads
installs to the new page. Phase 5.6 and `--diff` compare it with the project's stamp; a pack without one is refused in Phase 4.0.

## Adding a pack

1. The folder with its three required files, and at least one of `agents/`, `commands/`, `skills/`, `rules/`, `ai-patterns/`.
2. Its row in `_registry.md`; new trigger names in `_trigger-vocabulary.md`.
3. The rest of the list in `CONTRIBUTING.md` § "Add a pack": detection, leakage scan, docs, counts.
4. `scripts/seed-versions.sh` confirms the version file.

## A rule's `paths:` at source

Claude Code loads a rule without `paths:` in every session. So every pack and domain rule ships a `paths:` block list, unless it is on the always-on allowlist, with its reason
(`scripts/test-rule-loading.sh` § 5). Keep the default broad, the source and config shapes of every stack: a glob that matches no file makes the rule load never.

Next to it stands `paths-origin: pack-default-<sha8>` (sha1 over the globs, one per line, first 8 hex), which lets `/setup-project` narrow the list to this project's tree. Changed globs → recompute the
hash (§ 5 prints the command), or the setup takes the list for hand-written and never narrows it.
