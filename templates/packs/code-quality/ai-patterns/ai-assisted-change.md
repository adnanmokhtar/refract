---
name: ai-assisted-change
description: How a change written by a model gets safely into this repo. The comprehension check, project conventions, checking what an agent reports, and keeping corrections.
kind: ai-pattern
pack: code-quality
---

# Pattern: AI-Assisted Change

Read this when a model wrote the change and you decide what must be true before it merges.

**Why more than usual care:** DORA's 2025 report on AI-assisted development found that delivery speeds up, and stability falls where tests, version control habits and fast feedback were weak before the volume rose (<https://cloud.google.com/blog/products/ai-machine-learning/announcing-the-2025-dora-report>). So the safety net comes first. "Tests once the feature lands" removes it at the worst moment.

## The comprehension gate

**If you cannot explain the code, it does not merge.** A non-trivial change carries a five-field brief, written and checked by `change-brief` (`.claude/skills/change-brief/SKILL.md`), which `/pre-commit` and `/review-changes` run. It proves the author understands. It is not the review, and it does not replace tests, types or starting the app.

## The conventions problem

A model writes what is common in the world, not what is right here. A generic pattern that does not match its neighbours is rejected, even when it works: that is how a codebase ends up with two ways to do everything.

When it keeps happening, fix the input: `ai/conventions.md` or `.claude/codebase-profile.md` is not being read, or does not say it.

In existing code, ask for a change to what is there, not for a new function:

```text
Better: "Change createOrder to refuse an empty cart, the way createInvoice does."
Worse:  "Write a function that validates carts."
```

## Verifying agent reports

An agent can write a good summary of something that did not happen. Check:

- **Did the tests run?** Look for the command and its output, not the sentence.
- **Is the change in `git diff`?**
- **Was a step skipped?** A skipped step reads the same as a passed one. No failure shown is not a check.
- **Do its citations exist?** Open two. Check that a new package or API is real and in the installed version.
- **Were tests changed to pass?** Read the test diff first.

A report may claim only what something in the run shows. The rest is `UNVERIFIED`, with the reason.

Model mistakes look plausible, unlike a beginner's. Trust running it over reading it. Never lower the bar because there is more to review.

## Capturing corrections

Write a correction to `ai/dynamic/feedback-learned.md` when you make it, so the next session does not need it again. `/learn-from-task` turns repeated ones into rules.
