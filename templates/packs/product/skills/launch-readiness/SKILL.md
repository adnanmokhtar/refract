---
name: launch-readiness
description: "Use when asked whether a feature or product is ready to launch, or how a launch will be judged: checks the success file (metric, counter-metric, baseline, owner, review date, rule, tried rollback), open risky assumptions, code owners, and scores 29 rules in bronze, silver and gold. Never passes a rule without evidence."
kind: skill
pack: product
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: launch-readiness

A launch nobody can judge is called a success. A checklist read by eye turns green because files exist. Here one script reads typed fields, and every rule prints a result **and** its evidence.

- `--feature=<slug>`: can this feature be launched and judged? `--repo`: the same rules for the whole repo. A repo run also scores **every** success file, because the feature rules are `N/A` at repo level.
- Results: PASS, FAIL, UNVERIFIED (why), NOT-INSTALLED (pack), N/A (why). Never PASS by default.
- Levels add up: silver needs every bronze and silver rule. Target: experiment and beta bronze, GA silver, gold when asked. Never a percentage.

## Run it

`bash scripts/launch-readiness.sh <root>` from this skill's folder; `SLUG=<slug>` for one feature, `EVIDENCE=<tsv>` for the rows of §7. It lists inputs, today's audit reports and leftover placeholders, then runs `readiness-score.py` with [`rules.json`](rules.json) (29 rules). Without evidence the owner rules read UNVERIFIED: that is right.

Without Bash: open **each** `ai/product/success/*.md`, one after another, and ask §2 to §5 of every field in it; then the assumptions table row by row; then the owners file against each path. Mark the score `NOT-RUN`.

The success file ends with `## Readiness fields`, one `key: value` per line, written by `/define-success`: stage, paths, metric, metric_event, counter_metric, counter_event, baseline, threshold, owner, review_date, decision_rule, rollback_record, emissions, and optionally query.

## Classes

### 1. Owner of the code (PRR-OWN-1)
An owners file in a place the host reads (root, `.github/`, `docs/`, `.gitlab/`, or `catalog-info.yaml`). For **each** path of the feature the **last** matching line names a person or team, not only a bot. High.

### 2. The success definition (PRR-LR-1)
Each field is a real value: no `<…>`, TBD or sample text. The baseline is a number **with the dates it was measured**. The owner is a person, not a team or group word. The review date is still ahead. The counter-metric is there. High.

### 3. The metric arrives (PRR-AN-2)
`metric_event` and `counter_event` are both fired by the code (`tracking-plan-scan` §2 and §5; a server event counts). With query access: 0 rows is NO-DATA, a newest row older than 48 hours is STALE, both FAIL. Without: `UNVERIFIED (no query access)`. High.

### 4. The way back was tried (PRR-RB-1)
`rollback_record` says where, when **and that it worked**: "we can revert" is not a record, a failed try is a FAIL. `emissions` lists what a revert cannot call back: emails, webhooks, exports. Medium.

### 5. The decision rule (PRR-LR-5)
A number, a date and a person, written before the result. "We will look at the data" is not a rule. Medium.

### 6. Risky assumptions (PRR-LR-6)
Each `fatal` and `high` row of `ai/product/assumptions.md`: `tested: <result>` or `accepted: <a person's name>`. For a feature every such row; for the repo those past their expiry. No file: UNVERIFIED. Medium.

### 7. Rows other detectors own
Read, never searched again. One TSV line per rule in this run (`rule`, `status`, `token`, `source`, `note`, separated by tabs); the script refuses a line for a rule it reads itself.

```
PRR-FL-1	PASS	Static	ai/audits/<today>-devops.md	DP §4: 0 rows on the feature's paths
PRR-AN-2	PASS	Run	cmd:event-inventory.py --plan=<file> exit=0
PRR-SEC-1	NOT-INSTALLED	UNVERIFIED		security
```

| Pack | Rules |
|---|---|
| product | FS-1, AN-2, AN-5, EN-1, TR-1 |
| devops | FL-1 kill switch, PD-1 canary, RB-2 rollback rehearsed |
| ui-ux, frontend, documentation | UX-1 states, I18N-1 translations, DOC-1 release note |
| security | SEC-1 open blocker or high |
| observability | OBS-1 to OBS-4, SLO-1, SLO-2, EB-1 |
| performance, database | TO-1 timeouts, MIG-1 reversible migration |

The report must be on disk and from today. Its line for the class must cover the feature's paths: a medium finding or worse is FAIL, `not run` is UNVERIFIED. The finding stays its owner's.

### 8. What only the outside can show
PRR-PERF-1 load test (no script: FAIL; a script and no recorded run: UNVERIFIED), PRR-DR-1 a measured restore, PRR-CAP-1 spare capacity. A folder is not a result.

### 9. The score
All 29 rules printed, `N/A` with its reason. FAIL at or below the target: bronze high, silver medium; above it Hardening. UNVERIFIED and NOT-INSTALLED at the target are open items: neither faults nor passes. An open item alone gives READY-UNVERIFIED.

## Prove it

Shapes: [`product-launch.md`](../../../../snippets/proof-oracles/product-launch.md) V422 to V426: `readiness-score.py --rule=<id>` exits 2 before, 0 after. Settled cases: [`precedents/product.md`](../../../../snippets/precedents/product.md) § 23 to § 30. A FAIL at the target is read again by someone else ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, tag it `self-verified`.

- No success file for the named feature: LR-1 FAIL, then `/define-success`. Never rebuild the definition from code.
- Never write a value nobody measured or decided, or change the evidence to pass. Never query with access the session does not have; never write into the repo.
- A change that cannot be undone (deleted data, sent messages): say so in the verdict.

## Output

```
<the script's table, all 29 rules>
Level reached: <level> · Gap to <target>: <rules>
Verdict: READY | READY-UNVERIFIED | NOT-READY (<n> failing)
<success file path:line>  high  §2 <field>: <what it says, why it does not count>. Fix: <who supplies it>. Proof: V422
§1 1 found · §2 none · … · §8 UNVERIFIED · §9 NOT-READY
```

One line per field that fails, each at its own line in the file. All nine sections get a state.
