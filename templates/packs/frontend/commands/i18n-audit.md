---
description: "i18n audit: preset of /frontend-audit --classes=i18n."
kind: command
pack: frontend
allowed-tools: [Read, Write, Grep, Glob, Bash, Task, Skill]
---

# /i18n-audit [base-branch] [--whole-repo] [--routes=<glob>]

`/frontend-audit` with one family. Call it through the Skill tool, with every flag the user gave:

```text
/frontend-audit --classes=i18n <every argument the user passed>
```

What this preset adds:
- **Questions:** "Text and catalogs" on that page, plus `i18n-scan` §1 to §11 with its gate: one language and no text layer means every class is `N/A`. The other families read `N/A (out of scope)`.
- **Catalogs are always read whole,** also on a diff: a key missing from one language is never in the diff that added it to another.
- **Judge:** `@i18n-auditor` ranks the rows. `<html lang>` as accessibility stays with `/a11y-audit`.
- **High, so `NO-GO`:** a key missing in a shipped language, a placeholder that differs, text in the code on a translated page, the server's words in the wrong language. A built key with no default whose values were not looked up is open work: `GO-UNVERIFIED`.

Never: translate a missing value yourself (copy the source value, marked for the translator); cut a plural to two forms; delete a key a search did not find while a built key may use it; edit code or catalogs.

The report is `ai/audits/<date>-frontend-i18n.md`. It ends with `## What to do next`, then `/frontend-fix`.

`/frontend-audit` missing (an old install): run the `i18n-scan` skill, give its rows to `@i18n-auditor`, refute each high one, and write the same report with all eleven classes and the verdict.
