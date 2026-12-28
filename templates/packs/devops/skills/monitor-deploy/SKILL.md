---
name: monitor-deploy
description: "Watches a deploy that just went out, or confirms a rollback recovered: polls health, readiness, error rate and latency against the previous version for a set time, and hands a breach that lasts to /rollback-deploy. Deploys nothing."
kind: skill
pack: devops
allowed-tools: [Read, Grep, Glob, Bash]
---

# monitor-deploy

Say GREEN only from signals you read, never because the deploy command exited 0. Each line cites the probe, the value and the limit it was held to. `/deploy-stage` and `/rollback-deploy` call this; a person can too.

- **Health address**: from the deploy notes, the readiness probe or the Dockerfile; do not assume `/health`. Expected status 200.
- **Window**: 5 minutes; `--watch=<duration>` up to 60.
- **Limits**: error rate 0.5 %, p95 at most 20 % over the previous healthy version, every replica ready. No baseline: the fixed limits, said; never an invented drift figure.

1. Wait for readiness with a limit (`kubectl rollout status deploy/<name> --timeout=<grace>`, `docker compose ps`, the platform's status).
2. Through the window, poll health, error rate and p95, and read the logs and events for errors, restarts, out-of-memory kills and crash loops. A breach counts after it lasts 60 s; a shorter one is a flap, written down.
3. **A breach that lasts goes to `/rollback-deploy`** with the last 50 log lines, the values and the events. Hand over the evidence, not a target: that command decides which version is healthy and whether going back is safe. If it halts, a named halt is the right outcome. Then watch the recovery the same way.

Halt: no health address or readiness signal, ask for one; no successful probe in the window is never GREEN. Never report a number you did not read, or conclude from logs alone.

```
monitor-deploy: web @ abc1234 (window 5m)
Readiness   3/3 ready (47s)
Health      /healthz 200 × 20/20
Error rate  0.08 %   (limit 0.5 %)
p95         149 ms   (baseline 152 ms)
Logs        no error, no restart
Result: GREEN | RED (<breach, since when>; handed to /rollback-deploy) | INCOMPLETE (<signal not read>)
```
