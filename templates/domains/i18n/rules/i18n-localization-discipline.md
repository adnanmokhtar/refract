---
paths:
  - "**/*.{ts,tsx,mts,cts,js,jsx,mjs,cjs,vue,svelte,astro}"
  - "**/*.{py,pyi,rb,php,go,rs,java,kt,kts,scala,groovy,cs,fs,vb,swift,m,mm,dart}"
  - "**/*.{ex,exs,erl,hrl,clj,cljs,cljc,hs,ml,elm,lua,pl,pm,r,R,jl,zig,nim,cr,c,h,cc,cpp,cxx,hpp}"
  - "**/*.{sql,prisma,graphql,gql,proto}"
  - "**/*.{html,htm,css,scss,sass,less,styl,pcss}"
  - "**/*.{erb,haml,slim,hbs,handlebars,ejs,njk,liquid,twig,cshtml,razor,jinja,jinja2,j2,mustache,pug,mjml,tex}"
  - "**/*.{yml,yaml,json,jsonc,json5,toml,ini,cfg,conf,properties,xml,env,plist,gradle}"
paths-origin: pack-default-4a839a9c
name: i18n-localization-discipline
description: Internationalization & localization discipline
kind: rule
---

# Languages, regions and direction

> **Hard rule.** Everything a person reads comes from a message with a key, whole sentence by whole sentence, in that person's language, numbers and time zone. A language that lacks a message shows another language, never a key and never an error.

The author sees none of these faults: in English they all work.

## Must

- **Use a key for every text people read**: page, `placeholder`, `alt`, `aria-label`, page title, email, SMS, push, PDF, and errors from the server. Codes and logs stay as they are.
- **One message per sentence, with named values.** Order, gender and endings differ by language; a sentence glued from parts cannot be translated.
- **Let the library pick the plural form.** Arabic has six, Russian and Polish four, French and Spanish three. `n === 1` is wrong for all of them.
- **Take the language from a fixed list**, matched to the user's choice, then the browser's. Never build a path, key or import from what was sent.
- **Fail the build on a missing key, a missing value name, or a missing plural form.** In production show the fallback language and count it.
- **Write to the receiver in the receiver's language**: a job has no browser and the sender's language is the wrong one. Save language and time zone with the user.
- **Store the key and its values, not the translated text**, for notices and history.
- **Format with language, time zone and currency given**, and say which calendar and digits: `ar-SA` gives Hijri dates in some runtimes and not in others, `ar-EG` gives Arabic digits. Decimals come from the currency: JPY has none, KWD three.
- **Read back what you show**: `1.234,50` and Arabic digits must survive a form.
- **Lay out by start and end**, with `lang` and `dir` on `<html>`. Turn arrows, not logos or numbers. Wrap a phone, code or user's name in `<bdi>`, or it jumps about in Arabic.
- **Work out "today" in the time zone of the person or shop**, and add days by calendar, not by a fixed number of hours.
- **Vary the cache by language**, on the CDN too.

## Must not

- Show a translation as HTML (`v-html`, `dangerouslySetInnerHTML`, `|safe`): outsiders write those files. Give links and bold as components.
- Call `toFixed`, `toLocaleString()` with no language, or put `$` in a string.
- Use `margin-left` or `text-align: left` in flowing layout where a right-to-left language ships.
- Compare or branch on translated text.
- Sort names or change case without the language.
- Fix a width to the English word: German runs about a third longer.

Shape: `ai/patterns/message-catalog.md`. Check: `/scan-i18n-coverage`.
