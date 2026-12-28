---
name: extract-business-context
description: "Learns why the product exists (mission, users, business model, KPIs, limits, anti-goals) from the code, then the documents, then one question; writes .claude/_extracted-business.md. For /setup-project Phase 2 and /refresh-knowledge."
kind: skill
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: extract-business-context

This page is about **why the product exists**. How one thing here really works (what a stored amount means, who bears a cost, what a status hides) is a fact for the field's `.claude/skills/<field>-facts/SKILL.md` ([`extract-field-facts`](../extract-field-facts/SKILL.md), Phase 4.6b): do not write it here, or in `ai/business-domain.md` from here.

- **Code outranks documents.** The build is what the team shipped; a README is what someone once wrote. When they disagree, the answer follows the code and the document's claim goes under `## Contradicted by code`, both cited. Silence is not disagreement: where the code says nothing, the document stands.
- Every answer carries one mark, as in `phase-2-profile.md § Provenance discipline`:

| Mark | Same as | Use when |
|---|---|---|
| `[CONFIDENT]` | `[found:]` | the code states it outright (a role table, a language list, a contributor count), or two sources agree. Cite each |
| `[INFERRED]` | `[inferred:]` | you concluded it from structure, or one document alone says it. Name what you concluded it from |
| `[UNKNOWN]` | `[unconfirmed]` | nothing says it |

- One README sentence alone is never `[CONFIDENT]`: later phases treat that mark as proven. A README made by a generator counts as none.
- Never invent a persona, a KPI or a competitor. No signal and no one to ask: `<NOT-DETECTED: <facet>: no signal in <sources searched>>`.

**Inputs:** `project_root`; `output_path` (default `.claude/_extracted-business.md`); `extracted_codebase_path` (default `.claude/_extracted-codebase.md`, required when it exists); `interactive` (false: never ask).

## 1. The code, before any document or question

| Evidence in `extracted_codebase_path` | Tells you |
|---|---|
| § Data model: groups of entities, named | **business_model**: subscriptions and invoices, orders and shipments, listings and payouts; no billing entity is internal, or before revenue |
| § Data model: tenant, audit, soft-delete columns, translation tables | **constraints**: isolation, compliance, languages |
| § API surface access rules, role or permission tables | **target_users**: how many kinds, and their limits. Not what they want |
| § Cross-cutting concerns: payment, search, queue, AI | **business_model**; **success_kpis** candidates. Never the target number |
| § Recent activity, and `git shortlog -sn HEAD --since="12 months ago"` | **constraints** (team size), **maturity_stage** |
| § Modules, § Base classes, § Anti-patterns observed | **maturity_stage** |

Three are not in that file; search or open, or list them under `## Open / unknown facets`: feature-flag calls (what is being tried, **anti_goals**), the message catalogue folder (markets), job and worker names (**success_kpis**).

The file is not there: the same searches on `project_root`, and `evidence_base: greps`. Never go straight to the documents.

## 2. The documents

README; manifest description; `ai/status.md`; `ai/business-domain.md`; `ai/project-goals.md` (on a refresh, earlier answers are kept word for word; ask only about new or `_UNKNOWN_` ones); repo age; `docs/`; LICENSE; `.github/ISSUE_TEMPLATE/`.

Eight facets: `mission` (one sentence), `target_users`, `business_model`, `maturity_stage` (idea, prototype, MVP, paying-customers, scale, mature, sunsetting), `success_kpis` (1 to 3), `constraints` (speed, cost, compliance, team size, language), `anti_goals`, `competitive_context` (1 to 3 rivals and why this one). With a data model and an API, only mission, anti-goals and rivals should still be blank; more than that: back to step 1.

## 3. One question, only for what is unknown

`interactive: true`: one message. Confirmed facets first, then the inferred ones with their evidence to confirm, then the blanks.

```
Project context: please confirm and fill the blanks.
  ✓ Mission [CONFIDENT: README and manifest agree]: "<sentence>"
  ? Business model [INFERRED: `plans`, `subscriptions`, `invoices`, charge at <path:line>]: subscription. Right?
  ✗ Anti-goals: ____
Answer in any shape. "skip <facet>" leaves it open.
```

`interactive: false`: write `_UNKNOWN — fill in when decided_`, and warn when that is most of them.

## 4. Write the file

```markdown
# Business Context Extracted
Generated: <ISO> by `extract-business-context` skill
Consumed by: Phase 4.7b
evidence_base: <extracted-codebase | greps>
code_derived_facets: <N of 8>

## Mission
<one sentence>
Confidence: <mark>
Source: <where>

## Target users + personas
<1 to 3: who, main need, main frustration, why this product>

## Business model
## Maturity stage
Evidence: <…>
## Success KPIs
## Constraints
## Anti-goals
## Competitive context

## Contradicted by code
- **<facet>**: `<doc>:<line>` claims "<quote>", but <evidence> at `<path:line>` shows <what is built>. <Why, if git shows it; else "reason not established">

## Asked-and-answered (interactive Q/A trail, REFRESH-friendly)
<questions and answers, word for word>

## Open / unknown facets
```

Every facet section has its Confidence and Source lines. Keep empty headings. Add to `.claude/_extracted-codebase.md` if it exists: `## Business context — see _extracted-business.md`

## Output

```
Extracted business context → .claude/_extracted-business.md
  Evidence base: <extracted-codebase | greps>
  Mission: <one line>   Domain: <…>   Maturity: <stage>
  Personas: <n>   KPIs: <n>   Constraints: <n>
  Code-derived facets: <N>/8
  Contradicted by code: <n>
  Open facets: <n>
```

Print `Code-derived facets` even at 0. Zero on a repo with a data model means step 1 did not run; zero is right for a new repo with only a prompt.
