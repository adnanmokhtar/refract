---
purpose: Canonical closing section for read-only REVIEW / feedback commands (review-changes, design-review, security-audit, db-audit, perf-audit, a11y-audit, i18n-audit, threat-model, migration-review, audit-*). These commands produce FINDINGS the user must act on by hand — so the review is not finished until it ends with a clear, ordered "What to do next" to-do list. Sibling to actionable-next-steps.md (which routes DEFERRED findings of FIX-commands into follow-up slash commands); this snippet orders the FINDINGS THEMSELVES into a fix-list.
---

# What to do next — review action-plan contract

Every read-only review **ends with a section titled `## What to do next`**: its findings as one numbered list, in the order to do them, so nobody assembles their own.

## Required shape

```markdown
## What to do next  (do these in order)

MUST FIX — <gate consequence, e.g. "merge is blocked until these are done">:
1. <path>:<line> — <one-line issue in plain words>.
   Fix: <concrete fix — snippet / command / named pattern>.
   Verify: <test name or command that proves it's fixed>.
2. ...

SHOULD FIX — fix now unless you have a reason not to:
3. <path>:<line> — <issue>.
   Fix: <fix>.

OPTIONAL — safe to defer:
4. <path>:<line> — <issue>.
   Fix: <fix>.

Then:
5. Re-run `/<this-command>` — confirm the verdict / report comes back clean.
6. Run `/learn-from-task` to capture what was learned.
7. <ship step — open the PR / proceed with the change>.
```

## The rules

1. **One sequence**, numbered straight through: every blocker, every request, every nit.
2. **Each step stands alone.** `Fix:` is concrete, never "consider X". `Verify:` is required on every MUST FIX.
3. **Clean run, one line:** `What to do next: No blockers — clear to proceed. Optional: <nit> at <path>:<line>.`
4. **No new advice:** only findings that already passed the command's own proof.
5. **Better done by another command:** the step is a paste-ready slash command ([`actionable-next-steps.md`](actionable-next-steps.md)).
6. **A remedy that is a decision** ([`decide-before-change.md`](decide-before-change.md) § 1, its exemptions included) reads `Decide first:` in place of `Fix:`, with the options, each
   with effort, gain and label, leaving it among them unless § 4 there drops it. A key already decided in any store (§ 9 there) is listed as decided
   (`left as is — <date>`, or `picked: <option>`), not raised again.
7. **Nothing it did not fix stays in the report alone**: a finding left there comes back months later as a customer's card. Prepare the board cards
   (`/task add <this report>`, one per finding or one for the list; `/task` § *Add mode*) and ask the person once whether to file them. Never file on your own. The report records
   `Filed: <card links>` or `Not filed — <who>, <date>`.

## Chat findings shape

For findings printed in chat; a report file keeps its command's own format.

```markdown
1. src/billing/invoice.service.ts:42 — <class> · <mechanism: the symbol or value at fault, what goes wrong, and when>.
   Fix: <concrete fix>.
   Verify: <the test or command that proves it>.
```

1. **The line opens with the finding's own site**, after at most a list marker, bold or a severity word. The site is the line that is wrong (the handler, the faulty branch), not the file
   that loads or calls it, nor the function's first line.
2. **Class and mechanism are on that same line**, never a headline with the mechanism under it.
3. **Evidence from other files never opens a line:** a line that opens with a path, or with a bare member such as `order.total`, reads as a new finding. "The schema declares it at
   `config/schema.ts:7`", not the reverse.
4. **One finding per root cause per site.** Sites are merged only when the cause **and** the fix are the same: two health checks that fail for different reasons are two findings.
5. **Something missing** (a key no doc names, an event nothing fires) opens on the line that declares it; the place it is missing from is evidence.
