---
name: extract-project-context
description: "Turns the prompt for a new project, plus any README, into ai/project-goals.md, ai/users-and-personas.md and ai/business-domain.md. For /setup-project on a folder with no code. Not for a repo with source (extract-codebase-overview)."
kind: skill
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: extract-project-context

**Only when there is no source code.** A folder with a README, a manifest and git history but no source still counts. If you find a source tree, write nothing and hand over to `extract-codebase-overview`, `extract-business-context` and Phase 4.7b: they own these files from then on.

- Every fact names its source: a README line, a manifest field, a commit, a line of the prompt, or the user's answer. An inferred value says from what; a default says it is one.
- `_TBD — ask user_` is a good answer. Never invent a persona, KPI, rival or business model: the one question fills gaps, nothing else does. A source that is not there: `<NOT-DETECTED: <facet>: <sources searched>>` in the report.

## Procedure

1. **What is on disk:** README files (a template's placeholder counts as none); manifests (name, description, main dependencies, scripts); `git log --since='6 months ago'`, if any; sibling repos, from `PROJECTS.md`, `pnpm-workspace.yaml` or `lerna.json` in the parent folder. Then the prompt fills the rest: mission, domain, stack, users, limits, anti-goals.
2. **One question, with what you found as defaults.** Never ask for what the README already says.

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
3. **Write three files, no others:** `ai/project-goals.md`, `ai/users-and-personas.md`, `ai/business-domain.md`. Phase 4.7b writes `business-model.md`, `competitive-context.md` and `roadmap.md`; Phase 2 writes the profile. No answer: `_TBD — ask user_` everywhere it applies.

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
