---
name: data-visualization
description: "Pattern: charts that tell the truth: the mark for the question, data colours, honest scales"
kind: ai-pattern
pack: ui-ux
---

# Pattern: Data visualization (the chart-encoding floor)

> **Hard rule.** The **question** picks the chart. Data colours come from a data scale, never from the interface's accent colours. Bars start at zero. Every chart has its units. Size by radius, a hidden cut axis, or two series told apart by red and green alone is a **finding**, not a taste.

A chart can match the design perfectly and still mislead. `chart-encoding-audit` checks this page. A single number as text is a tile, not a chart. **Stop** when nobody can name the question, or no data scale exists (report that; never borrow the accent).

## The chart-selection map

| Question | Mark | Never |
|---|---|---|
| Change over time? | line; few points: columns | pie; a line over categories |
| Compare categories? | bars, sorted by value; long names: horizontal | radar; alphabetical when rank matters |
| Parts of a whole? | stacked bar, or bars; 4 slices or fewer: pie | pie past 5; nested pies |
| How spread? | histogram, box plot; small sample: every point | bars of averages with no spread |
| Do two measures relate? | scatter; a third measure: size **or** colour | a line chart with two axes |
| Against a target? | bullet, or bar with a line; one value: tile with the change | gauge |
| Hot spots in two dimensions? | heatmap, sequential scale | rainbow colours |
| Loss between stages? | funnel, stepped bars; branches: Sankey | a cone; widths out of proportion |
| Trend beside a number? | sparkline, last, min and max marked | a sparkline as the only source |

Two questions are two charts.

## Data colour is not UI colour

An accent makes one thing stand out; a data scale makes many comparable. Keep separate tokens.

- **Sequential** (low to high): one hue, lightness in even steps. A light scale kept in dark turns its order round.
- **Diverging** (distance from a real middle: zero, a target): two hues meeting at neutral. The average is not a real middle.
- **Categorical** (names with no order): distinct hues, similar lightness, **about 8 at most**; group the rest as "Other".
- **Never colour alone:** labels, dashes, shapes or position. Red and green keep their meaning; do not spend them on "Region A".
- A mark against its background is a control edge: **3:1**, computed, in each theme. Grid lines are exempt.

## Encoding honesty

- **Bars start at zero;** lines may start elsewhere, and print the range.
- **Area, not radius:** double radius is four times the size.
- **One scale per axis:** two let the author invent a link. Two charts on one time axis, or index both.
- **One aspect ratio** for charts that are compared.
- **Units on every chart:** currency, period, cumulative or not.
- **Missing is drawn as missing:** break the line; never 0, never joined. A rate over nothing is missing, not 0 %.

## Labeling

A label on the line beats a legend. A tooltip adds detail; it never carries the main reading: touch and print have none. The title says the finding: "Revenue fell 12 % after the June price change". Give a text alternative: a summary, or the table.

This is a companion floor beside the 16 axes ([`axis-catalog.md`](axis-catalog.md) § The companion floor), not a 17th axis.
