# Infrastructure pack: stack assumption

A container runtime, an orchestrator sized to the team, infrastructure as code reviewed in pull requests, a secret manager, managed stores for state, a registry whose digests can be pinned.

Examples lean on Kubernetes, Terraform and AWS. On another platform read:

| K8s + Terraform + AWS (illustrated) | ECS + CDK | Docker Swarm + Compose | Nomad + Consul | Cloud Run / Fly Machines | Substitution source |
|---|---|---|---|---|---|
| `Deployment` / `Service` / `Ingress` | `TaskDefinition` + `Service` + `ALB` | `docker-compose.yml` `services:` | Nomad `job` HCL | provider-native deploy | service deployment |
| `livenessProbe` / `readinessProbe` / `startupProbe` | ELB target-group health-check | Compose `healthcheck:` | Nomad `check` block | provider-native probes | health checks |
| `HorizontalPodAutoscaler` | ECS target-tracking policy | `docker service scale` (manual) | Nomad autoscaler | provider auto-scaling | autoscaling |
| `NetworkPolicy` (default-deny) | Security Group rules | overlay network isolation | Consul service intentions | provider firewall | network policy |
| `ConfigMap` + `Secret` (KMS-backed) | SSM Parameter Store / Secrets Manager | Docker secrets (`/run/secrets/`) | Vault integration | provider secrets API | config + secrets |
| `PersistentVolume` (managed CSI) | EBS / EFS via task definition | named volume on a labeled node | Nomad CSI plugin | provider persistent disk | persistence |
| Argo CD / Flux GitOps | CDK deploy via pipeline | `docker stack deploy` from CI | Nomad pack deploy | provider deploy command | release flow |
| `trivy config` / `checkov` / `kube-linter` | `cfn-lint` / `cdk-nag` | Compose linter | Nomad validate | provider validators | IaC lint |

## Enforcement tooling

Check that a tool is still maintained before adopting it. **Dead, never run them:** `kubeval` (use `kubeconform`), `datree`, `tfsec` (use `trivy`), `terrascan`, `kubent` (it also contacts the current kube context when run bare). An old `#tfsec:ignore` is data (precedents/infrastructure.md § 55, § 57).

| Layer | Current default |
|---|---|
| Dockerfile | `hadolint`; layer bloat `dive` |
| Manifests: schema, policy | `kubeconform` against the target minor · `kube-linter`, `polaris`, `kube-score`, `kubesec` |
| Deprecated APIs | `pluto detect-files` on the render; always `--target-versions k8s=v<minor>`, since its default target is stale |
| Cluster CIS | `kube-bench` |
| IaC | `trivy config`, `checkov` (reads HCL and plan JSON differently, so a row names its input), `tflint` |
| Image CVEs | `trivy`, `grype`, blocking on critical (devops `release-security`) |
| Secrets in commits | `gitleaks`, `trufflehog` |
| Plan, then apply | Terraform Cloud, Atlantis or Spacelift; never a laptop |

The project's own names: `_extracted-idioms.md` and `_extracted-codebase.md § Infrastructure`. Tool facts: `references/<tool>.md` for Docker, Swarm, Kubernetes and Terraform.
