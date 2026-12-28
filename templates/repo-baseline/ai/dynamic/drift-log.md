# Drift log
<!-- refract:registry — rows are added as work happens; an empty one is its correct state, not an unwritten stub -->

Where code DIVERGES from a documented convention, rule or ADR. Appended by `/detect-drift` (learning pack) or by hand.

## Format per entry

```
### <YYYY-MM-DD> — <one-line summary>
Source: `convention-drift-detector` agent | manual | CI check
Severity: low | medium | high
Type: code-vs-rule | rule-vs-reality | rule-vs-rule | unclear

Finding:
<concrete file:line evidence>
Rule violated / convention diverged: <link to rule or convention>

Possible resolutions (pick ONE):
- [ ] FIX CODE — bring code into line with rule. Owner: ____. Target: ____.
- [ ] UPDATE RULE — code is right; rule is stale. Update `<rule>` to match. ADR if material.
- [ ] DOCUMENT EXCEPTION — both right; this case is special. Write ADR documenting the exception.
- [ ] REJECT FINDING — false positive (e.g., generated code, intentional test fixture).

Status: OPEN | IN_PROGRESS | RESOLVED → <action taken> | REJECTED
```

**High**: security, correctness or cross-tenant safety; fix now. **Medium**: a divergence several developers meet; schedule. **Low**: cosmetic.

Resolved entries move monthly to `ai/audits/drift-resolved-YYYY-MM.md`.
