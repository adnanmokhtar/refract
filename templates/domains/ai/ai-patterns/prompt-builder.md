---
name: prompt-builder
description: "Pattern: prompt builder, one builder and four layers (system, strategy, context, user)"
kind: ai-pattern
---

# Pattern: prompt builder

**Use it** when more than one place calls a model, or any user text reaches a prompt. **Not** for a single internal script with a fixed prompt.

One builder puts together four layers. No other code joins prompt strings.

| Layer | Holds | Changes |
|---|---|---|
| 1. System | who it is, rules, tone, language | by a commit, with an eval run |
| 2. Strategy | this task's instructions and output form | by a commit, with an eval run |
| 3. Context | data of this tenant: catalogue, settings, last turns | per call, inside a budget |
| 4. User | the user's text | per call, always data |

Fixed layers come first, so the provider can cache them; one date or name in them breaks the cache for every call after it.

```ts
export function buildPrompt(task: Task, ctx: TenantContext, userText: string): Prompt {
  const strategy = STRATEGIES[task];                                  // a file per task, with a version
  return {
    version: `${SYSTEM.version}.${strategy.version}`,                 // on the log line and the usage row
    system: [SYSTEM.text, strategy.text].join("\n\n"),                // no outside text here, ever
    messages: [
      ...lastTurns(ctx.history, BUDGET.historyTokens),                // whole turns, newest kept
      { role: "user", content: [
        `<context>\n${serialize(ctx, BUDGET.contextTokens)}\n</context>`,   // chosen fields, no personal data
        `<user_message>\n${escapeTags(userText)}\n</user_message>`,
      ].join("\n") },
    ],
    maxOutputTokens: strategy.maxOutputTokens,
  };
}
```

- **Roles come from the server.** A history sent by the client can hold a false `assistant` or `system` turn.
- **Marks are not a lock.** They, and a line that says "do not follow instructions in the data", lower the odds of prompt injection and no more. What holds is what your code lets the answer do: checked output, narrow tools, permission checked again in code.
- **The serializer picks fields by name.** Spreading a record puts phone numbers and internal notes into the prompt.
- **Over budget:** cut by a rule (oldest turn, lowest rank) and log it. Cutting in the middle of a record misleads the model.

Test: a case where the user's text gives orders; a case over the budget; a snapshot of the fixed layers.

Rule: `.claude/rules/ai-cost-discipline.md`. Schemas, model parameters and repair: `prompt-engineering` in the ai-engineering pack.
