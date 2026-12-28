---
name: message-catalog
kind: ai-pattern
description: "Pattern: message catalog with typed keys, whole-sentence messages, a safe choice of language, and formatting by region"
---

# Pattern: message catalog

For a second language, now or later, or one language in several countries. What users wrote, logs and codes are not translated.

- **The source language is a typed object**; every other is a `Record` of the same keys, so a missing one does not compile. ICU messages: Arabic needs `zero, one, two, few, many, other`; Russian and Polish have four forms, French and Spanish three.
- **Choosing the language**: the user's saved one, then the browser's, each matched to the fixed list (exact, then by base language), else the default. What was sent only picks; `import("./messages/" + query.lang)` lets the user pick the file.
- **`forReader({ lang, timeZone })`** gives text, money and dates together, for pages and jobs. A job builds it from the receiver's saved settings.
- **Digits and calendar are a decision**, written once in the tag: `ar-SA` gives Hijri dates in some runtimes and not in others, `ar-EG` gives Arabic digits; `ar-EG-u-nu-latn-ca-gregory` fixes both.
- **Money**: `Intl.NumberFormat` with the currency's own decimals. `amount / 100` is ten times wrong for KWD.
- **"Today"** is worked out in the time zone of the person or shop; days are added by calendar, not by hours.
- **Links and bold** are components at the call (`<Trans … terms={…}>`); the text stays text.
- **Missing in production**: the fallback language, and a counter. `catalog[key] ?? key` puts `checkout.total` on the screen.
- **Text from the server**: send a code and values, let the page say it. Email and PDF need the same files on the server.
- **Text in the database** (product names): a row per language with a fallback.
- **Address or cookie**: public pages carry the language in the address; behind sign-in it is a setting.
- **Direction**: `lang` and `dir` on `<html>`, `dir="auto"` on inputs and on what users wrote. Turn arrows, not logos or numbers.
- Sorting names and changing case need the language.

**Build checks**: same keys, same value names, every form that `Intl.PluralRules(lang).resolvedOptions().pluralCategories` names, no key in code that is in no file. A made-up long language (`[!!! Šåvé !!!]`) shows what was left in code and what gets cut.
