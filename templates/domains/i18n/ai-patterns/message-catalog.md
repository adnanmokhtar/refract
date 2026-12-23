---
name: message-catalog
kind: ai-pattern
description: "Pattern: message catalog with typed keys, whole-sentence messages, a safe choice of language, and formatting by region"
---

# Pattern: message catalog

**Use it** when the product has, or will have, a second language, or one language in several countries. **Not** for logs, codes and metric names, for what users wrote themselves, or for an inside tool that will stay in one language. Dates and money still need a region there.

```ts
// en.ts is the source. Every other language must have the same keys.
export const en = {
  "cart.count": "{count, plural, =0 {Your cart is empty} one {# item in your cart} other {# items in your cart}}",
  "order.shipped": "{name} sent order {number} on {date}",
  "signup.agree": "I accept the <terms>terms</terms>",
} as const;
export type Key = keyof typeof en;

export const ar: Record<Key, string> = {
  "cart.count": "{count, plural, zero {سلتك فارغة} one {منتج واحد في سلتك} two {منتجان في سلتك} few {# منتجات في سلتك} many {# منتجًا في سلتك} other {# منتج في سلتك}}",
  "order.shipped": "أرسل {name} الطلب {number} بتاريخ {date}",
  "signup.agree": "أوافق على <terms>الشروط</terms>",
};

const SUPPORTED = ["en", "ar", "pt-BR"] as const;
type Lang = (typeof SUPPORTED)[number];
const RTL = new Set(["ar", "he", "fa", "ur", "ps", "ckb"]);

// What was sent only picks from the list; it never becomes a path.
export function pickLanguage(saved: string | null, header: string | null): Lang {
  for (const wanted of [saved, ...parseAcceptLanguage(header)]) {
    const hit = SUPPORTED.find((l) => l.toLowerCase() === wanted?.toLowerCase())
      ?? SUPPORTED.find((l) => l.split("-")[0] === wanted?.split("-")[0].toLowerCase());
    if (hit) return hit;
  }
  return "en";
}
export const direction = (l: Lang) => (RTL.has(l.split("-")[0]) ? "rtl" : "ltr");

// Everything about the reader in one place, for pages and for jobs.
export function forReader(r: { lang: Lang; timeZone: string }) {
  const tag = r.lang === "ar" ? "ar-EG-u-nu-latn-ca-gregory" : r.lang;   // digits and calendar are a decision: write it here
  return {
    t(key: Key, values: Values = {}) {
      const text = catalogs[r.lang][key] ?? (metrics.inc("i18n.missing", { key, lang: r.lang }), en[key]);
      return compile(text, tag).format(values);         // compiled once per text and language, then kept
    },
    money: (m: Money) => new Intl.NumberFormat(tag, { style: "currency", currency: m.currency }).format(m.toDecimalString()),
    day: (d: Date) => new Intl.DateTimeFormat(tag, { dateStyle: "medium", timeZone: r.timeZone }).format(d),
  };
}

// A job writes to the receiver, not to whoever pressed the button.
const say = forReader(await readers.settingsOf(order.customerId));
await mail.send(to, say.t("order.shipped", { name: shop.name, number: order.number, date: say.day(order.shippedAt) }));
```

Links and bold are components at the call: `<Trans k="signup.agree" terms={(c) => <a href="/terms">{c}</a>} />`. The text stays text.

## The build checks

Same keys in each language. Same value names in each text. Every plural form that `Intl.PluralRules(lang).resolvedOptions().pluralCategories` names. No key in code that is in no file. A made-up long language (`[!!! Šåvé !!!]`) shows what was left in code and what gets cut.

## The choices

- **Text from the server.** Send a code and values, and let the page say it. For email and PDF the server needs the same files.
- **Text in the database** (product names): a row per language, with a fallback, not columns per language.
- **Address or cookie.** Public pages: the language in the address, for search engines and caches. Behind sign-in: a setting.
- **Load** only the language in use.
- **Mixed text.** `dir="auto"` on inputs and on what users wrote.

## What goes wrong

| Seen | What it does |
|---|---|
| `t("you_have") + n + t("items")` | nonsense in most languages |
| `import("./messages/" + query.lang)` | the user picks the file |
| `amount / 100` for every currency | ten times wrong for KWD |
| the greeting saved as finished text | stays in the old language for ever |
| `catalog[key] ?? key` | `checkout.total` on the screen |

Rule: `.claude/rules/i18n-localization-discipline.md`.
