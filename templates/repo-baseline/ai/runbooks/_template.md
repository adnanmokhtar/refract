# Runbook: <Name>

<when this runbook applies — 1-2 sentences>

## Pre-conditions

- <state requirement>
- <permission required>
- <tool installed>

## Procedure

1. <step — exact command if shell>
   ```bash
   <command>
   ```
   Expected: <what you should see>

2. <step>

3. <step>

## Verification

- <check 1 — exact command + expected output>
- <check 2>

## Rollback

1. <step>
2. <step>

## Common failures

- **<failure mode>** — <recovery steps>
- **<failure mode>** — <recovery steps>

## Time + risk estimate

- Typical duration: <minutes>
- Risk level: low | medium | high
- Off-hours required? yes | no

## Related

- ADR-<NNNN> — context for why this procedure exists
- Pattern: `ai/patterns/<X>.md` — code-level pattern this operationalizes
- Alert: <alert that fires when this is needed>

---

**Using this template:** copy it to `ai/runbooks/<name>.md`. Run it end to end once before an incident depends on it, and correct it after every run whose steps changed.
