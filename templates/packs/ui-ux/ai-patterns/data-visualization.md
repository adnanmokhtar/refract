---
name: data-visualization
description: "Pattern: Data visualization — the chart-encoding floor: mark selection from the data question, the three data-colour scale families, and the encoding-honesty rules a re-themed chart still fails"
kind: ai-pattern
pack: ui-ux
---

# Pattern: Data visualization (the chart-encoding floor)

> **Hard rule.** The **question** picks the chart. Data colours come from a data scale, never from the interface's accent colours. Bars start at zero. Every chart has its units. Size by radius, a hidden cut axis, or two series told apart by red and green alone is a **finding**, not a taste.

A chart can match the design perfectly and still mislead. This file is about the drawing, not the paint; `chart-encoding-audit` checks it. A single number as text is a tile, not a chart.

**Stop when:** the question is not named; a bar or area axis leaves out zero; series differ by colour alone; data colours come from brand or accent tokens (cite the data scale's `path:line`, or report that none exists); two value axes have different units; or a contrast claim was not computed.

## The chart-selection map

| Question | Mark | Or | Never |
|---|---|---|---|
| Change over time? | line | few points: columns | pie; a line over categories |
| Compare categories? | bars, sorted by value | long names: horizontal bars | radar; alphabetical when rank matters |
| Parts of a whole? | stacked bar, or bars | 4 slices or fewer: pie | pie past 5; nested pies |
| How spread? | histogram, box plot | small sample: every point | bars of averages with no spread |
| Do two measures relate? | scatter | a third: size **or** colour | a line chart with two axes |
| Against a target? | bullet, or bar with a line | one value: tile with the change | gauge |
| Hot spots in two dimensions? | heatmap, sequential scale | few cells: labelled table | rainbow colours |
| Loss between stages? | funnel, stepped bars | branches: Sankey | a cone; widths out of proportion |
| Trend beside a number? | sparkline, last, min and max marked | exact values matter: a column | a sparkline as the only source |

Two questions are two charts.

## Data colour is not UI colour

An accent makes one thing stand out; a data scale makes many comparable. Keep separate tokens.

| Family | For | Rule |
|---|---|---|
| **Sequential** | low to high | one hue, lightness in even steps. No rainbow: hue has no order |
| **Diverging** | distance from a real middle (zero, a target) | two hues meeting at neutral. The average is not a real middle |
| **Categorical** | names with no order | distinct hues, similar lightness, **about 8 at most**; group the rest as "Other" |

- **Never colour alone:** about 8 % of men cannot tell red from green. Add labels, dashes, shapes or position.
- Red and green keep their meaning; do not spend them on "Region A".
- A mark against its background is a control edge: **3:1**, computed, in each theme. Grid lines are exempt.

```css
:root { --series-1: #1d4ed8; --series-2: #b45309; --seq-1: #dbeafe; --seq-5: #1e3a8a; } /* apart from --color-accent */
```

## Encoding honesty

| Rule | Fix |
|---|---|
| **Bars start at zero:** length is the value | extend the axis, or use a line or dots |
| **Lines may start elsewhere, and say so** | label the axis range |
| **Area, not radius:** double radius is four times the size | scale by area |
| **One scale per axis:** two let the author invent a link | two charts on one time axis, or index both |
| **The shape is an argument:** slopes near 45° | one ratio for charts that are compared |
| **Units on every chart** | the axis title: currency, period, cumulative or not |
| **Sorted,** unless the order is natural | by value, descending |
| **Missing is drawn as missing** | break the line; never 0, never joined |

## Labeling

- A label on the line beats a legend; order a legend like the series.
- Label what matters: every bar people read, the ends of a sparkline.
- A tooltip adds detail; it never carries the main reading. Touch and print have none.
- The title says the finding: "Revenue fell 12 % after the June price change".
- Give a text alternative: a summary, or the table.

## Common mistakes

A wrong chart recoloured, so it looks intended · the accent scale used for data · twelve series · a gauge for one number · no units because the team knows them · a light scale kept in dark, where its order turns round.

This is a companion floor beside the 16 axes ([`axis-catalog.md`](axis-catalog.md) § The companion floor), not a 17th axis.
