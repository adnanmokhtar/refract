---
name: llm-gateway-audit
description: "Use when asked to check LLM calls for time, cost and billing: no cap, stacked retries, endless agent loops, tools that act twice, streams left running, charges for failed answers. Not for parsing or model ids (prompt-audit)."
kind: skill
pack: ai-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---

# llm-gateway-audit

Find the calls that can run too long, cost too much, act twice or bill for nothing. Read-only; never call a provider.

## Run it

`bash <this skill's folder>/scripts/llm-gateway-audit.sh <root>` (`SEAM=<glob>` names the gateway when the guess is wrong; `RUN=<folder outside the repository>` shares the inventory with the other AI skills). Each
`== § …: <count>` line opens a group of places to read, not findings. 0 means searched and empty; `NOT-RUN` means not searched.

The inventory alone, for every AI detector: `python3 -I -B <this skill's folder>/scripts/llm-sites.py <root> --out=<folder outside the root> --models --evals`. It writes `sites.tsv`, `models.tsv`, `evals.tsv`, `versions.tsv` and `summary.txt`;
exit 0 ran, 2 blocked, 4 a `--strict` gate. It sees calls over plain HTTP that a search for a provider's name misses. Dates come from `scripts/model-lifecycle.tsv`, which is `STALE` after 90 days.

**About 40 files or fewer, or no shell:** read every file whole, put each class to it, mark it `checked (manual)`.

**A column is a hint.** Read the client, the code that calls it and the code that uses the answer. No line is printed for these, so open them by hand: the module that builds the history, the controller that owns a stream, each tool's body, the worker that charges.

## Classes

**§1 Outside the gateway** (low; medium when it loses a cap, a log or a cost). Name what this call loses. Safe: a one-off script with its own limits; the gateway itself. No gateway at all is one finding, not one per call. → `route-through-gateway`

**§B1 Longer than the caller waits, or retried twice over** (high on a user path). Worst time = timeout × (retries + 1) × each outer layer. Compare it with the route, proxy, function or job limit. SDK defaults print as `sdk-default`: 600 s and 2 retries is
half an hour. Count the layers that retry a generating call: SDK, own loop, queue. Safe: a deadline that really aborts the call; retries on cheap repeatable reads. → `bound-retries`

**§B2 No cap, or context that only grows** (medium; high when a user controls the length). The output cap, and every history, memory or document list added with no trim. Safe: a gateway key with a cap you can cite. → `add-call-budget`, `add-context-compaction`

**§B3 No fallback, or one that hides errors** (medium). What does the user get on a 429, 5xx or 529? A catch-all that sends a 400 to a second model pays twice and hides the bug. The fallback must give the same schema. → `add-fallback`

**§B4 Stream not ended** (medium; high when stored or charged). The user leaves: the signal must reach the provider's call. An error after the first words: the record must say failed. → `forward-abort-signal`

**§B5 Prompt cache that never hits** (low; medium at volume). Something that changes stands before the marker (date, id, name, unsorted keys, tool order), or the prefix is under the model's minimum. Below the minimum with nothing to gather there is nothing to fix. → `add-prompt-cache`

**§L1 Loop with no limit** (high; blocker when a user can start it). Steps, and tokens or money or time, and what happens at the limit. Frameworks differ by version: read the lockfile, then that version's default. LangGraph 1.x allows about 10,000 steps, AI SDK's `ToolLoopAgent` 20,
its `generateText` 1. Sub-agents and background jobs each need their own. → `add-loop-budget`

**§L2 Tool that acts twice** (high). It sends, pays or writes, then the step fails and runs again: a framework retry, a job redelivery, the model asking again. Safe: a unique key from the tool call id or the business record, enforced by the database or the other
side. → `dedupe-tool-effect`

**§M1 Charged on the wrong event** (high). Write one row per outcome: success, provider error, timeout, user left, refused, cut, bad schema, crash. What does the ledger show for each, in **every** billed feature? A charge first with no release, a refund only on
some errors, two features with two rules. Whether a failed answer should cost is a product decision: name it, do not fix it. → `settle-on-outcome`

**§M2 Usage or price wrong** (medium). A stream that never asks for usage; cumulative counts added up; characters ÷ 4 as the bill; cached or reasoning tokens not priced; an unknown model priced 0. Safe: an estimate used only to reserve. → `read-provider-usage`

**§R Not graded here.** Double charge, credit races, generation limits per user: `logic-race-scan`. Prompts in logs: `data-exposure-scan` §6. A budget for the whole company: finops. Owner not installed: list it, tagged.

## Proof

A stub in place of the provider that counts calls. §L1, §B2: an always-calls-a-tool stub stops at the limit; a conversation twice the window is trimmed (V526). §B1: calls and wall time under a permanent 500 and a permanent timeout (V527). §M1, §M2,
§B5: the ledger row for each outcome (V528). §L2: success, then a failed step, then a re-run gives one effect (V529). §B4: leave after one chunk, and the upstream closes (V530). §B3: a 529 uses the fallback, a 400 does not (V531). §1: V538. Recipes:
[`proof-oracles.md`](../../../../snippets/proof-oracles.md) § AI engineering. What clears a hit: [`precedents/ai-engineering.md`](../../../../snippets/precedents/ai-engineering.md).

## Report

One line per place, opening with its full `path:line`: class, the numbers (time, calls, tokens, each with its source), the harm, the fix, the proof. `[report-with-fix]` when the proof ran, `[report-flagged]` when one link is open (name it). One client's
defaults at ten calls are one finding with ten places. Then one coverage line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it
([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
