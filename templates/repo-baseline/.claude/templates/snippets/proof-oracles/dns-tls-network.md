# Proof oracles: infrastructure, DNS, TLS and network

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Tier **T** is a tool on files, **P** the offline plan JSON, **K** a scratch kind cluster, **H** the edge harness, **L** live and read-only, **S** a static trace with both ends, defaults included.

- Copies under `$SCAN`, offline plans and scratch clusters only. No `apply`, `destroy`, `import`, `state mv/rm`, install or patch anywhere else, ever.
- Every `kubectl`, `helm` and `kind` call carries `KUBECONFIG="$SCAN/kind.kubeconfig"`; an unset one is refused, and `~/.kube/config` is never read.
- Terraform: `init -backend=false` on a copy, fake credentials, `plan -refresh=false`, `mock_provider`. Never run `gixy --fix`, `helm dependency update` or `checkov --download-external-modules` in the project tree.
- Read the versions first (Terraform, Kubernetes minor, Helm major, controller tag). Version not read: Unconfirmed, with the probe written out.
- Count objects, not exit codes: a tool that read fewer objects than were rendered is NOT-RUN for the rest. A live target the user did not confirm is `NO-DATA(<target>)`.

Settled questions: [`../precedents/infrastructure.md`](../precedents/infrastructure.md).

## Class variants

### V288. DNS/TLS lifecycle (D2–D7, K-CERT): dig + promtool + renewal (`dns-tls-lifecycle-scan` §1–§6)

- D2 TTL above `THR-DNS-CUTOVER-TTL` on a record a failover or cutover changes; D3 CAA vs the ACME CA in use (apex, wildcard `issuewild`, each zone cut, a second CA; a missing CAA is LOW, precedents § 36); D4 DNSSEC with a deletable KSK key; D5 no expiry signal for an inventoried cert (cert-manager `Certificate`, Caddy managed domains, LB certs): the rule's quality is observability's; D6 non-prod issuing from the production ACME endpoint, K-CERT-ISSUER (prod on staging, duplicate `secretName`); D7 OCSP residue, client-auth EKU removal breaking mTLS; K-CERT-ROTATION (`rotationPolicy: Always` from cert-manager 1.18 vs pinned trust); K-CERT-RENEW (`renewBefore ≥ duration`); ARI vs non-ARI renewal
- **record target lifecycle** (§1): a record whose address belongs to an object something can delete, a LoadBalancer Service, a cluster teardown, an EIP or reserved IP with no deletion guard, while others hold a copy (customers' registrars, partners' allowlists). A static trace (S): the record value, the object that owns the address, and the guard or its absence. Read the configured TTL at the authoritative NS (`dig +noall +answer <name> @<NS>`); a recursive resolver prints the remaining TTL (precedents § 64)
- **CDN-terminated probe** (§4): an expiry probe through a proxied name reads the CDN's edge certificate, so the origin and on-demand certificates have no signal (precedents § 65); the variant probes the origin directly, or lists the certificates the probe cannot see
- CAA against Caddy's default issuer chain (Let's Encrypt, then ZeroSSL): a CAA naming only one CA blocks the fallback only (precedents § 66)
- D1 dangling DNS is security's (`finding-verification.md`); infra runs it only as the tagged fallback
- pass: `dig` from 2 resolvers agrees with the declared records and CAA names the issuer; `promtool test rules` fires the expiry alert at T-21 d (`THR-CERT-EXPIRY-ALERT`); a renewal on kind with cert-manager at the pinned version issues from the right issuer

### V289. Network correctness (N3, N7, N8, N-PEER-ROUTE, N-PRIVDNS): overlap script (`network-exposure-audit` §1–§4)

- N3 NACL asymmetry (stateless: the return path's ephemeral ports); N7 overlapping CIDRs across VPCs, peerings, TGW, VPN and pod / service ranges; N8 IPv6 parity, connectivity half (v6 routed and allowed where v4 is); declared vs running drift (§4, live)
- **peer routes** (N-PEER-ROUTE, §1): a peering or TGW attachment the app uses with no route to the other side's CIDR on one side; a route made by `count`/`for_each` over every table covers every side: read the expansion first
- **NAT zone affinity** (§1): a prod private route table in zone B whose default route uses zone A's NAT, so one zone's loss takes every zone's egress (NAT per AZ in prod is precedents § 23, intended)
- **path MTU and ICMP** (§1): a path across a VPN, an internet gateway or inter-region peering (1500 / 8500 bytes, the vendor's dated MTU page) where a NACL or firewall drops the ICMP that path MTU discovery needs; live: `ping -M do -s <mtu−28>` / `tracepath` across the hop, on a confirmed context
- **private resolution** (N-PRIVDNS, §3): an interface endpoint with `private_dns_enabled` unset (the provider default is `false`, read from the provider docs) or a private zone not linked to the VPC, so the app resolves the public name and leaves the private path; a private zone linked in another root clears it. Live: `getent hosts <name>` from a pod or instance, never a laptop resolver
- SG `cidr_blocks` and NetworkPolicy `ipBlock` are references, never allocations, and are not compared (precedents § 67)
- `0.0.0.0/0` / `::/0` ingress, egress-all (N2), ipBlock width and IMDS-v6 exceptions are security's; §5's live-exposure rows carry `owner: security`
- pass: `python3 -I network-exposure-audit/scripts/cidr-overlap.py` reports 0 overlaps and 0 `N-PEER-ROUTE` rows across every CIDR source, every NACL pair admits the return path, every prod private route table uses its own zone's NAT (or a regional NAT), the reduced-MTU hop passes ICMP, private names resolve to the endpoint from inside the network, and Reachability Analyzer (live, confirmed profile) finds the path on v4 and v6
