---
name: dns-tls-lifecycle-scan
description: "Finds DNS records and certificates that break on a later date: failed or unheard renewals, long TTLs before a move, CAA, DNSSEC keys, staging issuers. Route 53, Cloudflare, cert-manager, Caddy, Traefik. Not proxy timeouts (edge-reliability-scan)."
kind: skill
pack: infrastructure
allowed-tools: [Read, Grep, Glob, Bash]
---

# dns-tls-lifecycle-scan

A finding needs a **live** record or certificate (the delegated zone, a deployed render, the shipped proxy config, a runbook command), an **event** that happens (cutover, renewal, key rotation, the address's owner deleted), the **version or dated policy** that makes it true, and nothing that covers it.

## Run it

`bash scripts/dns-tls-lifecycle-scan.sh <root>` from this skill's folder; with Kubernetes, `k8s-render-scan` first and `SCAN=<its folder>`. The number that opens a group is the class.

Without Bash, or few names: read every DNS file, `Certificate`, `Issuer`, Ingress annotation, proxy TLS block, expiry rule and runbook. **List every name with its record, certificate, issuer and alert, one line each, and look for the gap in each line.** Settings changed by hand in a dashboard: `blocked (not in the repo)`, never checked.

## Classes

- **§1 TTL before a move, and who owns the address** (low to medium; **high** when others hold the address): a record a failover, migration or restore runbook changes, with a TTL above 300 s (`THR-DNS-CUTOVER-TTL`, or the project's). An address customers copied into their own DNS, or a partner allowlisted, owned by something one delete releases (a Service, an unguarded EIP). Safe: a stable MX, NS or apex nothing moves; an alias record, which takes the target's TTL.
- **§2 CAA against the CA in use** (**high**: every renewal is refused): a CAA on the name **or any parent** that leaves out the CA its client issues from; a wildcard no `issuewild` or `issue` allows; `accounturi` pinned to an account that is created again. Caddy tries Let's Encrypt, then ZeroSSL: allow both, or pin `issuer`. No CAA is low.
- **§3 DNSSEC key** (**high**: the domain stops resolving): the KMS key behind the signing key can be deleted, disabled or destroyed: no `prevent_destroy`, a 7-day window, a key policy that lets the deploy role do it. DNSSEC off is low.
- **§4 Nobody hears about expiry** (medium; **high** when a person renews by hand on the public path): for **each** certificate (cert-manager, Caddy, Traefik, balancer, CDN, files placed by hand, mTLS), which series carries its expiry and which rule fires at least 21 days before (`THR-CERT-EXPIRY-ALERT`)? A series no rule names; a probe through the CDN reads the CDN's certificate; per-customer certificates nothing lists. ACM and GCP-managed renew themselves only while their validation record exists. Let's Encrypt stopped its expiry mail on 2025-06-04.
- **§5 Issuer per environment, and volume**: production issuing from a staging endpoint; two `Certificate` objects writing one `secretName` (both **high**). Previews on the production issuer under one registered domain (Let's Encrypt: 50 a week per domain, 5 duplicates a week, read 2026-10-10); ACME storage on each replica's own disk (medium).
- **§6 Renewal that changes or breaks something**: cert-manager 1.18 and later makes a new private key on every renewal, which breaks a CA (`isCA: true`) or a pinned key with no `rotationPolicy: Never`; an unpinned chart counts as 1.18 or later. `renewBefore` not below `duration`: rejected, so nothing renews. Client certificates from a public CA (client-auth use is gone in 2026): **high**. `ssl_stapling` with Let's Encrypt (OCSP ended 2025-08-06): low. Public lifetimes: 200 days from 2026-03-15, 100 from 2027-03-15, 47 from 2029-03-15.
- **§7 A name that points at nothing** (fallback): a literal CNAME to a bucket, app host or site builder no code creates. Security's `iac-scan` §4 owns it: with that pack installed do not run this class. Without it, list each row as `security-class (owner pack not installed)`, ungraded. CloudFront and load balancer names are not a takeover.

## Proof

Shapes: [`dns-tls-network.md`](../../../../snippets/proof-oracles/dns-tls-network.md) V288. Settled cases: [`precedents/infrastructure.md`](../../../../snippets/precedents/infrastructure.md) § 7, § 36, § 39, § 45, § 51, § 62.

- In files: the value **and** what it collides with (issuer URL, runbook step, key policy, missing rule).
- §4: `promtool test rules` with a series that expires 20 days out: a 7-day rule stays silent, a 21-day rule fires. §6: renew on a scratch kind cluster and compare the public key.
- Live, **only for names the user confirmed in this session**: `dig +noall +answer <name> @<authoritative>` (another resolver shows the time left, not the TTL), `dig +short CAA <name>` and each parent, `openssl s_client -connect <origin>:443 -servername <name>` against the origin. Else `NO-DATA(<name>)`.
- Never change a zone, renew a certificate or order one from a production CA. Read dated facts again and cite their date.
- A high finding is read again by `@infra-reviewer` ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, a second pass and the tag `self-verified`.

Neighbours: on-demand TLS `ask` `edge-reliability-scan` §14; unpinned cert-manager `iac-state-scan` §3, its webhook on one replica `k8s-availability-scan` §9; blocked DNS-01 egress `k8s-wiring-scan` §3; TLS floor, ciphers, API token scope security `iac-scan`; the alert rule's quality observability `alert-rule-lint`.

## Output

```
Certificates: <name · issuer · series · rule>, one line each
<file:line>  high  §5 issuer  <what is issued by what, when it breaks, who sees it>. Fix: <change>. Proof: <trace | command and result | unconfirmed: step>
§1 1 found · §2 blocked (CAA not in the repo) · §3 none · … · not run: <why>
```

All seven classes get a state. "Certificates healthy" needs the list and every state.
