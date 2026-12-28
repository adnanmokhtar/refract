---
purpose: Canonical sibling-shape halt VERDICT vocabulary shared by every `/add-feature` variant. Each pack keeps its own stack-specific halt CRITERIA inline and links here for the verdict enum so the three variants stop speaking three dialects.
imported-by: templates/packs/delivery/skills/lane-{backend,frontend,mobile}/SKILL.md (cut from the former stack add-feature commands; and any future add-* command with a sibling-mirror gate).
---

# Sibling-shape halt — canonical verdict vocabulary

Before success is declared or a merge, compare each new file with **≥2 sibling files** of its module, on the axes the command lists. These three words, nothing else:

| Verdict | Meaning | Action |
|---|---|---|
| `aligned` | Matches ≥2 siblings on every axis the command checks. | Pass. |
| `drifted` | One or more axes diverge. | **HALT before merge.** Re-shape to match siblings (default), or, for an intentional and load-bearing deviation, write an ADR and promote the row to heavy tier. Drift without an ADR is forbidden. |
| `no-siblings` | First feature of its kind in the module. | **Escalate to the user** to bless the shape others will copy. It is a technical call: under the project's `askPolicy` `technical: decide` the run takes the shape the project's rules and best practice give and lists it in the end report for approval ([`ask-policy.md`](ask-policy.md) § 3). |

One diverging axis is enough for `drifted`; there is no "mostly aligned". A stack's own blocker output (mobile's `BLOCKER:<axis>`, a frontend `regressed`) maps onto `drifted`.
