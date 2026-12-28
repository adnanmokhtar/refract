---
name: prompt-engineering
description: 'Pattern: prompts as code; order, schema output, stop reasons, repair, model parameters and versions'
kind: ai-pattern
pack: ai-engineering
---
<!-- generated-from: templates/packs/ai-engineering/ai-patterns/prompt-engineering.md
     Do not hand-edit: edit the source, then validate-pack-consistency.sh --recopy-apply. -->

# Pattern: Prompt Engineering

> **Hard rule:** a prompt is code: in git, with a version, and changed only with an eval run. Where the provider takes a schema, use it **and** check the result. Never pull data out of prose with a pattern. Instructions go in the system message; outside text goes in the user message, marked as data.

A chat answer that only a person reads needs no schema; the rest still holds.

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

- **Order:** role and task, rules, output form, examples, then the data that changes.
- **Schema:** closed objects, enums, and a way to say "not in the text" (`null`, `"unknown"`), or the model invents a value. A schema proves the form, not the truth: check totals, ids and dates against the source.
- **Repair:** at most two more tries, sending the error back. Then fail in a way the user sees.
- **Examples:** only when a measured case fails without them; two to five, unlike each other, none from the eval set.
- **Marks around outside text** help, but they are not a guard. The guard is what the code allows the answer to do (`@llm-security-reviewer`).

## Parameters and models

- Sampling values, thinking settings, prefilled answers and forced tools exist on some models and are a 400 on others: `prompt-audit` § `references/providers.md`. Let the gateway drop what a model refuses. Temperature 0 was never a promise of the same answer twice.
- One place holds the model id: pinned, checked at start against the known list, its shutdown date in the calendar. A model change is a code change with an eval run.
- The output cap must cover hidden reasoning where the model has it.

**Closure verbs:** `use-structured-output`, `split-system-user`, `add-output-schema`, `set-deterministic-params`, `remove-sampling-params`, `version-and-eval-prompt`, `add-stop-reason-check`, `validate-output-schema`, `pin-model-id`, `validate-model-config`, `fix-model-params`.

Finds these: `prompt-audit`. Near: `ai/patterns/evals.md`, `ai/patterns/llm-gateway.md`.
