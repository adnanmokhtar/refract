---
name: container-build-scan
description: "Checks a Dockerfile, Containerfile, entrypoint or image before it ships: no SIGTERM, root user, a healthcheck that never passes, unlocked install, wrong libc, stale base. Not compose files (compose-scan) or CVEs (release-security)."
kind: skill
pack: devops
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: container-build-scan

Find the image that builds green and fails when it runs. Judge the **stage that ships**: the last `FROM`, or the `target` its CI, compose or bake file names, with all it inherits through `FROM <stage>`. Builder stages count only for §3 to §5 and §7. Read-only.

**About 40 files or fewer: read every Dockerfile, entrypoint and ignore file whole, with the CI, compose and manifest lines that build or run them, and put each class to them.** Larger: `bash <this skill's folder>/scripts/container-build-scan.sh <root>`; the group number is the class, `0a` says who builds what, `R` is security's to grade. Another target: `awk -v T=<stage> -f "$SCAN/chain.awk" <file>`, and the same with `facts.awk`. `INHERIT-EXTERNAL` and `PID1-INHERITED` are settled by `crane config <image>`.

A finding names both ends: the instruction, and who builds, stops or waits on it.

## Classes (the number is the §)

1. **The user that ships** (medium). An `ARG` declared only before the first `FROM` is empty inside a stage, so `USER ${APP_USER}` is root. A named user under `runAsNonRoot: true` with no `runAsUser` stops the pod: use a number. Root itself is security's finding; say it here when the author did not mean it.
2. **PID 1 and signals** (high for a server or worker). Shell-form `CMD`, `npm`/`pnpm start`, `sh -c "a && b"`, or an entrypoint with **any** exit path that does not `exec`: SIGTERM never arrives, the stop takes 10 s and a kill. Safe: `tini`, `--init`, compose `init: true`, a shell-form single command on Alpine. The handler is `deploy-safety-scan` §5. V231.
3. **Layer order and the ignore file** (low to medium). `<file>.dockerignore` beside the Dockerfile wins; otherwise only the one at the **context** root is read. It must leave out `.git`, `.env*`, `node_modules`. V236.
4. **Lockfile not enforced in the build** (medium to high). `pnpm install` without `--frozen-lockfile`, `yarn` without `--immutable`, `uv sync` without `--locked`, `cargo build` without `--locked`. CI's `CI=true` does not reach `RUN`, and `ENV CI=true` did not freeze pnpm 9. Safe: the flag on a continued line, `enableImmutableInstalls` in the project's config. V236.
5. **A RUN that fails and passes** (medium). A heredoc of several commands with no `set -e`, a pipe with no `pipefail`, an `ARG` a stage never declares again, `cd` in its own `RUN`. V237.
6. **A healthcheck that can never pass** (medium, high when it blocks a start). Is its program in the shipped base (slim has no `curl` or `wget`, Alpine has busybox `wget`, distroless no shell)? Its port the one the app listens on? Its path a real route? Kubernetes ignores it, so a missing one there is a nit. V238.
7. **Base, platform, libc** (medium, high when it cannot start). End of life; another major than `.nvmrc`, `engines` or CI; modules, a virtualenv or a binary built on musl and copied to glibc or the reverse; CGO into `scratch`; a constant `--platform` where nodes are mixed. A floating tag is right when a bump bot covers **this** folder. V239.
8. **What should not ship** (low to medium): dev dependencies from a stage that never prunes, compilers, `chown -R` after a copy (every byte twice). A generated client (`node_modules/.prisma`) belongs. V240.
9. **Build checks** (low to medium): a second `CMD` or `ENTRYPOINT` cancels the first; `apt-get update` alone. V237.
10. **Reproducible, and size.** Only where a document claims reproducible builds or SLSA 3: a tag base, no `SOURCE_DATE_EPOCH` or no `rewrite-timestamp` breaks the claim; report it at the claim. Size only against a recorded baseline (`THR-IMAGE-GROWTH`). V242, V243.

## Prove it

[`proof-oracles.md`](../../../../snippets/proof-oracles.md) § DevOps by number; build under a scratch tag, never push, remove it after. None of these is a pass: `docker build --check` when the base does not resolve (it hides every warning), hadolint `DL1000` (that file was not scanned), no daemon (`blocked (no docker)`). Settled cases: [`precedents/devops.md`](../../../../snippets/precedents/devops.md) § 29 to § 41. No fix deletes a healthcheck, adds `USER root` or silences a rule.

## Output

One line per finding, one word per class, all ten:

```
apps/api/Dockerfile:31  high  §2 PID 1  <stage, base, what happens and when>. Fix: <the change>. Proof: <read | V231 result>
unconfirmed: <Dockerfile:line>  <the missing link, and the command that settles it>
§1 none · §2 1 found · … · §10 no claim · routed to security: <n> · not run: hadolint (<why>)
```

A high row needs a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do that pass last and mark it `self-verified`.
