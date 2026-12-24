---
name: extract-business-context
description: Use in /setup-project Phase 2 or /refresh-knowledge (extract-codebase-overview Step 13) to learn WHY the product exists (mission, users, business model, KPIs, limits, anti-goals, rivals, maturity). Reads the code evidence first, then the documents; asks one question for what neither says. Writes `.claude/_extracted-business.md`.
kind: skill
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: extract-business-context

## Premise

- **Code outranks documents.** The build is what the team shipped; a README is what someone once wrote. When they disagree, the answer follows the code and the document's claim goes under `## Contradicted by code`.
- Every answer carries one mark. They match the ones in `phase-2-profile.md § Provenance discipline`:

| Mark | Same as | Use when |
|---|---|---|
| `[CONFIDENT]` | `[found:]` | the code states it outright (a role table, a language list, a contributor count), or two sources agree. Cite each |
| `[INFERRED]` | `[inferred:]` | you concluded it from structure, or one document alone says it. Name what you concluded it from |
| `[UNKNOWN]` | `[unconfirmed]` | nothing says it |

- One README sentence alone is never `[CONFIDENT]`: later phases treat that mark as proven.

## Mechanical halt

Do not write "enterprise users", "typical SaaS", "appears to target", or any claim with no source. Find a source, or mark it `[UNKNOWN]`. No signal and no one to ask: `<NOT-DETECTED: <facet>: no signal in <sources searched>>`. Never invent a persona, a KPI or a competitor.

## Inputs

`project_root`; `output_path` (default `.claude/_extracted-business.md`); `extracted_codebase_path` (default `.claude/_extracted-codebase.md`, required when it exists); `interactive` (false: never ask).

## Procedure

### Step 0.5: The code first
Before any document and any question, read `extracted_codebase_path`:

| Evidence | Tells you |
|---|---|
| § Data model: groups of entities | **business_model**. Plans, subscriptions, invoices: recurring. Orders, carts, shipments: commerce. Listings, bids, payouts: marketplace. No billing entity: internal, or before revenue. Name the entities |
| § Data model: tenant, audit, soft-delete columns, translation tables | **constraints**: isolation, compliance, languages |
| § API surface access rules, and role or permission tables | **target_users**: how many kinds, and their limits. Not what they want |
| § Cross-cutting concerns: payment, search, queue, AI | **business_model**; **success_kpis** candidates (payment: conversion; queue: lag; search: speed). Never the target number |
| § Recent activity, and `git shortlog -sn HEAD --since="12 months ago"` | **constraints** (team size), **maturity_stage** |
| § Modules, § Base classes, § Anti-patterns observed | **maturity_stage** |
| Feature flags: search the source for the flag calls | what is being tried now (roadmap), **anti_goals** |
| Languages shipped: read the message catalogue folder | **target_users** (markets), **constraints** |
| Job and worker names: open the entry files § Cross-cutting concerns cites | **success_kpis**, **constraints** |

The last three are not in the extraction file: search or open. If you skip one, write it under `## Open / unknown facets`.

The file is not there: run the same searches on `project_root` and record `evidence_base: greps`. Never go straight to the documents.

### Step 1: The documents
In this order: README; manifest description and keywords; `ai/status.md`; `ai/business-domain.md`; `ai/project-goals.md` (on a refresh, earlier answers are kept word for word; ask only about new or `_UNKNOWN_` ones); first commit and repo age; `docs/`; LICENSE; `.github/ISSUE_TEMPLATE/`. A README made by a generator counts as none.

- **Both agree:** use the document's words and cite both.
- **They disagree:** write the code's answer, and the claim under `## Contradicted by code` with both citations. Often the product changed and the README did not.
- **The code says nothing** (mission, anti-goals, rivals): the document's answer stands, marked as above. Silence is not disagreement.

### Step 2: The eight facets

`mission` (one sentence), `target_users`, `business_model`, `maturity_stage` (idea, prototype, MVP, paying-customers, scale, mature, sunsetting), `success_kpis` (1 to 3), `constraints` (speed, cost, compliance, team size, language), `anti_goals`, `competitive_context` (1 to 3 rivals and why this one).

With a data model and an API, only mission, anti-goals and rivals should still be blank. More blanks than that: go back to Step 0.5.

### Step 3: One question, only for what is unknown
`interactive: true`: one message. Confirmed facets first, then the inferred ones with their evidence to confirm, then the blanks.

```
Project context: please confirm and fill the blanks.

  ✓ Mission [CONFIDENT: README and manifest agree]: "<sentence>"
  ? Business model [INFERRED: `plans`, `subscriptions`, `invoices`, charge at <path:line>]: subscription. Right?
  ? Target users [INFERRED: 3 roles in <path:line>]: names right? Which is primary?
  ✗ Anti-goals: ____
  ✗ Closest alternative, and why this instead: ____

Answer in any shape. "skip <facet>" leaves it open.
```

`interactive: false`: write `_UNKNOWN — fill in when decided_`.

### Step 4: Write the file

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

Every facet section has its Confidence and Source lines. Keep empty headings.

### Step 5: Link
Add to `.claude/_extracted-codebase.md` if it exists: `## Business context — see _extracted-business.md`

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

Print `Code-derived facets` even at 0. Zero on a repo with a data model means Step 0.5 did not run.

## Failure modes

- **New repo, prompt only:** `evidence_base: greps`, `code_derived_facets: 0`; use the prompt, and mark the rest `_UNKNOWN_`.
- **Code but no documents:** Step 0.5 answers most of it; ask only the three that code cannot.
- **Mostly unknown and no one to ask:** write the placeholders and warn.
