---
description: "Use when asked to audit, review or check translations, languages, Arabic or right-to-left: text left in code, missing keys, wrong plurals, dates and money in the wrong form, emails in the wrong language. Read-only; ends with a verdict and a table per language."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /scan-i18n-coverage [path or feature | whole repo]

What does a reader of each language meet that is wrong, missing or foreign? Changes no text and no code.

## How to run

1. **Find the parts**: message files, the function that reads them, the list of languages, the fallback, where language and time zone come from. A missing one is the first finding. One language only and no plan for a second: say so, and check dates, money and time zone.
2. **Count with a script, never by eye.** From the files: keys missing per language, value names that differ, plural forms missing for the language, texts equal to the source. From the code: keys used and not in a file, keys in files that nobody uses (keys built from parts: list as not followed). With the frontend pack run `i18n-scan` and take its rows; do not grade them twice.
3. **Read the files that show text, whole and freely, first**: pages, components, and what the page scan misses: emails, SMS, push, PDF, exports, server errors, database texts. Note everything wrong, of any kind, with `path:line`.
4. Then put every question of `.claude/lenses/i18n-review.md` to each in turn.
5. **Follow three readers**: one in Arabic on a phone, one in a time zone eight hours away, one who gets an email because someone else pressed a button. Which language, digits, date, direction do they get, and which line decides?
6. **Refute**: a code only developers see, a brand name, a wrapper that adds the language, a style made flippable by the build. Drop a note only when you can quote it. In doubt it stays, as `Unconfirmed`. You may say a translation is missing or lacks a form; that it is bad language is `Unconfirmed` until a speaker agrees.
7. Print everything that stands, then ask once more: what else is wrong that no question named?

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

- Numbers come from the script; show how it counted.
- Every finding has its own line. Forty texts left in one folder are one line per file with a count, and the full list below.
- A shipped language with raw keys, untranslatable text on a main path, or translations run as HTML is **NO-GO**.
