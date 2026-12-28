# `_review-model.md`: the review model `/audit` resolves against

Read by `/audit` through `templates/snippets/audit-full.md` § *Phase 0* (only for `--surface`, `--concern` or a domain's own lens), by `scripts/gen-review-matrix.py` and by
`scripts/validate-review-model.sh`, which checks every count and name here. Verdicts on single cells: [`_review-decisions.md`](_review-decisions.md). Never installed in a
project.

## 1. Three dimensions

| Dimension | Question | How many |
|---|---|---|
| **Surface** | *Where in the code?* | per project, from detection |
| **Concern** | *Which cross-cutting property, everywhere it appears?* | 12 (§3) |
| **Axis** | *Which system property, per surface and overall?* | 26 (§4) |

Sort an item by the first yes: it names a place where code lives → surface; it applies to every surface that has an actor, a consumer or a payload → concern; else → axis.

**No double count.** A concern is never also an axis. `Security: 14 findings` is the sum of `Security × {every resolved surface}`, never a bucket a separate agent fills.

## 2. Surfaces: derived, never authored

**This section may not coin a name.** Every name that is not structural MUST be a literal key of [`templates/domains/_registry.md`](domains/_registry.md) § Registry
(implemented): `file-upload`, `real-time`, `background-jobs`, never "Files", "WS", "Jobs". A name no detector emits is a cell nobody runs, and no ledger reports it.

### 2.1 Signal surfaces: the 35 implemented registry keys

```
ab-testing            data-pipeline         ledger                reporting
admin                 document-generation   media-processing      scheduling
ai                    event-sourced         moderation            search
analytics             feature-flags         multi-tenant          settings
audit-log             file-upload           notifications         streaming-delivery
auth                  forms                 payment               subscriptions
background-jobs       i18n                  public-api            webhook
caching               import                rate-limiting         workflow
compliance            integrations          real-time
```

A projection of the registry; drift breaks the build. Regenerate:

```sh
awk '/^## Registry \(implemented\)/,/^## Registry \(cataloged/' templates/domains/_registry.md \
  | grep -oE '^\| `[a-z0-9-]+`' | tr -d '|` ' | sort
```

Which are *live* in a run is § 11 `technical_signals`. Keys under § Registry (cataloged but generate-on-detection) are **not** surfaces until promoted: they have no folder.

### 2.2 Structural surfaces: the only exception

| Structural surface | Present when | Material lives in | Why no registry key |
|---|---|---|---|
| `_database` | a persistence layer exists (migrations / ORM models / schema) | `database`, `migration` | the substrate; `multi-tenant` and `caching` are signals **on** it |
| `_deployment` | Dockerfile / IaC / CI deploy manifests exist | `infrastructure`, `devops` | ships nothing under `templates/domains/` |
| `_routes` | `project_kind` includes `server` | `backend` | the HTTP entry; `public-api` is the *versioned contract* on top of it |
| `_screens` | `project_kind` includes `browser` or `mobile` | `frontend`, `mobile`, `ui-ux` | the render entry |

**The "Material lives in" column is read by the matrix generator.** It names only packs *about that surface*. Cross-cutting packs (`security`, `performance`, `observability`,
`testing`, …) stay out: listed under each surface, they would confirm every cell by construction.

The leading `_` tells a structural name from a registry key, now and later.

```
SURFACES = (§11 technical_signals ∩ §2.1)  ∪  (§2.2 structural, gated on project_kind)
```

Usually 8 to 14.

## 3. Concerns: 12

Asked on **every** resolved surface that can carry them; the headline number is the sum of the cells.

### 3.1 The 7 supplied (§7)

| # | Concern | In the 30? | Asks |
|---|---|---|---|
| C1 | **Security** | yes — `02` | Is it exploitable? |
| C2 | **Performance** | yes — `06` | What does it cost per invocation? |
| C3 | **Observability** | yes — `09` | If it breaks at 03:00, can anyone tell? |
| C4 | **Error Handling** | **no** | What happens on the unhappy path, and does the caller learn? |
| C5 | **Logging** | **no** | What is written, who can read it, and what does it cost? |
| C6 | **Configuration** | yes — `24` Configuration Management | Same value in every environment, and who may change it? |
| C7 | **Compliance** | **no** | Which regime applies here, and is the obligation met at this call site? |

C4, C5 and C7 are the ones a flat checklist never held: look there first.

### 3.2 The 5 added

| # | Concern | Why a concern and not an axis | Gate |
|---|---|---|---|
| C8 | **Authorization** | Security asks *is it exploitable*; this asks *at which layer is the check*. The controller in some modules and the repository in others is the usual inconsistency. | `auth` |
| C9 | **Idempotency** | Cuts `public-api` (POST), `background-jobs` (at-least-once), `webhook` (replay), `integrations` (sync), `payment`. | — |
| C10 | **Versioning / Compatibility** | API, schema and event evolution, forced update, SDKs: every surface with a consumer. | — |
| C11 | **Data Lifecycle / Retention** | How long does this live, and who deletes it: `_database`, `file-upload`, logs, backups, `analytics`, `audit-log`. | — |
| C12 | **Tenancy Isolation** | When present it cuts everything. | `multi-tenant` |

## 4. Axes: 26

The 30 items of §7, minus 6 surfaces and 4 concerns, leave **20**; 6 are added.

### 4.1 From the source list: 20, with its numbers

```
01  Architecture                 16  Data Integrity
03  Correctness                  17  Resilience
04  Scalability                  19  Capacity Planning
07  Reliability                  20  Operational Readiness
08  Testing                      21  Requirements / Business Fit
10  Maintainability              22  Modularity / Boundaries
12  Domain Modeling              23  Dependency Management
13  Concurrency                  25  Migration / Schema Evolution
14  Distributed Systems          26  Backup / Disaster Recovery
                                 29  Cost Efficiency
                                 30  Developer Experience
```

Absent numbers: `02 06 09 24` are concerns (C1 C2 C3 C6), `05 11 15 18 27 28` are surfaces (§2).

### 4.2 Added: 6

| # | Axis | Gate, in checkable vocabulary (§5) |
|---|---|---|
| 31 | **Accessibility** | `project_kind ∈ {browser, mobile}` |
| 32 | **Internationalization** | `project_kind ∈ {browser, mobile}` **or** signal `i18n` |
| 33 | **UX / Interaction** | `project_kind ∈ {browser, mobile}` |
| 34 | **Release / Change Management** | surface `_deployment` resolved |
| 35 | **Data Privacy / PII** | — (always) |
| 36 | **AI / LLM Surface** | signal `ai` |

35 is not C7: Compliance asks *which regime binds this call site*, Data Privacy asks *where PII enters, spreads, gets logged and gets exported*.

## 5. Conditional gating

A gate here may name only a registry key (a *signal*), a member of `{browser, server, mobile, cli, any}` (a *kind*, the closed set of
[`_project-kind.md`](packs/_project-kind.md) that [`detect-project-kind.sh`](../scripts/detect-project-kind.sh) prints), or a structural surface of §2.2. `frontend-*`, `backend-*`,
`data-*` and `mobile-*` are prose: no machine emits them, so their axis would never fire.

| Gated item | Gate |
|---|---|
| C12 Tenancy Isolation | signal `multi-tenant` |
| C8 Authorization | signal `auth` |
| 36 AI / LLM Surface | signal `ai` |
| 31 Accessibility | kind `browser` ∨ `mobile` |
| 33 UX / Interaction | kind `browser` ∨ `mobile` |
| 32 Internationalization | kind `browser` ∨ `mobile` ∨ signal `i18n` |
| 34 Release / Change Management | surface `_deployment` |

**`any` is not a wildcard pass.** It means that nothing was detected. A kind-gated axis then **runs, and is reported with its gate unresolved**: never skipped in silence, never passed in
silence.

## 6. What a cell is

```
cell  =  (concern | axis)  ×  surface
```

Findings are reported by cell and dispatched by surface: one agent per resolved surface with its concerns, and one for the axes that have no single surface (01 Architecture, 08 Testing,
10 Maintainability, 21 Requirements, 22 Modularity, 30 Developer Experience).

Every cell ends as **reviewed**, **N/A with a reason**, or **live but unreviewed**. None is silently absent.

## 7. The source list: 30 + 7

§3 and §4 are projections of it.

### 7.1 The 30

```
01  Architecture              11  API Design                21  Requirements / Business Fit
02  Security                  12  Domain Modeling           22  Modularity / Boundaries
03  Correctness               13  Concurrency               23  Dependency Management
04  Scalability               14  Distributed Systems       24  Configuration Management
05  Database                  15  Messaging / Events        25  Migration / Schema Evolution
06  Performance               16  Data Integrity            26  Backup / Disaster Recovery
07  Reliability               17  Resilience                27  External Dependencies
08  Testing                   18  Deployment / Infra        28  Caching / Invalidation
09  Observability             19  Capacity Planning         29  Cost Efficiency
10  Maintainability           20  Operational Readiness     30  Developer Experience
```

### 7.2 The 7 cross-cutting

```
Security   Performance   Observability   Error Handling   Logging   Configuration   Compliance
```

### 7.3 Every item has exactly one home

| Home | Count | Source numbers |
|---|---|---|
| **Surface** (§2) | 6 | `05` `11` `15` `18` `27` `28` |
| **Concern** (§3), also in the 30 | 4 | `02`→C1 `06`→C2 `09`→C3 `24`→C6 |
| **Concern** (§3), not in the 30 | 3 | Error Handling→C4, Logging→C5, Compliance→C7 |
| **Axis** (§4) | 20 | the remaining 20 numbers |

`30 = 6 + 4 + 20` and `7 = 4 + 3`. A plan that subtracts all seven concerns from the 30 is wrong: three were never in it.
