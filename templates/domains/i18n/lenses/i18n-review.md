# i18n lens: domain `i18n`

Read by `@ux-reviewer` (ui-ux pack), else by `@code-reviewer`, on top of its own review. Say what a reader of which language sees; "fine in English" clears nothing. With the frontend pack, take keys, plurals and formats from `i18n-scan` and do not grade them twice. **!** blocks the merge. With one language and no plan for another, the text rows are LOW.

- **!** Is every text people read a message: labels, `alt`, `aria-label`, titles, server errors, email, SMS, PDF?
- **!** Each sentence one message, or glued from parts? Plural by the library, with all forms of each language?
- **!** Can the language that was sent become a path, import or cache key?
- **!** Is a translation ever run as HTML?
- **!** Missing text: fallback, raw key or error? Does the build stop?
- Email or job: the receiver's language and time zone, or the sender's?
- Does code compare or store finished text?
- Is the cache split by language, on the CDN too?
- Decimals by currency, or always two? Calendar and digits chosen?
- "Today" and day limits in whose time zone?
- Can a typed `1.234,50` or `١٢٣` be read back?
- `lang` and `dir` on `<html>`? Do arrows turn, and phones, codes and names stay in order?
- Room for longer words (German runs about a third longer)?
