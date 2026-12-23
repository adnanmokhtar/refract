---
description: "Use when asked to audit, review or check AI cost or token use, or why the model bill grows: calls with no cap, endless history, unpriced calls, prompts built all over. Read-only."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /token-audit [path]

Where does the AI bill leak, and where does the count lie? Read-only; never call a model. With the ai-engineering pack installed, `/ai-audit` asks this and more; run this one for cost alone.

## How to run

1. **Find every call**: SDK imports, plain HTTP to a provider, frameworks, embeddings, images and speech too. `rg -n 'messages\.(create|stream)|chat\.completions|responses\.create|generateContent|generateText|streamText|embeddings?\.create|InvokeModel|/v1/(messages|responses)'`. Then the prompt builder, the usage row, the price table, the limits.
2. **Read those files whole, freely, first.** Note everything wrong, of any kind, with `path:line`.
3. **Then, for each call in turn, small ones too:**
   - Output cap set, or the default of the SDK or model? Stop reason read?
   - Each list in the prompt: where is its limit? Follow it to the query.
   - What does turn 200 of one conversation cost, next to turn 2?
   - Timeout and retries, times every layer that retries (SDK, own loop, queue). How many paid calls can one click cause?
   - Which model, and which eval says a cheaper one fails?
   - Does it pass the shared client? If not: no row, no limit.
   - Fixed text first? A date, id or name before it ends the provider's cache.
   - Loop or agent: a stop on steps **and** on money or tokens?
4. **For the count:**
   - Is there a row for success, error, timeout, cut answer and abandoned stream?
   - Tokens from the response, cached and reasoning apart? What does an unknown model cost?
   - One price table, with dates? Compare it with the provider's page if you can open it; else mark it unchecked.
   - Column exact, no float? Anything priced again when read?
   - Is the tenant's limit checked before the call, on a figure that is fresh and safe for two at once?
   - Whole prompts, or personal data, in logs?
5. **Refute.** A cap set in the client, a limit in the query, a gateway in the deploy config: quote it and drop the note. A `token-audit:ignore <reason>` stands only while its reason is true. In doubt: `Unconfirmed`.

Prompt injection, output handling and evals: put the questions of `.claude/lenses/ai-review.md` to what you read, and report those too.

## Report

```
## /token-audit: <NO-GO | GO-UNVERIFIED (<n>) | GO>   <n> calls · <n> files read
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <feature>  <what is paid for nothing, how it grows>. Fix: <in the project's own client or builder>. Verify: <test or query>
Unconfirmed: <path:line>  <open link> · <what settles it>

| Call | Model | Cap | Input bound | Tries | Row | Limit |
## What to do next
```

Each call has a row, each finding a line of its own, worst first. Give a cost as a formula (tokens, calls, price and its date), never as a guess. BLOCKER: spend with no bound, or secrets in a prompt. HIGH: calls with no row, a limit that does not stop, history that grows. **NO-GO**: either. **GO-UNVERIFIED (n)**: neither, but n open items.
