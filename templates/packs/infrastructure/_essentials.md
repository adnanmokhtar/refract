---
track: infrastructure
purpose: Kubernetes, IaC and edge infrastructure design, review, audit and fix.
essentials:
  agents: [infra-architect, k8s-reviewer, infra-reviewer]
  commands: [k8s-generate, infra-audit, infra-fix]
  skills: [k8s-render-scan, k8s-availability-scan, k8s-wiring-scan, k8s-api-version-scan, iac-state-scan, iac-lifecycle-scan, dr-audit, serverless-reliability-scan, iac-cost-scan, edge-reliability-scan, dns-tls-lifecycle-scan, network-exposure-audit, k8s-audit]
  rules: [infra-principles]
  ai-patterns: []
---

# Infrastructure: essentials

What `/setup-project --minimal` copies; standard mode copies the whole pack.

- `/k8s-generate` waits for the verdict of `k8s-reviewer`, so that agent is here. `infra-reviewer` judges the rows that are not Kubernetes.
- `/infra-audit` opens any of the twelve detectors for proof, and `k8s-audit` for a live cluster. `k8s-render-scan` makes the render the other Kubernetes detectors read.
- `iac-lifecycle-scan` holds `blocks.awk` and `plan-joins.jq`, which `iac-state-scan`, `dr-audit`, `serverless-reliability-scan` and `iac-cost-scan` call: it stays while they do.

Left out of minimal on purpose: `kubernetes-architect` (needed once a cluster exists), `provision-tier`, `cost-audit`, `audit-iam`, `tf-plan-review`, `admission-policy`, both patterns.

**When you edit this list:** a command that waits for an agent or skill needs that agent or skill here too.
