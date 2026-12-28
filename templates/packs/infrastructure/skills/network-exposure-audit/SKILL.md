---
name: network-exposure-audit
description: "Finds why traffic between networks times out: overlapping ranges, missing return rules and routes, one-zone NAT, IPv6 and private endpoint gaps, drift. Cloud, Kubernetes, Docker. Reads live exposure for security. Not proxies (edge-reliability-scan)."
kind: skill
pack: infrastructure
allowed-tools: [Read, Grep, Glob, Bash]
---

# network-exposure-audit

Can the packets that **should** arrive arrive? Whether the **wrong** ones can (`0.0.0.0/0` to a database, a wide policy, open egress) is security's question: list it as `owner: security`, or `security-class (owner pack not installed)`.

A finding needs a **deployed** network, traffic that exists, the provider's default **read** and not remembered, and no other rule, route or zone that covers it.

## Run it

`bash scripts/network-exposure-audit.sh <root>` from this skill's folder reads Terraform, plan JSON (`$SCAN/plan.json`), YAML, Compose, `daemon.json` and the ranges in runbook commands. Ranges known only from a document: `scripts/cidr-overlap.py <root> --alloc=vpc=10.0.0.0/20`. An unresolved value is a row to resolve by hand, not a pass.

Without Bash: **write one table of every range**: network, subnet, pod, service, VPN, office, Docker bridge, each with its line and what it is connected to. Then each network ACL rule with its return rule; then each peering with its route on **both** sides.

## Classes

- **§1 Return path and routes**
  - a network ACL that allows a request but not the reply: ports 1024 to 65535, to the same peer (a narrower range drops replies to NAT gateways and load balancers). High in production
  - a peering or transit link with a route on one side only, or on none. High when the app uses it
  - one NAT gateway serving every production zone. Medium
  - a VPN or tunnel path that blocks ICMP "too big", so large packets vanish. Medium
  - a firewall that trusts an object's id, which a rebuild changes. Low, Unconfirmed until read live

  Safe: the default ACL (allows all); a route made by `count` over every table; routing the provider manages and never declares.
- **§2 Ranges that overlap** (medium, high when already connected): networks that are, **or will be**, joined; a pod or service range inside a routed network; a Docker bridge over an office range. Safe: a subnet inside its own network; environments never joined. A runbook that hard-codes one cluster's ranges fails on its replacement: low.
- **§3 The second path** (medium when clients use it, else low)
  - IPv6 addresses with no `::/0` route, or ACL and egress rules written for IPv4 only
  - an interface endpoint with `private_dns_enabled` unset (default false): the SDK keeps using the public name
  - a database or bucket reached by its public name while a private one exists, or an egress rule for the address the name does **not** resolve to inside the network

  Safe: a private zone linked in another root.
- **§4 Declared against running** (medium, or the drifted rule's class): a rule, route or firewall entry only in the console, or deleted by hand. Live only.
- **§5 Live exposure, for security**: run security's checks with the cloud CLI; every row carries `owner: security (iac-scan § 3 to § 4)` and no severity from here. It needs the source range **and** the port; a public database needs the public route **and** the public address. Read security groups or firewall rules, route tables, database public access, bucket policy and public-access block, balancer scheme, `networkpolicy,svc -A`.

One step down on a deployed non-production network; Hardening when nothing deploys it.

## Proof

Shape: [`dns-tls-network.md`](../../../../snippets/proof-oracles/dns-tls-network.md) V289. Settled cases: [`precedents/infrastructure.md`](../../../../snippets/precedents/infrastructure.md) § 7, § 16, § 23, § 41, § 45, § 51, § 52.

- In files: both rules or both ranges with their lines; the script reports 0 after the fix.
- **Live reads need a profile or context the user confirmed in this session**, passed on every command, never the default. None: `NO-DATA(<target>)`, never a pass. From inside the network, not a laptop: `getent hosts`, `curl -6`, `ping -M do`.
- **Never change a rule, route or endpoint.** Reachability Analyzer creates objects in the account: ask first.
- A high finding is read again by `@infra-reviewer` ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, tag it `self-verified`.

Neighbours: a policy that blocks DNS or a dependency `k8s-wiring-scan` §3; NAT count, gateway endpoints and their bill `iac-cost-scan` §1; the refresh-only plan in CI `iac-state-scan` §4.

## Output

```
<file:line>  high  §1 N3  <resource, env>: <what cannot reach what, through which rule>. Fix: <rule or route>. Proof: <script row | trace | live read | unconfirmed: command>
§1 1 found · §2 none · §3 none · §4 NO-DATA(<profile>) · §5 NO-DATA(<profile>) · not run: <why>
```

No network declared anywhere: `N/A (no network declared)`. All five classes get a state.
