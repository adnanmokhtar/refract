#!/usr/bin/env bash
# entitlement-consistency-scan.sh [root]: plan facts, gate keys, guards, plan names in checks, billing ids
# Every row is a candidate, never a finding. The number that opens a group is the class (§) in SKILL.md.
# An rg error on stderr means that search did not run: count it NOT-RUN, never zero hits. Reads only. bash 3.2 and later.
SK="$(cd "$(dirname "$0")/../.." && pwd)"   # the folder that holds the sibling skills
cd "${1:-.}" 2>/dev/null || { echo "NOT-RUN: no such folder: $1" >&2; exit 2; }
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: ripgrep (rg) is not installed. Nothing was searched: read the files with the questions in SKILL.md."; exit 2; }

ROOTS=(.)
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,.next,.nuxt,.output,.turbo,coverage,.venv,venv,__pycache__,generated,__generated__}/**'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata,stories,seeds,seeders,migrations,migration,db/migrate}/**'
   -g '!**/*.{spec,test,e2e-spec,stories,test-data,fixture,fixtures}.*' -g '!**/{test_*,*_test,conftest}.*' -g '!**/*.d.ts' -g '!**/*.min.*' -g '!**/{docs,ai,.claude,.git,scripts}/**')
C=(-g '*.{ts,tsx,js,jsx,mjs,cjs,vue,svelte,py,rb,go,php,dart,kt,java,cs}')
NC='^[^:]+:\d+:\s*(?://|\*|/\*|#|<!--)'
P='free|basic|starter|standard|pro|premium|plus|business|team|enterprise|growth|scale|hobby|personal|professional|ultimate|trial'
g() { out=$("$@" 2>&1); ec=$?; [ $ec -eq 2 ] && { echo "blocked (rg exit 2): $out" | head -3; return; }; printf '%s\n' "$out" | rg -v --pcre2 "$NC" | head -60; }
# 0a. Billing and entitlement libraries (the lanes).
echo '# 0a Billing and entitlement libraries (the lanes).'
g rg -n --no-heading --pcre2 -g '**/{package.json,requirements*.txt,pyproject.toml,Gemfile,composer.json}' -g '!**/node_modules/**' '"(?:stripe|@stripe/[\w-]+|@paddle/[\w-]+|paddle-sdk|chargebee(?:-typescript)?|@lemonsqueezy/[\w.-]+|recurly|@schematichq/[\w-]+|@stigg/[\w-]+|@launchdarkly/[\w-]+|launchdarkly-[\w-]+|statsig-[\w-]+|@statsig/[\w-]+|laravel/cashier[\w-]*|dj-stripe)"\s*:|^\s*(?:stripe|dj-stripe|chargebee|paddle-python-sdk)\b|^\s*gem\s+["\x27](?:pay|stripe)["\x27]' "${ROOTS[@]}"
# 0b. Every global guard, middleware and policy registry: read each one and write down which keys it admits (§ 18).
echo '# 0b Every global guard, middleware and policy registry: read each one and write down which keys it admits (§ 18).'
g rg -n --no-heading --pcre2 "${C[@]}" "${X[@]}" '\bprovide:\s*APP_GUARD\b|@UseGuards\(\s*\w*(?:Plan|Entitle|Module|Feature|Subscri)\w*|\bGate::define\(|before_action\s+:\w*(?:plan|subscri|entitle|feature)\w*|@\w*(?:plan|subscription|entitlement|feature)_required\b|\bapp\.use\(\s*\w*(?:[Pp]lan|[Ee]ntitle|[Ff]eature|[Ss]ubscri)\w*' "${ROOTS[@]}"
# 0c. Catalogs: const lists, enums, unions and plan files. Two catalogs of one fact are a §1 row even when equal today.
echo '# 0c Catalogs: const lists, enums, unions and plan files. Two catalogs of one fact are a §1 row even when equal tod'
g rg -n --no-heading --pcre2 "${C[@]}" "${X[@]}" '^\s*(?:export\s+)?(?:const|let|var)\s+(?:[A-Z][A-Z0-9_]*_)?(?:PLANS?|TIERS?|MODULES?|FEATURES?|ENTITLEMENTS?|ADDONS?|SLUGS|MODULE_KEYS|FEATURE_KEYS|PLAN_KEYS)\b\s*(?::[^=\n]+)?=\s*(?:Object\.freeze\(\s*)?(?:\[|\{|new\s+Set\()|^\s*(?:export\s+)?enum\s+\w*(?:Plan|Tier|Feature|Entitlement|Module|Addon)\w*\s*\{|^\s*(?:export\s+)?type\s+\w*(?:Plan|Tier|Feature|Entitlement|Module|Addon)\w*\s*=\s*[\x27"]|^\s*class\s+\w*(?:Plan|Tier|Feature|Entitlement)\w*\((?:str,\s*)?(?:Enum|StrEnum|TextChoices|IntegerChoices)\)' "${ROOTS[@]}"
g rg --files -g '**/{plans,entitlements,tiers,features}.{ts,js,mjs,json,yml,yaml}' -g '**/{pricing,plans}*.{json,mdx,md}' -g '**/billing.{ts,js,json,yml,yaml}' -g '!**/node_modules/**' -g '!**/{test,tests,__tests__,fixtures,docs,ai,deploy,k8s,charts,helm,infra,terraform}/**' "${ROOTS[@]}"
# 1. Plan facts with numbers: 1a limits in code (incl. plan-keyed maps), 1b numbers in pricing copy and catalogs.
echo '# 1 Plan facts with numbers: 1a limits in code (incl. plan-keyed maps), 1b numbers in pricing copy and catalogs.'
g rg -n --no-heading --pcre2 "${C[@]}" "${X[@]}" '\b(?:MAX|LIMIT)_(?:\w+_)?(?:PROJECTS?|SEATS?|USERS?|MEMBERS?|STORES?|PRODUCTS?|ORDERS?|WORKSPACES?|LOCATIONS?|STORAGE_(?:GB|MB)|TEAM_MEMBERS?)(?:_PER_\w+)?\s*[:=]\s*\d|\b(?:max|limit|included)(?:Seats|Projects|Users|Members|Stores|Products|Orders|Workspaces|Locations)\s*[:=]\s*(?:\d|Infinity|null|-1)|\{\s*[\x27"]?(?:'"$P"')[\x27"]?\s*:\s*\d[\d_]*\s*,\s*[\x27"]?(?:'"$P"')[\x27"]?\s*:' "${ROOTS[@]}"
g rg -n --no-heading -i --pcre2 -g '**/{pricing,plans,plan,billing}*.{json,ts,tsx,js,mdx,md,yml,yaml,vue,svelte,html}' -g '**/{locales,locale,i18n,messages,translations}/**/*.{json,yml,yaml}' -g '!**/node_modules/**' -g '!**/{test,tests,__tests__,fixtures,docs,ai}/**' '(?:\bup to\s+)?\b(?:\d[\d,.]*\s*k?|unlimited)\s+(?:projects?|seats?|users?|members?|GB|TB|requests?|orders?|products?|stores?|workspaces?|team members?|locations?)\b|[$€£]\s?\d+(?:[.,]\d{2})?\s*/\s*(?:mo|month|yr|year|user|seat)\b' "${ROOTS[@]}"
# 2. Gate keys, server (2s) and client (2c), as sorted key lists; §2 joins them to the catalog, §5 to each other.
echo '# 2 Gate keys, server (2s) and client (2c), as sorted key lists; §2 joins them to the catalog, §5 to each other.'
SK=$(rg -o --no-filename --no-line-number --pcre2 -r '$1$2' "${C[@]}" "${X[@]}" '@Require(?:Module|Feature|Plan|Entitlement|Subscription|Addon)\s*\(\s*[\x27"`]([\w:.-]+)|\b(?:hasFeature|hasEntitlement|checkEntitlement|requireFeature|requirePlan|isEntitled|can_use_feature|has_feature|has_entitlement|feature_enabled|subscribed|onPlan)\s*\(\s*(?:[\w.]+\s*,\s*)?[\x27"`]([\w:.-]+)' "${ROOTS[@]}"); [ $? -eq 2 ] && echo 'blocked (rg exit 2): 2s'
CK=$(rg -o --no-filename --no-line-number --pcre2 -r '$1$2$3' "${C[@]}" "${X[@]}" '\b(?:useEntitlement|useFeature|useModuleEnabled|useFeatureEnabled|usePlanFeature|canUseFeature)\s*\(\s*[\x27"`]([\w:.-]+)|<\w*(?:Feature|Entitlement|Plan|Module)Gate\b[^>]*?\b(?:feature|entitlement|plan|module|slug|name)\s*=\s*\{?\s*[\x27"`]([\w:.-]+)|\b(?:module|requiredModule|entitlement|requiredEntitlement|requiredPlan|requiredFeature)\s*:\s*[\x27"`]([a-z][\w:.-]*)[\x27"`]' "${ROOTS[@]}"); [ $? -eq 2 ] && echo 'blocked (rg exit 2): 2c'
printf 'server keys: %s\n' "$(printf '%s\n' "$SK" | sort -u | tr '\n' ' ')"; printf 'client keys: %s\n' "$(printf '%s\n' "$CK" | sort -u | tr '\n' ' ')"
echo '-- client-only (security, routed):'; comm -13 <(printf '%s\n' "$SK" | sort -u) <(printf '%s\n' "$CK" | sort -u)
echo '-- server-only (§5: does the UI show it?):'; comm -23 <(printf '%s\n' "$SK" | sort -u) <(printf '%s\n' "$CK" | sort -u)
# 3. Plan names compared in feature checks (outside the central plan map, § 19).
echo '# 3 Plan names compared in feature checks (outside the central plan map, § 19).'
g rg -n --no-heading -i --pcre2 "${C[@]}" "${X[@]}" "\\b(?:plan|tier|subscription(?:\\.plan)?|planId|plan_id|planName|plan_name|planKey|plan_key|planSlug|plan_slug|tierName|currentPlan|current_plan)(?:\\??\\.\\w+)?\\s*(?:===?|!==?|==|!=)\\s*[\"\\x27](?:$P)[\"\\x27]|[\"\\x27](?:$P)[\"\\x27]\\s*(?:===?|!==?|==|!=)\\s*\\w*(?:plan|tier)\\b|\\b(?:plan|tier)\\w*\\s+(?:not\\s+)?in\\s*[\\[(]\\s*[\"\\x27](?:$P)[\"\\x27]|\\[\\s*[\"\\x27](?:$P)[\"\\x27](?:\\s*,\\s*[\"\\x27](?:$P)[\"\\x27])*\\s*\\]\\.includes\\(\\s*\\w*(?:plan|tier)|\\bplan\\.(?:$P)\\?|\\bPlan\\.(?:$P)\\b\\s*[=!]=" "${ROOTS[@]}"
# 4. Catalog keys with no gate reference. Set CAT_FILES to the catalog files 0c found (read them first).
echo '# 4 Catalog keys with no gate reference. Set CAT_FILES to the catalog files 0c found (read them first).'
#    CAT="<file> <file>" names them; without it, the files where 0c found a list of modules, features, entitlements or add-ons are read.
if [ -n "${CAT:-}" ]; then CAT_FILES=($CAT); else CAT_FILES=()
  while IFS= read -r f; do [ -n "$f" ] && CAT_FILES+=("$f"); done < <(rg -l --pcre2 "${C[@]}" "${X[@]}" '^\s*(?:export\s+)?(?:const|let|var)\s+(?:[A-Z][A-Z0-9_]*_)?(?:MODULES?|FEATURES?|ENTITLEMENTS?|ADDONS?|SLUGS|MODULE_KEYS|FEATURE_KEYS)\b\s*(?::[^=\n]+)?=\s*(?:Object\.freeze\(\s*)?(?:\[|new\s+Set\()' "${ROOTS[@]}"); fi
printf 'catalog files read: %s\n' "${CAT_FILES[*]:-none, set CAT}"
[ ${#CAT_FILES[@]} -gt 0 ] && for k in $(rg -o --no-filename --no-line-number --pcre2 -r '$1' '^\s*[\x27"]([\w:.-]+)[\x27"],?\s*$' "${CAT_FILES[@]}" | sort -u); do
  printf '%-28s %s\n' "$k" "$(rg -l --pcre2 "${C[@]}" "${X[@]}" "(?:@Require\\w*\\(|\\buse\\w*(?:Enabled|Entitlement|Feature)\\(|\\b(?:has|check|require|is)\\w*(?:Feature|Entitle\\w*|Plan|Module)\\(|\\b(?:module|feature|slug|entitlement|plan)\\s*[:=])\\s*\\{?\\s*[\\x27\"]$k[\\x27\"]" "${ROOTS[@]}" | wc -l | tr -d ' ')"; done
# 6. Billing wiring: 6a provider ids in runtime source (Stripe ids carry a digit and a capital; Paddle ids start 01), 6b sync handlers.
echo '# 6 Billing wiring: 6a provider ids in runtime source (Stripe ids carry a digit and a capital; Paddle ids start 01'
g rg -n --no-heading --pcre2 "${C[@]}" "${X[@]}" '[\x27"`](?:(?:price|prod|plan)_(?=[A-Za-z0-9]*\d)(?=[A-Za-z0-9]*[A-Z])[A-Za-z0-9]{8,}|(?:pri|pro|sub)_01[a-z0-9]{20,})[\x27"`]' "${ROOTS[@]}"
g rg -n --no-heading --pcre2 "${C[@]}" "${X[@]}" 'entitlements\.active_entitlement_summary\.updated|active_entitlement_summary|customer\.subscription\.(?:updated|deleted)|subscription_(?:updated|cancelled|canceled)' "${ROOTS[@]}"
