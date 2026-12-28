---
name: entitlement-consistency-scan
description: "Checks that plans, pricing and paid features agree: a pricing page that promises other limits than the code, a misspelled gate key, a paid feature nobody gates, plan names or price ids in code, lost subscriptions that keep access."
kind: skill
pack: product
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: entitlement-consistency-scan

One plan fact lives in up to five places: the pricing page, the billing setup, the catalog of keys, the gates, the screen. When two disagree, a customer pays for something they do not get, or gets it free.

A candidate is a finding when it is a **plan** fact (a price, a limit, an included feature, a key that gives access; not a rate limit or page size), **every source of it was read**, and no design choice explains it. `.claude/skills/money-facts/SKILL.md`, when it exists, is read first. Cite both ends.

## Run it

`bash scripts/entitlement-consistency-scan.sh <root>` from this skill's folder. Group 0 shows libraries, guards and catalogs; 1 the numbers; 2 the server and client keys side by side; 3 plan names; 4 how many gates each catalog key has (`CAT="<files>"` when it guessed wrong); 6 billing ids and events. Without Bash: the pricing page and its translations, plan files, seeds, every guard, every gate, checkout and billing webhooks.

**Make two tables before judging:**
1. **Facts**: each plan down, each limit, price and feature across, with every source that states it.
2. **Guards**: each guard, the keys it judges, and **what it answers for a key it does not know**. Two guards can share the keys: one key is judged by one of them.

Then take every gate, every catalog key and every pricing bullet in turn.

## Classes

- **§1 One fact, two values.** Page against gate against billing, for **every plan and every limit**, in every language of the page, "unlimited" included. Two lists of the same keys, equal today with no test between them: Hardening. Safe: old plans kept for old customers, a limit the terms explain, "10k" for 10,000. High for a price or paid limit; medium for a feature.
- **§2 A gate with an unknown key.** Letter for letter in the catalog its guard reads? Hyphen, underscore, plural. A guard that lets unknown keys pass makes a paid feature **free**: high. One that refuses makes it **dead**: medium. A key typed as the catalog's own union cannot be wrong: `controlled`.
- **§3 A plan name in a check** that decides a feature, on the server **or the screen**: the next plan loses it. Safe: the one map from plan to keys, seeds, labels, admin screens. Medium.
- **§4 A paid key with no gate.** Each key that is sold, and each feature the pricing page names: which server route refuses a plan without it? **Every** route that serves the feature, not the first. A permission is not an entitlement. Medium; high for a paid add-on.
- **§5 The screen offers what the server refuses.** Does the button, menu entry and page read the same key, or show how to upgrade? Safe: a key no tenant can lose; a refusal turned into an upgrade message. Medium.
- **§6 Billing wiring.** Medium; high when nothing takes access away.
  - A price or product id written in the code works in one mode only. Better: a lookup key, or an id per environment.
  - Stripe's entitlement summary event carries at most ten: does the handler read the next pages?
  - Does the handler **remove** what is no longer there? Downgrade, cancellation, failed payment: which event takes access away?

## Prove it

Shapes: [`product-tracking-and-plans.md`](../../../../snippets/proof-oracles/product-tracking-and-plans.md) V418 to V421. Settled cases: [`precedents/product.md`](../../../../snippets/precedents/product.md) § 18 to § 22.

- §2, §4, §5: one test over plan × key (what the server answers, what the screen shows, what the page says) settles every row at once. §1, §3 and the ids of §6: both lines read.
- §6 sync: more than ten features, then a cancellation, in test mode; no test key: `NOT-RUN (auth)`. A catalog kept at the vendor: compare with the repo's copy, and say so.
- A high row is read again by someone else ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, tag it `self-verified`.
- Which value is right, and any change to what a plan gives or costs, is the owner's answer: ask.

Another pack's, listed as `owner pack <x> not installed` without it: how a price is computed, business `pricing-rule-scan`; a feature hidden only on the screen, and two requests that pass one limit, security `@api-security-reviewer`, `logic-race-scan`; rollout flags, devops `progressive-delivery`.

## Output

```
<path:line>  high  §2 unknown key  <key> in <route or screen>: <who gets what>. Against: <catalog path:line>; guard <path:line> <passes | refuses> unknown keys. Fix: <…>. Proof: <run | both ends read | unconfirmed: test>
§1 checked (4 sources × 3 plans → 1) · §2 1 found · §3 none · §4 … · §5 … · §6 N/A (no billing library)
```

All six classes get a state: `checked (k → m)`, `controlled (<type or test>)`, `N/A (<why>)`, `blocked (<why>)` or `Live, unreviewed (n)`.
