---
name: ai-cost-tracking
description: "Pattern: AI cost tracking, one priced row per model call, written when it returns"
kind: ai-pattern
---

# Pattern: AI cost tracking

For a product that calls a paid model for its users or tenants: price, margin, limits and abuse all rest on one row per call.

- **The row** is written in a `finally` when the call returns: tenant, feature, prompt version, model, token counts, stop reason or `error`, cost. Cost `null` means unknown, never free.
- **One price file**, USD per million tokens, each price with the date it starts, copied from the provider's page. Tokens times that price is micro-USD: store an integer or `NUMERIC` with six or more decimals. No price for a model: throw.
- **Cost at write time.** A new price touches new rows only; a report never prices old rows again.
- **Providers count differently**: cached tokens inside the input count at some, beside it at others; hidden reasoning inside the output, or (Gemini) beside it. Normalise once, in the client: fresh input, output with reasoning, cache read, cache write.
- **Streams**: ask for usage and read it at the end. One the user leaves may still be billed, as a timed-out call may: abort the provider's call and record what came. A refused call is usually free.
- **Limits** per tenant: a warning, then a stop checked before the call on a live total. Yesterday's total lets one loop spend the month in an hour. The stop gives a planned answer, not an error.
- **Once a month** compare the sum of the rows with the invoice. A gap is a call that goes around the client.

Levers, cheapest first: cap the output and bound the lists; fixed text first, proved by the cache-read count of a real response; a smaller model where the evals still pass; retrieval instead of the whole catalogue; the provider's batch price for work nobody waits for.
