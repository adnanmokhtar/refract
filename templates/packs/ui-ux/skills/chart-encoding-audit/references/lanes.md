# Lanes and rendered proof of chart-encoding-audit

| Library | Cut baseline (§2) | Size (§3) | Two axes (§4) | Gaps (§5) |
|---|---|---|---|---|
| Recharts | `<YAxis domain={[n, …]}>`, n ≠ 0; `'dataMin'` | `<ZAxis range>` sizes by **area** already | two `yAxisId` | `connectNulls` |
| Chart.js and wrappers | `beginAtZero: false`, `min:` | `type: 'bubble'`: `r` is a **radius** in px | a second scale (`y1`) | `spanGaps` |
| ECharts and wrappers | `min:`, `scale: true` | `symbolSize` is a **diameter** | `yAxis: [ {…}, {…} ]` | `connectNulls: true` |
| Highcharts, ApexCharts, AG Charts, MUI X, Tremor | `min:` on the value axis | Highcharts bubbles: area unless `sizeBy: 'width'`; others: read the docs | an array of y-axes, `opposite: true` | the gap or connect option |
| Nivo, Visx, Victory, d3 | `minValue`, a `domain` not from 0 | a linear scale feeding `r` (not `scaleSqrt`) | a second `axisRight` scale | no `defined()`; `?? 0` in the transform |
| Vega, Vega-Lite, Observable Plot | `"zero": false`, a `domain` | Vega `size` and Plot's `r` scale: area already | `"resolve": {"scale": {"y": "independent"}}` | `?? 0` in the transform |
| Mobile (gifted-charts, `fl_chart`, Swift Charts, Vico, MPAndroidChart) | `minY`, `.chartYScale(domain:)`, `axisMinimum` | read the library's docs | same | same |

An area scale is still a finding when its smallest size stands for a value that is not near zero, or when a zero looks like a small amount.

## Rendered proof

Run on a production build, with data that holds a null, a zero and a large value. Colour vision: `Emulation.setEmulatedVisionDeficiency` (`achromatopsia`, `deuteranopia`, `protanopia`, `tritanopia`) through a CDP session on Chromium; the loop is V144 in [`proof-oracles.md`](../../../../../snippets/proof-oracles.md) § Accessibility and UI states.

```ts
// §2 / §3 / §8, from the rendered SVG. A canvas chart has no DOM marks: use its SVG renderer, or read its option model.
export const geometry = (page: Page, chart: string) => page.locator(chart).evaluate((root) => {
  const ticks = [...root.querySelectorAll('text')].map((t) => t.textContent?.trim()).filter(Boolean);
  const bars = [...root.querySelectorAll('rect')].map((r) => r.getBoundingClientRect().height).filter((h) => h > 0);
  const dots = [...root.querySelectorAll('circle')].map((c) => Number(c.getAttribute('r')));
  return { ticks, bars, dots };
});
```

Fails first: the lowest tick reads above 0 on bars; bar heights out of ratio to their values; two circles differ in area by more than in value; the null draws a line or a zero; two series merge in a colour-vision picture, or one computes below 3:1.
