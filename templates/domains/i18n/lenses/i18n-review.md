# i18n lens: domain `i18n`

Read by `@ux-reviewer` (ui-ux pack), else by `@code-reviewer`, on top of its own review. Cite `path:line`; say what a reader of which language sees. "Fine in English" clears nothing. With the frontend pack, take keys, plurals and formats from `i18n-scan` and do not grade them twice.

## Checklist

**Text**
- Is every text people read a message: labels, `alt`, `aria-label`, titles, errors, email, SMS, PDF?
- Is each sentence one message with named values, or glued from parts?
- Plural by the library, with all forms of each language?
- Does code compare or store finished text?

**Which language**
- From a fixed list? Can what was sent become a path, import or cache key?
- For an email or job: the receiver's language and time zone, or the sender's?
- Is the cache split by language?

**When it is missing**
- What does the reader see: fallback, key or error? Does the build stop?

**Numbers, dates, money**
- Are language, time zone and currency given? Calendar and digits chosen?
- Decimals by currency, or always two?
- "Today" and day limits in whose time zone?
- Can a typed `1.234,50` or `١٢٣` be read back?

**Direction**
- `lang` and `dir` on `<html>`? Start and end, or left and right?
- Do arrows turn, and phones, codes and names stay in order?
- Room for longer words?

**Safety**
- Is a translation ever run as HTML? Is a user's value inside it escaped?

## Severity

- **BLOCKER**: text that cannot be translated on a main path; glued sentence; plural by `n === 1`; translation as HTML; language from the request used in a path; raw key or error shown.
- **HIGH**: money or date in the wrong form or zone; email in the sender's language; layout not turned where a right-to-left language ships; no build check on keys.
- With one language and no plan for another, the text rows are LOW.
