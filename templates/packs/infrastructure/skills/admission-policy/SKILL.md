---
name: admission-policy
description: "Writes policies that make Kubernetes refuse unsigned images, mutable tags or privileged pods (Kyverno, Sigstore policy-controller, Gatekeeper, ValidatingAdmissionPolicy), and proves each one rejects. Not signing (release-security)."
kind: skill
pack: infrastructure
allowed-tools: [Read, Grep, Glob, Bash]
---

# admission-policy

A signature (devops `release-security`) means nothing until the cluster **refuses** an unsigned image. Each policy says what it enforces and the message a rejected workload gets.

## Stops

- **Never the user's cluster.** Proof runs on a scratch kind cluster, with `KUBECONFIG="$SCAN/kind.kubeconfig"` on the same line: a server dry run still reaches the API server. Reading the installed engine (`explain`, `api-resources`) needs a `--context=<ctx>` the user confirmed in this session. Applying to a real cluster is the user's step, through their pipeline.
- **Never write a policy field from memory.** Check it with `kubectl explain <kind>.<field>` on the installed engine and version.
- **Never a placeholder or a wide signer.** `subject` names the project's real CI workflow; a loose pattern verifies nothing.
- A policy left in `Audit` or `warn` is said out loud, with who chose it. It blocks nothing.

## 1. Pick the engine

The one installed. None: recommend Kyverno.

| Engine | Verifies signatures with |
|---|---|
| Kyverno 1.17 and later | `ImageValidatingPolicy`, keyless |
| Sigstore policy-controller | `ClusterImagePolicy` |
| Gatekeeper | constraint templates and an extra verifier such as `ratify` |
| ValidatingAdmissionPolicy (built in from 1.30) | cannot: pod shape only |

**Kyverno 1.20 (November 2026) no longer runs `ClusterPolicy`, `Policy`, `CleanupPolicy`, `ClusterCleanupPolicy` or the old `PolicyException`.** The objects stay in the cluster, not ready and **not enforced**; creating or changing one is refused, in the CLI too. The Helm upgrade stops and lists them unless `upgrade.acknowledgeLegacyPoliciesNotEnforced=true`: never set that to get past it. Write the `policies.kyverno.io/v1` kinds (`ValidatingPolicy`, `MutatingPolicy`, `GeneratingPolicy`, `ImageValidatingPolicy`, `DeletingPolicy`) and move old ones **before** the upgrade.

## 2. Write the policies

**Signature and digest.** Only images the CI signed, by digest:

```yaml
apiVersion: policies.kyverno.io/v1
kind: ImageValidatingPolicy
metadata: { name: require-signed-images }
spec:
  validationActions: [Deny]          # [Audit] admits and only records
  matchConstraints:
    resourceRules:
      - { apiGroups: [""], apiVersions: [v1], operations: [CREATE, UPDATE], resources: [pods] }
  matchImageReferences:
    - glob: "<registry>/*"
  attestors:
    - name: ci
      cosign:
        keyless:
          identities:
            - subject: https://github.com/<org>/<repo>/.github/workflows/<file>@refs/heads/main
              issuer: https://token.actions.githubusercontent.com
        ctlog: { url: https://rekor.sigstore.dev }
  validations:
    - expression: images.containers.all(image, image.contains('@sha256:'))
      message: image must be referenced by digest
    - expression: images.containers.map(image, verifyImageSignatures(image, [attestors.ci])).all(e, e > 0)
      message: image must be signed by the CI workflow
```

`images.containers` leaves out **init and ephemeral containers**: give each its own expressions. An image outside `matchImageReferences` is not checked at all, so a second rule refuses other registries. With an SBOM or provenance, add `verifyAttestationSignatures`.

**Pod security.** The namespace label `pod-security.kubernetes.io/enforce: restricted`, plus a rule for what it does not cover: a writable root filesystem.

**Egress.** Point at `k8s-generate`'s default-deny policy, which also blocks `169.254.169.254`; the code side is security `ssrf-scan`.

## 3. Roll out

On a cluster with workloads: `Audit` first, read what it would reject, exclude system namespaces and the ingress controller **by name**, then enforce. `k8s-api-version-scan` §3 names the repo's own workloads that fail. Signature checks need the registry and the transparency log; a closed network needs a mirror.

## 4. Prove it

On the scratch cluster, with the engine at the cluster's pinned version: a signed image is admitted, and an unsigned one, a tag and a privileged pod are each **rejected with the policy's message**. Offline: `kyverno apply policies/ --resource unsigned-pod.yaml` fails. No scratch cluster: `blocked (no scratch cluster)` with the commands written out. Never say "images are verified" without a rejection.

## Output

```
admission-policy: <cluster or namespace>, engine <name version>
  policies/<file>  Enforce  <what it requires, issuer and subject>
Rejected: <case> "<message>" · Admitted: <case> · blocked: <why>
```

`k8s-audit` reports what drifts afterwards.
