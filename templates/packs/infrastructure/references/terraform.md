# Terraform / OpenTofu reference

Docs: https://developer.hashicorp.com/terraform/docs , https://opentofu.org/docs/ . Terraform has been under the BUSL licence since 1.6; OpenTofu is the open fork, and the two now differ. **Read the engine, `required_version` and `required_providers` from the repo**, never from this page.

## Root

```
infra/environments/<env>/{main,versions,backend}.tf  terraform.tfvars  .terraform.lock.hcl
infra/modules/<name>/
```

```hcl
terraform {
  required_version = "~> <minor in use>"
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> <major in use>.0" }
  }
  backend "s3" {
    bucket       = "<state-bucket>"        # versioned, private
    key          = "prod/terraform.tfstate"
    region       = "<region>"
    encrypt      = true
    use_lockfile = true                    # dynamodb_table locking is deprecated
  }
}
```

- One state per environment; production always in its own backend, never a workspace beside dev.
- Commit `.terraform.lock.hcl`: it makes the reviewed plan the applied plan. Modules by `?ref=<tag or sha>`.
- `for_each` over `count`: removing one item must not renumber the rest.

## Workflow

```bash
terraform fmt -check -recursive && terraform validate
terraform plan -out=tfplan -detailed-exitcode   # 0 none, 1 error, 2 changes
terraform show -json tfplan > tfplan.json       # for tf-plan-review; holds secrets, do not publish
terraform apply tfplan                          # exactly what was reviewed
```

Plan on the PR, apply from CI after merge, a person approves production. A scheduled plan with exit code 2 is drift: correct the code or the resource, never ignore it.

## Changing addresses and ownership

| Write | What happens |
|---|---|
| `moved` | the address changes, nothing is destroyed |
| `import` (1.5+) | a real resource comes under management, seen in the plan |
| `removed` (1.7+) | leaves state; the real thing **stays and is billed** |
| `lifecycle { destroy = false }` (Terraform 1.16, OpenTofu 1.12) | a destroy becomes a forget |
| `lifecycle { enabled = false }` (OpenTofu 1.11+) | the resource is dropped |

Two traps with `destroy = false`, measured on Terraform 1.16.5 and OpenTofu 1.13.1:
- A change that forces replacement plans `["forget","create"]`: the store is orphaned and a new **empty** one takes its place. It is no guard against replacement.
- Deleting the whole block plans a real `delete` on Terraform and a `forget` on OpenTofu.

`tf-plan-review` reads `actions` and `action_reason`.

## Secrets

- `sensitive = true` hides a value on screen only; it is still in state and in plan JSON.
- Better, where the versions have them: ephemeral resources, write-only `*_wo` arguments, or the provider's managed secret (`manage_master_user_password`). OpenTofu can encrypt state.
- `validate` does not catch an output of a sensitive attribute; `plan` does.
- Never in `.tfvars`.

## Guards on what holds data

- `prevent_destroy = true`, which also stops a forced replacement at plan time. It lives in the block, so deleting the block deletes the guard. It is ignored in `terraform test` cleanup from 1.14.
- The provider's own `deletion_protection = true` and a final snapshot. Check for `== true`: unset reads as null.
- `force-unlock` only after making sure nobody is applying.

Tag every resource with owner, environment, project and cost centre. Price a change on the PR (Infracost).

**Forbidden**: console edits of managed resources, one state for all environments, apply without a reviewed plan, `terraform destroy` on production outside an approved job.
