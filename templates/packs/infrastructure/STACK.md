# Infrastructure pack: stack assumption

This pack's rules, agents, skills, and patterns assume:

- **A container runtime** in production (containerd / Docker / CRI-O)
- **An orchestrator** chosen deliberately by team scale (Kubernetes / Docker Swarm / ECS / Nomad / Fly Machines / Cloud Run)
- **An IaC tool** (Terraform / OpenTofu / Pulumi / CDK / Crossplane) reviewed in PRs
- **A secret manager** (External Secrets Operator + AWS SM / Vault / GCP SM / Sealed Secrets)
- **A managed datastore** for stateful workloads (RDS / Cloud SQL / Aurora / Atlas / managed Redis), NOT container-local volumes
- **An image scanner** in CI (`trivy` / `grype`) blocking on critical CVEs
- **A registry** with digest-pinning enforcement

## Inline examples in this pack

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

Tools die faster than rules: check that each is still maintained before adopting it. Dead or replaced, so never run them: `kubeval` (use `kubeconform`), `datree`, `tfsec` (use `trivy`), `terrascan`, `kubent` (it also contacts the current kube context when run bare). Read an old `#tfsec:ignore` as data (precedents/infrastructure.md § 55, § 57).

| Layer | Current default | Notes |
|---|---|---|
| Dockerfile lint | `hadolint` | layer bloat: `dive` |
| K8s manifest schema | `kubeconform` | offline, against the target minor |
| K8s manifest policy | `kube-linter`, `polaris`, `kube-score` | static; `kubesec` for a risk score |
| K8s deprecated APIs | `pluto` (`detect-files` on the render, offline; `detect-helm` live, on a confirmed context) | always pass `--target-versions k8s=v<minor>`: the default target is stale |
| Cluster CIS benchmark | `kube-bench` | control ids are the citation |
| IaC misconfiguration | `trivy config` / `checkov` | checkov reads HCL and plan JSON differently, so a row names its input; plus `tflint` for provider-schema errors |
| Image CVEs | `trivy` / `grype` | blocking on critical; see devops `release-security` |
| Secrets in commits | `gitleaks` / `trufflehog` | pre-commit + CI |
| Plan-then-apply gate | Terraform Cloud / Atlantis / Spacelift | "plan reviewed → apply", never a laptop |

## Where stack-specific names live

The project's `_extracted-idioms.md` (orchestrator, IaC tool, registry, secret manager, ingress, autoscaler), its `_extracted-codebase.md § Infrastructure` (folders, environments, deploy path), and `references/<tool>.md` here for Docker, Swarm, Kubernetes and Terraform.
