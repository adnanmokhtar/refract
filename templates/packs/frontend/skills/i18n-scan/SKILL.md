---
name: i18n-scan
description: "Use when asked to audit, review or check translations, languages, Arabic or right-to-left, or whether a product is ready for a second market: keys missing from one language, text left in code, plurals, dates and money, mirrored layout, <html lang>."
kind: skill
pack: frontend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: i18n-scan

What a person meets in the app's other languages: a raw key, a wrong word or plural, a mirrored layout.

## Run

**Gate first.** Count the languages the product ships (config, language folders, a brief that names a second market).
Two or more: every class. A text layer with one language: §2, §4 and §7. One language and no layer: every class is `N/A`.

1. **Keys, always.** With a shell: `python3 scripts/catalog-parity.py <repo-root> --used=<source roots, comma separated>` from this skill's folder. Without
   one, do it by hand, because it finds what no reading of one file shows:
   - list the keys of each language file and compare the lists, both ways, file by file and level by level;
   - take **every** key the code uses (`t('a.b')`, `$t(`, `formatMessage({ id`, `<Trans i18nKey=`; add the namespace of `useTranslations('a')` or
     `useTranslation('a')`) and look for it in **every** language file. One missing language is one finding: the key, the language, the line that uses it.
2. **About 40 files or fewer:** read every screen, layout, form and helper whole and put each § question to it.
3. **More, with a shell:** `bash scripts/i18n-scan.sh <repo-root>`. **No shell:** search each § for its words; the row reads `checked (manual)`.
4. A search cannot see: a label from an array or a default prop, text built in a hook, an e-mail, a print or PDF template, a design-system prop that sets a side.

A hit is a fault when the text or layout is shown on a page a shipped language reaches, and no wrapper, fallback or override already handles it.

## Classes

### 1. Text written in the code
Words: text between tags, `placeholder=`, `aria-label=`, `alt=`, `title=`, `toast.`, `confirm(`, `message:`.
Safe: a brand, a code, a unit, an example format (`john@example.com`), data, developer text (`console`, a thrown error never shown), text inside `<Trans>` or
Angular `i18n`, SwiftUI `Text("…")`. High for new code and for a name only a screen reader hears; else medium. Proof: pseudo-language walk (V111).

### 2. Catalogs
- **A key used in code and absent from a language**, or from all of them: the user sees the key, or another language. High. A fallback language is still the wrong
  language unless the product says so in writing.
- The placeholder differs between languages (`{{count}}` and `{count}`): high.
- A key built at run time (`t('status.' + s)`): find every value `s` can take and look up each one. A value with no key and no default is the fault.
- A key nobody uses: low, after the built keys are ruled out.

Source alone proves the first two: cite the line that uses the key and the file that lacks it. Proof otherwise: the missing-key run (V133).

### 3. Plurals and joined sentences
Words: `=== 1 ?`, `'s' : ''`, `t(…) +`, two `t(` in one string.
Each language needs its own forms (Arabic six: zero, one, two, few, many, other). A sentence built from pieces cannot be reordered by a translator.
Safe: an empty state chosen by `count === 0`. High with Arabic or a Slavic language. Proof: 0, 1, 2, 3, 11, 100, 101 (V134).

### 4. Dates, numbers, money
Words: `toLocaleDateString()`, `toLocaleString('en-US')`, `Intl.` with a fixed language, `toFixed(2)`, a currency sign beside `${`.
Safe: a format for an API, a file or an input; a project `formatMoney()` that takes the active language (read it once). Currencies do not all have two decimals.
Medium; also `ssr-audit` §1 when it renders on the server. Proof: V135.

### 5. Left and right
Words: `margin-left`, `text-align: left`, `left:`, `ml-`, `pr-`, `text-left`, `rounded-l`, `ArrowRight`, `ChevronLeft`, `marginLeft`.
Use start and end. An arrow that means next or back flips. Safe: equal pairs, a rule under `[dir]`, `rtl:` or `ltr:`, content that stays left to right (code, phone
numbers, charts, maps), up and down properties, a play or clock icon. Medium; high when the main language is right to left. Proof: mirror render (V112, V136).

### 6. Longer words
Words: `w-[110px]`, `width: 90px`, `truncate`, `whitespace-nowrap` on a translated label. The fault is a label cut with no way to read it whole. Medium. Proof: V132.

### 7. `<html lang>` and `dir`
Words: `<html lang="en"`, `documentElement.lang`, `dir=`. Both follow the active language on the first load **and** after a switch. High. Source proves a fixed value
in a product of several languages. Proof of a switch: V137.

### 8. Sorting and matching names
Words: `.sort(`, `localeCompare(x)`, `toLowerCase() ===`. Safe: ids, codes, ISO dates. Low; medium for a list people scan by name. Proof: V138.

### 9. Native catalogs
Android `strings.xml`, iOS `.xcstrings` and `.strings`, Flutter ARB: the same script, the same faults as §2. Safe: `translatable="false"`.

### 10. The server's own words shown to the user
Words: `{error.message}`, `toast.error(err.message`, helpers named like `errorMessage`. Read each helper once: it carries every caller. Safe: a server that answers in the
user's language and a client that asks for it. High. Proof: a marked server message is not visible (V139).

### 11. A name inside a sentence of the other direction
Words: `{user.name}` beside text, a name passed to `t(`. Isolate with `<bdi>` or `dir="auto"`. Low; medium for names, phones and amounts inside right-to-left text. Proof: V140.

## The catalog script

`catalog-parity.py` reads JSON, YAML, TS/JS, ARB, Android, iOS, PO and XLIFF; `--max=60` caps the rows, `--locales=` keeps a rare code, `--self-test` checks it, exit 1 means
a finding row. `--v1=<laravel root>` compares a port with the old `lang/` folder (rows graded under §2 and §3; no `lang/` prints `blocked`). `dynamic-prefix`, `unused-key`,
`same-as-base`, `placeholder-token` and `untranslated-slot` rows are candidates to read.

**The prefix × union sweep.** For each built key: the keys under the prefix, against the values its variable can hold (union, enum, schema; cite it). A value with no key
is `missing (dynamic)`; a key with no value is `dead (dynamic)`; a variable with no limit and no default at the call is a high finding.

## Proof

Oracles are in `proof-oracles.md` (V111, V112, V132 to V140). Pseudo-language: wrap catalog **values**, never the page. A site whose test did not run is still printed as
`Unconfirmed`, with that test. What looks wrong and is not: `precedents/ui.md` § 47-48, § 76-83, § 106-107.

## Report

One line per site or key, opening with its own `path:line`: the §, the language and page, what the user sees, the proof, the fix in the project's own library. Close with
all eleven classes: `checked (k hits → m)`, `checked (static keys only)`, `checked (manual)`, `N/A (<why>)`, `NOT-RUN (<why>)` or `Live, unreviewed (n hits)`.

Never fix by hiding: a machine translation shipped as final text, a plural cut to two forms, `dir="ltr"` on a whole screen, a key deleted because a search missed its built use.

Neighbours: `a11y-code-scan` §2 (a missing name), `client-data-scan` §6 (language in a cache key), `seo-audit` (`hreflang`). `@i18n-auditor` judges the rows.
