---
description: "Use when a decision waits on someone who is not here (legal, finance, a client, the owner): writes up to ten questions to send, each with what it changes, a date, and what happens if nobody answers. Not for the person in this session, for user research (/synthesize-research) or for a decision already made (/add-adr)."
kind: command
pack: product
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /to-questionnaire [<decision, or path to a brief / interview ledger>]

Writes a file you send, so that a person can answer without a meeting. It never answers for them: only their words count, or the default written beside the question. Silence is not a yes.

## 1. Settle first

- **One person, or one named role.** "The business" or "stakeholders": ask who, or stop. Two roles are two files.
- **What cannot be finished** without the answers: a brief, a spec, a prompt, an ADR.
- **The date**, and what happens then.

## 2. Collect, then cut

Take the open questions from what was given: the `DEFERRED` rows of an interview ([`interview-loop.md`](../../../snippets/interview-loop.md)), the brief's questions, the `fatal × high` rows of `ai/product/assumptions.md`. Then:

1. **Drop what the project already answers**: search the code, `ai/decisions/`, `ai/product/briefs/`. An ADR that settles it is cited, not asked again. Count these.
2. Drop a question whose answer changes nothing you can name.
3. Merge questions about one decision. Put first the one that settles most: its answer often removes others.

**More than 10 left: stop.** That is a meeting. Split by decision, or keep the ones that block.

## 3. Write the questions

Each has a reason, a form of answer and a default; one that lacks any of these is deleted.

- **One decision each.** "And" usually means two.
- **Neutral.** "We should refund to the card, right?" asks for agreement. Give the options and what each leads to; add "something else: what?" when the list may not be complete.
- **In their words**, from `ai/core/glossary.md`, not ours.
- **The default is what will really happen**, not a threat.

Save as `ai/product/questions/<YYYYMMDD>-<slug>.md`:

```markdown
# <Decision this unblocks> — questions for <name / role>

**Blocked artifact**: <path> — <what cannot be finished without these answers>
**Return by**: <YYYY-MM-DD>  ·  **Format**: reply in this file / in thread / 15-min call
**If unanswered by that date**: <what proceeds, on which default>

---

### Q1. <the question>

- **Why it is being asked**: <the decision it unblocks, one sentence>
- **What changes**: <option A → this happens> · <option B → this happens instead>
- **Answer shape**: pick one / a number / yes-no / a paragraph
- **If you do not answer**: <the default> — <its consequence>

> _Your answer:_
```

In the blocked file, replace each open question with `→ asked in ai/product/questions/<file>#Q<n>, due <date>, default: <x>`.

**When answers come back**, write each into the blocked file. When the date passes, the default applies and goes into `ai/product/assumptions.md` with an expiry: the project now carries it. An answer that settles the architecture becomes an ADR (`/add-adr`).

## 4. Output

```
## /to-questionnaire — <slug>
Recipient: <name / role>
Blocked: <artifact path>
Questions: <n> asked · <n> dropped (already answered in repo) · <n> merged
Return by: <date> — defaults stated for <n>/<n>
Written: ai/product/questions/<YYYYMMDD>-<slug>.md
Pointers written back into: <blocked artifact path>
Send it: <the one line to paste with the file>
```
