---
name: agent-callable-api
description: "An API or MCP tool that an autonomous agent calls: description, closed input, errors it can act on, size limit, guards on your side. For private endpoints or a loop you own, not this."
kind: ai-pattern
pack: backend
---

# Pattern: API called by an agent

> **Hard rule:** a tool or endpoint an autonomous caller uses says what it does, when to use it, when not to, and what it does not return; its input cannot express a wrong value; its errors say how to fix the call; its answer has a size limit; and what it can destroy is guarded on your side.

**Not for** private endpoints, or an agent whose loop you own (`ai-engineering` `agent-design.md`). The caller sees only what travels: the description, the schema, the answer, the error. It pays for every byte, and retries.

## The description

At least three or four sentences, the words that set it apart first. Name the sibling to use instead, and what is missing from the answer. Names use `[A-Za-z0-9_-]`, at most 64 characters, one prefix style. One `schedule_event` beats three calls, but never hide a delete and a list behind one tool.

```json
{
  "name": "orders_get_status",
  "description": "Current status of one order. Use it when the user asks where an order is. For past changes use orders_get_history. Does not return items, prices or the customer's address.",
  "input_schema": {
    "type": "object",
    "properties": { "order_id": { "type": "string", "description": "From orders_search, looks like ord_…" } },
    "required": ["order_id"],
    "additionalProperties": false
  }
}
```

## The input

A closed object, `required` listed, `enum` for a fixed set, the platform's strict mode where it exists. The caller guesses a missing field rather than ask, so a field it cannot know says where it comes from. The server still checks everything (`request-validation.md`).

## The error

What is wrong, what to change, whether to retry: `order_id "4021" not found; use an id from orders_search; retryable: false`. In MCP a failure the caller can fix is a normal result with `isError: true`, not a protocol error.

## The answer

A limit held in code on every list and read. When you cut, say so, how many are left, and the call that gets them; names beside ids. MCP structured output is sent twice: count it.

## What it can destroy

- Safe to repeat, or says it is not: which key, how long, what a repeat returns.
- `readOnlyHint`, `destructiveHint`, `idempotentHint` and the client's "are you sure" guard nothing. Guard here: a separate scope, a preview that returns a one-time token the second call must carry, a limit per call and per period.
- Return the new state, not `{ "ok": true }`.

## Who is calling

Accept only tokens issued for this service (audience checked, else 401); never pass the caller's token to another API. Start with read scopes and ask for more with `403 insufficient_scope`. No `*` scope. A session id is not a login. Limits per caller class: `rate-limiting.md`.

## Do not expose it when

It cannot be undone, previewed or traced; the answer holds data the caller may not keep; a fixed script would do; there is no identity, limit and audit log yet; or no set of real tasks measures it (`ai-engineering` evals).
