---
name: extract-failures-from-history
description: "Finds failures that came back (reverts, hotfixes, incidents) by reading git commits and their diffs, and records each theme once for ai/failures/_index.md. For /setup-project --refine Phase 2.12. Facts behind single fixes: extract-field-facts."
kind: skill
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: extract-failures-from-history

Once is a story, twice is a lesson. Here a **theme** is a kind of mistake that came back. What one fix's author did not know about this project is a **fact**: `extract-field-facts` reads the same fixes (Phase 4.6b) and writes it on the field's `.claude/skills/<field>-facts/SKILL.md`. **Nothing goes in both.** A theme whose whole cause is a line on such a page is listed in the section below with `fact_page: <path>`, and Phase 4.7-DEEP adds no entry for it.

The rest become one entry each in `ai/failures/_index.md`, the one list agents read before a design ([`learning-sink.md`](../../../../snippets/learning-sink.md)), as `### <YYYY-MM-DD> — <theme>` in the shape its `## Format per entry` gives. **Never `ai/failures/<theme>.md`.** A theme already there is not added again; existing entries are never changed.

- Read a commit's subject, body **and diff** before giving it a theme. A keyword is only a hint; many reverts are harmless. Decide by what the diff fixed, then by the body, then by the path.
- A theme has `min_theme_occurrences` commits, each with its SHA. Fewer: `one_off_failures`. A fix picked onto two branches counts once.
- No git, a shallow clone, under 30 commits in the lookback, or no theme: `<NOT-DETECTED: failures: <reason>>` and `[REFINE-WEAK: failures — <reason>]`.

## Privacy

- Only this repo and its local git log. No bug tracker, no monitoring service, no chat.
- Postmortem folders only when the user passed `--include-incidents=<path>`.
- Never write a customer's name (`<customer>`), an amount (`<significant-amount>`) or a developer's name.
- A public remote: warn the user before adding entries, since the file is committed.

## Find them

**Inputs:** `lookback` (default 24 months); `min_theme_occurrences` (default 2); `extra_doc_paths` (from `--include-incidents`); `output_section` (default `## Failure history`).

```bash
git log --all --since='24 months ago' -i -E --pretty=format:'%h %ad %s' --date=short \
  --grep='revert|hotfix|incident|regression|rollback|outage|emergency|sev1|postmortem|broke|crash|leak|exploit|vulnerab|panic|fix.{0,30}(critical|prod)|(^|[^a-z0-9])p[01]([^a-z0-9]|$)'
```
`--all`: some teams fix on `main`, others on `develop`. `git show --stat <sha>` first; the whole diff under 200 changed lines. Note the top 3 files and what the fix added: a check, a transaction, a key, an index, a lock.

Themes: `auth-bypass` · `n-plus-1-perf` · `migration-drift` · `payment-double-charge` · `tenant-leak` · `cache-invalidation` · `concurrency-bug` · `null-handling` · `rate-limit-storm` · `data-loss` · `email-blast` · `secret-leak` · `external-api-flake` · `other`

Append to `.claude/_refine-extract.md`:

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
    fact_page: <.claude/skills/<field>-facts/SKILL.md, only when the cause is already a line there>
one_off_failures:
  - { theme: <name>, sha: <hash>, subject: <subject>, date: <YYYY-MM-DD> }
```

## Quality gate

- **STRONG**: 2 or more themes, one of them with 3 or more prevention checks.
- **MEDIUM**: 1 theme. It is used: Phase 4.7-DEEP adds its entry.
- **WEAK**: none. Write `## No recurring failure themes`; nothing is added.

Before returning, run `git show --stat` on each SHA you cite, and check that no name or amount is in the text. Report both.
