---
name: fine-tuning
description: 'Pattern: Fine-tuning, the last resort, eval-gated against the prompted baseline'
kind: ai-pattern
pack: ai-engineering
---

# Pattern: Fine-Tuning

> **Hard rule:** the last step, not the first. Train only when a measured gap stays open after the prompt, examples, retrieval and a better model were tried, and ship only when the trained model beats the best prompted one on cases it never saw. Never train facts in: they change, they leak, and nobody can delete them.

## The ladder

1. A clear prompt with a schema.
2. Two to five good examples.
3. Retrieval, when it lacks facts.
4. Another model, or more reasoning.
5. Training, with the number each step above reached written down.

**It buys** a steady style or format, a narrow skill, a shorter prompt, or a small cheap model doing one job as well as a large one. **It does not buy** fresh facts, permissions, or fewer inventions.

## Where it can be done

Check today, on the provider's own page: hosted training comes and goes. OpenAI closed its self-serve fine-tuning API on 2026-12-15 (its deprecations page, read 2026-12-23), so do not plan on it. Other routes are an open-weights model with LoRA, or a cloud that still offers it. Ask what happens to a trained model when its base model is shut down.

## Data

- Hundreds of right examples beat thousands of rough ones. A person checked each one.
- Same form as in production: same system text, same tools, same kind of input.
- Hard cases and right refusals too, not only the easy middle.
- Personal data and secrets removed first: a trained model can repeat them, and an erasure request then means training again. Check that you may use the data this way.
- **Split by source** (customer, document, conversation), not by row. Then prove no training row is near an eval case.

```yaml
# runs/invoice-lora-03/manifest.yaml: enough to do it again, or to say why it is worse
base_model: <id and revision>
method: { type: lora, rank: 16, epochs: 3, lr: 1.0e-4, seed: 7 }
data: { train: data/invoice@4f1c2ab, rows: 1240, split_by: customer_id, overlap_with_eval: 0 }
eval: evals/invoice@91be03d
scores:
  best_prompt: { field_exact: 0.91, cost_per_1k: 4.10 }
  this_run: { field_exact: 0.95, cost_per_1k: 0.60 }
rollback: gateway route invoice-extract -> best_prompt
```

- **LoRA** first: small, cheap, easy to undo. Full training only when LoRA was measured and fell short.
- Loss falling on training rows proves nothing. The eval set decides.
- Release like any model change: behind the gateway, a small share first, a way back. Then check again on fresh inputs, since they drift.
- Count the whole price: labelling, training, hosting that is paid while idle, and doing it all again at the next base model.

## What goes wrong

| Seen | Fix |
|---|---|
| training with no score for the prompt | `try-prompt-baseline-first`, `add-baseline-eval-gate` |
| product facts or prices in the training rows | `move-knowledge-to-rag` |
| eval cases in the training file | `fix-train-eval-leakage` |
| "model-final-2" and no manifest | `version-model-dataset-eval` |

**Closure verbs:** `try-prompt-baseline-first`, `move-knowledge-to-rag`, `add-baseline-eval-gate`, `fix-train-eval-leakage`, `version-model-dataset-eval`.

Gate: `ai/patterns/evals.md`. Judged by `@ai-feature-reviewer`.
