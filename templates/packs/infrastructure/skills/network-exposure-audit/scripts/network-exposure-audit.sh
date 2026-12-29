#!/usr/bin/env bash
# network-exposure-audit.sh [root]: overlapping ranges, asymmetric paths and exposed ports
# Every row is a candidate, never a finding. The number that opens a group is the class (§) in SKILL.md.
# An rg error on stderr means that search did not run: count it NOT-RUN, never zero hits. Reads only. bash 3.2 and later.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
SK="$(cd "$(dirname "$0")/../.." && pwd)"   # the folder that holds the sibling skills
[ -n "${SCAN:-}" ] && SCAN="$(cd "$SCAN" && pwd)"
cd "${1:-.}" 2>/dev/null || { echo "NOT-RUN: no such folder: $1" >&2; exit 2; }
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: ripgrep (rg) is not installed. Nothing was searched: read the files with the questions in SKILL.md."; exit 2; }

SCAN="${SCAN:-$(mktemp -d "${TMPDIR:-/tmp}/net.XXXXXX")}"; NS="${NS:-$SK/network-exposure-audit/scripts}"; ROOTS=(.)
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/.git/**' -g '!**/.terraform/**' -g '!**/{test,tests,testdata,__tests__,examples,example}/**'
   -g '!**/*.{spec,test}.*' -g '!*.{md,mdx,lock,snap}' -g '!**/{docs,locales,i18n,translations}/**' -g '!ai/**')
T=(-g '*.tf' -g '*.tfvars' -g '*.y*ml' -g '*.json' -g '*.template')
RB=(-g '*.{md,sh,bash,mk}' -g 'Makefile' -g '!**/node_modules/**' -g '!**/.git/**')   # runbooks: deploy commands only

# 0a. Inventory: networks, subnets, route tables, NACLs, gateways, endpoints, peering/TGW/VPN, managed clusters.
echo '# 0a Inventory: networks, subnets, route tables, NACLs, gateways, endpoints, peering/TGW/VPN, managed clusters.'
rg -n --pcre2 "${T[@]}" "${X[@]}" '^\s*resource\s+"(aws_(vpc|subnet|route_table|route|network_acl|network_acl_rule|default_network_acl|nat_gateway|internet_gateway|egress_only_internet_gateway|vpc_endpoint|vpc_peering_connection(_accepter)?|ec2_transit_gateway\w*|vpn_connection\w*)|google_compute_(network|subnetwork|router|router_nat|route|network_peering|vpn_tunnel)|azurerm_(virtual_network|subnet|route_table|route|nat_gateway|private_endpoint|virtual_network_peering|virtual_network_gateway\w*)|digitalocean_(vpc|vpc_peering|kubernetes_cluster))"' "${ROOTS[@]}"
# 0b. The same created by a runbook or script (the address plan when no IaC declares it).
echo '# 0b The same created by a runbook or script (the address plan when no IaC declares it).'
rg -n --pcre2 "${RB[@]}" '^\s*(doctl\s+(vpcs|kubernetes\s+cluster\s+create|databases\s+firewalls)|aws\s+ec2\s+create-(vpc|subnet|route|network-acl\w*|vpc-peering-connection|transit-gateway\w*)|gcloud\s+compute\s+(networks|routers)|az\s+network\s+(vnet|route-table|private-endpoint))\b' "${ROOTS[@]}"
# 1–3. The joins: NACL return path, peering routes, overlaps, IPv6 parity, interface-endpoint DNS. Add the plan when one exists:
#      python3 -I "$NS/cidr-overlap.py" . "$SCAN/plan.json"; a range created outside the repo: --alloc=vpc=<cidr> (cite where it is stated).
PLAN=(); [ -f "$SCAN/plan.json" ] && PLAN=("$SCAN/plan.json")
python3 -I "$NS/cidr-overlap.py" "${ROOTS[@]}" ${PLAN[@]+"${PLAN[@]}"} > "$SCAN/net.tsv"; cut -f2 "$SCAN/net.tsv" | sort | uniq -c; cat "$SCAN/net.tsv"
# 1. Route targets, NAT placement, MTU and ICMP settings (the read step joins NAT to the zones it serves).
echo '# 1 Route targets, NAT placement, MTU and ICMP settings (the read step joins NAT to the zones it serves).'
rg -n --pcre2 "${T[@]}" "${X[@]}" '^\s*(nat_gateway_id|transit_gateway_id|vpc_peering_connection_id|egress_only_gateway_id|connectivity_type|availability_mode)\s*=|^\s*resource\s+"aws_nat_gateway"|\b(mtu|veth_mtu|vxlanMTU|wireguardMTU|tunnel_inside_ip_version)\b\s*[=:]|^\s*(icmp_type|icmp_code)\s*=' "${ROOTS[@]}"
# 3a. IPv6 switches and private-resolution switches.
echo '# 3a IPv6 switches and private-resolution switches.'
rg -n --pcre2 "${T[@]}" "${X[@]}" '^\s*(private_dns_enabled|private_dns_zone_group|ip_address_type|assign_generated_ipv6_cidr_block|assign_ipv6_address_on_creation|ipv6_native|enable_dns64|dualstack\w*)\b|^\s*ipFamil(y|ies)Policy:|^\s*ipFamilies:|privatelink\.' "${ROOTS[@]}"
# 3b. Managed-service hostnames in config: is the private name used where one exists (comments excluded)?
echo '# 3b Managed-service hostnames in config: is the private name used where one exists (comments excluded)?'
rg -n --pcre2 -g '*.y*ml' -g '*.tf' -g '*.env*' -g '*.properties' "${X[@]}" '^(?!\s*#)[^\n]*\b[\w-]+\.(db\.ondigitalocean\.com|rds\.amazonaws\.com|cache\.amazonaws\.com|postgres\.database\.azure\.com|redis\.cache\.windows\.net|documents\.azure\.com|digitaloceanspaces\.com)\b' "${ROOTS[@]}"
