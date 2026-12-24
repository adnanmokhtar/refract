# Studio creative direction: the `/art-direct --studio` procedure

For asks to **impress**: "beautiful", "premium", "award-level", "like a top studio", «أبهرني», «فخم», «بمستوى استوديو عالمي». Six steps; each ends in a written file and a STOP check. The usability floor, the parity gate and the coverage gate of [`/art-direct`](../commands/art-direct.md) still apply.

**Why it exists.** On a real job the normal flow gave three clean directions (no axe violation, 24 to 25 of 26 on `design-score`) and the owner refused all three. One deep concept, judged by a critic who saw only pictures, went from 7 / 7 / 6 / 7 to 8 / 8 / 7 / 7.5 in three rounds and held the same technical floor. "Is it clean?" and "is it impressive?" are two questions.

## The run directory

All files live in `.claude/artifacts/art-direct/<iso>/studio/`. A missing file or an empty required field stops the run at that step.

| Step | File | Stop when missing |
|---|---|---|
| 1 Strategy | `01-strategy-brief.md` | who decides, uses and influences; the one feeling; position against 2 or more kinds of competitor; tone per language; ONE big idea with its signature moment and page arc |
| 2 References | `02-reference-study.md`, `ref/` | 12 or more sites, captured and dated, each with a "wow" and an "avoid"; the 10-rule craft bar |
| 3 Concept | `03-concept.md`, `board/board.html`, `board-<locale>.png` | one direction; signature moment; type; colour; photo grade; motion with its reduced-motion form |
| 4 Build | `04-guardrails.md` | a measured number on every row |
| 5 Critic | `crit/r<N>/`: `brief.md`, frames, crops, `verdict.md`, `fixes.md` | a verdict for each round that ran |
| 6 Owner notes | `05-owner-notes.md` | idea, scores per round, numbers, the honest gap, the assets that would lift it |

## Step 1 — Strategy brief

One page. Read `ai/project-goals.md` and `ai/users-and-personas.md` when they exist. When the owner cannot answer, write from assumptions about the business type, head the page `assumptions made from the business type (owner unavailable)` and mark each one. The file then serves `creative-director` as `concept oracle: 01-strategy-brief.md`.

1. **Audience:** who decides and what they are measured on, who uses it daily, who influences.
2. **The one feeling,** as a scene, not adjectives: "received at a private terminal at night".
3. **Position:** capture three category leaders, note what they all do, say where this client can win. Premium usually means more crafted and more senior, not more technical.
4. **Tone per language:** each written to the same idea, never word for word. Name the verbs used and the hype words banned.
5. **One big idea,** from up to three one-line drafts. It has a visual system, a signature moment people describe afterwards, an arc from first screen to last, and a line per language. Look first in the client's own name, city, history and logo; keep the idea that could belong to nobody else.

## Step 2 — Reference study

**12 or more reachable sites**, captured the same day at 1440×900 in three frames (load, +900 px, +2300 px). One that blocks the browser or shows only its loader is listed, not counted. Draw from five pools: the category's leaders, the sector's premium tier, nearby premium sectors, regional premium brands in the same script, award-level studio work.

One row each: `# · site (date) · what creates the wow · avoid`. A wow names something visible in a frame.

Then write **ten rules** this page must meet, each checkable from a picture. A tested set to adapt:

1. One image and one idea per screen; no carousel in the hero.
2. Display type about 9 times body size; everything else small and quiet.
3. One grade on every photo.
4. One signature graphic that is **true to data** and owned by this client.
5. The main script leads; Arabic is composed, not translated.
6. Motion is staged: one entrance, one scroll-driven change, line reveals. Nothing loops for attention.
7. First paint is content: HTML text and a poster image.
8. Section colour follows the story, not stripes.
9. One action colour, reachable in the header at every width; the premium accent is never a button.
10. Details hold: hairlines, tabular figures, real focus states, no placeholder posing as real.

## Step 3 — Concept and moodboard

**One direction, deep.** It replaces the three-direction step. The file holds:

- **The story in one breath,** first screen to last.
- **Signature moment,** frame by frame: how it is built, its data source, and what a reduced-motion visitor sees (the last frame, captions as a list).
- **Type.** A display face with a reason, used only large; a crisp text face; at most one accent face. With Arabic: an Arabic display and an Arabic text face, body 17 px or more, no letter-spacing. Labels 13 px or more in both scripts. One written rule for digits; Western digits in data, isolated with `<bdi>` or `dir="ltr"`; tabular figures for anything that counts.
- **Colour:** base, depth, one action colour for buttons only, the premium accent, the light sections. A hex and a job each.
- **Photo grade:** one, applied to every image offline; crops per breakpoint; no ungraded image left.
- **Motion:** entrance, scroll moments with their ranges, small interactions, durations from [`motion.md`](../ai-patterns/motion.md), a reduced form for each.

The **moodboard** is one HTML page: type in every script, palette, graded images side by side, key frames of the signature moment, rendered per locale. **It is the approval gate.** Under `--canvas`, `design-canvas` draws it (`$SOURCE=independent`).

STOP: more than one direction, no reduced-motion form, no Arabic face for an Arabic locale, or no board render.

## Step 4 — Build inside the guardrails

They are the floor, not the goal. Measure each in a real browser, and again after every critic round:

| Guardrail | Budget |
|---|---|
| Largest paint, mobile, slow 4G, every locale | 2.5 s or less |
| Layout shift, every locale | 0.1 or less |
| Headline visible, slow 4G | 1 s or less |
| First load at 390 px | 500 KB or less |
| axe, WCAG 2.2 AA, every viewport and locale | 0 violations |
| Contrast, every pair and state | AA, computed |
| Sideways scroll at 360, 390, 768, 1024, 1440, 1920 | none |
| News, events and lists | one structured block, with empty and error states |
| JavaScript off | every heading and the core copy present |
| Reduced motion | no pinning or scrubbing; final frames shown |

In a repo the build is `design-system-architect` → `/redesign` → `/polish`. With no frontend repo it is a standalone page ([`art-direct.md § Studio lane`](../commands/art-direct.md)).

STOP: a row unmeasured or over budget. The critic never judges a page that fails the floor.

## Step 5 — The independent critic loop (`crit/r<N>/`)

**Who:** a fresh sub-agent each round, sent through `Task`. It sees **only** the strategy brief, the capture pack and, from round 2, its own last `verdict.md`. Never the builder's reasoning, the concept, `fixes.md`, the code or this page.

**The capture pack,** made new each round:

1. **Page frames,** one per viewport height, at 1440×900 and 390×844 in every locale, plus 768×1024 and 1920×1080 in the main one, tiled into contact sheets.
2. **The signature sequence** at fixed points (0, 0.15, 0.30, 0.45, 0.62, 0.85, 1), the same every round.
3. **1:1 crops** of body text, the smallest label, the signature graphic, the main action and each protected frame. A contact sheet makes 18 px text look small.
4. Optional: measured numbers only, no intent.

**The prompt,** word for word:

```text
You are an award jury member and an executive creative director at a top studio.
You see a website ONLY through these screenshots, scroll sequences and 1:1 crops,
plus the client's strategy brief. You know nothing about how it was built.
Judge it the way a jury and a demanding client would: is it beautiful, is it
memorable, does it say this client and no other, does it work?

Return exactly:
- Design 1-10 · Creativity 1-10 · Usability 1-10 · Content 1-10 (halves allowed), one line each citing frames
- Would this impress <the target executive named in the brief>? yes / no, and why in one line
- Does this look like the work of a top studio? yes / no, and why in one line
- The 5 biggest weaknesses, ranked, each with: the frame it shows in, and a concrete fix
- The 2-3 strongest frames, which must not be lost in the next round
- If a previous verdict is attached: which of its weaknesses are fixed, partly fixed, not fixed
Judge type size from the 1:1 crops, never from the contact sheets.
Do not soften. A score of 8 means you would put it in front of a jury.
```

**The loop**

- **Exit** when all four scores are 8 or more **and** both answers are `yes`.
- **Three rounds at most.** Then stop and report the gap as it is.
- Between rounds write `fixes.md` (weakness, change, frame), fix in rank order, measure the guardrails again.
- **Protect the strongest frames:** capture them again and compare; a fix that hurt one is reverted.
- Keep every `verdict.md` verbatim and every round's scores.

STOP: a round with no verdict, a critic who saw the reasoning, or an exit below the bar. Run that round again with a fresh critic.

## Step 6 — Owner notes

Short, in the client's language: the big idea; why it impresses in five seconds; the craft choices; scores per round with both answers, what was fixed and what was not; every guardrail number; the **real assets that would lift it** (a shoot list, 8 to 12 s of video, logos and a testimonial with written permission, real figures and addresses, real data for the signature graphic); and the honest gap to a top studio.

## Craft pitfalls

Check each before the critic sees the page.

| # | Pitfall | Fix |
|---|---|---|
| 1 | Animating `top`, `left`, `height` shifts the layout | `transform` and `opacity` only; reserve the box |
| 2 | Motion runs the Latin way in Arabic | a sign from `[dir=rtl]` on each `translateX`; capture RTL apart |
| 3 | A retouched patch smears at 1:1 | swap the photo or crop |
| 4 | A frosted header turns muddy over photos and light sections | a solid header there |
| 5 | "+60" shows as "60+" | `<bdi>` or `dir="ltr"` |
| 6 | Dates or coordinates wrap on mobile | `nowrap`, a shorter form, 13 px or more |
| 7 | Labels drown in a dot map | a halo, dimmer dots nearby, 14 to 17 px |
| 8 | The critic misjudges type size | 1:1 crops only |
| 9 | An empty frame inside the pinned sequence | capture every point; none may be blank |
| 10 | Mid-motion streaks look like scratches | fewer, tapered, each with a target |
| 11 | The headline fades in a transition | legible from first frame to last |
| 12 | An empty screen after a pinned moment | measure the gap; hand over straight into content |
| 13 | The last third forgets the idea | bring it back at the close |
| 14 | "Sample" on every line | one tag per block |
| 15 | One photo keeps its own colour cast | view the whole set together |
| 16 | A foreign number plate or registration in stock | crop it, or list a local shot |
| 17 | Invented clients, awards, news or quotes | never; mark unverified facts as sample |
| 18 | Two clocks with the same time | show what differs |
| 19 | The second locale paints late | render each locale on the server |
| 20 | The builder grades its own work | the critic is always a fresh agent |

## Halt conditions

- A file missing or incomplete at its step, or more than one direction at Step 4.
- The critic got the reasoning, the concept or the code: the round is void.
- `studio bar met` with a score under 8 or a `no`: refuse, report the gap.
- A guardrail not measured again after a fix.
- Any invented client, award, accreditation or testimonial on the page.
