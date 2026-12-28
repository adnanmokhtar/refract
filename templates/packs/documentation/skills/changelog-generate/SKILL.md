---
name: changelog-generate
description: "Writes release notes or a changelog section from the commit and PR history: breaking changes first with what to change, and the version number worked out. Works with no tags. Not for checking an old changelog (doc-drift-scan)."
kind: skill
pack: documentation
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# changelog-generate

Release notes come from the history, never from memory: each line cites a commit or a PR, and the version is worked out, not chosen.

**Use the generator the repo already has** with its config: `release-please`, `changesets`, `git-cliff`, `semantic-release`, `conventional-changelog`. A generated file is regenerated, never edited by hand.

## Steps

1. **Range.** A range the caller gives wins. Otherwise:
   ```bash
   export GIT_OPTIONAL_LOCKS=0
   BASE=$(git describe --tags --abbrev=0 2>/dev/null); RANGE="$BASE..HEAD"; WHY="last tag $BASE"
   [ -z "$BASE" ] && { RANGE="HEAD"; WHY="no tags: the whole history from root $(git rev-list --max-parents=0 HEAD | tail -1 | cut -c1-7) (first release)"; }
   echo "range: $RANGE ($WHY) · $(git rev-list --count $RANGE) commits"; git rev-parse --is-shallow-repository
   ```
   Shallow (`true`): fetch the full history first. No tags but a tool that already released: ask for the last release commit. Tags per package: `--match '<pkg>@*'`, one range and one version per package, judged by the paths changed and not by the commit's scope.
2. **Classify** by the convention in force: commit types, `!` and the `BREAKING CHANGE:` footer, PR labels, or changeset files. Merge commits need `--first-parent`. A revert of something unreleased cancels it.
3. **No type: `UNCLASSIFIED`**, listed with its commit. Never leave one out silently. Leave out pure `chore`, `ci` and `test`, but keep a dependency update that fixes a vulnerability.
4. **Breaking changes come first**, each with what broke and what to change, before and after. One filed as an ordinary fix is a defect: stop.
5. **Version:** if the release proposes another number than the changes give, report `BUMP-MISMATCH` and stop short of tagging.
6. **Compare with a hand-kept changelog** before writing: in history and not in the file is `MISSING`; in the file with no commit is `PHANTOM`.
7. **Write** in the file's existing style, or Keep a Changelog.

## Output

The notes, then:

```
changelog-generate: <range> · <n> commits, <n> PRs · convention: <which>
Bump: MINOR → v2.4.0 (1 feat, 4 fix, 0 breaking)   [BUMP-MISMATCH: <file> proposes <version>]
UNCLASSIFIED: <sha> "<subject>" …   MISSING: …   PHANTOM: …
```

Check after writing ([`postcondition-check.md`](../../../../snippets/postcondition-check.md)): every line has a commit or PR, breaking entries are on top with a migration note, the version equals the count, and nothing unclassified is hidden. A check that cannot run is `NOT RUN`, with the reason.
