---
name: extract-failures-from-history
description: Use in /setup-project --refine Phase 2.12 to find failures that came back (reverts, hotfixes, incidents, rollbacks) by reading git commits and their diffs, and record each theme as one entry in ai/failures/_index.md, never one file per theme.
kind: skill
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: extract-failures-from-history

Once is a story. Twice is a lesson. Themes go to `ai/failures/_index.md`, the one list agents read before a design (`templates/snippets/learning-sink.md`), as `### <YYYY-MM-DD> — <theme>` in the shape its `## Format per entry` gives. **Never `ai/failures/<theme>.md`.**

## Mechanical halt

- Read a commit's subject, body **and diff** before giving it a theme. A keyword is only a hint; many reverts are harmless.
- A theme has `min_theme_occurrences` commits, each with its SHA. Fewer: `one_off_failures`.
- Only themes this history shows. No "several commits", "the team often".
- No git, under 30 commits, or no theme: `<NOT-DETECTED: failures: <reason>>` and `[REFINE-WEAK: failures — <reason>]`.

## Privacy

- Only this repo and its local git log. No bug tracker, no monitoring service, no chat.
- Postmortem folders only when the user passed `--include-incidents=<path>`.
- Never write a customer's name (`<customer>`), an amount (`<significant-amount>`) or a developer's name.
- A public remote: warn the user before adding entries, since the file is committed.

## Inputs

`lookback` (default 24 months); `min_theme_occurrences` (default 2); `extra_doc_paths` (from `--include-incidents`); `output_section` (default `## Failure history`).

## Procedure

### Step 1: Is there history?
```bash
git log --oneline -1
git log --all --since='24 months ago' --oneline | wc -l      # 30 or more
```
A shallow clone counts as no history.

### Step 2: Candidates
```bash
git log --all --since='24 months ago' -i -E --pretty=format:'%h %ad %s' --date=short \
  --grep='revert|hotfix|incident|regression|rollback|outage|emergency|sev1|postmortem|broke|crash|leak|exploit|vulnerab|panic|fix.{0,30}(critical|prod)|(^|[^a-z0-9])p[01]([^a-z0-9]|$)'
```
`--all`: some teams fix on `main`, others on `develop`. A fix picked onto two branches counts once.

### Step 3: Read the diffs
`git show --stat <sha>`; under 200 changed lines, `git show <sha>`. Note the top 3 files and what the fix added: a check, a transaction, a key, an index, a lock.

### Step 4: Group by theme

`auth-bypass` · `n-plus-1-perf` · `migration-drift` · `payment-double-charge` · `tenant-leak` · `cache-invalidation` · `concurrency-bug` · `null-handling` · `rate-limit-storm` · `data-loss` · `email-blast` · `secret-leak` · `external-api-flake` · `other`

Decide by what the diff fixed, then by the body, then by the path.

### Step 5: What is already recorded
Read `ai/failures/_index.md`. A theme already there is not added again. Existing entries are never changed.

### Step 6: Postmortems, only if allowed
Read Cause, Resolution, Prevention, Lessons; match them to themes and SHAs.

### Step 7: Append to `.claude/_refine-extract.md`

```yaml
extraction_date: <YYYY-MM-DD>
git_lookback: <duration>
total_commits_scanned: <N>
candidate_failure_commits: <N>
strong_signals: ["recurring-themes", "diff-analyzed", "postmortems-read"]   # those present
recurring_themes:
  - theme: <name>
    occurrences: <N>
    status: active
    affected_files: [<top 3>]
    commits:
      - { sha: <hash>, subject: <subject>, date: <YYYY-MM-DD> }   # up to 5
    root_cause_family: <2 or 3 sentences: which mistake comes back, from the diffs>
    prevention_checklist:
      - <a check someone can run before the next change>
    cited_postmortem: <path, if allowed>
one_off_failures:
  - { theme: <name>, sha: <hash>, subject: <subject>, date: <YYYY-MM-DD> }
```

## Quality gate

- **STRONG**: 2 or more themes, one of them with 3 or more prevention checks.
- **MEDIUM**: 1 theme. It is used: Phase 4.7-DEEP adds its entry.
- **WEAK**: none. Write `## No recurring failure themes`; nothing is added.

Before returning, run `git show --stat` on each SHA you cite, and check that no name or amount is in the text. Report both.
