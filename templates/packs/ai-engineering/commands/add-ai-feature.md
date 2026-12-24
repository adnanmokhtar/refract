---
description: "Use when asked to build an LLM feature (prompt, extraction, chat, RAG, agent) or, with --from-audit, to fix what /ai-audit found, each failing first. Not for adding evals to an old feature (/add-eval-set)."
kind: command
pack: ai-engineering
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /add-ai-feature [<feature>] | --from-audit=<report: ai/audits/DATE-ai.md> [finding-id ... | --all]

A feature is done when its quality is measured, not when it answers once.

## Build

**1. Settle the ask.** One round of questions at most, only for what the code and the request leave open ([`ask-policy.md`](../../../snippets/ask-policy.md)): what goes in and comes out, who may use it, what a wrong answer costs, what the user sees
when it fails, what it may cost and how long it may take. Fixed steps or a plain query do the job: say so, and do not add a model.

**2. Read** one sibling LLM feature, the gateway, the prompt folder, the eval harness, the usage and billing code. Copy their shape. No gateway yet: build the small one in `ai/patterns/llm-gateway.md` first. Retrieval goes to `@rag-architect`, a loop with tools to `@agent-loop-architect`, before code.

**3. Write the eval set first** (`/add-eval-set` holds the method): normal, hard and attack cases, and the threshold, written before the first run. A new feature needs an absolute bar; a change must not fall below the baseline.

**4. Build:**
- The prompt in its own versioned module; fixed text in the system message, outside text marked in the user message.
- The call through the gateway: output cap, bounded input, a deadline shorter than the caller's, retries in one layer, abort passed on, cost logged with the prompt version.
- A strict schema, checked again in code. The stop reason read before the answer is saved, shown as whole or charged.
- What the user sees on refusal, cut, timeout and provider failure. What each of these costs them.
- Retrieval: tenant and permission filter in the store, a "no source" way out, deletes that reach the index, recall measured with the filter on.
- A loop: limits on steps and on tokens, money or time; checked arguments; effects that cannot happen twice; a person's yes before money, deletion or an outside message.
- Personal data and secrets removed before the provider and the log.

**5. Prove.** Tests with a stub provider: cut, refused, malformed, timeout, 429, user left, second delivery. Then run the evals through `eval-run`, once the user agreed to the cost. The CI job exists, is required and turns red on a planted failure.

**6. Review.** `@ai-feature-reviewer` on the diff. `@llm-security-reviewer` for injection, output use, tool rights and retrieval scope. Not installed: write `HANDOFF UNROUTED (security pack not installed)`, and the state cannot be PRODUCTION-READY.

**7. Record:** one line in `ai/dynamic/changelog.md`; `ai/status.md`; an ADR for a new provider, model or index.

```
AI feature: <feature>   Files: <paths>
Eval:     <n> cases, <metric> = <measured> against <threshold>, CI job <file:line>
Limits:   cap <n> · deadline <ms> · retries <n> in <layer> · cost per call <x> · loop <steps, tokens> | N/A
Guards:   schema checked · stop reason read · data redacted · tenant filter | N/A · security: CLEARED | UNROUTED
Decided without asking: <list> · Unmet: <list>
Verdict: PRODUCTION-READY | UNVERIFIED | INCOMPLETE
```

PRODUCTION-READY: every line is backed by a run or a `path:line`. UNVERIFIED: all is built and the eval could not run here; name why. INCOMPLETE: anything else is missing. "It answers" is none of these.

## `--from-audit`: close findings, failing first

**It starts only from** an `/ai-audit` report, finding ids in it, or one finding the user states with its site and evidence. None: stop and send to `/ai-audit`.

Send away: trust and MCP rows to `/security-fix`; a missing, masked or attack-free eval set to `/add-eval-set`; a routed row to its owner. An owner pack that is not installed: name it, leave the row open.

**Stop and ask before:** what a failed, refused or cut answer costs the user; the choice of a fallback model or provider; a new model in production (its eval runs first); an eval threshold; a re-index or any rewrite of stored data; an API field clients read. List the decision and go on with the rest.

Must fix first; inside each level the shared cause first: the gateway, the client, the meter, the parser. For each finding:

1. **Still true?** Try to refute it ([`refute-before-report.md`](../../../snippets/refute-before-report.md)). Refuted: do not touch it, write why.
2. **Make a test fail**, on the behaviour, not on setup. Replace the provider at its edge with a scripted model (V510) that returns the cut, refusal, error, delay, stream or tool call in question. Assert what the code around it does: calls counted, limit reached, ledger row, abort, record marked failed. Add the case that must stay as it is.
3. **Fix the cause:**

   | Class | Proof | The right fix |
   |---|---|---|
   | outside the gateway | V538 | go through it; not a second client with copied settings |
   | time and retries | V527, V530 | one layer retries, deadline under the caller's; not a longer route timeout |
   | cap, growing context | V526 | a cap, and a trim to a token budget |
   | fallback | V531 | on overload, 5xx and timeout only, same schema |
   | streams | V530, V531 | pass the abort on; save as complete only on a clean end |
   | prompt cache | V528 | fixed text first, what changes after the marker |
   | endless loop | V526 | a step limit and a token, money or time limit, with a stated end |
   | tool acts twice | V529 | a unique key per decision, held by the database |
   | charge | V528 | hold, call, settle on the outcome, release on every other end |
   | usage and price | V528 | the provider's own count; an unknown model raises |
   | parsing, repair | V534 | schema in the request, check at the use, two tries |
   | stop reason, refusal | V534 | branch before parse, save, show, run or charge |
   | loose schema | V535 | strict, closed objects |
   | model id | V532 | a live id everywhere it is named; checked at start |
   | parameters | V533 | a table per model from the provider's page; never catch the 400 and try again without it |
   | prompt version | V538 | the version on log, usage row, eval run and cache key |
   | eval quality | V536, V537 | scored cases, another pinned judge, no shared examples |
   | retrieval, index | V539 | the fix verb of `retrieval-eval` or `vector-index-audit` |

4. **Green for the whole class:** the test, each variant, and the case that must not change. No new retry layer, doubled call or moved charge.
5. **Run the detector again** on the touched lines: quiet, nothing new.
6. **Siblings:** put the same cause to every call in the inventory. `N_found == N_fixed + N_explained + N_followup` ([`fix-bug-core.md`](../../../snippets/fix-bug-core.md)).

**Never close one by** a longer timeout or more retries, a lower threshold, a removed case, a silent switch of model or parameter, a sentence added to the prompt, or a mock of the code under test.

After the last: tests, types, lint; one commit per finding where the repository allows it. Then print and add to the audit file:

```
| Finding | Class | Test: before → after | Siblings | Detector | State |
| A-03 | stop reason | cut answer saved → marked cut, not charged | 4/4 | quiet | <sha> |
| A-05 | charge | fails (proof) | - | - | waiting: what a refused answer costs |
```

`Status: COMPLETE` only when every must-fix is closed or waits on a written decision and the role that takes it; else `INCOMPLETE` with the list. End with **`## What to do next`**, then `/ai-audit` again on the touched files.
