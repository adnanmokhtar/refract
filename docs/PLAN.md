# The plan — one plan

**Status: every row that can be closed by writing is closed and pushed. What remains needs a RUN.** Written 2026-09-19,
merged from two separate plans that were about the same thing: Track A (is every artifact
honest?) and Track B (can the system design, not just execute?). Keeping them
apart was the mistake they both warn about — two documents covering one domain, each assuming the
other owned the overlap.

> **A record, not a manual.** It says what was found and built on 2026-09-19, in the words of that day. The commands
> were rewritten shorter since: phase and step numbers such as "Phase 1.5", "Phase 2b" or "HALT #6", and every count, are
> those of the files as they stood then. What a command does today is on its own page.

## What this is for

The goal is an **AI Product Design & Engineering Team** inside the repository: something that takes
a requirement and carries it through understanding → UX → design direction → design system →
implementation → render → visual inspection → UX / a11y / responsive review → regression → final
review, on any product type, holding one design language throughout.

The honest position on 2026-09-19: **most of the machinery for that exists.** What was missing was
not capability but *reachability and honesty* — the parts that judge quality were unreachable in
the common path, and the parts that reported success could do so having done nothing.

## Two tracks, one document

| Track | Question | Owner |
|---|---|---|
| **A — Honesty** | Does each artifact do what it claims, and can it report success without doing the work? | § Five questions |
| **B — Design intelligence** | Can the system design and judge, not just execute and enforce? | § The brief, § The gaps |

They are one plan because they keep producing the same finding from opposite directions: **five
times this week, machinery was present, correct, and never reached.** Track A finds it by asking
what a run can fake; Track B by asking what a capability would need. The same defect answers both.

## Done so far (2026-09-19)

| | |
|---|---|
| `/ui-audit` | new command — the design team in one run |
| Quality bar, both sides | `/audit` Phase 1.5 · `/ui-audit` Phase 1.5 — below bar is work even with zero findings |
| Proof of work | `/ui-audit` HALT #6 · both ledgers print `scored N / M` and block on N < M |
| Unit of analysis | view (route + tab + modal) on the visual side · variant (role, plan, flag, tenant-scope, failure path) on the code side |
| The missing chair | `ui-designer` agent + `design-score` skill |
| Scope tier in `/ui-audit` | a fix lands at its true home — token, wrapper or leaf — once |
| Dependency graph reached | blast radius and tier resolution read `.claude/_graph.json` instead of estimating |
| `PRODUCT_CONTEXT` | density, chrome and action norms per product type; the density lens is `NOT RUN` without it rather than graded against an implicit norm |
| Fingerprints | floating surface ("سايح") · control-size agreement, partitioned by control class |

---

# Track A — Honesty

## Why a review at all

The repo has 49 gates and they are all green. None of them can fail on the defects that actually
shipped:

| Shipped defect | Every gate said |
|---|---|
| `/ui-audit` reported every page clean having rendered nothing | green |
| The quality rubric existed in `/redesign` and `/ui-audit` routed around it | green |
| The signal scanner never opened a monorepo's workspace manifests | green |
| An anchor cited a file deleted weeks earlier; the audit flagged it forever and the repairer skipped it | green |
| `unify-component` closed the easy half of unification and nothing owned the hard half | green |

The gates check **structure** — does the file exist, does the link resolve, is the count right, is
the budget kept. Not one of them asks **does this artifact do what it claims**. That is the gap
this review is for, and it is why the review is mostly reading and running, not scripting.

## The five questions

Ask every one of them of every artifact. They are ordered by how often they found something.

### 1. Can it report success without doing the work?

The `/ui-audit` defect, and the most valuable question in the list. An artifact passes only if
something **mechanical** — not a sentence of prose — prevents a verdict with no evidence behind
it. `/audit` passes this: its cell ledger forces every `surface × concern` cell into *reviewed* /
*N/A with a reason* / *live-unreviewed*, and makes it print the arithmetic. `/ui-audit` failed it
until HALT #6 was added.

**Check**: what artifact must exist before this thing may say "done"? If the answer is "it says it
won't lie", that is a fail.

### 2. Is it a bar, or only a defect list?

A fingerprint that does not match means *no defect of that shape was found* — never *this is good*.
An artifact built only on fingerprints reports `clean` on work that is correct and mediocre, which
is how it fails while appearing to work.

**CLOSED for the two audit commands, 2026-09-19.** `/ui-audit` Phase 1.5 scores every rendered
surface; `/audit` Phase 1.5 scores every resolved surface against its own axes (Architecture 01,
Maintainability 10, Modularity 22, Domain Modeling 12, Testing 08, Developer Experience 30), and a
below-bar surface becomes a first-class P3 row with no finding behind it. Both reject a scorecard
derivable from metrics alone. Both make the score part of the ledger arithmetic, so `scanned,
nothing found` can no longer stand in for `looked at properly`.

**Still open everywhere else.** The question applies to `/optimize`, `/polish`, `/align`,
`/security-audit`, `/db-audit`, `/perf-audit` and every pack audit skill, none of which have been
asked it.

### 3. Does it route around machinery that already exists?

`/ui-audit` reached `/redesign`'s refine loop only for `compose` surfaces and sent everything else
to verbs with no bar — so the quality machinery was present, correct, and unreachable in the common
case. This is the hardest class to see by reading one file, because each file is individually
right.

**Check**: list what this artifact *composes*, then list the conditions under which each dispatch
actually fires. A dispatch behind a rare condition is a dispatch that does not exist.

### 4. Does the seam with its sibling leak?

Two artifacts covering one domain will each assume the other owns the overlap. `/audit` ÷
`/ui-audit` is written down now (split by **evidence**, not by topic). The other pairs are not:

- `/optimize` ÷ `/audit` — both touch performance and architecture
- `/align` ÷ `/unify-surfaces` ÷ `/polish` — enforce vs consolidate vs introduce
- `/refactor` ÷ `/optimize` — one file vs whole project
- `/enhance-ui` ÷ `/redesign` ÷ `/art-direct` — the language-or-composition test decides two of
  these; the third boundary is not tested anywhere
- `design-system-guardian` ÷ `ux-reviewer` ÷ `ui-designer` — token violation vs usability floor vs
  craft; newly three-way as of 2026-09-19 and never exercised together

**Check**: name a finding that fits both. Who takes it, and what happens to a finding neither can
verify? If the answer is not "it is named in a ledger", it is dropped.

### 5. Is the role real, or is it a file?

The `ui-designer` gap was a **missing chair**, not a missing file: five agents that could each pass
a screen which is correct, conformant, usable and mediocre. Map the agents of each pack onto the
real team that does that work and look for the empty seat.

**Check per pack**: write the roster as roles, not filenames. Backend, database, security, devops
and testing have never been mapped this way.

## Scope, in the order worth doing

| # | Scope | Why here |
|---|---|---|
| 1 | ~~`/audit` — question 2~~ | **Done 2026-09-19.** Both audit commands now carry a bar |
| 2 | The 12 ui-ux artifacts as one system | Just changed substantially; the three-way agent seam is untested |
| 3 | The 16 global commands | Every project pays for them; `/optimize` ÷ `/audit` is the widest open seam |
| 4 | The other 22 packs' agent rosters — question 5 | Cheapest question, and the one that found the last real gap |
| 5 | The 118 skills — question 1 | A skill with no halt is the easiest thing to ship and the hardest to notice |

## How to run it, and how NOT to

**Run the artifact against a real repo before reading it.** Every defect above was invisible to
reading and obvious within minutes of running. Fixtures exercise shape; they do not exercise a
6,357-file monorepo with a Tailwind 3→4 migration in its history.

**Do not start by writing a gate.** Four of the five questions are judgements. A gate that could
answer them would have to understand intent, and a gate that *looks* like it answers them is worse
than none — it turns an open question into a green tick. Write a gate only where the review finds a
**mechanical** invariant, the way HALT #6 came out of the `/ui-audit` finding.

**Record what was NOT reviewed.** The review's own cell ledger. An artifact nobody opened must be
distinguishable from one that was opened and found clean — which is the same discipline `/audit`
Phase 2b already enforces on its findings, applied one level up.

## Closed 2026-09-19 (second pass)

**Track A question 1 — proof of work — applied to the seven remaining scanning commands.**
`/optimize` · `/polish` · `/align` · `/unify-surfaces` · `/security-audit` · `/db-audit` ·
`/perf-audit` all carried zero coverage ledger: each could print `no findings` on a population it
never resolved, and no reader could tell that from a clean result. One snippet
(`templates/snippets/coverage-ledger.md`, shipped in the repo-baseline so the deployed link
resolves), referenced by all seven.

**Track A question 2 — the bar — applied where judgement is actually made.** `/optimize` and
`/polish` score their units and work a below-bar unit with zero findings against it. **Deliberately
NOT `/align` or `/unify-surfaces`**: one enforces a documented rule and the other performs a named
transformation. Neither makes an aesthetic judgement, and giving them a bar would invite one — the
ledger is what they owe their reader, not taste.

**Known-open #5 — conditional probes.** The probe check now skips markdown **table rows**. The rule
is structural rather than a keyword list: a fenced or indented block is something to RUN, a table
row is something to LOOK UP, and only the first can be a false negative when its directory is
missing. Measured cause: 5 of 7 reported probes were per-framework table rows in `ssr-audit`
(`plugins/` Nuxt, `app/routes/` Remix, `src/app/` Angular) — each correct, each impossible on a
Vite SPA. A check wrong five times out of seven stops being read.

**Known-open #3 — the self-policed anti-cheat.** `design-score` told itself to reject a
metrics-only scorecard, which is the check a run under pressure drops with nothing watching. Phase 9
now verifies externally: the named render exists · at least one lens cites something only the image
shows · every `NOT RUN` carries a reason · the scored count equals the view count. A scorecard
failing twice marks its view `Live, unreviewed` rather than publishing a verdict the run cannot
stand behind.

**Not closable by writing.** Known-open #1, #2 and #4 all reduce to the same sentence: the machinery
has never completed a real run. No amount of specification closes them.

## Track A swept, 2026-09-19 (third pass) — the plan's writing is DONE

**Row 5 — the 118 skills, question 1.** All 118 declare boundaries. Ten skills *write* and had no
postcondition check; spot-checking the riskiest (`dlq-replay`, which replays a dead-letter queue)
showed the shape precisely — strong preconditions (*refuse unless the fix is deployed, halt unless
idempotency is verified*), a `## Failure modes` list naming exactly what would go wrong, and nothing
that looks afterwards to see whether it did. **The knowledge was present and nothing checked it**,
for the sixth time this week. `templates/snippets/postcondition-check.md`, wired into nine of them:
every documented failure mode the write could cause becomes an observed check, reported on pass as
well as fail, `NOT RUN` with a reason where no signal exists.

**Row 4 — the other 22 packs' agent rosters, question 5.** Swept, and the honest result is a
negative: **the ui-ux missing chair was unique.** `align`'s four agents are all auditors and that is
correct — it enforces rules the project already documents and is not meant to design; the absence is
the design. `documentation` has two writers plus five skills that verify accuracy, coverage and that
the quickstart actually runs. `algorithms` is a deliberately minimal pack. **No agents invented to
fill a table.**

**Row 2 — ui-ux as one system.** The three-way craft seam was one-way: `ui-designer` named
`design-system-guardian` and `ux-reviewer` six times and neither named it back. Closed in both
directions — the guardian now routes *"conformant and still wrong"* on rather than softening it into
a weak violation, and `ux-reviewer` states that the floor is never traded for the ceiling and hands
*"works and is unpleasant"* over rather than filing it as a usability failure it cannot defend.

**Row 3 — the 16 global commands.** Surveyed. Two more genuinely scan a population and report
findings — `/roadmap` and `/setup-project-health` — and now carry the ledger. The rest act on **one**
unit (`/refactor`, `/task`, `/delegate`, `/upgrade-dep`), route (`/do`), produce output only
(`/refine-prompt`), create from nothing (`/scaffold-project`), or already carry stronger machinery
(`/audit`'s cell ledger, `/setup-project`'s audit script). A ledger on those would be ceremony.

## Current known-open list

**One item.** Two of the three closed on 2026-09-19 by the first authenticated run.

### Closed by running

- ~~**Neither Phase 1.5 has ever run**~~ → run against four authenticated views of a real admin app
  (dashboard · users · POS · a POS **tab panel**): logged in through the app's own dev-seed path,
  navigated, activated a tab, rendered, measured, judged. The loop works end to end.
- ~~**`/ui-audit` has never completed a full run**~~ → its core is exercised. Not the whole command
  — V2's rebuild and the refine loop still have not fired — but the part that failed on the observed
  run (render → look → score → refuse-without-evidence) now has.

### Closed 2026-09-19 — `unify-component`'s boundary, with evidence

The last open row needed a repo that actually holds two competing implementations of one surface
type, each with real consumers. A second app provided it — **Vue 3 + PrimeVue**, a different stack
from the one everything else was measured on.

Resolved from its dependency graph (586 nodes, 1,850 edges), inbound counts per component:

| Surface type | Implementations | With ≥2 consumers |
|---|---|---|
| **Modal** | 5 | **2** — `VideoSelectionModal` (40), `PushToGoogleSheetModal` (2) |
| **Dialog** | 10 | **2** — `ConfirmDeleteDialog` (28), `EditOrderDialog` (6) |
| Table | 14 | 1 |

**And the sharper finding is that `Dialog` and `Modal` are one surface type under two names** — 15
implementations between them, the two largest at 40 and 28 consumers and not the same component.
That is precisely what `unify-component` cannot close: nothing is raw, so its fingerprint never
matches, and two real shared implementations have to be reconciled with one winning.

The V0 dispatch condition fires here. **Counting mattered**: three `grep` spellings of "who uses
this" gave 52, 0 and 1 for the same component on the same repo. Only the graph agreed with itself,
which is why the tier resolution reads it.

The table row is the counter-example worth keeping: 14 implementations, one with 4 consumers and
four with **zero**. Not competing implementations — scattered components and dead code, which is
`/optimize --focus=dead-code`, not `/unify-surfaces`. A condition that fired on that count would
be wrong.

### The seventh defect, and where it was found

The first authenticated run found a defect **in this document's own specification**, which is the
strongest argument in it for running over reading.

The control-size fingerprint says *"group by row from the RENDER, not from the markup tree."* The
first implementation of it grouped by **vertical band only** — and returned **eight findings across
four views, every one false**: a sidebar item paired with a panel button on the far side of a
1440px screen because they sat at the same height. Adding the missing condition — **horizontal
adjacency**, not merely a shared vertical position — took the same four views to **zero findings**,
which was the truth. Those screens are consistent.

The instruction was written. The implementation violated it. Nothing but a run could have caught
that, and the spec now states both halves of the test rather than one.

**Nine defects on 2026-09-19. Every one invisible to reading.** Six by running the tooling; three
by running the specification.

### The other two spec defects, same shape

The sweep was then pointed at 65 routes. Two more conditions turned out to be missing, both from
sentences that read as complete:

- *"group by row from the RENDER"* had gained horizontal adjacency and still paired a **sidebar
  item with a content tab** — they abut, so they pass a gap test. The missing condition was
  **region**: resolve each control's nearest landmark ancestor and compare only within one. Three
  conditions, not one.
- *"the fill immediately outside its edge"* was implemented as the **page** background. It reported
  **28 floating surfaces across 7 screens**, 9 on one page — every one an inner layout `div` inside
  a white card, correctly placed, compared against the wrong thing. The fill outside a container's
  edge is its **nearest painted ancestor**, and a container whose fill equals its ancestor's is a
  layout box, not a surface.

**The pattern across all three spec defects is identical**: a sentence that is true, sufficient to a
reader, and under-specified to an implementer. None was findable by re-reading; each took one run.

### What the run also proved

`routes 65 = scanned 7 + blocked 58` — the session expired mid-sweep and **the run said so**. It
did not report 65 scanned and clean. That arithmetic is the whole point of the coverage ledger and
HALT #1, observed working on the exact failure the visual sweep originally shipped.

### The full sweep, completed

`routes 65 = scanned 65 + blocked 0` · **165 tab panels** counted as views still owed · **7**
control-size findings · floating surfaces resolved to zero real.

**Zero real control-size defects — the seven were retracted.**

The sweep first reported seven. Resolving each to its DOM path rather than its label showed all
seven to be detector faults:

| Reported as | Actually |
|---|---|
| Save 36 vs Discard 32 | two buttons inside **table rows** — a `<tr>` is not a control row |
| two header pairs | the **logo** rendered as a button (24) beside an icon button (32) |
| SKU field 24 vs URL field 36 | the **inner field of a tag-input**; its own wrapper is 36 and correct |

Three more exclusions went into the spec — composite controls measured at the wrapper, brand marks
excluded, table rows excluded. **The app's control sizing is clean.**

**Worth stating plainly, because the tempting conclusion is the other one.** A detector reporting
seven findings looks like it is working; one reporting zero looks broken. Here zero was correct —
and those seven had already survived a tightening round that removed twenty-eight before them.

### Two more implementation defects, and one wrong accusation

- **The page is not a container.** Without a viewport exclusion the floating detector fired **once
  on every one of 65 routes, at an identical ratio** — the page ground, which legitimately sits just
  under white. A detector that fires identically everywhere is measuring the chrome.
- **A sweep must navigate the way the product is used.** `goto` per route in an SPA with an
  in-memory session is 65 fresh boots and 65 re-auths; an ordinary 10/min refresh throttle turns the
  sweep into a login wall from about route ten. `goto`: `scanned 9 + blocked 56`. In-app history
  navigation: `scanned 65 + blocked 0`. Same session, same detectors.
- **And the first result was reported as an auth defect in the application.** It was not. That app
  keeps its token on a 429 and explains why in a comment at the exact line. The sweep manufactured
  its own failure by navigating in a way no user navigates, then blamed the app — wrong and
  confident, the worst pair. The rule now stands in the spec: **when a run reports most routes
  blocked, check the harness before the application.** The ledger arithmetic is what makes that
  question askable at all.

### The visual pass found what measurement could not

Scoring by **looking** — the step that had never run at scale — was pointed at four surface types.
Its first finding is the one that justifies the skill:

**An empty analytics screen rendered two raw i18n keys as user-facing text.** Arabic has a `_zero`
plural that is not a synonym for `_other`; three keys defined every form except that one, and
i18next fell through to the key itself. **Every existing check passed** — the keys are present so
the i18n audit is clean, nothing is hardcoded so the lint is clean, and contrast, tokens and axe do
not read what a string *says*. It needed someone to open the page while it was empty. Fixed and
verified by re-render.

`design-score` now reads the TEXT before the layout, and grades the empty state deliberately: a
screen that is correct with data and broken without it is broken for every new account.

**And the sweep had been measuring the wrong screen.** The demo account opens a dismissable
onboarding dialog that persists across in-app navigation — so all 65 routes were measured with a
modal over them, which is where the identical `1.093` floating ratio on every route came from. A
sweep must **resolve the app to a steady state** — dismiss what a returning user would have
dismissed — before the first measurement, and a dialog present on every route is a view to grade
once, not a lens to grade everything through.

### The 165 tab panels, and a second retraction

All 165 tabs across 29 routes were opened and read. **Zero raw keys, zero size defects.** The
strongest-looking finding — `/settings` showing 10 of 20 tabs — was retracted: the other ten are in
an overflow menu whose trigger reads **`10`**. The sweep had searched for `···`, not found it, and
concluded from its own absence.

The code held the entire history. The owner rejected wrapping (*«حاول ميكنش في كذا line»*), then
rejected scrolling (*«انا مقصدش يكون في scroll»*), and the overflow menu is the third answer, built
deliberately, with the measurement in the file: 2,560px of labels against the ~1,150px a 1440
viewport leaves.

`ui-designer` gains the rule this cost: **before calling anything a defect, look for the decision.**
A project that argues with itself in its own source has usually argued about the thing you are
looking at. Two new halts — a finding that contradicts a recorded decision without quoting it, and
a finding derived from something you could not find.

### What the whole sweep actually produced

**One product defect**, across 65 routes and 165 tab panels: raw i18n keys on an empty screen,
from Arabic's missing `_zero` plural. Fixed and verified.

Everything else was mine. Eight specification defects, one accusation retracted, seven findings
withdrawn, and one more retraction here. **The app kept answering in comments** — «سايحة», «عدم
تماثل», «ميكنش في كذا line» — questions it had already asked and closed before the sweep arrived.

**Seventeen defects on 2026-09-19** — seven in the tooling, ten in the specification — and one real
product defect found and fixed, by looking.

---

# Track B — Design intelligence

## The brief, mapped against what ships today

| # | Brief | State | Where it lives |
|---|---|---|---|
| 1 | Code is rule-governed, design is not | **DONE** | Two commands, split by *evidence*: `/audit` (proof is a test/profile) ÷ `/ui-audit` (proof is a re-render). Seam written in `ui-audit.md § The boundary with /audit` |
| 2 | Design needs taste, not just rules | **PARTIAL** | Rubric + `ui-designer` judge craft. **No approved-reference anchor** — see Gap A |
| 3 | Per-project Design Direction | **PARTIAL** | `creative-director` *produces* a direction and `direction-vocabulary.md` enumerates the axes. **Nothing persists it** — see Gap B |
| 4 | Visual feedback loop | **DONE** | `visual-check` renders · `design-score` grades · `/redesign` refine loop (≤3 rounds, must beat its diagnosis) · `/ui-audit` Phase 8 re-renders every touched route |
| 5 | Screenshot analysis in the workflow | **DONE** | `design-score` halts without a render; `/ui-audit` HALT #6 blocks any verdict with no render + scorecard behind it |
| 6 | Visual reference library | **MISSING** | — see Gap A |
| 7 | Design system beyond components | **DONE** | Foundations + components + patterns live in `_extracted-idioms.md` §§ Tokens / Elevation / Wrappers / Surfaces / Breakpoints / Voice; `normalize-surface` carries a table-stakes catalog per composite surface |
| 8 | Context awareness (dense ERP ≠ dense storefront) | **MISSING** | `PROJECT_KIND` splits frontend/backend/mobile; nothing encodes *product context* norms — see Gap C |
| 9 | Multi-role team | **DONE** | UX architect → `ux-reviewer` · UI designer → `ui-designer` · design system → `design-system-architect` + `design-system-guardian` · visual QA → `design-score` + `visual-check` · a11y → `a11y-quick-check` + `ux-reviewer` · consistency → `/ui-sweep` Detector 4 · responsive → Detector 6 · regression → `/ui-audit` Phase 8 |
| 10 | Redesign must be system-wide, not local | **PARTIAL** | Scope-tier analysis (token / wrapper / leaf) exists — **in `/enhance-ui` and `/art-direct` only. `/ui-audit` never calls it** — see Gap D |
| 11 | Quality gates | **DONE** | Visual + UX + responsive + a11y + engineering + regression, all gated: rubric lenses, per-component `below-bar`, axe, Phase 8 drift in both directions |
| 12 | Engineering track kept separate | **DONE** | `/audit` — and it now carries a quality bar and per-variant resolution of its own |

---

## The three real gaps, and why each one matters

### Gap A — There is no approved-reference library

**The brief's point 6, and the one that limits point 2.**

Every judgement the system makes today is against a **rubric** — an abstract description of what
good looks like. A rubric tells you a page lacks hierarchy. It cannot tell you *what this product's
good looks like*, because it has never seen it.

This is the difference between a reviewer who knows the house style and one who has only read the
style guide. The second one is what ships now.

**What it needs to be** — and the shape matters more than the volume:

```
ai/design/reference/
  approved/<surface-type>/<name>.png   + .md   what makes it right, cited to elements
  rejected/<name>.png                  + .md   what made it wrong, and what replaced it
  pairs/<name>.before.png / .after.png + .md   the delta, named — the highest-value form
  decisions/<NNNN>-<slug>.md                   a design call and the reasoning that survived it
```

**The pairs are the valuable part.** An approved screenshot says *this is fine*; a before/after pair
says *this specific change is what fine looks like*, which is the only form a grader can reason
from. Every pair produced by a `/ui-audit` V2 rebuild is free — the run already renders both sides
and already has the diagnosis that connects them. **Capturing them is a handful of lines in Phase 8;
the library then builds itself from real work rather than needing to be authored.**

Consumers, once it exists: `design-score` gains a lens — *does this resemble the approved direction?*
— that is answerable rather than aspirational; `ui-designer` cites a pair instead of a principle;
`/redesign`'s refine loop gets a target rather than a ceiling.

### Gap B — The Design Direction is produced and then thrown away

`creative-director` decides the visual language, scores three candidates on a nine-lens rubric and
writes an Art-Direction Brief. `/art-direct` then hands the winner to `design-system-architect`,
which codifies the **tokens**.

Tokens are the *measurable residue* of a direction. They are not the direction. Nothing persists:

- the register — enterprise or consumer, formal or friendly
- the density intent — dense or spacious, and *what counts as too much here*
- the shape language — sharp or rounded, and at what radius, and why
- elevation intent — flat, or layered, and how far
- what this product deliberately does **not** do

So the next run reads tokens and re-derives intent from them, which is reading the fingerprints and
guessing the hand. Two runs a month apart can codify the same tokens into two different feelings and
neither is wrong by any check that exists.

**What it needs**: `ai/design/direction.md` — authored once by `creative-director`, read by every
command that grades or builds, and **cited by `design-score` when a lens verdict turns on intent
rather than on a measurement**. It is the artifact that makes "modern" mean something in this repo.

### Gap C — No product-context norms

The brief's point 8, and correct: a dense table is right in an ERP and wrong in a storefront. Today
`PROJECT_KIND` distinguishes `frontend-*` from `backend-*` from `mobile-*` — a *stack* axis. Nothing
distinguishes **admin panel ÷ storefront ÷ landing page ÷ dashboard ÷ customer portal**, which is
the axis that decides what density, how much chrome, how much whitespace, how much copy.

Without it every density judgement is made against one implicit norm, and one of those two products
is always being graded by the other's standard.

**Smallest useful form**: a `PRODUCT_CONTEXT` resolved once into `_extracted-idioms.md`, with a
per-context norm table (information density, chrome budget, copy length, action count per screen)
that `design-score` reads before grading density and `ui-designer` reads before proposing. This is
the cheapest of the three gaps and unblocks the most false findings.

### Gap D — `/ui-audit` routes around the impact analysis that already exists — **DONE 2026-09-19**

The brief's point 10. `/enhance-ui` opens with scope-tier detection: is this fix a **token**, a
**shared wrapper variant**, or a **single leaf**? That is exactly the *"is the table footer this page
or the shared Table component?"* question, and it was implemented, correct, and unreachable from
`/ui-audit` — whose V2 dispatched `/redesign` per surface with no tier question asked.

The same defect class as three others this week: machinery present, correct, and never reached in
the common path. **Fixed**: V2 now resolves the tier before building, and a proposal whose true home
is a token or a shared wrapper is applied there once, not re-applied per page.

---

## Build order

Sequenced by *what unblocks what*, not by size.

| # | Build | Why here | Cost |
|---|---|---|---|
| 1 | **Gap C — `PRODUCT_CONTEXT` + norm table** | Cheapest, and every density finding is wrong without it. Blocks nothing else, unblocks accuracy everywhere | small |
| 2 | **Gap B — `ai/design/direction.md`** | Must exist before the reference library means anything: a pair is only readable against a stated intent | small |
| 3 | **Gap A.1 — capture pairs in Phase 8** | Nearly free — the run already renders both sides and holds the diagnosis. Start the library accumulating before anything consumes it | small |
| 4 | **Gap A.2 — consume the library** | `design-score` gains the resemblance lens; `ui-designer` cites pairs. Only worth doing once ~10 pairs exist | medium |
| 5 | **Engineering track** | `/audit` already has the bar and per-variant resolution; the rest is the pack-wide review in Track A | see Track A |

**Do 1–3 before 4.** The library's value is entirely in what it accumulates; consuming an empty one
adds a lens that always answers "no reference available" and teaches the run to ignore it.

---

## The brief expanded to nineteen points (2026-09-19, second pass)

Re-checked against what ships. Roughly twelve of the nineteen exist or are partial; **four are
genuinely new capabilities**, and one more turned out to be the fifth instance this week of
machinery that is built, correct, and never reached.

### Already covered by the twelve-point map above

Design Intelligence breadth (1) · designing before coding (2) · taste as principles + references +
feedback (3) · design system architect (4) · design-to-code with visual fidelity (6) · anti-drift
(7, = `/ui-sweep` Detector 4 + `design-system-guardian` + the V0 `/unify-surfaces` dispatch) ·
visual feedback loop (8) · self-improvement with root-cause routing (12, = the scope tier, now
wired into V2) · engineering track (15) · product builder (17, = `/scaffold-project` chaining) ·
product types (18, = the `PRODUCT_CONTEXT` gap already named as Gap C) · definition of done (19,
= the quality gates).

### Gap E — Repository-wide intelligence is built and unreached (point 16)

`scripts/build-graph.py` produces a real dependency graph — **4,640 nodes and 17,006 edges** on the
reference app, from 6,357 source files. It answers exactly what point 16 asks: where does this
component live, where is it used, is there a duplicate, what pages are affected.

**No ui-ux artifact reads it.** Not `/ui-audit`, not `/enhance-ui`, not the scope-tier resolution
that most needs it — the tier question *"is this a token, a wrapper, or a leaf?"* is answered today
by reading `§ Wrappers` and counting consumers by hand, while a graph that already knows the answer
sits in `.claude/_graph.json`.

This is the fifth occurrence of one pattern this week (the refine loop, `/unify-surfaces`, the
anchor repairer, the scope tier, now the graph). It is cheap to close and it makes Gap D's tier
resolution exact instead of estimated.

### Gap F — Component Laboratory (point 10)

Storybook is *mentioned* in three pack files as a stack signal; there is no workflow that uses it.
Nothing renders a component in isolation across its states — default / hover / disabled / loading /
long text / RTL / empty / one row / a hundred rows / error / mobile.

**Why it matters more than it sounds**: every grading surface today is a *page*, so a component is
only ever seen in the one state that page happened to put it in. A table that is fine with eight
rows and collapses at two hundred, a button whose label wraps in Arabic, a modal that scrolls its
own header away on a phone — none of these are reachable from a route render, and all of them are
what "it looks unfinished" turns out to mean.

### Gap G — Review levels above the page (point 11)

The scored unit is now the **view** (route + tab/modal). Flow-level exists as `/ui-sweep`'s phasing.
**Nothing reviews the application or the product as a whole**: good components can make a bad page,
and good pages can make a bad flow — and good flows can still make a product that feels like three
products, which is exactly the multi-portal complaint that started this.

Levels 1–4 exist (component via Gap F, group, page, flow). Levels 5–6 do not.

### Gap H — Design Memory, including what was REJECTED (point 13)

Gap B covers persisting the chosen direction. Point 13 adds the half that matters more: **the
rejected ones, and why.** The engineering side already has this — `templates/decision-engine.md`
carries a failure catalogue and a tie-break rule: a proposed approach matching a known failure must
surface it and require an explicit override. **Design has no equivalent.** So a direction rejected in
March is re-proposed in September with the same confidence, and nothing in the repo can say it was
already tried.

### Gap I — Design Governance (point 14)

`/audit` reasons about blast radius for code. A token change has no equivalent: changing a button
radius affects N components across M pages, may have sanctioned exceptions, and may or may not agree
with the stated direction. Today that change is made and the visual baseline reports the diff
afterwards. Governance is asking **before**.

---

## Track B is CLOSED for the UI side (2026-09-19)

Every design-intelligence gap is now built. What remains in Track B is the code side and the
pack-wide review, both in Track A.

| Gap | Built as |
|---|---|
| A — reference library | Phase 8 captures a before/after **pair** per V2 rebuild (and a `rejected/` pair when a rebuild failed to beat its diagnosis); `design-score` gains a resemblance lens that is `NOT RUN` on an empty library rather than graded as "resembles nothing" |
| B + H — direction, incl. rejections | `ai/design/direction.md` — register, density intent, shape, elevation, motion, what the product deliberately does NOT do, and `## Rejected` with what was wrong with each. Absent → intent-dependent lenses are `NOT RUN` and the report opens by saying so; the run never supplies its own taste |
| C — product context | `PRODUCT_CONTEXT`, six contexts with norms **and their inversion** ("a finding when…"), resolved per route-group |
| D — scope tier | resolved in V2 before building; a token/wrapper fix applies once |
| E — the graph | blast radius and tier read `.claude/_graph.json` |
| F — component laboratory | **views come from two sources.** A workbench's stories, or the wrapper × state matrix where there is none. The bolded states — 100 rows, a wrapping Arabic label, a scrolling modal header, visible validation — are what page renders never reach. Runs **before** route views: one component fix beats nine page findings that resolve to it |
| G — levels above the page | Phase 8.5: flow level grades **transitions** not screens; application level asks whether this reads as one product, which is where "every portal's dashboard is different" becomes a finding. `NOT RUN` on a one-view sample |
| I — governance | a `token`/`wrapper-variant` verdict states reach, exceptions, and **agreement with the stated direction** before applying. A token change contradicting the direction is a direction change wearing a fix's clothes and belongs to `/art-direct` |

**The remaining risk is unchanged and is the whole risk**: none of it has completed a real run.

## Revised build order

Ordered by `unblocks × cheapness`, not by importance.

| # | Build | Why here |
|---|---|---|
| 1 | **Gap E — read the graph** | Built already; makes Gap D's tier resolution exact rather than estimated. Cheapest real win on the list |
| 2 | **Gap C — `PRODUCT_CONTEXT`** | Every density judgement is currently graded against one implicit norm |
| 3 | **Gap B + H — `ai/design/direction.md` incl. rejections** | One artifact serves both; the rejection half reuses the engineering failure-catalogue pattern rather than inventing one |
| 4 | **Gap A.1 — capture before/after pairs in Phase 8** | Nearly free; the library accumulates from real work |
| 5 | **Gap F — Component Laboratory** | The largest genuinely-new capability, and the one that finds what page renders cannot |
| 6 | **Gap A.2 — consume the library** · **Gap I — governance** | Both need ≥10 pairs / a stated direction to mean anything |
| 7 | **Gap G — app and product level review** | Last, because it is a roll-up of everything above and is meaningless until the levels below it are real |

---

## The honest caveat, carried from Track A

Everything above is written against machinery that **has never completed a real run.** `/ui-audit`'s
one observed execution rendered nothing and reported every page clean. Phase 1.4, Phase 1.5, HALT #6,
the `/unify-surfaces` dispatch and the scope-tier resolution are all unexercised.

**The first real run on a real app is worth more than the next three items on this list.** Every
defect found this week was invisible to reading and obvious within minutes of running — and the
scoring step in particular is exactly the kind of instruction a model satisfies cheaply if nothing
stops it.

Build 1–3 if they are cheap. Run the thing first.
