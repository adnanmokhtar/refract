---
name: llm-gateway-audit
description: "Checks LLM calls for time, cost and billing: no cap, retries on retries, endless agent loops, tools that act twice, streams left running, users charged for failed answers. Not for parsing answers or model ids (prompt-audit)."
kind: skill
pack: ai-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---
<!-- generated-from: templates/packs/ai-engineering/skills/llm-gateway-audit/SKILL.md
     Do not hand-edit: edit the source, then validate-pack-consistency.sh --recopy-apply. -->

# llm-gateway-audit

Find the calls that run too long, cost too much, act twice or bill for nothing. Read-only; never call a provider.

**About 40 files or fewer, or no shell:** read every file whole, put each class to it, mark it `checked (manual)`. Larger: `bash <this skill's folder>/scripts/llm-gateway-audit.sh <root>` (`SEAM=<glob>` names the gateway when the guess is wrong; `RUN=<folder outside the repository>` shares the inventory with the other AI skills). Its `== §` groups are places to read; `NOT-RUN` was not searched.

The inventory alone, for every AI detector: `python3 -I -B <this skill's folder>/scripts/llm-sites.py <root> --out=<folder outside the root> --models --evals`. It writes `sites.tsv`, `models.tsv`, `evals.tsv`, `versions.tsv` and `summary.txt`; exit 0 ran, 2 blocked, 4 a `--strict` gate. It also sees calls over plain HTTP, which a search for a provider's name misses. Shutdown dates come from `scripts/model-lifecycle.tsv`, `STALE` after 90 days.

**No line is printed for these; open them by hand:** the module that builds the history, the controller that owns a stream, each tool's body, the worker that charges.

## Classes

- **§1 Outside the gateway** (low; medium when it loses a cap, a log or a cost). Name what this call loses. No gateway at all is one finding, not one per call. → `route-through-gateway`
- **§B1 Longer than the caller waits, or retried twice over** (high on a user path). Worst time = timeout × (retries + 1) × each outer layer (SDK, own loop, queue), against the route, proxy, function or job limit. SDK defaults print as `sdk-default`: 600 s with 2 retries is half an hour. A deadline counts only when it aborts the call. → `bound-retries`
- **§B2 No cap, or context that only grows** (medium; high when a user controls the length): the output cap, and every history, memory or document list added with no trim. → `add-call-budget`, `add-context-compaction`
- **§B3 No fallback, or one that hides errors** (medium). A catch-all that sends a 400 to a second model pays twice and hides the bug. The fallback must give the same schema. → `add-fallback`
- **§B4 Stream not ended** (medium; high when stored or charged). When the user leaves, the signal must reach the provider's call. After an error past the first words, the record must say failed. → `forward-abort-signal`
- **§B5 Prompt cache that never hits** (low; medium at volume): something that changes stands before the marker (date, id, name, unsorted keys, tool order), or the prefix is under the model's minimum, which is no fault when there is nothing more to gather. → `add-prompt-cache`
- **§L1 Loop with no limit** (high; blocker when a user can start it): steps, **and** tokens, money or time, and what happens at the limit. Defaults differ by version, so read the installed one: LangGraph allows 10,007 steps from 1.1.4, AI SDK's `ToolLoopAgent` 20, its `generateText` 1. Sub-agents and background jobs each need their own. → `add-loop-budget`
- **§L2 Tool that acts twice** (high): it sends, pays or writes, then the step fails and runs again (framework retry, job redelivery, the model asking again). Safe: a unique key from the tool call id or the business record, enforced by the database or the other side. → `dedupe-tool-effect`
- **§M1 Charged on the wrong event** (high). Write one row per outcome (success, provider error, timeout, user left, refused, cut, bad schema, crash) for **every** billed feature: what does the ledger show? Usual faults: a charge first with no release, a refund on some errors only, two features with two rules. Whether a failed answer should cost is a product decision: name it, do not fix it. → `settle-on-outcome`
- **§M2 Usage or price wrong** (medium): a stream that never asks for usage, cumulative counts added up, characters ÷ 4 as the bill, cached or reasoning tokens not priced, an unknown model priced 0. An estimate is fine only to reserve. → `read-provider-usage`
- **§R Not graded here.** Double charge, credit races, limits per user: `logic-race-scan`. Prompts in logs: `data-exposure-scan` §6. A company-wide budget: finops. Owner not installed: list it, tagged.

## Proof

A stub in place of the provider that counts calls. §L1, §B2: V526. §B1: V527. §M1, §M2, §B5: V528. §L2: V529. §B4: V530. §B3: V531. §1: V538. Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § AI engineering; what clears a hit: [`precedents/ai-engineering.md`](../../../../snippets/precedents/ai-engineering.md).

## Report

One line per place, opening with its full `path:line`: class, the numbers (time, calls, tokens, each with its source), the harm, the fix, the proof. `[report-with-fix]` when the proof ran, `[report-flagged]` when one link is open (name it). One client's defaults at ten calls are one finding with ten places. Then a line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row needs a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or is marked `self-verified`.
