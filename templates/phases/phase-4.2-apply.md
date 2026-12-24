---
phase: 4
sub-phase: "4.2"
name: apply-copy-or-author
applies-to-modes: [all]
inputs: [accepted-packs, gate-decision (COPY | AUTHOR), extracted-idioms (AUTHOR only)]
outputs: [written-files, per-track-verification-report, refract-gates CI workflow (shadow; GitHub or GitLab only), .claude/settings.json skillOverrides (level B, added never overwritten)]
exit-criteria: every selected track, domain and overlay is installed and counted
governing-rules: [A11, A12, A14, A15, N10, N11]
imported-by: templates/phases/phase-4-apply.md
---

# 4.2 to 4.4b: packs, domains, business content

Order: 4.2.a, 4.2.b, 4.2-AUTHOR, 4.2.c, 4.2.d, 4.4, 4.4a, 4.4b, then 4.2.e, which reads everything installed.

## Rules

- **No-thinning rule**: pack files are copied word for word, by the shell. Never retype or shorten one. 4.6 adds to them later; it never trims.
- **A file that is there stays.** `--force-replace-all` overwrites it, `--force-keep-all` never does.
- **A skill is its name, not its path.** `.claude/skills/<name>/SKILL.md` is the shape to write; `.claude/skills/<name>.md` is the old one and counts as installed. Never leave both: a script that refuses exits 4.
- The old shape may stay. To move it: `apply-study-decisions.sh "$TARGET_REPO" --migrate-skill-shape`, read the list, then again with `--apply`.

## Track order

`delivery` first, always: it owns `/add-feature`, and the first track to bring a name keeps it.

- A stack pack's `add-feature.md` is installed as `add-feature.<track>.md`, even when the bare name is free.
- Any other command that two packs ship: the first is `<name>.md`, the next `<name>.<track>.md`, and `.claude/_command-variants.md` records it. Nothing is overwritten.
- Two agents, lenses or rules with one name and different text: `install-claim.sh` exits 4 and copies nothing of that kind. **HALT, fix the templates.** Never solve it with the order.
- `delivery` skills `lane-backend`, `lane-frontend`, `lane-mobile` go in only with that track.

## 4.2.a Inventory

In the plan, before anything is copied: files per track, how many are new, how many are there already, and the total.

## 4.2.b Copy

Set the first two lines, then run it all in bash.

```bash
TRACKS="delivery security code-quality documentation learning"   # delivery first, then every selected track
FRAMEWORKS=""; MINIMAL=0                                         # FRAMEWORKS: every name in the tracks' references/ folders that the profile shows, not frameworks only: nestjs, postgres, docker, terraform, kubernetes; MINIMAL=1 for --minimal
cd "$TARGET_REPO" || exit 1
P="$HOME/.claude/templates/packs"; S="$HOME/.claude/scripts"; PROFILE=.claude/codebase-profile.md
mkdir -p .claude/commands .claude/skills .claude/references ai/patterns
want() {   # track kind name: everything, or the pack's short list under --minimal
  [ "$MINIMAL" = 1 ] && [ "$1" != learning ] && [ -f "$P/$1/_essentials.md" ] || return 0
  sed -n "s/^  $2:[[:space:]]*\[\(.*\)\].*/\1/p" "$P/$1/_essentials.md" | tr -d ' ' | tr ',' '\n' | grep -qx "$3"
}
note() { echo "  $1"; printf -- '- %s\n' "$1" >> .claude/_command-variants.md; }
bash "$S/install-claim.sh" "$PWD" --reset
for t in $TRACKS; do
  for kind in agents lenses rules; do                            # lenses are never reduced: agents read them
    stage=$(mktemp -d "${TMPDIR:-/tmp}/stage.XXXXXX") || exit 1
    for f in "$P/$t/$kind"/*.md; do n=$(basename "$f" .md)
      [ -f "$f" ] && { [ "$kind" = lenses ] || want "$t" "$kind" "$n"; } && cp "$f" "$stage/"; done
    bash "$S/install-claim.sh" "$PWD" "$kind" "$t" "$stage" || { rc=$?; echo "HALT: install-claim.sh exit $rc on $t/$kind"; exit $rc; }
  done
  for f in "$P/$t"/commands/*.md; do [ -f "$f" ] || continue
    n=$(basename "$f" .md); want "$t" commands "$n" || continue
    d=".claude/commands/$n.md"; v=".claude/commands/$n.$t.md"
    if [ "$n" = add-feature ] && [ "$t" != delivery ]; then [ -e "$v" ] || { cp "$f" "$v"; note "add-feature: $t preset is $n.$t.md"; }
    elif [ ! -e "$d" ]; then cp "$f" "$d"
    elif ! cmp -s "$f" "$d" && [ ! -e "$v" ]; then cp "$f" "$v"; note "$n: $t variant is $n.$t.md"; fi
  done
  for d in "$P/$t"/skills/*/; do [ -d "$d" ] || continue
    n=$(basename "$d"); want "$t" skills "$n" || continue
    case "$n" in lane-backend|lane-frontend|lane-mobile) case " $TRACKS " in *" ${n#lane-} "*) ;; *) continue ;; esac ;; esac
    [ -e ".claude/skills/$n" ] || [ -e ".claude/skills/$n.md" ] || cp -R "${d%/}" .claude/skills/   # with the slash, macOS copies only the contents
  done
  for f in "$P/$t"/ai-patterns/*.md; do [ -f "$f" ] || continue
    n=$(basename "$f"); want "$t" ai-patterns "${n%.md}" || continue
    if [ ! -e "ai/patterns/$n" ]; then cp "$f" ai/patterns/; elif ! cmp -s "$f" "ai/patterns/$n"; then echo "  kept: ai/patterns/$n, $t's copy not installed"; fi
  done
  linked=$(grep -hoE '\.\./references/[a-z0-9-]+' "$P/$t"/agents/*.md "$P/$t"/commands/*.md 2>/dev/null | sed 's|.*/||' | sort -u)   # pages this track's own files link to
  for fw in $FRAMEWORKS $linked; do f="$P/$t/references/$fw.md"; [ ! -f "$f" ] || [ -e ".claude/references/$fw.md" ] || cp "$f" .claude/references/; done
done

bash "$S/verify-profile-contract.sh" . --warn-only
if grep -qE '^[[:space:]]*is_multi_track:[[:space:]]*true' "$PROFILE"; then
  for t in $TRACKS; do
    roots=$(sed -n '/track_roots:/,/^[^[:space:]]/p' "$PROFILE" | sed -nE "s/^[[:space:]]+$t:[[:space:]]*\"?([^\"#]*)\"?.*/\1/p" | head -1)
    [ -z "$roots" ] || for f in "$P/$t"/rules/*.md; do [ ! -f ".claude/rules/$(basename "$f")" ] || bash "$S/scope-rules.sh" ".claude/rules/$(basename "$f")" "$roots"; done
  done
fi
bash "$S/wire-rule-imports.sh" . --apply
bash "$S/retarget-probes.sh" . --apply
bash "$S/apply-study-decisions.sh" "$PWD" --rewrite-links
```

- `verify-profile-contract.sh` says a key is missing: complete `phase-2-profile.md` field 17, then run from that line again. **HALT when `is_multi_track` is true and `track_roots` is empty**: every rule would be scoped to nothing.
- The baseline rules are for all code. Never scope them.
- `--minimal` never reduces the baseline, `learning`, the domains, the business content or the adapters. A track without `_essentials.md` is copied whole.

## 4.2-AUTHOR

For each track in AUTHOR mode, after its copy. For each topic in `templates/packs/<track>/_topics.md`:

1. Find its block in `.claude/_extracted-idioms.md`, or where the topic's `extracts_from` points.
2. **There is evidence**: write the topic with the pack's own authoring section, or `extract-base-class-idiom` § Step 6 when it has none. Real paths, real users, real pitfalls. Every method, path, line and count comes from a file that was read.
   **There is none**: the pack's copied file stays. If the copy brought no file for this topic, copy what its `fallback:` field names, word for word. Never look for `_examples/<topic>.md` yourself: the field may point elsewhere on purpose. `stub-from-sections` means a stub made from the topic's `sections:`. No `fallback:` at all: `_examples/<topic>.md`, then the nearest pack file, then a stub. End it with `<!-- TODO: re-author from extraction once base class exists -->`.
3. A file for this topic exists: keep its section order and voice. Add missing sections at the end.

A topic that resolves to nothing: HALT before you write.

## 4.2.c Count

After each track, compare what landed with the inventory. Short: run 4.2.b once more. A whole kind that should be there and is empty: **HALT**, do not go to 4.3.

## 4.2.d Gates in CI

Install the shadow job: it records every gate and never fails the build. Never overwrite a file, edit the project's pipeline, or change branch protection.

```bash
C="$HOME/.claude/templates/ci"; cd "$TARGET_REPO" || exit 1
put() { if [ -e "$2" ]; then echo "  ci-skip: $2 exists, kept"; else mkdir -p "$(dirname "$2")"; cp "$C/$1" "$2" && echo "  ci-add: $2"; fi; }
[ -f .claude/scripts/gate-check.py ] || echo "  WARN gate-check.py missing: run apply-baseline-sync.sh --apply"
if [ -d .github ] || git remote -v 2>/dev/null | grep -q 'github\.com'; then
  put refract-gates.github.yml .github/workflows/refract-gates.yml
  put refract-baselines-main.github.yml .github/workflows/refract-baselines-main.yml
  echo "  OWNER, when a gate leaves shadow mode, on a protected branch:"
  echo "    gh api -X POST repos/{owner}/{repo}/branches/<default>/protection/required_status_checks/contexts -f 'contexts[]=refract-gates'"
  echo "  On an unprotected branch, add refract-gates as a required check in the branch settings."
fi
if [ -f .gitlab-ci.yml ]; then
  for j in refract-gates refract-baselines-main; do
    put "$j.gitlab.yml" ".gitlab/$j.gitlab-ci.yml"
    grep -q "$j.gitlab-ci.yml" .gitlab-ci.yml || echo "  OWNER: under include: in .gitlab-ci.yml add  - local: .gitlab/$j.gitlab-ci.yml"
  done
  echo "  OWNER: add a nightly pipeline schedule for the slow baselines"
fi
```

Copy each `ci-` and `OWNER` line into the final report. Neither host: write `gates: local Stop hook only, no CI host detected`.

## 4.2.e Skill listing

Last, after every copy:

```bash
~/.claude/scripts/apply-skill-overrides.sh "$TARGET_REPO" --apply
```

It lists most skills by name only, and only adds entries. Copy its last block into the report. `REFUSED`: report it, do not edit around it. It does not reach a plugin's skills; say so.

## 4.4 Technical domains

Union of `technical_signals:` in the profile and the run's `--include=` keys.

```bash
INCLUDE_FLAGS=""                                                 # this run's --include values
cd "$TARGET_REPO" || exit 1
D="$HOME/.claude/templates/domains"; S="$HOME/.claude/scripts"; PROFILE=.claude/codebase-profile.md; R=.claude/_domain-coverage-report.md
found=$(grep -m1 -E 'technical_signals:[[:space:]]*\[' "$PROFILE" | sed -E 's/.*\[//; s/\].*//' | tr ',' '\n')
forced=$(printf '%s\n' "$INCLUDE_FLAGS" | tr ', ' '\n\n')
: > "$R"
for sig in $(printf '%s\n%s\n' "$found" "$forced" | tr -d ' ' | grep -v '^$' | sort -u); do
  conf=$(sed -n '/technical_signal_confidence:/,/^[^[:space:]]/p' "$PROFILE" | sed -nE "s/^[[:space:]]*$sig:[[:space:]]*//p" | head -1)
  if [ ! -d "$D/$sig" ]; then
    [ -d "$HOME/.claude/templates/packs/$sig" ] || echo "- ❌ $sig: no such domain" >> "$R"; continue
  fi
  if [ -z "$conf" ]; then printf '%s\n' "$forced" | grep -qx "$sig" && conf="forced by --include" || { echo "- ❌ $sig: no confidence row" >> "$R"; continue; }; fi
  for kind in lenses rules ai-patterns; do
    bash "$S/install-claim.sh" "$PWD" "$kind" "domain:$sig" "$D/$sig/$kind" || { rc=$?; echo "HALT: install-claim.sh exit $rc on domain $sig/$kind"; exit $rc; }
  done
  mkdir -p .claude/commands
  for f in "$D/$sig"/commands/*.md; do [ -f "$f" ] || continue; d=".claude/commands/$(basename "$f")"
    if [ ! -e "$d" ]; then cp "$f" "$d"; elif ! cmp -s "$f" "$d"; then echo "  kept: $d, domain $sig's copy not installed"; fi; done
  echo "- ✅ $sig: applied ($conf)" >> "$R"
done
bash "$S/scope-domain-rules.sh" . --apply
bash "$S/apply-study-decisions.sh" "$PWD" --rewrite-links
```

- Any ❌ in `_domain-coverage-report.md`: **HALT**. Fix the key or its confidence row in the profile (field 11), then run it again.
- The audit fails on a detected signal that is neither applied nor skipped with a reason.

## 4.4a Modules and stack

From `_extracted-codebase.md` (else `_codebase-scan.md`, else `codebase-profile.md`):

- `## Modules` into `ai/modules.md`: name, path **from the repo root** (`apps/api/src/modules/orders/`; the module-boundary hook reads it), what it owns, its public surface, what crosses it. Boundaries only when they were found.
- `## Stack` into `ai/stack.md`: each value from a manifest.

Only a file that is still a stub (`phase-4-templates.md` § 4.7) is filled. One the team wrote gets a dated line at most.

## 4.4b Business domain

For each `business_domain` in the profile, copy from `~/.claude/templates/business-domains/<domain>/`:

| From | To |
|---|---|
| `glossary.md` | `ai/core/glossary.md` |
| `core-flows.md` | `ai/business-flows.md` |
| `feature-checklist.md` | `ai/business-feature-checklist.md` |
| `compliance.md` | `ai/business-compliance.md` |
| `stakeholders.md` | `ai/core/stakeholders.md` |
| `anti-patterns.md` | `ai/runtime/domain-anti-patterns.md` |

Then write `ai/business-domain.md`: the domain or domains, the signals that say so, links to the six. Two domains: join the glossaries without doubles; flows and checklists get a heading per domain. A file the team wrote stays.

### 4.4b.1 Regulatory overlay

For each regime in the Constraints of § 2.y:

- `[SHIPPED]`: append `~/.claude/templates/<file>` to `ai/business-compliance.md` under a heading with the regime's name.
- Anything else: append the research stub of `phase-4-templates.md` § Regulatory stub.
- Add `## Regulatory anti-patterns (<regimes>)` to `ai/failures/_regulatory-checklist.md`.

| Regime | File | Status | For |
|---|---|---|---|
| GDPR | `regulatory-overlays/gdpr.md` | [SHIPPED] | users in the EU |
| PCI-DSS | `regulatory-overlays/pci-dss.md` | [SHIPPED] | card payments |
| SOC2 | `regulatory-overlays/soc2.md` | [SHIPPED] | B2B security audits |
| HIPAA | `regulatory-overlays/hipaa.md` | [SHIPPED] | health data, US |
| CCPA / CPRA | `regulatory-overlays/ccpa.md` | [PLANNED] | users in California |
| ISO-27001 | `regulatory-overlays/iso-27001.md` | [PLANNED] | formal infosec |
| NPHIES | `regulatory-overlays/nphies.md` | [PLANNED] | health claims, Saudi Arabia |
| SCFHS | `regulatory-overlays/scfhs.md` | [PLANNED] | health practitioners, Saudi Arabia |
| MOH-SA | `regulatory-overlays/moh-sa.md` | [PLANNED] | health, Saudi Arabia |
| CBAHI | `regulatory-overlays/cbahi.md` | [PLANNED] | health accreditation, Saudi Arabia |
| SAMA | `regulatory-overlays/sama.md` | [PLANNED] | finance, Saudi Arabia |
| CBUAE / SCA | `regulatory-overlays/uae-finance.md` | [PLANNED] | finance, UAE |
| FERPA | `regulatory-overlays/ferpa.md` | [PLANNED] | education, US |
| LGPD | `regulatory-overlays/lgpd.md` | [PLANNED] | users in Brazil |
| PDPA | `regulatory-overlays/pdpa.md` | [PLANNED] | users in Singapore, Thailand, Malaysia |
