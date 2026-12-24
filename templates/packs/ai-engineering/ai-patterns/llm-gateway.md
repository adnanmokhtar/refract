---
name: llm-gateway
description: 'Pattern: LLM Gateway, one seam for routing, fallback, caching, cost, streaming, observability'
kind: ai-pattern
pack: ai-engineering
---

# Pattern: LLM Gateway

> **Hard rule:** every model call goes through one module. It sets the output cap, the deadline, the retries, the fallback, the cost row and the redaction. Feature code never imports a provider's SDK.

**Use it** from the second call on. For one call, a small function with the same duties is enough. A hosted proxy (LiteLLM, a cloud gateway) counts, when its settings are in the repository.

```ts
export async function complete(req: Req): Promise<Res> {
  const total = req.timeoutMs ?? 25_000;
  const deadline = AbortSignal.any([req.signal, AbortSignal.timeout(total)]);
  const firstTry = AbortSignal.any([deadline, AbortSignal.timeout(Math.round(total * 0.6))]);   // or a timeout leaves the fallback no time
  const started = Date.now();
  let res: Res | undefined;
  let outcome = "error";
  try {
    try {
      res = await primary.call(redact(req), { signal: firstTry });       // SDK: maxRetries 1
    } catch (err) {
      if (req.signal.aborted || !isOverloadOrDown(err)) throw err;       // a 400 is our bug: do not hide it
      res = await fallback.call(redact(req), { signal: deadline });      // same schema, inside the same deadline
    }
    outcome = res.stop;                                                  // complete, length, refused, filtered
    return res;
  } finally {
    await usage.record({
      feature: req.feature, tenant: req.tenant, promptVersion: req.promptVersion,
      model: res?.model, usage: res?.usage, outcome, ms: Date.now() - started,
    });
  }
}
```

## What it owns

- **Time.** One deadline, shorter than what the caller waits, over all tries. SDK defaults are minutes long and retry by themselves. Only one layer retries a generating call.
- **Fallback** on 429, 5xx, overload and timeout. Never on 400, 401 or 422. It must pass the same evals.
- **Streams.** The user leaves: the provider's call is aborted. An error after the first words marks the record failed. Usage is asked for and read at the end.
- **Cost.** Tokens from the response, times a price table with a date; cached and reasoning tokens at their own price. A model that is not in the table fails at start. The row carries the outcome, so a refund can be reasoned about.
- **Charging the user** follows the outcome: hold before, settle on success, release on every other end, the crash included.
- **Redaction** before sending and before logging.

## Caches

| Cache | Safe when |
|---|---|
| The provider's prompt cache | fixed text first (tools, system, examples), nothing that changes before the marker, longer than the model's minimum. Check the cache-read count in a real response |
| Exact answer | the key holds model, prompt version, parameters, tenant and full input; there is an expiry |
| Similar answer (semantic) | tenant and permission in the key, a tested limit of likeness, never for actions or figures |

## What goes wrong

| Seen | Fix |
|---|---|
| `new OpenAI()` in a feature | `route-through-gateway` |
| no cap; history that grows | `add-call-budget` |
| 10 minutes × 3 tries behind a 30 second route | `bound-retries` |
| `catch { return secondary() }` | `add-fallback`, for the right errors only |
| tokens = characters ÷ 4 | `read-provider-usage` |
| charged before the call, never given back | `settle-on-outcome` |

**Closure verbs:** `route-through-gateway`, `add-call-budget`, `add-fallback`, `add-prompt-cache`, `scope-semantic-cache`, `add-cost-logging`, `add-log-redaction`, `bound-retries`, `forward-abort-signal`, `settle-on-outcome`, `read-provider-usage`.

Finds these: `llm-gateway-audit`.
