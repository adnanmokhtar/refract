---
name: fine-tuning
description: 'Pattern: training or fine-tuning a model, when it is worth it, the data, and the score it must beat'
kind: ai-pattern
pack: ai-engineering
---
<!-- generated-from: templates/packs/ai-engineering/ai-patterns/fine-tuning.md
     Do not hand-edit: edit the source, then validate-pack-consistency.sh --recopy-apply. -->

# Pattern: Fine-Tuning

> **Hard rule:** the last step, not the first. Train only when a measured gap stays open after the prompt, examples, retrieval and a better model were tried, and ship only when the trained model beats the best prompted one on cases it never saw. Never train facts in: they change, they leak, and nobody can delete them.

**It buys** a steady style or format, a narrow skill, a shorter prompt, or a small cheap model doing one job as well as a large one. **It does not buy** fresh facts, permissions, or fewer inventions. Write down the number each earlier step reached.

## Where it can be done

Check today, on the provider's own page: hosted training comes and goes. OpenAI closed its self-serve fine-tuning API on 2026-12-15 (its deprecations page, read 2026-12-28); models already trained there answer until their base model is shut down. Other routes: an open-weights model with LoRA, or a cloud that still offers it.

## Data

- Hundreds of right examples, each checked by a person, beat thousands of rough ones. Same form as in production, right refusals included.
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

- **LoRA** first; full training only when LoRA was measured and fell short. Loss falling on training rows proves nothing.
- Release behind the gateway, a small share first, with a way back. Check again later on fresh inputs, since they drift.
- Count the whole price: labelling, hosting that is paid while idle, and doing it all again at the next base model.

**Closure verbs:** `try-prompt-baseline-first`, `move-knowledge-to-rag`, `add-baseline-eval-gate`, `fix-train-eval-leakage`, `version-model-dataset-eval`.

Gate: `ai/patterns/evals.md`. Judged by `@ai-feature-reviewer`.
