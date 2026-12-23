# Look-alike calls: V1 → V2, and the input that tells them apart

Open this when you hold a V1 call and a V2 call on the same path. A pair that is not here is read from both manuals before it is reported.

| V1 (PHP) | V2 (JS / TS) | They differ on | § |
|---|---|---|---|
| `round($x, 2)` (half away from zero) | `Math.round(x * 100) / 100` (ties toward +∞) | negative halves: `round(-1.125, 2)` = −1.13, the JS form gives −1.12 | 1 |
| `round($x, 2)` (PHP < 8.4 pre-rounds) | `Number(x.toFixed(2))` (rounds the binary value) | `1.005`, `2.675`: V1 1.01 / 2.68, V2 1.00 / 2.67 | 1 |
| `round` per line, then `+=` | one rounding of the subtotal | multi-line sums differ by cents | 2 |
| `Money::allocate` (remainder to the first parts) | `round(total / n)` repeated | 100.00 / 3 sums to 99.99 | 2 |
| `intdiv($a, $b)` (toward zero; `intdiv(-3, 2)` = −1) | `Math.floor(a / b)` / `Math.round(a / b)` | negative dividends (floor), any remainder ≥ half (round) | 4 |
| `max:N` on a string (characters) / `mb_strlen` | `Buffer.byteLength(s) > N` / `s.length` (UTF-16 units) | Arabic (2 bytes), emoji (2 units) | 5 |
| `mb_substr($s, 0, N)` | `s.substring(0, N)` / `slice(0, N)` | a surrogate pair cut at N leaves a lone surrogate | 5 |
| `array_search(...) === false` (0 is a hit) | `!arr.indexOf(x)` (−1 is truthy, 0 is falsy) | the first element reads as "absent" | 5 |
| `explode(',', $s, 2)` (last part keeps the rest) | `s.split(',', 2)` (the rest is dropped) | any field holding the delimiter | 5 |
| `strtolower` / `strtoupper` (byte-wise ASCII) | `toLowerCase()` / `toLocaleLowerCase(tr)` | Turkish İ/ı, non-ASCII | 5 |
| query with no `orderBy` on MySQL (PK order in practice) | the same on Postgres (unspecified) | pagination duplicates and skips; `->first()` picks another row | 6 |
| `->orderByDesc('score')->first()` (ties by PK) | `findOne(…, { orderBy: { score } })` with UUID ids | which tie wins | 6 |
| `'labels' => $x->pluck()->values()` (always `[]`) | `cond ? list : undefined` (key dropped) | empty collections | 7 |
| `'closed_at' => $x?->iso()` (key with `null`) | `...(x && { closed_at })` (key absent) | unset values | 7 |
| `json_encode([])` = `[]`; `12.0` → `12` | `{}` / `12` / `12.0` per serializer | empty maps, whole decimals | 7 |
| `Carbon::parse($in)` (app zone) | `dayjs(in)` (process zone) vs `dayjs.tz(in, zone)` | a server `TZ` ≠ the business zone | 8 |
| `trans_choice` pipes and ranges | i18next CLDR categories | Arabic counts 0, 2, 3–10, 11–99 | 9 → frontend |

Other V1 stacks:

| Stack | Money and integers | Text | Order and nulls | Time |
|---|---|---|---|---|
| Rails | `round(half: :even)` options, `BigDecimal` | `String#length` counts characters | no `.order` on MySQL; `as_json` keeps `nil` | `Time.zone` |
| Django / Python | `round()` is half-even; `//` and `%` floor | `len` counts code points | `exclude_none` drops keys | `USE_TZ`, `zoneinfo` |
| Java / Spring | `BigDecimal` with a `RoundingMode`; integer `/` truncates | `length()` counts UTF-16 units; case mapping follows the default locale | JPA order | `ZoneId.systemDefault()` |
| Go | `math.Round` goes away from zero; integer `/` truncates | `len` counts bytes | `omitempty` drops zero values | `time.Local` |

PHP 8.4 stopped pre-rounding in `round()`: read the platform version in `composer.lock`. Two sides that call one decimal library with one named mode do not differ.
