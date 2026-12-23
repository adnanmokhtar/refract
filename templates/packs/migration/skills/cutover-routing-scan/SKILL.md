---
name: cutover-routing-scan
description: "Use when asked to check a cutover's traffic side before a route moves to V2: proxy and mesh rules, sessions shared by both halves, shadow copies that can write or mail, and a V1 too cold to roll back to. Reads config, sends nothing."
kind: skill
pack: migration
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: cutover-routing-scan

While both halves serve traffic, config decides who answers. No test of either app reads that config.

## Run it

`bash <this folder>/scripts/cutover-routing-scan.sh <v2-root> <v1-root> <migration-dir>` (leave out `<v1-root>` for solo mode; pass the infra repo as `<v2-root>` when the proxy lives there). Lines `CR1` to `CR4` join the config to the ledger's feature states and feed classes §1 to §4; an arrow marks what looks wrong. Plain lines are the session and CSRF settings to read side by side. `BLOCKED`, `NOT-RUN` and `N/A` mean nobody looked.

No shell: read every proxy, mesh, ingress and rewrite file, the shadow environment, the V1 workload manifests, the flag files, and both halves' session config, against `ai/migration/ledger.md`.

It reads nginx, Istio and Kubernetes well. Read by hand: ALB, Gateway API, Traefik and YARP rules, SPA rewrites, ASG and ECS counts, GoReplay flags.

## When it is a finding

1. The file is deployed, not an example.
2. It disagrees with the ledger state or the feature's `writes_owner` flag, or both halves serve a route whose session does not cross.
3. Nothing after or before it corrects it: the next matching rule, a gateway in front, V2's own handler.
4. No ADR or plan step moves the line on purpose.

## The classes

Ask §1 and §3 of every rule, and §4 of every V1 workload.

### 1. A route lands on the wrong half (CO-1)
For each ledger feature and method, which rule wins? nginx: an exact `=` first, else the longest prefix (at once if `^~`), else the first regex in file order, else that prefix. Istio: top to bottom. Do the feature's sub-paths follow it, or does an exact match leave `/{id}` and the rest on V1? Does a read-only move also carry POST and PATCH? Is a method map defined and never used? Does V2 have a handler for what it is sent? HIGH; BLOCKER when writes land on the half that does not own them. Proof V383: every route and method through the staging proxy.

```
BAD:   location = /api/refunds { proxy_pass http://v2; }          (/api/refunds/7 still goes to V1)
GOOD:  location /api/refunds { proxy_pass http://$refunds_side; }  (map: GET and HEAD to V2, the rest to V1)
```

### 2. Session or CSRF not shared (CO-2)
Only on routes both halves serve. Compare the cookie's name, domain, path, SameSite; the store and its encoding (a cookie sealed with one app's key cannot be opened by the other); token keys and claims; and the CSRF cookie and header names V1's clients really send. HIGH. V384: a session from each half used on the other, one protected write, one logout.

### 3. The shadow can touch the world (CO-3)
Which methods does each mirror, replay or `try` block admit? No method filter means writes too. In the shadow's environment, is every outbound setting (mail, SMS, payment, webhook, queue, bucket, partner) a sink or sandbox? Its own database isolates data, not effects. BLOCKER at any percentage. V371 with the mirror on: zero real effects.

### 4. No way back in one step (CO-5)
Which jobs and queues do the V1 workloads run, and which features still give V1 that work? Is any scaled to 0 or suspended? Can each flag go back to `v1` as a flag change, not a deploy? Is a V1 schema already dropped? HIGH. V382: flip back after some V2 writes and watch V1 serve them.

## Owners

The comparator behind a shadow: `parity-proof-scan` §5. Effects doubled by a sync: `side-effect-parity-scan` §2. Data flips and reverse paths: `data-cutover-orchestrate` §10 and §11. A V1 route V2 never built: `surface-parity-scan` §1. Cookie flags as a security matter: security, when installed.

## Output

One line per finding, standing alone, opening with its full path:

```
v2/deploy/nginx/front.conf:41  §1 HIGH  refunds are V2-only in the ledger (F003), but `location =` matches the bare path: 4 sub-paths go to V1. Proof V383. Fix: a prefix location.
```

Then all four classes: `checked (k candidates → m)`, `N/A (no proxy: one-step cutover)`, `blocked (reason)`, `Unconfirmed-solo (k)`.

## Stops

- No feature states in the ledger: §1 and §4 are `blocked (no ledger)`. Proxy in another repo: `blocked (pass that repo as the V2 root)`.
- Refute every candidate with `../../../../snippets/refute-before-report.md` and `../../../../snippets/precedents/migration.md`; oracles in `../../../../snippets/proof-oracles.md`. High and blocker rows need a second reader: alone, run a second pass and tag them `self-verified`.
- Solo mode never says GO; §2 is `Unconfirmed-solo` without V1's session config.
- Never write into either tree and never send traffic. Probes run on staging and are asked for in the report.
