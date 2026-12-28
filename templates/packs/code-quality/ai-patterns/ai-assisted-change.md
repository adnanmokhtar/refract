---
name: ai-assisted-change
description: How a change written by a model gets safely into this repo. The comprehension check, project conventions, checking what an agent reports, and keeping corrections.
kind: ai-pattern
pack: code-quality
---

# Pattern: AI-Assisted Change

What must be true before a change a model wrote merges.

**The safety net comes first.** DORA's 2025 report on AI-assisted development: delivery speeds up, and stability falls where tests, version control habits and fast feedback were weak before the volume rose (<https://cloud.google.com/blog/products/ai-machine-learning/announcing-the-2025-dora-report>). "Tests once the feature lands" removes it at the worst moment.

## The comprehension gate

**If you cannot explain the code, it does not merge.** A non-trivial change carries the brief of `.claude/skills/change-brief/SKILL.md`, which `/pre-commit` and `/review-changes` check. It proves the author understands; it replaces neither the review nor the tests.

## The conventions problem

A model writes what is common in the world, not what is right here. A generic pattern that does not match its neighbours is rejected, even when it works. When it keeps happening, fix the input: `ai/conventions.md` or `.claude/codebase-profile.md` is not being read, or does not say it.

In existing code, ask for a change to what is there: "Change createOrder to refuse an empty cart, the way createInvoice does", not "Write a function that validates carts".

## Verifying agent reports

An agent can write a good summary of something that did not happen.

- **Did the tests run?** Look for the command and its output, not the sentence. **Is the change in `git diff`?**
- **Was a step skipped?** A skipped step reads the same as a passed one.
- **Do its citations exist?** Open two. A new package or API is real and in the installed version.
- **Were tests changed to pass?** Read the test diff first.

A report may claim only what something in the run shows. The rest is `UNVERIFIED`, with the reason. Model mistakes look plausible, so trust running it over reading it.

## Capturing corrections

Write a correction to `ai/dynamic/feedback-learned.md` when you make it. `/learn-from-task` turns repeated ones into rules.
