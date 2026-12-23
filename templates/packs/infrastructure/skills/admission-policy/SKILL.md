---
name: admission-policy
description: "Use when asked to make a Kubernetes cluster refuse unsigned images, mutable tags or privileged pods, or to write Kyverno, Sigstore policy-controller, Gatekeeper or ValidatingAdmissionPolicy rules. Writes the policies and the test that proves each one rejects."
kind: skill
pack: infrastructure
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: admission-policy

Signing an image (devops `release-security`) means nothing until the cluster **refuses** an unsigned one. `k8s-generate` sets good defaults, but a hand-written manifest skips them. This skill writes the rules nobody can skip. Each says what it enforces and the message a rejected workload gets.

## Stops

- **Never the user's cluster.** Proof runs on a scratch kind cluster, with `KUBECONFIG="$SCAN/kind.kubeconfig"` on the same line: a server dry run still reaches the API server. Reading the installed engine (`explain`, `api-resources`) needs a `--context=<ctx>` the user confirmed in this session. Applying to a real cluster is the user's step, through their pipeline.
- **Never write a policy field from memory.** Check it with `kubectl explain <kind>.<field>` on the installed engine and version. A deprecated field works today and stops at the next upgrade.
- **Never a placeholder or a wide signer.** `subject` names the project's real CI workflow; a loose pattern verifies nothing.
- A policy left in `Audit` or `warn` is said out loud, with who chose it. It blocks nothing.

## 1. Pick the engine

Use the one installed. None: recommend Kyverno.

| Engine | Verifies signatures with |
|---|---|
| Kyverno | `verifyImages`, keyless |
| Sigstore policy-controller | `ClusterImagePolicy` |
| Gatekeeper | constraint templates and an extra verifier such as `ratify` |
| ValidatingAdmissionPolicy (built in from 1.30) | cannot: pod shape only |

## 2. Write the policies

**Signature.** Only images the CI signed:

```yaml
apiVersion: kyverno.io/v1
kind: ClusterPolicy
metadata: { name: verify-image-signatures }
spec:
  rules:
    - name: check-cosign-signature
      match: { any: [{ resources: { kinds: [Pod] } }] }
      verifyImages:
        - imageReferences: ["<registry>/*"]
          failureAction: Enforce
          attestors:
            - entries:
                - keyless:
                    issuer: "https://token.actions.githubusercontent.com"
                    subject: "https://github.com/<org>/<repo>/.github/workflows/<file>@refs/heads/main"
```

Add `attestations:` when `release-security` also makes an SBOM or provenance.

**Digest.** Reject a tag: `validate.pattern` with `image: "*@sha256:*"` for containers, init containers and ephemeral ones. The mode goes on the **rule** (`validate.failureAction`); `spec.validationFailureAction` is deprecated.

**Pod security.** The namespace label `pod-security.kubernetes.io/enforce: restricted`, plus a rule for what it does not cover: a writable root filesystem.

**Egress.** Point at `k8s-generate`'s default-deny policy, which also blocks `169.254.169.254`; the code side is security `ssrf-scan`.

## 3. Roll out

Run `Audit` first on a cluster that already has workloads, read what it would reject, exclude system namespaces and the ingress controller **by name**, then switch to `Enforce`. `k8s-api-version-scan` §3 tells you which of the repo's own workloads fail. Signature checks need the registry and the transparency log; a closed network needs a mirror.

## 4. Prove it

On the scratch cluster, with the engine at the cluster's pinned version: a signed image is admitted, and an unsigned one, a tag and a privileged pod are each **rejected with the policy's message**. Offline: `kyverno apply policies/ --resource unsigned-pod.yaml` fails. No scratch cluster: `blocked (no scratch cluster)` with the commands written out. Never say "images are verified" without a rejection.

## Output

```
admission-policy: <cluster or namespace>, engine <name version>
  policies/<file>  Enforce  <what it requires, issuer and subject>
Rejected: <case> "<message>" · Admitted: <case> · blocked: <why>
```

Used by security `@security-auditor` for supply chain and misconfiguration; `k8s-audit` reports what drifts afterwards.
