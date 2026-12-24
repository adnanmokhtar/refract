---
name: check-business-coverage
description: "Use when asked to check that people can cancel, undo, resend, unsubscribe, delete their account or export their data, or whether a feature is finished before launch. Finds actions with no undo, an undo no screen offers, sends with no resend, and dead ends after an error."
kind: skill
pack: business
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: check-business-coverage

The action is built as the feature; its undo is left for later. People then meet a subscription with no cancel, an invite with no revoke, a long export with no status, an expired link with no way to ask for another. So list every action a person can take, then look for the way back.

## Run it

- **About 60 files or fewer, or no Bash:** read them whole, note everything wrong, then put each question to them. "Words" are search terms.
- **Larger:** from the repo root, `OUT=<folder outside the repo> bash <this skill's folder>/scripts/check-business-coverage.sh <server root>... --web=<client root>`. Group N feeds §N. Exit 3 (nothing searched) and `BLOCKED` (that group not searched) are never "none found".
- Open one stack page, for the stack you found: `references/typescript.md`, `references/python.md`, `references/ruby.md`, `references/php.md`, `references/jvm-go-dotnet.md`. For mail and payment services, also `references/providers.md`.
- The script writes `$OUT/routes.tsv` (method, path, line), using the product or backend pack's route reader when installed. `scripts/pair-routes.py` then makes `pairs.txt` (no undo seen) and `apionly.txt` (undo no screen calls). Routes it could not read: pair them by hand, one controller at a time, and say so.
- `ai/business-flows.md` and `ai/users-and-personas.md` add declared cycles and roles; absent, say so and go on from the routes. Accounts, subscriptions, payments and invites first; admin screens last.
- **By hand:** a table of resource · action and its line · who can take it · undo route · screen that offers it.

## Classes

Answer each at every place it applies, in every service: one hit does not finish a class. **Safe** clears a place. **Proof** names a row of [`proof-oracles.md`](../../../../snippets/proof-oracles.md): grep the number in the `proof-oracles/` folder beside it, never open a whole file.

**§1 CY-1, high: is there an action with no undo?** For each create, invite, subscribe, connect, share or start, look for the undo under the resource, on the settings and account screens, and under another name (archive, close, void, a flag on PATCH). Words: `Post(`, `Delete(`, `cancel`, `revoke`, `disconnect`. **Safe:** a command that leaves nothing behind; irrevocable by nature or policy (signed, filed, paid out); a legal hold; a provider's portal the app links to; an admin undo for an admin action. **Proof V478:** do, undo, and check the state is back.

**§2 CY-2, high: does the undo exist but on no screen?** Whose screens call it? Is it the person who took the action, or only an admin or the API? Words: the undo's path in the client code. **Safe:** another client calls it (mobile, admin app, a generated client). **Proof V478:** as that role, reach it from the screen that shows the resource.

**§3 CY-3, medium: is there a send with no resend, or a job with no status?** For each invite, verification, reset, code or receipt: can the person ask again, with a rate limit, without typing everything again? For each export, import or bulk job: is there a status and a notice at the end? Words: `sendInvite`, `sendVerification`, `resend`, `queue.add`, `status`. **Proof V478:** send, lose it, resend; start a job, follow it to the end.

**§4 CY-4, high: does marketing mail lack one-click unsubscribe?** Campaigns, newsletters and promotions need both `List-Unsubscribe` and `List-Unsubscribe-Post: List-Unsubscribe=One-Click` (RFC 8058), and a POST address that works without signing in. Words: `sendMail`, `campaign`, `newsletter`, `List-Unsubscribe`. **Safe:** receipts and resets; a mail service that adds the headers (read its docs or a captured message). **Proof V483:** capture a real message, assert both headers, POST with no session.

**§5 CY-5, high: can people delete their account and take their data?** From the web app, by themselves or by a request with a stated time limit; the export in a form a machine reads. Kept financial records are right (`ledger-scan` §8). Cite GDPR Art. 17 and 20 when the EU is served; country unknown: Unconfirmed. Words: `deleteAccount`, `closeAccount`, `gdpr`, `exportData`. **Proof V484:** export gives the file; after deletion sign-in fails and personal data is gone.

**§6 CY-6, medium: does an error leave no next step?** For each expired or used link and code, is there "send me another"? After a declined card, a retry or another method? Words: `expired`, `invalid token`, `declined`. The screen is unproven without a walk: Unconfirmed. **Proof V478:** force the error, then finish the cycle.

## Keep or drop

A hit is a finding only when production reaches the line (not a test, seed or finished migration); a real role can take the action on a live screen or route; no other layer stops it; and the proof fired, or you can cite both the rule and the line that breaks it. Else it is **Unconfirmed**, with the check that settles it. Refute each with [`refute-before-report.md`](../../../../snippets/refute-before-report.md) and the cleared cases in [`precedents/business.md`](../../../../snippets/precedents/business.md).

Not graded here (one line each, tagged with the owner, or `owner pack not installed`): a screen's own error, empty and loading states (ui-ux `ui-state-scan`); account deletion inside a mobile app (mobile `store-compliance-scan`); routes nobody calls (product `feature-surface-scan`); who may cancel or refund (security). In this pack: whether the state may move back `lifecycle-scan`, records a deletion must keep `ledger-scan` §8, how a flow feels `@business-auditor`.

## Report

Per finding: the action's `file:line` · §, `BIZ-` id, severity · who can take it · where the undo was searched · the fix in the project's own routes and screens.

End with the counts (candidates, findings, unconfirmed, refuted) and **every** §, §1 to §6: `checked (hits → findings)`, `N/A (why)`, `blocked (group)`, `→ owner (n)` or `Live, unreviewed (n)`.

## Stop

- A high or critical row is not confirmed until a second reader, given the `file:line` and the proof but not your reasoning, has tried to refute it. Alone, do it and tag it `self-verified`.
- "No undo" needs the search written down: routes under the resource, client folders, settings and account screens.
- Never a bare tick: each pair carries the path that makes it true, or `MISSING (searched …)`, `PARTIAL (why)`, `NOT WALKED (why)`.
- Critical only with the law or policy named, and where it applies.
- Walk only with `--live=<url>`, never production, with test accounts (`@business-auditor` does it: owner, member, viewer, other tenant, signed out). Without it every walk row stays in the count as `NOT WALKED (no --live)`.
- What is irrevocable, who owns an undo and a deletion time limit are the owner's decisions: name them and stop.
