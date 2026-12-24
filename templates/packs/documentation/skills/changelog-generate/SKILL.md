---
name: changelog-generate
description: "Generate release notes from commit / PR history: breaking first with migration notes, computed semver bump; handles a repo with no tags."
kind: skill
pack: documentation
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# changelog-generate

Release notes come from the history, never from memory. Each line cites a commit or a PR; the version number is worked out, not chosen. Reading order for the user: what breaks me, what is new, what was fixed.

**Use the generator the repo already has** and mirror its config: `release-please`, `changesets`, `git-cliff` (`cliff.toml`), `semantic-release` (`.releaserc`), `conventional-changelog`. A generated file is regenerated, never edited by hand. No tool: read the log with the rules below.

## Steps

1. **Range.** A range the caller gives wins. Otherwise:
   ```bash
   export GIT_OPTIONAL_LOCKS=0
   BASE=$(git describe --tags --abbrev=0 2>/dev/null); RANGE="$BASE..HEAD"; WHY="last tag $BASE"
   [ -z "$BASE" ] && { RANGE="HEAD"; WHY="no tags: the whole history from root $(git rev-list --max-parents=0 HEAD | tail -1 | cut -c1-7) (first release)"; }
   echo "range: $RANGE ($WHY) · $(git rev-list --count $RANGE) commits"; git rev-parse --is-shallow-repository
   ```
   Shallow (`true`): fetch the full history first. No tags but a tool that already released: ask for the last release commit. A monorepo with tags per package: `--match '<pkg>@*'`, one range and one version per package, judged by the paths changed and not by the commit's scope.
2. **Classify** by the convention in force: commit types (`feat`, `fix`, `perf`, …), `!` and the `BREAKING CHANGE:` footer, or PR labels, or changeset files. Squash merges map one to one; merge commits need `--first-parent`. A revert of something unreleased cancels it.
3. **No type: `UNCLASSIFIED`.** List it with its commit. Never leave one out silently.
4. **Group:** Breaking, Features, Fixes, Performance, Other. One readable line each, with its PR. Leave out pure `chore`, `ci` and `test`, but keep a dependency update that fixes a vulnerability.
5. **Breaking changes come first**, each with what broke and what to change, before and after. One filed as an ordinary fix is a defect: stop.
6. **Version:** major if anything breaks, else minor if any feature, else patch. If the release proposes another number, report `BUMP-MISMATCH` and stop short of tagging.
7. **Write** in the file's existing style, or Keep a Changelog: `## [Unreleased]` first, `## [x.y.z] - YYYY-MM-DD`, link references at the end.
8. **Compare with a hand-kept changelog** before writing: in history and not in the file is `MISSING`; in the file with no commit is `PHANTOM`.

## Output

The notes, then:

```
changelog-generate: <range> · <n> commits, <n> PRs · convention: <which>
Bump: MINOR → v2.4.0 (1 feat, 4 fix, 0 breaking)   [BUMP-MISMATCH: <file> proposes <version>]
UNCLASSIFIED: <sha> "<subject>" …   MISSING: …   PHANTOM: …
```

Check after writing ([`postcondition-check.md`](../../../../snippets/postcondition-check.md)): every line has a commit or PR, breaking entries are on top with a migration note, the version equals the count, and nothing unclassified is hidden. A check that cannot run is `NOT RUN`, with the reason.
