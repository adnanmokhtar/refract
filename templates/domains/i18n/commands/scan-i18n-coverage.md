---
description: "Scans translations, languages, Arabic and right-to-left: text left in code, missing keys, wrong plurals, dates and money in the wrong form, emails in the wrong language. Read-only; ends with a verdict and a table per language."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /scan-i18n-coverage [path or feature | whole repo]

What does a reader of each language meet that is wrong, missing or foreign? Changes no text and no code. One language only and no plan for a second: say so, and check dates, money and time zone.

1. **The parts**: message files, their reader, the list of languages, the fallback, where language and time zone come from. A missing one is the first finding.
2. **Count with a script, never by eye.** Files: keys missing per language, value names that differ, plural forms missing, texts equal to the source. Code: keys used and in no file, keys nobody uses, keys built from parts (list as not followed). With the frontend pack run `i18n-scan` and take its rows; do not grade them twice.
3. Put `.claude/lenses/i18n-review.md` to what shows text, and to what a page scan misses: emails, SMS, push, PDF, exports, server errors, database texts.
4. **Follow three readers**: one in Arabic on a phone, one in a time zone eight hours away, one who gets an email because someone else pressed a button. Which language, digits, date and direction, and which line decides?

What refutes: a code only developers see, a brand name, a wrapper that adds the language, a style made flippable by the build. In doubt it stays, as `Unconfirmed`. A translation can be missing or lack a form; that it is bad language is `Unconfirmed` until a speaker agrees.

## Report

```
## /scan-i18n-coverage: <NO-GO | GO-UNVERIFIED (<n>) | GO>   source <language>, <n> keys
| Language | Has | Missing | Value names differ | Plural forms missing | Direction |
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <the text or key>  <what which reader sees>
  Fix: <key and message>. Verify: <test>
Unconfirmed: <path:line>  <open link> · <what settles it>
Not used by any code: <keys>
## What to do next
```

Numbers come from the script; show how it counted. A line per finding; forty texts left in one folder are one line per file with a count, the full list below. A shipped language with raw keys, untranslatable text on a main path, or translations run as HTML is **NO-GO**. **GO-UNVERIFIED (n)**: only open items. **GO**: neither.
