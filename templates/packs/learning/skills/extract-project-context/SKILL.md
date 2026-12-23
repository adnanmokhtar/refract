---
name: extract-project-context
description: Use in /setup-project on an empty or code-free folder to turn the user's prompt (plus any README, manifest or git log) into ai/project-goals.md, ai/users-and-personas.md and ai/business-domain.md. Not for a repo with source code, where extract-codebase-overview and extract-business-context own that.
kind: skill
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: extract-project-context

Writes down what a new project is, before there is code to read.

**Only when there is no source code.** A folder with a README, a manifest and git history but no source still counts. If you find a source tree, write nothing and hand over to `extract-codebase-overview`, `extract-business-context` and Phase 4.7b: they own these files from then on.

## Premise

- Every fact names its source: a README line, a manifest field, a commit, a line of the prompt, or the user's answer.
- An inferred value says what it was inferred from. A default says it is one and can be changed.
- `_TBD — ask user_` is a good answer.

## Mechanical halt

Do not write "typical SaaS users", "enterprise customers", "appears to target" or anything with no source. Find one or write `_TBD — ask user_`. A source that is not there: `<NOT-DETECTED: <facet>: <sources searched>>` in the report. Never invent a persona, KPI, rival or business model: the question in Step 3 fills gaps, nothing else does.

## Procedure

### Step 0: What is already on disk
Skip quietly when there is nothing; note which of these gave something.

1. **README** (`README*`, 3 levels, no `node_modules`): the first paragraph, features, mission, stack. A template's placeholder README counts as none. Several READMEs: read each.
2. **Manifests** (`package.json`, `pyproject.toml`, `composer.json`, `go.mod`, `Cargo.toml`, `Gemfile`): name, description, main dependencies, lint, test, build and dev scripts.
3. **Git:** `git log --since='6 months ago' --pretty=format:'%s' | head -100`: what is active. None on a new repo is normal.
4. **Sibling repos:** `PROJECTS.md`, `pnpm-workspace.yaml`, `lerna.json` in the parent folder; each one's first line and how it relates.

### Step 1: Read the prompt
Mission, domain, stack, users, limits, anti-goals. What Step 0 found keeps its source; the prompt fills the rest.

### Step 2: List the gaps
Only what neither gave. Never ask for what the README already says.

### Step 3: One question, with what you found as defaults

```
I extracted:
- Mission: <X>   [README.md:3 | your prompt]
- Domain: <Y>    [your prompt; if two fit, both as options]
- Stack: <Z>     [package.json]

Please confirm or fill in:
1. Primary user: <default | ?>
2. Business model: <default | ?>
3. Top 3 KPIs that would mean "this works":
4. What this project is NOT:
5. Stage: idea | prototype | MVP | production

Reply with corrections, or "all defaults look good".
```

### Step 4: Write three files, no others
`ai/project-goals.md`, `ai/users-and-personas.md`, `ai/business-domain.md`. Phase 4.7b writes `business-model.md`, `competitive-context.md` and `roadmap.md`; Phase 2 writes the profile. No answer: `_TBD — ask user_` everywhere it applies.

## Output

```
## extract-project-context — extraction report
Mode: greenfield-from-prompt
Files written:
  ai/business-domain.md       (domain: <X>)
  ai/project-goals.md         (mission, <n> KPIs, <n> anti-goals)
  ai/users-and-personas.md    (<n> personas)
Sources used: <README | manifest | git-history | siblings | none>
Gaps written as _TBD_: <file: facet, …>
Next: review the files, fill the _TBD_ lines, then run /refresh-knowledge.
```
