# ai/audits/

Dated, point-in-time audit artifacts. Read for historical context; don't edit them after they ship — they're snapshots.

## What goes here

- `YYYY-MM-DD-tenant-isolation.md` — adversarial cross-tenant tests + findings.
- `YYYY-MM-DD-security.md` — output of a `/security-audit` run.
- `YYYY-MM-DD-dependencies.md` — output of `/deps-audit` (vulns, outdated, unused, bundle impact).
- `YYYY-MM-DD-perf-snapshot.md` — load-test results, baseline numbers.
- `YYYY-MM-DD-frontend-i18n.md` — translation gaps.
- `YYYY-MM-DD-frontend-a11y.md` — WCAG 2.2 conformance report.
- `YYYY-MM-DD-coverage-gap.md` — which modules have <X% test coverage.
- `YYYY-MM-DD-business.md` — output of `/audit-business` (missing cycles, broken flows, incomplete impl).
- `YYYY-MM-DD-tech-debt.md` — backlog of debt items with cost estimates.

## How to use

- After running an audit command/agent, save the output here with today's date.
- Reference the most recent audit from `ai/status.md` ("Last security audit: 2026-04-24, see audits/").
- Quarterly: review prior audits to track whether issues were closed or rotted.
- After a major release: snapshot a fresh audit so you have a "v1.0 baseline" to compare future audits against.

## Naming convention

- The name its command gives, else `YYYY-MM-DD-<audit-type>.md`: the `*-fix` commands and the next audit look for `*-<audit-type>.md`.
- Multiple audits same day: append `-N` (e.g., `-2`).
- Re-run of same audit: NEW file, don't overwrite. History matters.

## Lifecycle

- Keep audit files indefinitely while they fit in repo size budget.
- Beyond ~50 files: archive older ones to a separate repo or cloud storage; leave a manifest here.

## Empty?

This folder is empty until the first audit runs. Trigger one with the right command for your stack:
- `/security-audit`
- `/tenant-leak-audit`
- `/deps-audit`
- `/coverage-gap`
- `/audit-business`
