---
name: agent-design
description: 'Pattern: an LLM agent or tool loop, how much freedom it gets, its limits, its tools and when a person decides'
kind: ai-pattern
pack: ai-engineering
---
<!-- generated-from: templates/packs/ai-engineering/ai-patterns/agent-design.md
     Do not hand-edit: edit the source, then validate-pack-consistency.sh --recopy-apply. -->

# Pattern: Agent Design

> **Hard rule:** use an agent (the model picks the next step) only when fixed steps cannot do the task. Every loop has a limit on steps **and** on tokens, money or time, set in this repository. Every tool that writes, deletes, pays or sends passes a check in code before it runs, and does nothing the second time.

**Take the lowest rung that works:** one call with a schema; a fixed chain; a router and a `switch`; a loop with read-only tools; a loop with tools that act, behind a gate. If you can draw the steps before the run, it is not a loop.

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

- `stopped` tells the user what was done and what was not; it is never shown as success.
- A framework's own default can be thousands of steps: set the limit yourself. A sub-agent spends from the parent's budget.
- `fit` keeps the system text and whole pairs of tool call and result.
- A job that can be delivered twice keeps `runId` and the steps already done.
- **Tools:** few, since two that overlap are chosen wrongly. The description says when not to use it. No free `url`, `sql` or `command`. The user's and tenant's id come from the session, never from the model's arguments. An error is an answer the model can read; a long result is cut, with a note.

## When a person decides

Reading the user's own data: nobody. What can be undone: log it, offer undo. Money, delete, a message to someone outside, production: show the exact action, wait for yes, run exactly that.

**Closure verbs:** `downgrade-to-workflow`, `add-tool-gate`, `add-loop-budget`, `add-context-compaction`, `make-tool-error-recoverable`, `validate-tool-args`, `add-human-gate`, `dedupe-tool-effect`.

Finds these: `llm-gateway-audit` §L. Designs one: `@agent-loop-architect`.
