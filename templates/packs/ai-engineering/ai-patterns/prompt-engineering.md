---
name: prompt-engineering
description: 'Pattern: Prompt Engineering, structure, structured output, determinism, versioning'
kind: ai-pattern
pack: ai-engineering
---

# Pattern: Prompt Engineering

> **Hard rule:** a prompt is code: in git, with a version, and changed only with an eval run. Where the provider takes a schema, use it **and** check the result. Never pull data out of prose with a pattern. Instructions go in the system message; outside text goes in the user message, marked as data.

**Use it** at every call. A chat answer that only a person reads needs no schema; the rest still holds.

## The shape

```ts
export const EXTRACT_PROMPT = { id: "invoice-extract", version: "7", system: `...` };

const res = await gateway.complete({
  feature: "invoice-extract",
  promptVersion: EXTRACT_PROMPT.version,       // on the log line, the usage row and the cache key
  system: EXTRACT_PROMPT.system,               // fixed text only, so the provider can cache it
  user: `<document>\n${text}\n</document>`,    // outside text, marked, bounded before this line
  schema: Invoice,                             // strict where the provider has it
  maxOutputTokens: 2_000,
  signal,
});
if (res.stop !== "complete") throw new IncompleteAnswer(res.stop);   // cut, refused, filtered
const invoice = Invoice.parse(res.json);                              // still checked here
```

1. **Order:** role and task, rules, output form, examples, then the data that changes.
2. **Schema:** closed objects, enums for closed sets, a way to say "not in the text" (`null`, `"unknown"`). Without one the model invents a value. A schema proves the form, not the truth: check totals, ids and dates against the source.
3. **Stop reason before parsing.** Each provider names it its own way; the gateway turns it into one word the caller must read.
4. **Repair:** at most two more tries, sending the error back. Then fail in a way the user sees.
5. **Examples:** only when a measured case fails without them. Two to five, unlike each other, none taken from the eval set.
6. **System and user:** marks around outside text help, but they are not a guard. The guard is what the code allows the answer to do (`@llm-security-reviewer`).

## Parameters and models

- Sampling values, thinking settings, prefilled answers and forced tools exist on some models and are a 400 on others. Read the page of the exact model, note the date, and let the gateway drop what a model refuses. Temperature 0 was never a promise of the same answer twice.
- One place holds the model id: pinned, checked at start against the known list, with its shutdown date in the calendar. A model change is a code change with an eval run.
- Let the cap cover hidden reasoning where the model has it.

## Version

The id and version travel with the call into the log, the usage row, the eval run and the answer cache's key. When quality drops on Tuesday, you can say which prompt was live on Tuesday.

## What goes wrong

| Seen | Fix |
|---|---|
| `match(/\{.*\}/s)`, `split("Answer:")` | `use-structured-output` |
| `JSON.parse(x) as T`, a default in place of a bad value | `validate-output-schema` |
| the text saved with the stop reason unread | `add-stop-reason-check` |
| a user's text joined into the system string | `split-system-user` |
| `temperature` sent to a model that refuses it | `remove-sampling-params` |
| the prompt edited in a settings page, no version | `version-and-eval-prompt` |

**Closure verbs:** `use-structured-output`, `split-system-user`, `add-output-schema`, `set-deterministic-params`, `remove-sampling-params`, `version-and-eval-prompt`, `add-stop-reason-check`, `validate-output-schema`, `pin-model-id`, `validate-model-config`, `fix-model-params`.

Finds these: `prompt-audit`. Near: `ai/patterns/evals.md`, `ai/patterns/llm-gateway.md`.
