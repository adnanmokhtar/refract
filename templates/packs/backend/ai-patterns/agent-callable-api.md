---
name: agent-callable-api
description: 'Pattern: Agent-Callable API Design — tool/endpoint descriptions as interface, unrepresentable-invalid input schemas, actionable errors, response size as a cost defect, retry-safety and server-side gates for a caller whose harness you do not control'
kind: ai-pattern
pack: backend
---

# Pattern: API called by an agent

> **Hard rule:** a tool or endpoint an autonomous caller uses says what it does, when to use it, when not to, and what it does not return; its input cannot express a wrong value; its errors say how to fix the call; its answer has a size limit; and what it can destroy is guarded on your side.

**When:** an MCP server, tool calling, or an API an agent drives without a person reading your docs. **Not for** private endpoints, or an agent whose loop you own (`ai-engineering` `agent-design.md`).

The caller sees only what travels: the description, the schema, the answer and the error. It keeps no memory of your docs, pays for every byte, and retries.

## The description

At least three or four sentences. The words that set it apart come first. Name the sibling to use instead. Say what is missing from the answer. Name parameters by type: `user_id`, not `user`. Names use `[A-Za-z0-9_-]`, at most 64 characters, one prefix style for all. Few tools: one `schedule_event` beats three calls; do not hide a delete and a list behind one tool.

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

A closed object, `required` listed, `enum` for a fixed set. The server still checks everything (`request-validation.md`). A missing field may be guessed by the caller, so its name must be plain. Use the platform's strict mode where it exists.

## The error

Three answers: what is wrong, what to change, is it worth a retry. `order_id "4021" not found; use an id from orders_search; retryable: false`. In MCP a failure the caller can fix is a normal result with `isError: true`, not a protocol error. The shape stays `error-handling.md`'s.

## The answer

A limit held in code, on every list and read; choose it from your own payloads. When you cut, say so, how many are left, and the call that gets them. Only useful fields; names beside ids; a yes or no question gets yes or no. A `concise` and `detailed` choice helps. MCP structured output is sent twice: count it.

## What it can destroy

- Safe to repeat, or says it is not: which key, how long, what a repeat returns.
- `readOnlyHint`, `destructiveHint`, `idempotentHint` are hints for the client. They guard nothing, and neither does the client's "are you sure". Guard here: a separate scope, a preview that returns a one-time token the second call must carry, a limit per call and per period.
- Return the new state, not `{ "ok": true }`.

## Who is calling

Accept only tokens issued for this service (audience checked, else 401). Never pass the caller's token to another API: use your own. Start with read scopes and ask for more with `403 insufficient_scope`. No `*` scope. A session id is not a login. Limits per caller class: `rate-limiting.md`.

## Do not expose it when

It cannot be undone, previewed or traced; it needs a judgement the caller cannot have; the answer holds data the caller may not keep; a fixed script would do; or there is no identity, limit and audit log yet.

## Detectors

1 one-clause description, no "when not" · 2 open or free-text input · 3 a fixable failure sent as a protocol error or 500 · 4 an error with no correction · 5 no size limit, or cut in silence · 6 a destructive tool guarded only by the client · 7 token passed on, or audience unchecked, or `*` scope · 8 no evaluation set of real tasks (`ai-engineering` evals). Prompt injection: `@llm-security-reviewer`.
