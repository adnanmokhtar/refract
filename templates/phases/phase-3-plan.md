---
phase: 3
name: plan
applies-to-modes: [all]
inputs: [user-prompt, codebase-profile, mode]
outputs: [delta (additions/removals/conflicts), plan.md, --plan handoff artifact when --plan flag set]
exit-criteria: plan shown; every conflict settled or asked; the person approved
---

# Phase 3: delta, tools, plan

Take from the prompt, when there is one: name, purpose, users, stack, shape, multi-tenant or not, constraints, anti-goals. Put all questions into ONE, and only for what the code and the prompt cannot settle.

## 3.1 Prompt against state

A prompt on a repo that is already set up is a list of changes, never a reason to say "already set up".

| The prompt | Do |
|---|---|
| Names what the code has | Confirmed |
| Names a signal or tech the code does not have | NEW: add its domain, note the package to install when that part is built, update `ai/status.md` |
| Says nothing about something in the code | Keep it. Silence removes nothing |
| Contradicts a manifest | Ask. Never pick one silently |
| Wants another architecture | A migration path and an ADR. Do not rewrite code |
| Says another phase than `ai/status.md` | The prompt wins: update the file, add an ADR |
| Says "do not build X" | An anti-pattern in CLAUDE.md. If X exists, ask; do not delete |
| Adds a concern (regions, compliance, an integration) | Its tooling, pattern and ADR |
| Gives a limit (latency, cost, compliance) | A rule or an anti-pattern |

Print it: `PROMPT-VS-STATE DELTA`, then Confirmed, NEW, ADJUSTED, FLAGS / AMBIGUITIES, REMOVED, each with its files.

No delta is not "no work": Rule 1 of `templates/critical-execution-rules.md` also needs no coverage gap and no drift.

## 3.2 Tools

| Input | Selected |
|---|---|
| `--tools=<list>` | That list |
| `--tools=auto`, or no flag in any mode but CREATE | The signals below. None: `claude-code` |
| No flag, CREATE | `claude-code` and `AGENTS.md` |
| `--add-tool=<name>` | That one, on top |

A tool is detected by a file or folder only it uses: `.claude/`, `.opencode/` or `opencode.json`, `.cursor/` or `.cursorrules`, `.github/agents/` or `.github/copilot-instructions.md`, `.clinerules` or `.cline/`, `.windsurf/`, `.continue/`, `.aider.conf.yml` or `.aiderignore`, `GEMINI.md`, `.kimi/`, `.qwen/`. Codex: `.agents/skills/`, `AGENTS.override.md`, or `<!-- managed-by: codex -->` in `AGENTS.md`.

**`AGENTS.md` alone selects nothing**: every tool reads it.

A tool whose folder exists but whose files are missing or old: list it in the plan. Never skip it silently.

## 3.3 The plan

```
MODE:    <the label from Phase 1>
SHAPE:   <repo_shape>(<member-count>): <member-a> (<stack>), <member-b> (<stack>)
         multi-track: <is_multi_track>   |   decided by: <shape_signal>
STACK:   <profile + prompt>
TRACKS:  always: delivery, security, code-quality, documentation, learning
         + <track> (<member>): <evidence>
         − <track>: <why not>
REFERENCES:     + <framework found in the profile>
DOMAIN TOOLING: + <key>: <evidence>
MERGE DECISIONS: <N> REPLACE, <N> MERGE, <N> KEEP, <N> SKIP (from _study-existing-report.md)
TOOL ADAPTERS:  <selected>; newly found: <list>
KB ACTIONS:     create <files>; prepend <file>; leave <files the team wrote>
PRE-FLIGHT INVENTORY: <track>: <n> files ... ; total <N> expected, <M> already there
DELTA:          <from 3.1>
OPEN:           <[unconfirmed] items and questions>
```

- SHAPE is read from `.claude/codebase-profile.md` by key: `repo_shape:`, `members:`, `is_multi_track:`, `track_roots:`. Never by section number. If you would print `single | monorepo | workspace`, it was never decided: go back to Phase 1.
- workspace: one block for the root, which has only orchestration files, then one block per member.
- monorepo: one block. TRACKS says which member brought each track.

**Show it and wait for approval.** `--dry-run` stops here. `--plan` writes it to `.claude/plans/` in the format of `templates/repo-baseline/.claude/plans/README.md`, and stops.
