---
name: ai-cost-tracking
description: "Pattern: AI cost tracking, one priced row per model call, written when it returns"
kind: ai-pattern
---

# Pattern: AI cost tracking

**Use it** when a product calls a paid model for its users or tenants: price, margin, limits and abuse all rest on this row. **Not** for one-off internal scripts, nor for a model you host yourself (its cost is machine time).

```ts
// pricing.ts: the only file with prices. USD per million tokens, copied from the provider's page on that date.
type Price = { from: string; input: number; output: number; cacheRead: number; cacheWrite: number };
export const PRICES: Record<string, Price[]> = loadPrices();

// Providers differ: some report cached tokens inside the input count, some beside it; hidden reasoning inside the output, or (Gemini) beside it. Normalise in the client, once.
export function costMicroUsd(model: string, at: Date, u: Usage): bigint {
  const p = PRICES[model]?.filter((x) => new Date(x.from) <= at).at(-1);
  if (!p) throw new UnknownModelPrice(model);                    // never 0
  const micro = u.freshInput * p.input + u.output * p.output     // tokens x USD per million = micro-USD
    + u.cacheRead * p.cacheRead + u.cacheWrite * p.cacheWrite;   // output includes hidden reasoning
  return BigInt(Math.ceil(micro));
}

async function call(req: Req): Promise<Res> {
  await budget.assertRoom(req.tenantId);                         // stop before spending, not after
  let res: Res | undefined;
  try {
    return (res = await provider.generate(req));
  } finally {
    await usage.insert({
      tenantId: req.tenantId, feature: req.feature, promptVersion: req.promptVersion, model: req.model,
      ...res?.usage, outcome: res?.stop ?? "error",
      costMicroUsd: res ? costMicroUsd(req.model, new Date(), res.usage) : null,   // null = unknown, not free
    });
  }
}
```

## The choices

- **Cost at write time.** A new price touches new rows only; old rows keep what was paid.
- **Streams.** Ask for usage and read it at the end. A stream the user leaves may still be billed: abort the provider's call and record what came.
- **Check with the bill.** Once a month compare the sum of the rows with the provider's invoice. A gap means a call that goes around the client.
- **Limits.** A daily warning and a monthly stop per tenant. The stop answers the user in a planned way, not with an error.
- **Reports from the rows**: cost per tenant and day, per feature, margin, a tenant far above its own normal week.

## Levers, cheapest first

1. Cap the output; bound history and lists.
2. Put the fixed text first, so the provider's prompt cache works. Prove it with the cache-read count in a real response.
3. A smaller model where the evals still pass.
4. Retrieval: the few pieces that matter, not the whole catalogue.
5. The provider's batch price for work nobody waits for.

## What goes wrong

| Seen | What it does |
|---|---|
| cost worked out in the report | a price change rewrites last year |
| cached tokens not counted apart | the dashboard shows a cost nobody paid |
| `cost FLOAT`, or two decimals | small calls add up to zero |
| the row written only on success | retries and timeouts are free on paper |
| the budget read from yesterday's total | one loop spends the month in an hour |

Rule: `.claude/rules/ai-cost-discipline.md`.
