---
name: egress-trace
description: "Finds why data transfer costs so much: public files served from the store and not the CDN, files streamed through the app, traffic between regions, or out to the internet and back in."
kind: skill
pack: finops
allowed-tools: [Read, Grep, Glob, Bash]
---

# egress-trace

Traffic is billed by its path, and the path is set by one address in one env file. Read the value that is **deployed**, not the example.

## Run it

`bash <this skill's folder>/scripts/egress-trace.sh <root>` (`RUN=<folder outside the repository>` keeps its tables, `DIRS="a b"` narrows; needs the `unit-cost-probe` folder beside it) prints places to read, never findings: an empty group was searched, `NOT-RUN` was not. About 40 files or fewer, or no shell: read every file whole instead and mark classes `checked (manual)`. Per public area: the code that builds the URL → the variable → its value in each deployed env file or overlay. Per service-to-service call: the same, plus the default in the code.

## Classes

(`EG-n` = §n.)

- **§1 Public files from the store** (medium for media at volume, else low), or signed links for public media. `*.digitaloceanspaces.com` is the store, `*.cdn.digitaloceanspaces.com` the CDN. Safe: a few private downloads on signed links.
- **§2 File bytes through the app** (low; more for large exports): `get_object` with `StreamableFile`, `reply.send(stream)`, `StreamingResponse`, `send_file`. Safe: the check must run on every range, and volume is small and stated. Fix: authorise, then redirect to a signed URL that lives a minute.
- **§3 Between regions** (medium on a hot path). Defaults in code and `region_name` too. Safe: a commented example; a disaster-recovery copy named in an ADR.
- **§4 Out and back in** (low). One service calls another by its public name, in manifests or code defaults. Safe: a name used to build links or e-mails; an outside probe; a third party's callback.
- **§5 Flow logs** (rows, not findings; only with `--flow-logs`). `FLOW_LOGS=<folder> INVENTORY=<file: cidr, component, zone, tab separated>`, which you write from the subnets in the infrastructure code: `flow.py` prints bytes per pair and boundary, from the AWS default format. For each top pair: how it happens, bytes the fix removes, what it gives up (same zone means less availability). Whole weeks; transfer belongs to a pair, not to one side; report the unmapped share. No logs: `NOT-RUN (no flow logs)`.

Proof by class: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § FinOps, offline: never a billing API, a cloud command, or a cluster (`KUBECONFIG` points at an empty file). What clears a hit: [`precedents/finops.md`](../../../../snippets/precedents/finops.md).

To another skill: NAT and zones (`iac-cost-scan`), cache headers (`caching-scan`). The transfer lines of the bill: `bill-lane.py summary <export> --by sku`.

## Report

One line per place, opening with its full `path:line` (something missing: the line that should have it): class, environment, the quantity with its unit (`<runs> × <replicas> × <calls>`, `GB per month, no end`), fix, proof. **No `$` here:** money is added only by `candidate-pricing`. Settled only in a provider's console: `Unconfirmed`, with that page named. Then **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
