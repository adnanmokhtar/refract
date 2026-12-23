# FinOps pack: stack

Works on any provider. Two halves:

- **From the repository alone:** `/cost-review` and the detectors `guardrail-scan`, `allocation-scan`, `spend-path-scan`, `storage-growth-scan`, `egress-trace`, `candidate-pricing` (§4). They read Terraform, OpenTofu, CloudFormation, Pulumi, kustomize, Helm, workflows, runbooks and application code. Where a platform is made by hand (DigitalOcean, Hetzner, Fly, Render), the runbook is read as the infrastructure code.
- **From a billing export the person hands over:** cost per unit, ownership in money, commitments, the cause of a jump. One row per charge, whole months, tags included; daily rows for a jump. Without it each says `NOT-RUN (no billing export)`. Flow logs feed `egress-trace` §5 the same way.

No part calls a billing API, a cloud command or a cluster. No ripgrep, jq or python3: `NOT-RUN`, and the page is read by hand.

## The export

`unit-cost-probe/scripts/bill-lane.py` reads **FOCUS** CSV (<https://focus.finops.org>), and prints which header it read. AWS CUR 2.0 and Google Cloud go through `--profile cur2|gcp`, others through `--map`; those maps were never tried on a real export, so read `columns` first. FOCUS 1.3 was ratified 2025-12-05 and 1.4 was the latest release on 2026-10-19; check the site before quoting a version.

| Question | FOCUS column |
|---|---|
| what it really costs | `EffectiveCost` (spread, discounted); not `BilledCost`, never `ListCost` |
| which commitment | `CommitmentDiscountId`, `CommitmentDiscountStatus` |
| what is billed | `ServiceName`, `SkuId`; `PricingQuantity` is not `ConsumedQuantity` |
| who owns it | `Tags` with `ResourceId` |

Report in the names the project's own export uses. Every price carries its SKU or tier and a date.

**Kept in the project:** `ai/finops/unit-economics.md` (the tree and the expected cost), `attribution.md` (the tag policy and shared basis), `guardrails.md` (what is installed and proved).

**What goes stale:** provider behaviour marked "read <date>" in the skills and in `precedents/finops.md`.

**Who owns what.** This pack owns whether spend is bounded, heard, owned and priced. **infrastructure** owns idle and oversized resources (`/cost-audit`, `iac-cost-scan`), **observability** telemetry volume and where alerts go, **performance** cache headers and calls per row, **ai-engineering** the cost of one model call, **security** limits per user, **data-engineering** warehouse SQL, **distributed-systems** retries and fixed capacity, **business** revenue per unit. When an owner is not installed, the site is listed and tagged, never graded here.
