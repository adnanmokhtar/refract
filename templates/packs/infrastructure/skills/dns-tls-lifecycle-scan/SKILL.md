---
name: dns-tls-lifecycle-scan
description: "Use when asked whether a certificate will renew, a domain will survive a move or a failover, or to check TTLs, CAA, DNSSEC, cert-manager, ACME, expiry alerts, mTLS or OCSP before a cutover. Route 53, Cloudflare, Cloud DNS, Caddy, Traefik, nginx, cert-manager."
kind: skill
pack: infrastructure
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: dns-tls-lifecycle-scan

A record and a certificate are right on the day they are written and break later, on a date nobody watches: a one-day TTL on a failover record, a CAA that names another CA, a signing key that can be deleted, an expiry nobody is told about.

A candidate is a finding when the record or certificate is **live** (the delegated zone, a deployed environment's render, the shipped proxy config, a runbook command), the **event happens** (cutover, renewal, key rotation, the address's owner deleted), the **version or dated policy** makes it true, and nothing already covers it.

## Run it

`bash scripts/dns-tls-lifecycle-scan.sh <root>` from this skill's folder; with Kubernetes, run `k8s-render-scan` first and pass `SCAN=<its folder>`. The number that opens a group is the class.

Without Bash: read every DNS file, `Certificate`, `Issuer`, Ingress annotation, proxy TLS block, expiry rule and runbook. **List every name with its record, its certificate, its issuer and its alert, one line each, and look for the gap in each line.** Settings changed by hand in a dashboard are not in the repo: `blocked (not in the repo)`, never checked.

## Classes

### 1. TTL before a move, and who owns the address
A record that a failover, migration or restore runbook changes with a TTL above 300 s (`THR-DNS-CUTOVER-TTL`, or the project's value). An address that customers copied into their own DNS, or a partner put on an allowlist, owned by something that one delete releases (a Service, an unguarded EIP). Safe: a stable MX, NS or apex record nothing moves; an alias record (it takes the target's TTL); a reserved address with a guard. Low to medium; **high** when others hold the address.

### 2. CAA against the CA in use
A CAA on the name or any parent that leaves out the CA its client issues from; a wildcard with no `issuewild` where `issue` does not allow it; `accounturi` pinned to an account that is created again. Caddy tries Let's Encrypt, then ZeroSSL: both, or pin `issuer`. **High**: every renewal is refused. No CAA at all is low.

### 3. DNSSEC key
DNSSEC is on and the KMS key behind the signing key can be deleted, disabled or destroyed: no `prevent_destroy`, a 7-day window, a key policy that lets the deploy role do it. **High**: the domain stops resolving. DNSSEC off is low.

### 4. Nobody hears about expiry
For **each** certificate (cert-manager, Caddy, Traefik, load balancer, CDN, files placed by hand, mTLS): which series carries its expiry, and which rule fires at least 21 days before (`THR-CERT-EXPIRY-ALERT`)? A rule at 7 days; a series no rule names; a probe that goes through the CDN and reads the CDN's certificate; per-customer certificates nothing lists. Safe: ACM and GCP-managed certificates renew themselves, as long as their validation record exists. Medium; **high** when a person renews it by hand on the public path. Let's Encrypt stopped its expiry mail on 2025-06-04.

### 5. Issuer per environment, and volume
Production issuing from a staging endpoint; two `Certificate` objects writing one `secretName`; previews issuing from the production issuer under one registered domain (Let's Encrypt: 50 a week per domain, 5 duplicates a week, read 2026-10-10); ACME storage on each replica's own disk. **High** for the first two; else medium.

### 6. Renewal that changes or breaks something
cert-manager 1.18 and later makes a new private key on every renewal: a CA (`isCA: true`) or a key someone pinned with no `rotationPolicy: Never`. An unpinned chart counts as 1.18 or later. `renewBefore` not below `duration` (rejected, so nothing renews). Client certificates from a public CA (the client-auth use is gone in 2026): **high**. `ssl_stapling` with Let's Encrypt (OCSP ended 2025-08-06): low. Public lifetimes fall to 200 days on 2026-03-15, 100 on 2027-03-15, 47 on 2029-03-15.

### 7. A name that points at nothing (fallback)
A literal CNAME to a bucket, app host or site builder that no code creates. Security's `iac-scan` §4 owns it: with that pack installed do not run this class. Without it, list each row as `security-class (owner pack not installed)`, ungraded. CloudFront and load balancer names are not a takeover.

## Prove it

Shapes: [`dns-tls-network.md`](../../../../snippets/proof-oracles/dns-tls-network.md) V288. Settled cases: [`precedents/infrastructure.md`](../../../../snippets/precedents/infrastructure.md) § 7, § 36, § 39, § 45, § 51, § 62.

- In files: the value **and** what it collides with (the issuer URL, the runbook step, the key policy, the missing rule).
- §4: `promtool test rules` with a series that expires 20 days out: a 7-day rule stays silent, a 21-day rule fires.
- §6: renew on a scratch kind cluster and compare the public key before and after.
- Live, **only for names the user confirmed in this session**: `dig +noall +answer <name> @<authoritative>` (another resolver shows the time left, not the TTL), `dig +short CAA <name>` and each parent, `openssl s_client -connect <origin>:443 -servername <name>` against the origin. Else `NO-DATA(<name>)`.
- Never change a zone, renew a certificate or order one from a production CA. Dated facts are read again and cited with their date.
- A high finding is read again by `@infra-reviewer` ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); run alone, do a second pass and tag it `self-verified`.

Neighbours: on-demand TLS `ask` `edge-reliability-scan` §14; unpinned cert-manager chart `iac-state-scan` §3; its webhook on one replica `k8s-availability-scan` §9; a field typo `k8s-api-version-scan` §2; blocked DNS-01 egress `k8s-wiring-scan` §3; TLS floor, ciphers, API token scope security `iac-scan`; the alert rule's quality observability `alert-rule-lint`.

## Output

```
Certificates: <name · issuer · series · rule>, one line each
<file:line>  high  §5 issuer  <what is issued by what, when it breaks, who sees it>. Fix: <change>. Proof: <trace | command and result | unconfirmed: step>
§1 1 found · §2 blocked (CAA not in the repo) · §3 none · … · not run: <why>
```

Give all seven classes a state on every run. "Certificates healthy" needs the certificate list and every state.
