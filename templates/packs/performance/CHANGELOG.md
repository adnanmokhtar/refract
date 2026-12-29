# performance pack — changelog

Release history for `templates/packs/performance/`, newest first.

Hard rule **A27** requires every pack source to ship `_version.json` + `CHANGELOG.md`.
`_version.json` holds the machine-readable stamp (`version`, `released`, `min_setup_command`,
`deprecated`) plus a one-line `summary` of the current release; this file holds the prose record. It
was previously the `changelog` object inside `_version.json` — history buried in JSON string
literals, neither diffable nor greppable. Every entry below is reproduced verbatim; nothing was
condensed.

## 3.1.1 — 2026-12-30

The scripts run on Windows (Git Bash) as on macOS and Linux. They find a `python3` that runs, read and write UTF-8, and end their lines with LF.

## 3.1.0 — 2026-12-29

Every page holds what a strong model does not know: the goal, the limits and the facts, shorter than before. 20,065 words before, 18,709 now.

- Rewritten: `STACK`, `_essentials`, `_topics`, `agents/caching-architect`, `agents/performance-optimizer`, `ai-patterns/inp-responsiveness`, `ai-patterns/lazy-loading`, `commands/bundle-perf`, `commands/perf-audit`, `commands/perf-fix`, `commands/profile-perf`, `lenses/performance`, `rules/performance-principles`, `skills/caching-scan`, `skills/caching-scan/references/stacks`, `skills/load-test`, `skills/memory-growth-scan`, `skills/memory-growth-scan/references/live-hunt`, `skills/memory-growth-scan/references/stacks`, `skills/profile-endpoint`, `skills/profile-endpoint/references/runtimes`, `skills/request-path-scan`, `skills/request-path-scan/references/deep-checks`, `skills/request-path-scan/references/dotnet`, `skills/request-path-scan/references/go`, `skills/request-path-scan/references/node`, `skills/request-path-scan/references/python`, `skills/web-vitals-field`.

## 3.0.0 — 2026-12-28

- Removed: `skills/memory-leak-hunt`. The three snapshots, the tool per runtime and the soak are `memory-growth-scan`'s `references/live-hunt.md`.
- Changed: `/bundle-perf` N1 and `request-path-scan` name the merged pages of the frontend and backend packs.

Installs that hold the removed name: `/setup-project --refresh` moves an unedited copy to `.claude/backups/retired-skills/` and leaves a redirect for one release;
an edited copy is kept and reported.

## 2.7.1 — 2026-12-24

Every page read whole against the scripts, the other pages and a real project; wrong commands, dead links and examples that could not work are fixed.

- Changed: `STACK`, the topic list, `skills/memory-leak-hunt`, `skills/profile-endpoint/references/runtimes`, `skills/web-vitals-field`.

## 2.7.0 — 2026-12-23

The pack does the same checks and reads far less.

- **`/perf-audit`** reads freely first, then puts every class as a short question, grouped by kind of file. Up to about 60 source files, one reader does it all; above that, scripts run first and at most four readers share the files. A detector opens only when a class needs its proof.
- **Search patterns are scripts**: `request-path-scan`, `memory-growth-scan`, `caching-scan` and `inp-scan` (in `web-vitals-field`). Each pattern is unchanged. A group that could not run is printed as `NOT-RUN`, never as clean.
- **Fixes and stack tables** moved to `references/`, one file per stack for `request-path-scan`.
- **Two search groups printed hits with no file name** when only one file matched (caching 3a, request path 4b). They now name it.
- **`_examples/` is gone.** Each file repeated its source; `_topics.md` falls back to the source.
- Section numbers, headings, contract fields, finding ids and proof variants are unchanged.

## 2.6.1 — 2026-12-22

- **`memory-growth-scan` § Output is labelled `text`.** The example report quotes a settling probe (`rg -n '\bsnapshots\b' src/`); `audit-setup.sh` C2y read it as a probe to run and reported `src/` missing on every project without one. A block labelled as output is read, not run.

## 2.6.0 — 2026-12-21

- **askPolicy.** The pack's "asks the user / STOPS and asks" lead-ins now name the project's `askPolicy` (`templates/snippets/ask-policy.md`): it decides which of the listed points are asked, and when — at the start, or parked with their piece mid-run. Each line keeps the decision it is about; what that snippet's § 6 reserves (data deleted, production, money moved, a live migration, a one-way door) is asked under any policy.

## 2.5.2 — 2026-12-20

- **Routing descriptions:** every agent description in this pack now says when to use the agent AND when not to, naming the agent or command that owns the neighbouring ask (`Not for … (@other)`). The harness picks an agent by its description alone; a description that only said what the agent does let two agents claim one ask. `lint-description-budget.sh` § AGENT ROUTING now fails an agent description with no when-not clause, or an unquoted one YAML would cut.
- **Fallbacks carry the source's `tools:` and `description:`:** the `_examples/` copy of each agent — installed verbatim when extraction has no signal — had no `tools:` line (so the installed agent held every tool, Write and Edit included) or an older description. Both lines now equal the source's, and `validate-pack-consistency.sh` 8b FRONTMATTER-LOSS fails a fallback whose `tools:` or `description:` differs from its source.

## 2.5.1 — 2026-12-10

- **Installed paths:** pack-source paths in this pack's files (`<pack>/rules/x.md`, `ai-patterns/x.md`) now read as the project sees them (`.claude/rules/x.md`, `ai/patterns/x.md`), so a citation resolves after install. `lint-pack-source-paths.py` keeps it so.

## 2.5.0 — 2026-11-30

A performance review of a real project found the same defects in many places, and its owner wrote rules so every task would get them right from the start. Nothing checked those rules after a task: `@code-reviewer` did not read the cheatsheet they were written in, and `@performance-optimizer` never ran on a small task.

- **`performance-principles.md`** gains seven Must rules, each backed by a new baseline row:
  - read a row once per request, with a re-read only inside the changing transaction (under a lock, or retrying a version check);
  - read only what you return, and run independent reads concurrently with a capped fan-out;
  - pin a route's statement count in a test at two data sizes;
  - a usually-empty poll is cheap when it finds nothing;
  - count a screen's requests, none for hidden content and no needless chain, and pause or back off repeating requests;
  - a change made for speed ships only when it measures better on both sides, with its answers proven identical.
- **`@performance-optimizer`** has a lens mode for a build command's diff. It checks the fired rows and the project's own performance rules (`ai/_convention-cheatsheet.md`, `ai/conventions.md`, `.claude/rules/`), and reads those rules in every mode.

## 2.4.1 — 2026-11-28

**`/perf-fix` declares what it builds.** It records a cache client, pool or batching helper the fix built for reuse in the same commit
(`templates/snippets/decide-before-change.md` § 10): its entry in `.claude/_extracted-idioms.md`, ending
`[declared: ai/declared-idioms.md]`, and its row in `ai/declared-idioms.md`. Without the row, the next `/setup-project` run dropped the new unit below the three-user threshold,
and the row that had halted for it halted again.

## 2.4.0 — 2026-11-27

**Decide before you change.** A stop in `/perf-fix` that is a choice between ways to close the
finding is now put as a decision card (`templates/snippets/decide-before-change.md`). That covers a
cache, a capacity or pool value, a new store or service, and a new dependency. A data-model change
is carded by `/db-fix`.
- **The card shows:**
  - the finding's measured impact and its share of the path's cost;
  - the options: the in-code primitive first, then the bigger move, and leaving it — a
    performance finding keeps that option even when it is MUST FIX;
  - cost against gain, what it delays, the risks, and a recommendation.
- **The pick is stored** in `ai/dynamic/decisions-pending.md` under the card's key, so it outlives
  the report; the closure-table row cites it. A pick given in the session is built in that run. A finding waiting for one stays `awaiting
  decision` while the rest of the list proceeds. An unattended run returns the cards as
  `NEEDS_INPUT`. A `--plan` file lists an unpicked card under `## Known unknowns`, never as a step.
- **The other stops are put as before:** a contract or concurrency-semantics stop is put as the
  change and who it breaks.

## 2.3.0 — 2026-10-15

**Detector fixes from a read-only audit of a real NestJS + React monorepo.**

- `perf-audit`: P3a recognises project query counters, new P3b load/stress/bench directories; every P line prints its rg exit code; the header says how many performance skills the target has installed.
- `request-path-scan`: 2c hand-rolled limiters (0→34 files); 14 bulkheads/shedding/Retry-After (0→24); 20c project lock helpers (0→45); **new 20d** side-effecting awaits before the first lock call in a scheduled method (found both sites of the audit's once-per-fleet finding); 24a only queue code (60→24); 6a `.toBuffer()`/`Buffer.concat(chunks)`; 11a drops string `includes` (63→42); §13 orders the keep-alive chain hop by hop with new 13c proxy hops.
- `memory-growth-scan`: 2a drops metric `.observe(` (12→4); 4a possessive `=\s*+` (17→1); 7b `extends Command`/`@Command(` (5→1); new 1c metric-label cardinality (routes to observability when installed).
- `caching-scan`: 8a reads a client factory's call sites for timeouts; 2a says "check its callers" for single-flight.
- Precedents `performance.md` § 91–92.

## 2.2.1 — 2026-10-14

**`request-path-scan` §24 becomes the fallback for the classes distributed-systems 2.0.0 owns (batch-5 decision).**

- **§24 is fallback only.** With the distributed-systems pack installed (`.claude/skills/messaging-scan/` exists) it prints `→ distributed-systems messaging-scan §2/§3/§6 (k)` with the 24a/24b counts and does not grade; without it, it grades as before. V44 probe 1 stays the shared oracle (distributed-systems V296). The Boundaries retry bullet now names `retry-deadline-scan` §1–§8, `messaging-scan` §2/§3/§6 and `coordination-scan` §1–§4 (they replace the old `@resilience-reviewer` § "2. Retries" pointer, whose heading changed).
- **§20 and grep 20a.** 20a adds `SchedulerRegistry`, `.addCronJob(` / `.addInterval(`, `redbeat`, Hangfire `RecurringJob.AddOrUpdate` and `UseInMemoryStorage(` / `UseMemoryStorage(` — registrations with no decorator at the call site, such as a NestJS explorer built on `DiscoveryService` (distributed-systems research SC-1). Measured 2026-10-14: the 18 benchmark fixtures print the same lines as before. The research scheduler samples print 5 more lines, including the S1 explorer's `addCronJob`. A seeded tree prints the explorer, the Hangfire pair and the RedBeat line, and its `list.add(` and `cache.addItem(` decoys stay quiet. The §20 read step carries the runner lock facts — no lock: MikroORM, TypeORM, umzug, Drizzle, Django, Alembic, Doctrine; Laravel `--isolated` skips and exits 0; Rails fails the others; Prisma waits 10 s — and names devops `deploy-safety-scan` §1 as the owner of migrate-on-boot when that pack is installed.
- **§18 and `caching-scan` §2.** A shared lock's own mechanics (owner-checked release, atomic TTL, acquire result, renewal) point to distributed-systems `coordination-scan` §1–§4, and its grep 4d supplies the fencing evidence §18 clears with.
- **`caching-scan` §4** asks about the cross-service shape: a cache filled from another service's API and invalidated by its events, with no version or lease compare (distributed-systems eval IR-5).
- **`precedents/performance.md` § 77** now holds the dated runner table (lock and wait, skip, fail fast, no lock, opt-in) with sources. The same rows appear as `broker-semantics.md` MG1–MG14.

## 2.2.0 — 2026-10-10

**`/bundle-perf` dispatches the frontend owners for every row; its interim lanes are gone.**

- **`commands/bundle-perf.md` re-pointed.** The interim greps P2–P5 are removed; their rows now run
  the frontend owner (*when the frontend pack is installed*; without it each row prints
  `N/A (owner pack frontend not installed)` and the verdict caps at `GO-UNVERIFIED`): L2
  render-blocking `<head>` → `critical-path-scan` §1, I3 third parties → `critical-path-scan` §2,
  B4 legacy targets → `bundle-analyze` §6, B5 dev-only build code → `bundle-analyze` §7, B2 →
  `bundle-analyze` §4–§5, W1 waterfalls → `client-data-scan` §1 (`@data-flow-auditor` judges a W1
  finding on a named page). X1 had no owner and printed `blocked`; it now runs
  `render-correctness-scan` §2 (SPA memory) and `critical-path-scan` §3 (late-inserted CLS). New
  rows L4 (below-fold images not lazy, `image-optimization` §4), L5 (LCP component behind `lazy()`,
  `code-splitting` detector 7) and I4 (virtualized-list defects, `list-virtualization` detectors
  4–7). LHCI oracles name the Lighthouse 12.6.1 audit and its Lighthouse 13 insight id.
- **Stale owners removed from the rest of the pack.** `ai-patterns/inp-responsiveness.md` and
  `ai-patterns/lazy-loading.md` sent third-party long tasks to "`/bundle-perf` interim lane P3";
  they cite `critical-path-scan` §2. `/perf-audit`'s dispatch row and class ledger name the new
  owners and rows (L1–L5, I1–I4) instead of "interim lanes"; `/perf-fix`'s browser row names the
  owning skills. `request-path-scan` routes N requests from the browser to `client-data-scan` §1.
  The `_examples/` cuts of `perf-audit` and `inp-responsiveness` carry the same lines.

## 2.1.0 — 2026-10-05

**profile-endpoint registers hot paths as `performance` baselines (architecture proposal §7, Phase 5).**

`skills/profile-endpoint/SKILL.md` gains `## Baseline registration`: `--compare=perf`, a committed harness that prints one latency (p50 or p95) per run (a hot-path bench, or Step 1's fixed-rate run), samples in `.claude/baselines/main/`, cadence `nightly` plus P5 for touched hot paths. Gate G4 runs `perf-compare.py` under `proof-oracles.md` § Performance and `THR-PERF-REGRESSION`. Procedure step 3's three-run band ranks a candidate and is not the G4 sample. Refused verdicts are UNVERIFIED, and a G4 regression needs a human waiver; `changes_baseline` explains G14 only.

## 2.0.0 — 2026-10-02

**The pack could rank what someone had already measured, and little else.** `/perf-audit` sent one
agent through a bottleneck taxonomy and dropped every finding without a p95 baseline as
"speculative" — so the N+1, the client built per call or the `…Sync` call anyone could read in a
handler was discarded for want of a load test. Nothing looked for what breaks on a second replica.
A whole-repo run that never looked at a class printed the same as one that looked and found nothing.

- **Three detector skills**, each one runnable pre-flight script with per-runtime lanes, BAD/GOOD
  per class, a read-the-code step, a 3,000-hit path and a class coverage block, measured on the
  fixtures and on a real NestJS-on-Fastify + MikroORM monorepo: `request-path-scan` (§1–§24 —
  request-path cost, overload controls, horizontal-scale blockers and queue workers; no published
  agent skill covered the scale family), `memory-growth-scan` (§1–§9) and `caching-scan` (§1–§8).
- **Existence by invariant, cost by statistics.** A defect is proved by a run-invariant oracle — a
  call count at two sizes, a peak in-flight count, event-loop delay against a control, retained
  heap across batches, a socket count, a time ratio at N vs 10N, a duplicate count behind two
  replicas. A timing comparison (10 runs per side, interleaved, an interval that excludes zero)
  only ranks it. A candidate with no harness is Unconfirmed with its probe — never dropped, never
  asserted. The shared contracts are `templates/snippets/refute-before-report.md`,
  `precedents/performance.md` (now with horizontal-scale, overload, queue and browser precedents,
  § 72–90) and `proof-oracles.md` (now with the two-replica, queue-age, redelivery, server-limit,
  admission and probe oracles, V36–V47, and a `## Frontend` section — bytes per route, Lighthouse
  medians, trace insights, field attribution, render and yield counts, memlab — with V48–V53).
- **`/perf-audit` rewritten: read-only.** It maps the context, dispatches every installed detector
  on a whole-repo run (the database detectors and `/bundle-perf` for browser kinds when they
  apply), sends each high candidate to a verifier that did not find it, prints a fixed class ledger
  and returns `GO` / `GO-UNVERIFIED` / `NO-GO`. `--plan-only` is gone from it: planning the fixes is
  `/perf-fix --plan`.
- **`/perf-fix`** closes a `/perf-audit` or `/bundle-perf` report's findings one at a time:
  re-verify, a failing-first oracle across the whole class, the root primitive, guardrails
  re-measured inside the noise band, the owning detector re-run, a sibling sweep. It stops and asks
  before changing caching semantics, the data model, infrastructure or a public contract.
- **`@performance-optimizer` is a ranker.** It attaches a labelled impact (measured, `ESTIMATED`
  with its model, or `unknown`) to verified findings and owns the guardrail matrix; it no longer
  detects from a taxonomy, and its "no measurement → no finding" rule is gone — a finding stands on
  its oracle.
- **`/bundle-perf` rewritten: read-only**, dispatching the frontend owners, `inp-responsiveness`,
  `web-vitals-field`, `caching-scan` §6 and `request-path-scan` §6, proving bytes per route exactly
  and ranking by Lighthouse medians and field p75. Its fixes go through `/perf-fix`.
- **Wrong instructions corrected.** `inp-responsiveness` gated yields on `isInputPending()`, which
  web.dev no longer recommends, and fell back to nothing on Safari; it now yields every chunk with a
  mandatory `setTimeout` fallback and ships detectors §1–§4. `profile-endpoint` now carries runnable
  open-model load and profiler commands per runtime instead of placeholders, and its frontmatter
  names its kind and pack. clinic.js (unmaintained since 2023-06) is optional everywhere — `0x`,
  `node --cpu-prof` and memlab replace it. Soft-navigation wording is now dated fact: Chrome 151
  (2026-07-28) shipped the entry types, `reportSoftNavs` is Chromium 151+ only, and CrUX has no
  timeframe. `lazy-loading` was trimmed to the cross-tier decision, pointing at the frontend
  owners. The backend `caching-strategy` pattern no longer calls every `getOrSet` single-flight
  (Django's `get_or_set` takes no lock); its detectors point at `caching-scan` §1–§3.
- **Minimal install** ships `request-path-scan`; `memory-growth-scan`, `caching-scan` and `/perf-fix`
  ship in standard mode.
- **`performance-principles`: ~1,459 → ~1,454 always-loaded tokens**; its soft-navigation line is a
  dated fact.

**Upgrading.** `n-plus-one-scan` moved to the database pack, which owns database round trips; it
keeps its name, so every name-based reference still resolves. On `/setup-project --upgrade` or
`--refresh` with the database pack selected, the installed copy is matched by name and replaced.
On a project that has this pack but not the database pack, the study lists the installed copy as a
target-only row (`REVIEW: project-specific keeper OR deprecated upstream`) and `/perf-audit` prints
the N+1 row `N/A (owner pack database not installed)`; add the pack with
`/setup-project --include=database`, or record a keep with `apply-study-decisions.sh --keep=…`.

## 1.6.0 — 2026-08-22

- **Audit corrections (same release).** `caching-architect` was the only measurement-claiming
  artifact in the pack with no unmeasured branch anywhere in it: its "hit rate … never estimated"
  rule had no failure form, and its layer table had been re-headed with a disclaimer while keeping
  the uncited `<1ms` / `5-50ms` / `1-5ms` cells — disclaiming a number is neither sourcing it nor
  removing it. Those cells are gone, replaced by what determines each figure and the command that
  measures it; the table now also separates user-vantage from server-vantage rows, which is the
  reason those numbers were never comparable in the first place. Added `HIT RATE UNAVAILABLE` and
  `NO READ PATTERN — pre-traffic; cache deferred` branches, and resolved the halt that demanded a
  "hit-rate target" against § Metrics' "No universal target". `inp-responsiveness` (and its fallback)
  now cite web.dev for INP ≤ 200 ms at p75 and MDN for the 50 ms long-task definition.

**A performance pack that prints a number it did not measure is the defect it exists to catch.**
This release removes the remembered figures and replaces each with the command that produces the
reader's own.

- **`@caching-architect`: the layer table ships no latency figures, deliberately.** Across
  deployments they vary by more than an order of magnitude — PoP distribution, VPC topology,
  payload size, serializer — so a number printed there is decoration a reader mistakes for a budget.
  Each row now carries a "how to get *your* number" column instead (DevTools `Size`/`Time`, RUM
  TTFB split by PoP, an APM span around the read, the client's own latency probe run from an app
  host). A new vantage column names the trap the cost column sets: browser and CDN costs are paid
  from the user's position and server costs from the server's, so they were never comparable.
- **Hit rate has no universal target, and an absent hit-rate line is not a pass.** The bar is
  whether the saved backend work exceeds the cache's cost, which the read:write ratio and the miss
  cost decide — 40% on a 900 ms query beats 95% on a 2 ms one. Where the stats are unreachable the
  design prints `HIT RATE UNAVAILABLE — <what is missing>` and ships provisional; substituting an
  estimate or a vendor benchmark is refused, and exposing the stat becomes task 0 of the rollout.
- **A tenant-blind cache key is broken access control, not a caching bug.** It survives a correct
  authorization layer: the guard runs, passes, and the cache returns whatever it stored for whoever
  missed first. Now a HALT, cited to OWASP A01:2025, with the test that proves it (warm as tenant A,
  read as tenant B) — a single-tenant test cannot fail on this.
- **`/profile-perf`: classify before opening the taxonomy.** A taxonomy lists what is *sometimes*
  slow; on a regression the answer is whatever changed, so the diff comes first — deploy range,
  migration, data volume and distribution, query-plan flip — cheapest first, stopping at the first
  that explains the magnitude.
- **`performance-principles`: 6,665 → ~5,840 characters (~1,666 → ~1,459 always-loaded tokens).**
  "Optimize without a profile" (Must not) restated "Profile before optimizing" (Must); they are one
  bullet now. The Frontend / Backend laundry-list bullets are deleted — a list of well-known
  techniques with no decision in it, in a file whose whole cost is that it loads every session.
  Two numbers changed status: `SLO e.g. p95 < 300ms` was a borrowed figure in the file that
  forbids borrowed figures and is now "set it from your own measured p95 and ratchet"; and CPU work
  `> 50ms` is now stated as what it is — fixed in the browser, where a task "whose duration exceeds
  50ms" is a long task by definition (https://w3c.github.io/longtasks/), and *not* a constant on a
  server, where the bound is the endpoint's own latency budget. The depth pointer said
  `../ai-patterns/`, which from the installed `.claude/rules/` resolves to
  `.claude/rules/ai-patterns/`; patterns install to `ai/patterns/`.

## 1.5.0 — 2026-07-10

- perf-audit Phase 6 four-gate production-grade gate (measured-not-asserted with an adjective
  grep-smell · beats-the-budget · profiled hotspot · no neighbor regression).
- performance-optimizer Guardrail matrix (7 fix classes × the neighbor metric each can regress × how
  to re-measure); profile-perf coherence pass. (verify NEEDS_FIX → fixed.)

## 1.4.0 — 2026-07-10

- skill +1: memory-leak-hunt (heap-diff-over-time leak-hunt discipline; the over-time counterpart to
  profile-endpoint's snapshot).

## 1.3.0 — 2026-07-09

- skills +1: load-test — designs+runs a load/stress/soak/spike/breakpoint campaign against a
  pre-declared SLA gate on a prod-parity env (open-vs-closed model, coordinated-omission trap).
  Distinct from profile-endpoint (single subject) and distributed-systems capacity-planner
  (analytical). Backing SHOULD in performance-principles.

## 1.2.1 — 2026-06-26

- performance-optimizer agent: added a reciprocal boundary route — a CPU-loop hotspot whose fix is a
  complexity-CLASS change (accidental-`O(n²)` membership scan → `O(n)`, exponential/unmemoized
  recursion → memoized, wrong container) is out of this agent's lane and routes to the new
  algorithms pack (`/analyze-complexity` to derive+rank, `/design-algorithm` to redesign;
  algorithm-designer owns the complexity proof); the agent keeps the measured constant-factor tune.
  Makes the algorithms pack's 'shared CPU-loop surface, arbitrated by asymptotic-vs-constant-factor'
  boundary real on the performance side (rendered-not-asserted), matching the refactorer + /optimize
  routes. Added a carve-out note in the Backend CPU taxonomy, a Hard rule, and an algorithm-designer
  entry under Related.

## 1.2.0 — 2026-06-25

- NEW skill web-vitals-field (kind:skill, primary_frontend_framework_detected) — field Core Web
  Vitals with attribution: wires web-vitals/attribution (onINP/onLCP/onCLS/onTTFB), reads the
  responsible element + sub-part (INP inputDelay/processingDuration/presentationDelay +
  longAnimationFrameEntries; LCP timeToFirstByte/resourceLoadDelay/resourceLoadDuration), and
  cross-checks the CrUX p75. The only way to cite the headline CWV (INP) to a file:line.
- NEW ai-pattern inp-responsiveness (kind:pattern, primary_frontend_framework_detected) — keep
  per-interaction main-thread work under the INP budget: diagnose the dominant sub-part, break long
  tasks with scheduler.yield()/isInputPending, defer non-urgent updates with
  startTransition/useDeferredValue, attribute the blocking script via the Long Animation Frames API.
- lazy-loading: NEW 'Hydration scheduling (interactive islands)' tier — Astro
  client:load/idle/visible/media/only scheduling + Qwik resumability; image-priority line now
  cross-refs references/<framework>.md § CWV/Images + lcp-audit.
- bundle-perf: Phase-2 Hydration axis routes TTFB-dominated SSR server-think-time to /streaming-ssr
  (vs backend latency → /profile-perf); NEW Navigation-timing axis (hard + soft nav, ≤500ms
  route-change-to-paint budget); failing INP now attributed to the longest LoAF script + routed to
  inp-responsiveness; generic image-priority mentions anchored to references/<framework>.md.
- performance-principles: added Must — browser input responsiveness (INP budget + scheduler.yield +
  transition primitive), extended the CWV CI-budget line with TTFB < 600ms, added Should — soft-nav
  timing (gated 'where available').
- perf-audit: routing table + Related now point web-frontend page-load to the nav-timing-aware
  bundle-perf, authoritative field INP / real-user CWV to the web-vitals-field skill (Lighthouse lab
  INP is a synthetic proxy), and page-to-page navigation work to the navigation-speed skill.
