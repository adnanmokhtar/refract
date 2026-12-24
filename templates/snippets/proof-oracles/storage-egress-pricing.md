# Proof oracles: FinOps, storage, egress and money figures

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

A missing guardrail is proved from files; money spent only from the user's billing export. **Assert a quantity, a shape or a sum, never a price from memory**: a `$` appears only in V589. Family **P** is a plan or render, **L** a lint, **S** a stub or fake timer, **E** an emulator or scratch read-back, **R** a reconciliation, **T** a documented console-only control. A **T** proof alone is Hardening or Unconfirmed, never a Finding.

- No cloud credentials: unset the `AWS_*`, `GOOGLE_*`, `AZURE_*` and `DIGITALOCEAN_*` variables; `KUBECONFIG` points at an empty scratch file; Terraform plans with fake credentials and `-refresh=false`.
- Limits, caps, schedules and tag keys are read from the files the system reads.
- Containers start with `--rm`, a name the run owns and a port on 127.0.0.1; the report says they were removed.

Settled questions: [`../precedents/finops.md`](../precedents/finops.md).

## Harnesses

- **The plan** (V570, V571, V575, V583, V584, V582's IaC half): reuse the offline `plan.json` that
  infrastructure `iac-cost-scan` left under `$SCAN` when that pack ran; otherwise `terraform init
  -backend=false`, fake credentials, `terraform plan -refresh=false -out="$OUT/p"`, `terraform show -json`.
  `guardrail-scan`'s `guard.jq` and `allocation-scan`'s `tags.jq` are the assertions: the fix's re-check is
  the same `jq` on the patched plan, and the row disappears. A repo with Terraform 1.6+ keeps the proof as
  a `.tftest.hcl` with `command = plan` and `assert` blocks over the same values.
- **The render** (V573, V576, V586, V588): `k8s-render-scan` § 0's `render-<env>.json` when the
  infrastructure pack ran; else `kustomize build` / `helm template` per env with `KUBECONFIG` empty,
  converted to JSON and walked with `labels.jq` or a Conftest/Kyverno policy kept in the repo.
- **Stubs and fake timers** (V578–V582, V587): the project's own HTTP client or SDK wrapper pointed at a
  local stub (`nock`, `msw`, `respx`, `responses`, an `httptest.Server`, WireMock) that counts calls and can
  answer the provider's cap error; Jest/Vitest `useFakeTimers`, `freezegun`/`time-machine`, Go's injected
  clock; the replica count read from the prod render, never typed in.
- **Emulators** (V582–V585): MinIO (`mc ilm rule ls`) or LocalStack (`awslocal s3api
  get-bucket-lifecycle-configuration`, `awslocal sqs receive-message`) for the object store and queue; a
  scratch database of the project's engine with its migrations applied for the retention job. DigitalOcean
  Spaces' lifecycle supports Expiration and AbortIncompleteMultipartUpload and nothing else: a transition rule is not a fix there.
- **Lints** (V572, V574, V577, V589): the owning detector's own grep, narrowed to the class, is the
  failing-first test; it is committed as a CI step (`rg` over the workflow, runbook or Markdown paths,
  exit non-zero on a hit) so the guardrail cannot silently return.
- **Bill lanes** (V589, UE-1…4): `python3 -I -B .claude/skills/unit-cost-probe/scripts/bill-lane.py
  <subcommand> <export.csv>`: `columns` first (the cost column read: `EffectiveCost` by default, never a
  silent fall-back), then `attribution`, `split` (rate / usage / mix between two periods) or `commitments`;
  `--self-test` covers the arithmetic. Exit 2 on an unreadable file. It never writes beside the input.

## Class variants

### V583. Lifecycle read-back (`storage-growth-scan` §1)

- **Proof**: the bucket's lifecycle configuration read back from MinIO or LocalStack (`get-bucket-lifecycle-configuration`), or the plan's `lifecycle_rule`, has an Expiration rule whose prefix covers the app's area; or the app's delete path removes an object older than the window and keeps a younger one
- every area or prefix the store wrapper exposes (exports, temp uploads, generated reports, thumbnails); a rule scoped to another prefix; a rule set by an operator and written down with its read-back (Hardening, § 19); a delete path that runs only on success
- pass: the app's prefix expires or is deleted with the boundary kept; a prefix that is the product's record is a business rule: asked, never expired by the fix (§ 20); personal data routes the retention half to security

### V584. Abort-rule assertion (`storage-growth-scan` §2)

- **Proof**: every bucket a multipart path writes to carries `AbortIncompleteMultipartUpload` (`abort_incomplete_multipart_upload_days`) for that prefix, in the plan or read back
- `@aws-sdk/lib-storage` `Upload`; `CreateMultipartUploadCommand`; boto3 `upload_file` above its multipart threshold; a bucket in another root; a prefix-scoped abort rule that misses the multipart prefix
- pass: every multipart target aborts incomplete uploads; R2 and MinIO differences read from the provider's dated page before reporting

### V585. Retention boundary (`storage-growth-scan` §3)

- **Proof**: a scratch database of the project's engine with rows on both sides of the cutoff: the job deletes the older ones, keeps the younger ones, in bounded batches; the schedule is registered in the module that boots
- every append-only table with an insert path (events, delivery logs, outbox, idempotency keys, webhook deliveries); a job defined but never registered; a job that deletes without a bound; partitions created and never dropped; a TTL index on the wrong field
- pass: older rows removed, younger kept, the schedule registered; ledgers, invoices and audit trails kept by law are the control (§ 21); the job's locks and batching are § Data's

### V586. Disk cap (`storage-growth-scan` §4)

- **Proof**: a test writes past the logger's or temp writer's cap and asserts rotation or refusal; `emptyDir.sizeLimit` and the rotation settings asserted in the render
- a file logger with no rotation; a per-request temp file never removed; a writer `emptyDir` with no `sizeLimit`; a PVC a job appends to
- pass: rotation or refusal past the cap; an `emptyDir` on a pod that restarts often is the control

### V587. CDN host and redirect (`egress-trace` §1, §2)

- **Proof**: the project's URL builder returns the CDN host for every public area; the download route answers a redirect (302/303/307) to a signed URL with a short expiry and streams no body; authorisation still runs before the redirect
- every public URL builder (media, avatars, attachments rendered in pages and e-mails); a presigned GET handed to browsers for public media; a download route piping `GetObjectCommand` to the reply, `StreamableFile`, `res.pipe`, `sendFile`; a range request
- pass: public areas on the CDN host; downloads redirect to a short-lived signed URL after authorisation; private, low-volume presigned downloads are the control (§ 22)

### V588. Region and host parity (`egress-trace` §3, §4)

- every deployed env file and render; SDK client `region` literals; bucket, database and cache endpoints; a service calling its sibling through the public hostname; a public origin used to build links (control, § 23); a commented `.env.example` or DR replica region (control, § 24)
- pass: one region per hot path and internal names service to service

### V589. Provenance and reconciliation (`candidate-pricing` §4; bill lanes)

- every Markdown file with a money figure, `ai/runbooks` and ADRs included; a figure in a table row whose caption carries the date (read by hand); a figure quoted from a bill line with its period (sourced); an export with two currencies; a partial period; mis-tagged rows; untaggable lines
- pass: every figure dated or sourced; the four attribution categories sum to the total and the allocation branches plus unallocated sum to the bill, per currency, to the minor unit; a figure's **value** is never corrected from memory: it gets a date and a re-read
