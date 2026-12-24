# Precedents: DevOps (pipeline, cache, release, deploy, containers, compose)

The verifier opens this for a delivery candidate ([`refute-before-report.md`](../refute-before-report.md) § 4). Proofs:
[`proof-oracles.md`](../proof-oracles.md) § DevOps. Platform defaults: [`ci-platform-semantics.md`](../ci-platform-semantics.md). A match
clears the candidate only when shown with a `file:line`, a `ci-graph.py` row or a `gh api` line; the **Flips** evidence brings it back.
Numbers are stable.

## The claim, restated

> When **[a failing test, a second push in a deploy, a re-run, SIGTERM, a cold start of N replicas]** reaches **[the job, deploy step,
> PID 1, runner or service at file:line]**, it **[lets a red build merge / ships what was not tested / races a deploy / drops work /
> leaves no rollback target]**, proven by **[the oracle]**.

First: does the workflow run on the trigger that matters, is this the Dockerfile stage CI builds, the compose file production loads?
A settings row with no token is `UNREADABLE`, a build row with no docker is `blocked`: Unconfirmed, never checked.

## Posting rules

1. **An attacker path** (injection, cache poisoning, secret exposure) goes to the security pack, or is tagged `owner pack not installed`.
2. **Masked test, lint or a11y commands** belong to testing and code-quality; this pack adds whether the check is required.
3. **Probe, grace and resource fields** are infrastructure's; liveness on a shared dependency is performance's.
4. **A line the diff did not touch** is Pre-existing and never blocks.
5. **A shared unit** (reusable workflow, base stage, template) is one finding with N call sites.
6. **A settings finding cites the API line.** 403 or 404 is unreadable, not absent.

## Pipeline

7. **Masking on a job that is not required and leads to no deploy** is clear, once the rules API was read. Flips: required, or a deploy ancestor.
8. **`always()` on cleanup, notify, or an aggregator that checks each result** is clear. Flips: the job deploys or publishes.
9. **Path filters behind an `always()` aggregator** are clear. Flips: a filtered workflow emits a required check, which stays pending.
10. **An aggregator is the finding** when it lacks `always()` or tests only `!= 'failure'` (a cancelled job passes).
11. **`timeout-minutes` cannot sit on a `uses:` caller job.** Look in the called workflow.
12. **`continue-on-error` on a declared experimental leg** is clear. Flips: a supported leg.
13. **`|| true` on repeatable cleanup** is clear. Flips: it hides the gate itself.
14. **A pipe under CircleCI's default shell, `PIPESTATUS`, or `grep -q` as a condition** is clear.
15. **Cancelling superseded PR runs** is intended. Flips: a deploy, `terraform apply`, migration or publish is cancelled.
16. **Retry on runner failure only** is clear. Flips: `retry` on any failure, or around tests.

## Release

17. **Declared independent versions** are not a split source. 18. **`changeset publish` and `--skip-existing` skip on purpose.**
19. **A manifest list is one digest;** an immutable tag is addressable. Flips: a mutable tag deploys.
20. **A static site built per environment** from one commit with public config only is clear. Flips: a server image.
21. **`--ignore-unfixed` PASS means "nothing fixable",** not "no vulnerabilities".

## Deploy

22. **Migrate on boot is clear with one replica and a locking runner,** or a release phase. Replicas come from the render. Flips: a second replica, an autoscaler, a runner with no lock.
23. **A GitOps CI that only commits manifests** has the controller's health check as its gate.
24. **Previews need no reviewer or gate.** Flips: production credentials, data or namespace.
25. **Workers need in-flight jobs to finish on SIGTERM,** not a `preStop` sleep.
26. **Platform variables (`PORT`, `CI`) are declared;** a schema checked at boot declares its keys.
27. **Kill switches are not stale flags.** 28. **A canary on synthetic load is a gate** when its check can fail.

## Containers and compose

29. **No HEALTHCHECK on a Kubernetes-only image** is a nit; it counts where compose, Swarm or ECS gate on it.
30. **Distroless has no shell:** the app's own binary, or an orchestrator probe.
31. **A floating minor tag with a bump bot** beats a digest nobody updates. 32. **Apt version pins** only if the repo claims reproducible builds.
33. **Read the base image's user:** nginx-unprivileged, distroless nonroot, bitnami are not root; `node` is.
34. **`COPY . .` after the manifest install** with a good `.dockerignore` is right.
35. **Shell-form CMD on alpine** with one command gets SIGTERM; on Debian it waits 10 s and dies (137).
36. **`SIGQUIT` for nginx, `SIGWINCH` for httpd** are their graceful signals. 37. **A numeric `USER`** is what `runAsNonRoot` can check.
38. **Builder stages count for build classes only** (secret args, unpinned fetch, loose lockfile). 39. **Image size is judged against its own baseline.**
40. **A dev-only compose file** drops one level. Flips: a deploy script loads it.

## Tools and versions

41. **A tool that errored or read nothing is NOT-RUN:** a hadolint parse error, trivy with 0 targets, zizmor SARIF (always exit 0), poutine without `--fail-on-violation`.
42. **Helm 4 renamed `--atomic` to `--rollback-on-failure`.** Read the installed major.
43. **GitHub's default shell is `bash -e` with no pipefail;** an explicit `shell: bash` adds it.
44. **YAML 1.1 reads `on:` as `true`,** so a script that looks up `on` sees no triggers.
45. **`act` does not settle** concurrency, environments, OIDC or the merge queue. 46. **One green run proves no gate:** seed a failure.

## From measured runs

47. **`process.on(signal)` over a list that awaits the close** is a shutdown handler. Flips: it exits first, or omits SIGTERM.
48. **A migration Job applied alone, then waited on,** is right. Flips: applied with the Deployments, not waited on, or never deleted.
49. **Applying a Service, NetworkPolicy or RBAC** has no rollout to wait on. 50. **A migrate call in a test job** touches its throwaway database. Flips: a shared connection string.
51. **A flag on in staging and off in production** is the ramp. Flips: production is ahead, or a non-boolean differs.
52. **Installing Argo CD or Flux itself** is not out-of-band. Flips: a namespace a CD target owns.
53. **`ENV CI=true` does not freeze an install;** only `--frozen-lockfile` does. This never clears.
54. **A write after `VOLUME` survives under BuildKit.** Flips: the legacy builder.
55. **A tool cache keyed on its config or version** is right. Flips: it holds the dependency tree.
56. **A download cache under a lockfile install** (`npm ci`) is speed only. Flips: a hit skips the install.
57. **An image HEALTHCHECK satisfies `service_healthy`.** Flips: compose disables it, or its binary is missing.
58. **Redis as a pure cache on an anonymous volume** is Hardening. Flips: sessions or queued jobs live there.

## Do not dismiss with

"The deploy has `needs:`" (with `always()` it runs anyway) · "exec form, so signals work" (not as PID 1 with no handler) · "the scan passed" (on the digest
that was pushed?) · "roll back to the previous tag" (mutable, or pruned).
