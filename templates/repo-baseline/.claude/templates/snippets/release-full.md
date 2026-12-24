# /release: commands per platform, and a full plan

Read by `/release` when it builds a plan. The commands are a map: check each against the installed CLI's `--help`.

## Strategy, step and abort

| Platform signal | Strategy | Step command (each one is H3) | Abort (also H3) |
|---|---|---|---|
| Argo Rollouts `Rollout` with `strategy.canary` | canary with `AnalysisTemplate` | `kubectl argo rollouts set image <rollout> <ctr>=<image>@<digest>`, then `kubectl argo rollouts promote <rollout>` per paused step | `kubectl argo rollouts abort <rollout>` |
| Argo Rollouts `strategy.blueGreen` | blue-green, `prePromotionAnalysis` | `set image`, then `promote` after the preview analysis | `abort` (traffic stays on the active ReplicaSet) |
| Flagger `Canary` | canary driven by Flagger | the image change through the repo's GitOps path (Flagger owns the steps; this command watches `kubectl get canary`) | revert the image change; Flagger rolls back on failed analysis |
| Service mesh / Gateway API weights (Istio `VirtualService`, `HTTPRoute` `backendRefs[].weight`) | canary by weight | apply the rendered weight change for the step | weight back to 0 on the canary |
| Plain `Deployment` / Helm, no mesh | blue-green by Service selector, or rolling with `maxUnavailable: 0` | `helm upgrade --install … --atomic --wait --timeout <t>` / apply the green Deployment, then switch the selector | `helm rollback` / switch the selector back |
| AWS ECS with CodeDeploy | canary or linear deployment config (`CodeDeployDefault.ECSCanary10Percent5Minutes` family) | `aws deploy create-deployment …` | `aws deploy stop-deployment --auto-rollback-enabled` |
| AWS Lambda alias | weighted alias | `aws lambda update-alias --function-name <f> --name <alias> --routing-config AdditionalVersionWeights={<ver>=<w>}` | the alias back to the previous version, no routing config |
| Cloud Run | revision traffic split | `gcloud run services update-traffic <svc> --to-revisions=<rev>=<pct>` | `--to-revisions=<prev>=100` |
| Azure App Service | deployment slot + traffic routing | `az webapp traffic-routing set --distribution <slot>=<pct>`, then `az webapp deployment slot swap` | `az webapp traffic-routing clear`, swap back |
| Fly.io | `fly deploy --strategy canary` or `bluegreen` | the deploy itself | `fly releases` → redeploy the prior image by digest |
| Feature flag on a risky path (OpenFeature, LaunchDarkly, Unleash, …; `progressive-delivery` §4 lanes) | **flag ramp**: deploy dark, then ramp the flag | deploy with the flag off (one H3), then each ramp percentage in the provider (one H3 each) | flag off: the kill switch; faster than any artifact rollback |
| None of the above | rolling only | the platform's deploy | `/rollback-deploy` |

## A plan, whole

```
/release --run=20261019-refund-button-7c2e        (PLAN, nothing executed)

Release gate:
  G-R1 Verdict        PASS  verdict.json PASS (acceptance, signer verifier); gate-check --ci G0/G1/G15 PASS at 4f1a9c2
  G-R2 Baseline diff  PASS  G14 EXPLAINED: refunds/partial-refund (AC-004 changes_baseline) · G4 N-A (no perf entry in scope)
  G-R3 Staging proof  PASS  ai/runtime/deploys.md:41 staging ghcr.io/acme/api@sha256:9f2c… GREEN — PRODUCTION-GRADE
  G-R4 Rollback path  PASS  rollback-deploy --dry-run: rev 57 (GREEN, deploys.md:38) · R1 expand-only · R2 retained · R3 digest · R4 none
  G-R5 release.md     PASS  flag refund-v2 · migration 0042 expand-only · SLO checkout.success · metric refund_completed
  G-R6 SLO source     PASS  checkout.success 99.9 %/30d, Workbook set, fast factor 14.4 (burn-check exit 0)
  G-R7 Readiness      PASS  readiness-score --feature=refund-button exit 0 (silver)
  G-R8 Notes          PASS  ai/tasks/refund-button.md --stage=release holds (B1 go, the product owner 2026-10-18)

Strategy: flag ramp (refund-v2 guards the refund write; progressive-delivery §4 0 rows, §8 default false)
  Step 0  migrate      npx prisma migrate deploy (0042, expand)            H3   abort: none needed (additive)
  Step 1  deploy dark  kubectl argo rollouts set image api api=…@sha256:9f2c…   H3   abort: kubectl argo rollouts abort api
  Step 2  flag 1 %     provider: refund-v2 → 1 %                           H3   hold 10m · min 1,000 req
  Step 3  flag 5 %     …                                                   H3   hold 10m
  Step 4  flag 25 % · Step 5 50 % · Step 6 100 %                           H3   hold 30m at 100 % before close
Abort at any step: refund-v2 → 0 % (kill switch), then /rollback-deploy --env=production --to=rev 57 if the artifact must go
Analysis per step: PROMOTE / HOLD / ABORT as Phase 2, error budget 0.1 %, abort above 1.44 % canary error ratio

Result: PLAN: 7 H3 steps. Re-run with --execute to perform them one at a time.
```
