---
name: monitor-deploy
description: "Use when asked to watch a deploy that just went out, or to confirm a rollback recovered. Polls health, readiness, error rate and latency against the previous version for a set time; a breach that lasts goes to /rollback-deploy with its evidence."
kind: skill
pack: devops
allowed-tools: [Read, Grep, Glob, Bash]
---

# monitor-deploy

Say GREEN only from signals you read, never because the deploy command exited 0. Every line cites the probe, the value it returned and the limit it was held to. `/deploy-stage` calls this after a deploy and `/rollback-deploy` after a revert; a person can call it on a deploy already under way.

## Inputs

- **Health address** and expected status (200): from the project's deploy notes, the readiness probe or the Dockerfile. Find it, do not assume `/health`.
- **Window**: 5 minutes; `--watch=<duration>` up to 60.
- **Limits**: error rate 0.5 %, p95 latency 20 % over the baseline, every replica ready.
- **Baseline**: error rate and p95 of the previous healthy version.
- **Source**: the platform's status and events, the metrics backend, the logs.

## Steps

1. Resolve the inputs.
2. Wait for readiness, with a limit: `kubectl rollout status deploy/<name> --timeout=<grace>`; Compose `docker compose ps`; a platform's own status.
3. Poll health through the window: `curl -fsS -o /dev/null -w '%{http_code}' "$HEALTH_URL"`.
4. Each interval, read error rate and p95. A breach counts after it lasts 60 s; a shorter one is a flap: write it down and keep watching.
5. Read the logs for errors, restarts, out-of-memory kills and crash loops.
6. **A breach that lasts goes to `/rollback-deploy`**, with the last 50 log lines, the values and the events. Hand over the evidence, not a target: that command decides which version is healthy and whether going back is safe. If it halts, a named halt is the right outcome. Then watch the recovery the same way.
7. The window ends with no lasting breach: GREEN, with the numbers.

## Halt

- No health address or readiness signal: ask for one. No successful probe in the window: never GREEN.
- No baseline: hold to the fixed limits and say so; never invent a drift figure.
- Never report a number you did not read, or conclude from logs alone.

## Output

```
monitor-deploy: web @ abc1234 (window 5m)
Readiness   3/3 ready (47s)
Health      /healthz 200 × 20/20
Error rate  0.08 %   (limit 0.5 %)
p95         149 ms   (baseline 152 ms)
Logs        no error, no restart
Result: GREEN | RED (<breach, since when>; handed to /rollback-deploy) | INCOMPLETE (<signal not read>)
```
