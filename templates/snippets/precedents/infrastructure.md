# Precedents: Infrastructure (IaC, data safety, serverless, cost, Kubernetes, edge, DNS and TLS)

The verifier opens this for an infrastructure candidate ([`refute-before-report.md`](../refute-before-report.md) § 4). Proofs:
[`proof-oracles.md`](../proof-oracles.md) § Infrastructure. A match clears the candidate unless the **Flips** evidence is shown with a
`file:line`, a plan value or a run. Numbers are stable.

**An attacker path is not an infrastructure claim:** public buckets or databases, `0.0.0.0/0`, IAM and RBAC width, dangling DNS, secrets in
state, mutable tags go to the security pack through [`finding-verification.md`](../finding-verification.md), or are tagged `owner pack not installed`.

## The claim, restated

> When **[a node drain, zone loss, scale event, destroy, rollout, poison message, cert renewal, slow request]** happens, **[the resource
> or rendered object at file:line]** produces **[outage / data loss / a duplicate effect / cost, with its arithmetic]**, proven by **[the oracle]**.

First: is this overlay, workspace or values file the one that deploys? Versions come from files. A live row with no confirmed target is
`NO-DATA`, one with no docker is `blocked`: Unconfirmed. A dollar figure needs a bill line or a dated price page.

## Kubernetes

1. **No CPU limit is fine when requests are set.** Flips: noisy neighbours with no requests.
2. **No memory limit** counts only with no LimitRange. 3. **Probes on Jobs do not apply.** Flips: a worker disguised as a Job.
4. **A PDB on a DaemonSet means nothing.** 5. **`replicas: 1` on a leader-elected singleton** is intended. Flips: it serves requests.
6. **`replicas` omitted under an autoscaler** is right. 7. **Single-replica dev overlays** are clear. Flips: that overlay is production's.
8. **Zone spread on a one-zone cluster** means nothing; host spread does. 9. **`imagePullPolicy: Always`** is noise for digests.
10. **Job TTL is noise on CronJobs with history limits.** 11. **Two shallow identical probes** are low. Flips: liveness copies a dependency check.
12. **A removed API behind a `Capabilities` guard** is clear. Flips: an inverted guard.
13. **No checksum annotation** is clear with Reloader, a hash suffix or a versioned immutable name. Flips: Reloader is not installed.
14. **Argo `ignoreDifferences` on replicas** clears only with `RespectIgnoreDifferences=true`; alone, a sync still resets them.
15. **A LoadBalancer for the ingress controller** is intended.

## IaC, data, serverless

16. **Multi-AZ, replication, CMK everywhere on dev** are Hardening. 17. **Cross-region copies of every bucket** are noise unless the RPO asks.
18. **`skip_final_snapshot`, retention 0** are right on ephemeral stacks. Flips: the module default reaches production.
19. **A Lambda DLQ on an SQS-polled function** does nothing: it belongs on the queue. Flips: S3, SNS or EventBridge invokes it too. 20. **SQS without a CMK** is encrypted already.
21. **A replica or Multi-AZ is not a backup:** it repeats the `DROP`.
22. **A static instance size** is never a cost finding without utilisation and a bill line. 23. **NAT per zone in production** is intended.
24. **Lambda over 900 s and API Gateway over 29 s** can be valid (Managed Instances; a raised regional quota). Read the quota.
25. **`ignore_changes` on autoscaled fields** is right; `= all` is the finding. 26. **`count = x ? 1 : 0`** is not index churn. 27. **A module tag** is mutable: Hardening.
28. **`removed` or `destroy = false` leaves an orphan, not a loss.** Flips: a forced replacement makes an **empty** twin; deleting the block destroys on Terraform, forgets on OpenTofu.
29. **Caches with a rebuild path** need no backup. Flips: it holds the only copy, sessions or a queue.

## Edge, DNS, recovery

30. **SSE needs no buffering setting on ingress-nginx or Caddy.** 31. **Caddy redacts Authorization;** it does log the query string.
32. **`proxy_pass` to a ClusterIP name** needs no resolver. Flips: headless, ExternalName, or outside. 33. **Upstream keepalive is on by default from nginx 1.29.7.**
34. **gixy TLS rules on a plain listener** are noise; `missing_resolver` is real. 35. **nginx does not resend a POST once sent,** unless `non_idempotent` is set; Traefik only with `retryNonIdempotentMethod`.
36. **No CAA, no DNSSEC** are low; a CAA that omits the CA in use is high, so is DNSSEC whose key can be deleted. 37. **No etcd backup on a managed cluster** is clear.
38. **Object Lock in governance mode is not immutable.** 39. **A CNAME to CloudFront or an ELB** is not a takeover.
40. **"`nginx -t` passed" proves nothing** about retries, cache or routes; a Traefik typo turns the file's routes into 404s. 41. **Open egress** is noise unless policy asks.

## From real repositories

42. **The replica floor includes KEDA** (`minReplicaCount`, default 0) and Argo `Rollout`.
43. **A hand-bumped config revision** is a partial control. Flips: a config edited as a live lever.
44. **"No spread" is no guarantee, not "one node":** the scheduler spreads softly by default. Flips: an SLO, PDB or zone-loss rule needs one.
45. **A component installed by a runbook is in scope;** its chart defaults are its config. 46. **The drain time may be a constant in code.**
47. **Written temporary sizing** is accepted risk until its exit condition. Flips: production traffic has begun.
48. **Caddy `lb_try_duration` does not resend a write.** Flips: `lb_retry_match` names a write method.
49. **Stock `caddy validate` on a plugin build** fails: NOT-RUN, use the project's image. 50. **Pull-policy checks on SHA tags** are noise.

## Tools and versions

51. **Silent scanners are not a pass;** none reads nginx, Caddy, Traefik or compose. 52. **Plan and HCL scans disagree;** say which was read.
53. **A tool that read fewer objects than rendered is NOT-RUN for the rest:** kube-linter drops removed APIs, kubeconform `-ignore-missing-schemas` exits 0.
54. **kube-score and pluto assume old clusters;** pass the version. 55. **kubent is stale and contacts the ambient cluster.** 56. **`--dry-run=server` contacts the current context.**
57. **tfsec, terrascan, regula are retired.** 58. **`terraform validate` passes a sensitive provider attribute in an output;** only `plan` fails it.
59. **Unset `deletion_protection` is null:** assert `== true`. 60. **Helm 4 applies server-side:** a chart that sets `replicas` beside an autoscaler fails the upgrade.
61. **`preStop.sleep` is validated by the API; `exec: sleep` is not.** Do the arithmetic.
62. **Support dates are read at audit time:** ingress-nginx is retired; cert-manager 1.18 rotates keys by default.
63. **A version in a variable is a pin until read.** From outside the file: `UNREAD`. Flips: its source is `latest`.
64. **A recursive resolver shows the remaining TTL.** Ask the authoritative server. 65. **A probe through a CDN reads the CDN's certificate.**
66. **A CAA with only Let's Encrypt** blocks just Caddy's ZeroSSL fallback: low. 67. **`cidr_blocks` and `ipBlock` are references,** not allocations: never an overlap.

## Do not dismiss with

"We have Multi-AZ, so we have backups" (§ 21) · "the PDB says `minAvailable: 1`" (on one replica it blocks every drain) · "the restore was tested" (into what,
when, how many rows?) · "the plan only shows an update" (read `replace_paths`).
