---
name: network-exposure-audit
description: "Use when asked why traffic times out between networks, whether address ranges overlap before a peering, or to check return rules, routes, NAT zones, IPv6 parity, private endpoints or drift; also reads live exposure for the security pack. AWS, Google Cloud, Azure, DigitalOcean, Kubernetes, Docker."
kind: skill
pack: infrastructure
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: network-exposure-audit

Can the packets that **should** arrive arrive? These faults look like timeouts and stay silent until the day a network is joined or a zone is lost. Whether the **wrong** ones can arrive (`0.0.0.0/0` to a database, a wide policy, open egress) is security's question: list it as `owner: security`, or `security-class (owner pack not installed)`.

A candidate is a finding when the network is **deployed**, the traffic exists, the provider's default was **read** and not remembered, and no other rule, route or zone covers it.

## Run it

`bash scripts/network-exposure-audit.sh <root>` from this skill's folder. It reads Terraform, plan JSON (`$SCAN/plan.json`), YAML, Compose, `daemon.json` and the ranges in runbook commands. Ranges known only from a document: `scripts/cidr-overlap.py <root> --alloc=vpc=10.0.0.0/20`. An unresolved value is a row to resolve by hand, not a pass.

Without Bash: **write one table of every range**: network, subnet, pod, service, VPN, office, Docker bridge, each with its line and what it is connected to. Then take each network ACL rule and write its return rule; then each peering, and its route on **both** sides.

## Classes

### 1. Return path and routes
- a network ACL that allows a request in or out but not the reply: ports 1024 to 65535, to the same peer (a narrower range drops replies to NAT gateways and load balancers). High in production
- a peering or transit link with a route on one side only, or on none. High when the app uses it
- one NAT gateway serving every zone in production: losing that zone cuts all of them. Medium
- a VPN or tunnel path that blocks the ICMP "too big" messages, so large packets vanish. Medium
- a firewall that trusts an object's id, which a rebuild changes. Low, Unconfirmed until read live

Safe: the default ACL (allows all); a route made by `count` over every table; routing the provider manages and never declares.

### 2. Ranges that overlap
Two networks with the same or overlapping ranges that are, **or will be**, connected; a pod or service range inside a routed network; a Docker bridge over an office range. Medium; high when already connected. Safe: a subnet inside its own network; environments never joined. A runbook that hard-codes ranges for one cluster fails on its replacement: low.

### 3. The second path
- IPv6 addresses handed out with no `::/0` route, or ACL and egress rules written for IPv4 only
- an interface endpoint with `private_dns_enabled` unset (the default is false): the SDK keeps using the public name
- a database or bucket reached by its public name while a private one exists, or an egress rule written for the address the name does **not** resolve to inside the network

Safe: a private zone linked in another root. Medium when clients use that path, else low.

### 4. Declared against running
A rule, route or firewall entry that exists only in the console, or that someone deleted by hand. Live only. Medium, or the class of the drifted rule.

### 5. Live exposure, for security
Run security's checks with the cloud CLI; every row carries `owner: security (iac-scan § 3 to § 4)` and no severity from here. A finding needs the source range **and** the port; a public database needs the public route **and** the public address.

| Surface | Read |
|---|---|
| AWS | `ec2 describe-security-groups`, `describe-route-tables` (`igw-`), `describe-subnets`; `rds describe-db-instances` `PubliclyAccessible`; `s3api get-public-access-block`, `get-bucket-policy`; `elbv2 describe-load-balancers` `Scheme` |
| Google Cloud | `compute firewall-rules list`; `sql instances describe` `authorizedNetworks`; `storage buckets describe` and its IAM policy |
| Azure | `network nsg rule list`; `storage account show` `publicNetworkAccess` |
| Kubernetes | `get networkpolicy,svc -A` with `--context <confirmed>` |

## Prove it

Shape: [`dns-tls-network.md`](../../../../snippets/proof-oracles/dns-tls-network.md) V289. Settled cases: [`precedents/infrastructure.md`](../../../../snippets/precedents/infrastructure.md) § 7, § 16, § 23, § 41, § 45, § 51, § 52.

- In files: both rules or both ranges with their lines; the script reports 0 after the fix.
- **Live reads need a profile or context the user confirmed in this session**, passed on every command, never the default. None: `NO-DATA(<target>)`, never a pass. From inside the network, not a laptop: `getent hosts`, `curl -6`, `ping -M do`.
- **Never change a rule, route or endpoint.** Reachability Analyzer creates objects in the account: ask first.
- A high finding is read again by `@infra-reviewer` ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, tag it `self-verified`.

One step down on a deployed non-production network; Hardening when nothing deploys it.

Neighbours: a policy that blocks DNS or a dependency `k8s-wiring-scan` §3; NAT count, gateway endpoints and their bill `iac-cost-scan` §1; the refresh-only plan in CI `iac-state-scan` §4; names and certificates `dns-tls-lifecycle-scan`.

## Output

```
<file:line>  high  §1 N3  <resource, env>: <what cannot reach what, through which rule>. Fix: <rule or route>. Proof: <script row | trace | live read | unconfirmed: command>
§1 1 found · §2 none · §3 none · §4 NO-DATA(<profile>) · §5 NO-DATA(<profile>) · not run: <why>
```

No network declared anywhere: `N/A (no network declared)`. All five classes get a state.
