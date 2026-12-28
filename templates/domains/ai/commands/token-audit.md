---
description: "Audits AI cost and token use, or why the model bill grows: calls with no cap, endless history, unpriced calls, prompts built all over. Read-only. The whole AI feature: /ai-audit, when the ai-engineering pack is installed."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /token-audit [path]

Where does the AI bill leak, and where does the count lie? Read-only; never call a model.

Find every call: SDKs, plain HTTP to a provider, frameworks, embeddings, images, speech. Then the prompt builder, the usage row, the price table, the limits. For each call, small ones too:

- The output cap set, or a default? The stop reason read?
- Each list in the prompt: where is its limit, down in the query? What does turn 200 cost next to turn 2?
- Retries times **every** layer that retries (SDK, own loop, queue): how many paid calls can one click cause?
- Does it pass the shared client? If not: no row, no limit.
- A date, id or name before the fixed text ends the provider's cache.
- Loop or agent: a stop on steps **and** on money or tokens?
- Which eval says a cheaper model fails?

For the count: a row for success, error, timeout, cut answer and abandoned stream? Cached and reasoning tokens apart? One dated price table, compared with the provider's page or marked unchecked? Nothing priced again when read? The limit fresh, and safe for two at once?

Also put `.claude/lenses/ai-review.md` to what you read. What refutes: a cap set in the client, a limit in the query, a gateway in the deploy config. A `token-audit:ignore <reason>` stands only while its reason is true. In doubt: `Unconfirmed`.

## Report

```
## /token-audit: <NO-GO | GO-UNVERIFIED (<n>) | GO>   <n> calls · <n> files read
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <feature>  <what is paid for nothing, how it grows>. Fix: <in the project's own client or builder>. Verify: <test or query>
Unconfirmed: <path:line>  <open link> · <what settles it>
| Call | Model | Cap | Input bound | Tries | Row | Limit |
## What to do next
```

Each call has a row, each finding a line, worst first. A cost is a formula (tokens, calls, price and its date), never a guess. BLOCKER: spend with no bound, secrets in a prompt. HIGH: calls with no row, a limit that does not stop, history that grows. **NO-GO**: either. **GO-UNVERIFIED (n)**: only open items. **GO**: neither.
