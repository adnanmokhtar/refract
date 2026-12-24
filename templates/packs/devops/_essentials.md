---
track: devops
purpose: CI/CD pipelines, container images, and deployment workflows.
essentials:
  agents: [devops-architect, ci-reviewer, deployment-engineer, platform-engineer]
  commands: [add-ci, dockerize, deploy-stage, rollback-deploy, devops-audit, devops-fix]
  skills: [pipeline-integrity-scan, pipeline-cache-scan, release-integrity-scan, deploy-safety-scan, container-build-scan, compose-scan, progressive-delivery, gitops-audit, release-security, monitor-deploy]
  rules: [devops-principles]
  ai-patterns: [deployment, cicd-pipeline]
---

# Devops: essentials

What `/setup-project --minimal` copies; standard mode copies the whole pack.

- The two reviewers grade the detectors' rows for `/devops-audit` and `/devops-fix`, and `@deployment-engineer` decides `/deploy-stage`'s result.
- `/deploy-stage` and `/rollback-deploy` ship together: the first one's S1 comes from the second one's dry run.
- All eight detectors, because `/devops-audit` opens any of them for proof, and `/add-ci` and `/dockerize` check their own output with two. `release-security` runs what `release-integrity-scan` §5 asks for; without `monitor-deploy` no deploy can be GREEN.
- `ci-graph.py` comes with the repo baseline.

**When you edit this list:** a command that waits for an agent or skill needs that agent or skill here too.
