---
name: agent-design
description: 'Pattern: Agent Design, autonomy, tools, loop budgets, human-in-the-loop'
kind: ai-pattern
pack: ai-engineering
---

# Pattern: Agent Design

> **Hard rule:** use an agent (the model picks the next step) only when fixed steps cannot do the task. Every loop has a limit on steps **and** on tokens, money or time, set in this repository. Every tool that writes, deletes, pays or sends passes a check in code before it runs, and does nothing the second time.

## Take the lowest rung that works

1. One call with a schema.
2. A fixed chain: extract, check, summarise.
3. A router: classify, then a `switch`.
4. A loop with read-only tools.
5. A loop with tools that act, behind a gate.

Can you draw the steps before the run? Then it is rung 2 or 3.

## The loop

```ts
const budget = { steps: 12, tokens: 60_000, ms: 90_000 };
const started = Date.now();
let tokens = 0;
const seen = new Set<string>();

for (let step = 0; step < budget.steps; step++) {
  if (tokens > budget.tokens || Date.now() - started > budget.ms) return stopped("budget", state);
  const res = await gateway.complete({ messages: fit(messages), tools, signal });
  tokens += res.usage.total;
  if (res.stop === "complete") return done(res);
  if (res.stop !== "tool_use") return stopped(res.stop, state);          // cut or refused: run nothing

  const results = await Promise.all(res.toolCalls.map(async (call) => {
    const args = tools[call.name]?.schema.safeParse(call.args);
    if (!args?.success) return toolError(call, "arguments do not match the schema");
    if (!policy.allows(user, call.name, args.data)) return toolError(call, "not allowed");
    return run(call.name, args.data, { effectKey: effectKey(runId, call) });   // unique in the database: refund:<orderId>, else run + call id
  }));
  const print = fingerprint(res.toolCalls, results);                     // same call, same result: stuck
  if (seen.has(print)) return stopped("no progress", state);
  seen.add(print);
  messages.push(res.message, toolMessage(results));
}
return stopped("steps", state);
```

- `stopped` tells the user what was done and what was not. It is never shown as success.
- A framework has its own default, sometimes thousands of steps: set the limit yourself. A sub-agent spends from the parent's budget.
- `fit` keeps the system text and whole pairs of tool call and result, and sums up the old turns.
- A job that can be delivered twice keeps `runId` and the steps already done.

## Tools

- A name and description that say when to use it and when not. Closed schema, enums, no free `url`, `sql` or `command`.
- The user's and tenant's id come from the session, never from the model's arguments.
- An error is an answer the model can read: what failed, whether to try again. A long result is cut, with a note.
- Few tools. Two that overlap are chosen wrongly.

## When a person decides

| Effect | Gate |
|---|---|
| Reads the user's own data | none |
| Can be undone | log it, offer undo |
| Money, delete, message to someone outside, production | show the exact action, wait for yes, run exactly that |

## What goes wrong

| Seen | Fix |
|---|---|
| `while (true)`, or no limit passed | `add-loop-budget` |
| a refund tool with no key | `dedupe-tool-effect` |
| history that only grows | `add-context-compaction` |
| a tool that throws out of the loop | `make-tool-error-recoverable` |
| the same three steps every time | `downgrade-to-workflow` |

**Closure verbs:** `downgrade-to-workflow`, `add-tool-gate`, `add-loop-budget`, `add-context-compaction`, `make-tool-error-recoverable`, `validate-tool-args`, `add-human-gate`, `dedupe-tool-effect`.

Finds these: `llm-gateway-audit` §L. Designs one: `@agent-loop-architect`.
