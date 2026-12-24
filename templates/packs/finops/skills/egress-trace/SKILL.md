---
name: egress-trace
description: "Use when asked why data transfer costs so much, or to check that images and downloads go through the CDN. Finds public files served from the store itself, files streamed through the app, traffic between regions or out and back in."
kind: skill
pack: finops
allowed-tools: [Read, Grep, Glob, Bash]
---

# egress-trace

Traffic is billed by the path it takes, and the path is set by one address in one env file. Read the value that is **deployed**, not the example.

## Run it

`bash <this skill's folder>/scripts/egress-trace.sh <root>`. Each `== §…` line opens a group of places to read, not findings. Nothing under it: searched and empty. `NOT-RUN`: not searched. It needs the `unit-cost-probe` folder beside it (shared script). `RUN=<folder outside the repository>` keeps the tables, `DIRS="a b"` narrows the search.

**About 40 files or fewer, or no shell:** read every file whole, put each class to it, mark it `checked (manual)`. For each public area: the code that builds the URL → the variable → its value in each deployed env file or overlay. For each service-to-service call: the same, plus the default in the code.

## Classes

(`EG-n` = §n.)

**§1 Public files from the store** (medium for media at volume, else low). The URL builder returns the bucket's own host in the deployed environment, or signs a URL for public media. `*.digitaloceanspaces.com` is the store, `*.cdn.digitaloceanspaces.com` the CDN; for S3, a CDN host. Safe: a few private downloads on signed links. → the CDN host in the deployed env. V587

**§2 File bytes through the app** (low; more for large exports). A handler reads an object and streams it to the caller: `GetObjectCommand` or `get_object` with `StreamableFile`, `reply.send(stream)`, `StreamingResponse`, `send_file`. It pays traffic and CPU for each byte. Safe: the check must run on every range, and volume is small and stated. → authorise, then redirect to a signed URL that lives a minute. V587

**§3 Between regions** (medium on a hot path). A client, endpoint, bucket, database or queue whose region is not the deploy region. Read defaults in code and `region_name` too. Safe: a commented example; a copy for disaster recovery named in an ADR. → every region from the deploy's env. V588

**§4 Out and back in** (low). One service calls another by its public name, so each call passes the load balancer and is billed as outgoing traffic. Check code defaults as well as manifests. Safe: a name used to build links or e-mails; an outside probe; a third party's callback. → the internal service name. V588

**§5 Flow logs** (rows, not findings; only when the person gives `--flow-logs`). `FLOW_LOGS=<folder> INVENTORY=<file: cidr, component, zone, tab separated>`, which you write from the subnets in the infrastructure code: `flow.py` prints bytes per pair and boundary. It reads the AWS default format. For each top pair: how it happens, bytes the fix removes, what it gives up (same zone means less availability). Use whole weeks; transfer belongs to a pair, not to one side; report the unmapped share. No logs: `NOT-RUN (no flow logs)`.

## Prove it

Test the URL builder with the deployed values: the CDN host for every public area; the download route answers a redirect and sends no body (V587). Compare regions and internal hosts over all env files and overlays: one value (V588). Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § FinOps. Everything runs offline: never a billing API, a cloud command, or a cluster (`KUBECONFIG` points at an empty file). What clears a hit: [`precedents/finops.md`](../../../../snippets/precedents/finops.md).

To another skill: NAT and zones (`iac-cost-scan`), cache headers (`caching-scan`). The transfer lines of the bill: `bill-lane.py summary <export> --by sku`.

## Report

One line per place, opening with its full `path:line`: class, environment, the quantity with its unit (`<runs> × <replicas> × <calls>`, `GB per month, no end`), the fix, the proof. **No `$` here:** money is added only by `candidate-pricing`. Something missing opens on the line that should have it. Settled only in a provider's console: `Unconfirmed`, with that page named. Then one coverage line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
