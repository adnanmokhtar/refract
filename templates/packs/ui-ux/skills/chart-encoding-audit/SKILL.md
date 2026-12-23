---
name: chart-encoding-audit
description: "Use when asked to audit, review or check charts, graphs, dashboards or reports for being misleading or hard to read. Finds a bar axis that does not start at zero, size mapped to radius, two value axes, gaps or missing data drawn as zero, series told apart by colour only or too faint, missing units and labels, and the wrong chart for the question."
kind: skill
pack: ui-ux
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: chart-encoding-audit

One question: is this drawing true? A chart can match the brand and still mislead. The rules live in [`data-visualization.md`](../../ai-patterns/data-visualization.md), which wins over this page.

## The rule

A candidate is a finding when all four hold:

1. **A reachable screen draws it** with real data.
2. **The question is stated:** what the surface around the chart asks. Without it, the choice of mark is taste.
3. **The drawing breaks a rule for that question** and no exception is stated.
4. **It is shown:** a config line is a static fact; colour is always **computed**; a drawn claim is read off the rendered chart.

Every finding names the config, spec or transform line, the route, the question, what a reader would wrongly conclude, the proof and the fix.

## Run

`bash scripts/chart-encoding-audit.sh <root>`: §0b lists the chart files, and the other groups search only those. Read each file on the list whole, **and the model or transform that feeds it**: missing data is usually turned into zero there. Hand-drawn SVG and canvas count. Your library's names are in [`references/lanes.md`](references/lanes.md).

Many charts: group by shared primitive or options builder (one axis in a shared frame is one finding with N charts), charts people act on first (money, stock, alerts). No Bash: search the last column.

## Classes

| § | Ask | Default | Search |
|---|---|---|---|
| 1 | Does the mark answer the question, and only one? | medium, `[report-flagged]` until someone names the question | `Pie`, `radar`, `gauge`, 3-D |
| 2 | Bar, column, area: does the value axis start at zero? Line: is a zoomed range printed? | high for bars, medium for a line | `domain={[50`, `beginAtZero: false`, `min:`, `scale: true` |
| 3 | Is the value mapped to area, not radius? | high | `r={`, `scaleLinear` into `r`, `symbolSize`, `ZAxis` |
| 4 | Two value axes with their own units and ranges? | high | two `yAxisId`, `y1`, `yAxis: [` |
| 5 | A missing reading joined or drawn as zero? A rate over an empty denominator returned as 0? | high | `connectNulls`, `spanGaps`, `?? 0`, `d ? n / d : 0` |
| 6 | Colour: the seven checks below | high when series merge, else medium | hex values, `COLORS`, `fill=` |
| 7 | Unit, currency and period shown? Legend in series order? Values reachable without hover? | medium | no `tickFormatter`, `unit`, `label` |
| 8 | Sorted by value where rank is the question? Same shape for charts to compare? | medium, low for shape | `aspect`, data order |

**§6, in order:**
1. Series colours come from a data ramp, not from the UI accent or hand-picked hexes. No ramp at all: one line, "add a data ramp", for `@design-system-architect`.
2. Right family: sequential for amount, diverging only around a real midpoint, categorical for identity. A rainbow for amount is always a finding.
3. More than about 8 categories: group the tail.
4. A second channel besides colour: a direct label, dash or marker.
5. A series in the danger or success hue makes a claim.
6. Each series at least 3:1 against the plot. Gridlines are exempt.
7. The ramp keeps its order in the dark theme.

**§7:** a legend where direct labels fit is a low finding. A title that names fields is a choice to confirm.

```
BAD:  <BarChart><YAxis domain={[50, 'auto']} />   · rate = shipped ? delivered / shipped : 0
GOOD: a bar axis from zero                        · rate = shipped ? delivered / shipped : null, so the line breaks
```

## Safe, drop it

- A zoomed line axis that prints its range. An ordinal or time axis in its own order.
- A true zero: a store open with no sales, a sum over hours with no events. Read the source: could it have returned no reading?
- An emptiness check (`(d.value ?? 0) > 0`) that only decides whether to draw.
- A colour picker's palette. A time axis that stays left to right in an RTL locale.
- A "chart of accounts" screen, matched by name.

More: [`precedents/ui.md`](../../../../snippets/precedents/ui.md) § 19, 83, 86, 96, 97, 103.

## Proof

In a browser, with a null, a zero and a large value in the data ([`references/lanes.md`](references/lanes.md) § Rendered proof):

- §2: the lowest tick is not 0, or bar heights are out of ratio to their values.
- §3: two circles differ in area more than in value.
- §5: the null draws a continuous line or a zero.
- §6: a screenshot per colour-vision type and the ratio per series and theme. "Looks fine to me" is not proof. No browser: compute the ratios from the token values, print `Colour-vision check: NOT RUN`, and keep the rest `[report-flagged]`.

## Owned elsewhere

Text alternative and keyboard access to points: `a11y-code-scan` when installed, else list them here. A hex where a token exists: `design-token-audit` §1. A chart that does not match the theme, or a missing period control: `ui-design-sweep` § normalize-surface.

## Output

```
chart-encoding-audit · lanes: recharts 2.15, hand-drawn SVG · 17 chart files · data ramp: --series-1…6
Colour-vision check: 4 types, artifacts at ai/audits/charts-<date>/
1. src/merchants/merchant-reports.ts:121  [report-with-fix]  high
   §5 missing data as zero: pct(n, d) returns 0 when d is 0. Question: how did the delivery rate move.
   A day with nothing shipped plots as 0 % and reads as a collapse. Proof: a unit test expecting null gets 0.
   Fix: return null; the line breaks.
Verification: 28 candidates → 1 finding · 1 unconfirmed · 2 hardening · 0 pre-existing · 24 refuted
Class coverage: §1 checked (k hits → m findings) · … · §3 checked (0 hits)
```

- All eight classes appear: `checked`, `N/A (no chart files)`, `blocked (<reason>)` or `Live, unreviewed`.
- Never invent ramp values: derive them from a named perceptual scale or the project's tokens.
- Refute in a second pass ([`refute-before-report.md`](../../../../snippets/refute-before-report.md) § 4, § 10); run alone, tag rows `self-verified`.
- Run it after a redesign too: a new skin locks in a wrong mark.
