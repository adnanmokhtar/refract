---
description: "Use when asked to analyse, review or check one backend module before extending, refactoring or taking it over: correctness, data, speed, security, tests and dead code in one report. Read-only. The whole service is /backend-audit; a screen is /design-review."
allowed-tools: [Read, Write, Grep, Glob, Bash, Task, Skill]
---

# /analyze-module <path | name>

One report on one module. No path found from the name: list candidates from `ai/modules.md` and ask. A screen or mobile module: stop and point to its own pack's audit.

## Steps

1. **Read the module**: its entry file, routes, use cases, storage and tests, its row in `ai/modules.md`, and one sibling. Count files and lines. Read `ai/dynamic/feedback-learned.md` if it is there: do not raise again what the maintainer already refused.
2. **About 60 files or fewer: do it yourself.** Put the questions of [`/backend-audit`](backend-audit.md) to every file, then the ones below. **Larger, or money, sign-in or several tenants:** hand the parts to the reviewers in the last column, in parallel, each with the module path.

| Part | Ask | Reviewer |
|---|---|---|
| Correctness | every class of `/backend-audit`, module scope | `@api-reviewer` |
| Shape | does each layer import only what it may; are DTOs and mappers used; does it reach into another module; is each dependency declared | `@api-architect` when the whole shape is wrong |
| Data | does each query have its index; one query per row; a unique rule only in code | `@schema-reviewer` |
| Speed | work that grows with the data; no page limit; a slow call inside a request | `@performance-optimizer` |
| Security | permission on every route; the tenant in every query; what leaves in a response | `@security-auditor`, `@tenant-isolation-reviewer` |
| Tests | which rule could break with every test still green | `@test-reviewer` |
| Dead code | exports nobody imports, branches nobody reaches; check wiring by name first | `@dead-code-finder` |

3. **Refute each finding** against the caller, guard, base class or setting. Two reviewers on one cause are one finding. A reviewer that is not installed or did not answer leaves its part **not reviewed**: say so; do not grade it yourself on a sensitive module.
4. **Every finding has its own `path:line` and quotes the line.** "Several places", "etc." and "similar issues elsewhere" are not findings: list each place or drop it.

## Output

```
## /analyze-module: <module>   <files>, <lines>   BLOCK | REQUEST_CHANGES | APPROVE
<path:line>  BLOCKER | REQUEST | NIT  <part>  <what goes wrong and when>. Fix: <…>
Not reviewed: <part: why>
Good to copy: <path:line>
## What to do next
```

With write access, save it as `ai/audits/<YYYY-MM-DD>-<module>.md`. Fix with `/backend-fix`, `/fix-bug` or `/refactor`. The same fault in two modules is a missing rule: propose the test or gate that refuses it.
