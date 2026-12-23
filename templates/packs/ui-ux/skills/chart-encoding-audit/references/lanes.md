# Lanes and rendered proof of chart-encoding-audit

Open only the heading of your library.

## Recharts

- Cut baseline (§2): `<YAxis domain={[n, …]}>` with n ≠ 0, `'dataMin'`
- Size (§3): `<ZAxis range>` on a scatter
- Two axes (§4): two `yAxisId`
- Gaps (§5): `connectNulls`

## Chart.js (react-chartjs-2, vue-chartjs, ng2-charts)

- Cut baseline (§2): `beginAtZero: false`, `min:`
- Size (§3): `type: 'bubble'`, data `r`
- Two axes (§4): a second scale (`y1`), `position: 'right'`
- Gaps (§5): `spanGaps`

## ECharts (echarts-for-react, vue-echarts, ngx-echarts)

- Cut baseline (§2): `min:`, value axis `scale: true`
- Size (§3): `symbolSize` mapping a value
- Two axes (§4): `yAxis: [ {…}, {…} ]`
- Gaps (§5): `connectNulls: true`

## ApexCharts · Highcharts · AG Charts · MUI X · Tremor

- Cut baseline (§2): `min:` on the value axis
- Size (§3): bubble series sizing
- Two axes (§4): an array of y-axes, `opposite: true`
- Gaps (§5): gap / connect options

## Nivo · Visx · Victory · d3 (hand-rolled)

- Cut baseline (§2): `minValue`, a `domain` not from 0
- Size (§3): a linear scale feeding `r` (not `scaleSqrt`)
- Two axes (§4): a second `axisRight` scale
- Gaps (§5): `defined()` absent; `?? 0` in the transform

## Vega / Vega-Lite · Observable Plot

- Cut baseline (§2): `"zero": false`, a `domain`
- Size (§3): `size` encoding
- Two axes (§4): `"resolve": {"scale": {"y": "independent"}}`

## Mobile (victory-native, react-native-gifted-charts, react-native-chart-kit, `fl_chart`, Swift Charts, Vico, MPAndroidChart)

- Cut baseline (§2): `minY`, `.chartYScale(domain:)`, `axisMinimum`
- Size (§3): per library
- Two axes (§4): per library
- Gaps (§5): per library

## Rendered proof

Run on a production build at the chart's route, with data that holds a null, a zero and a large value. Colour-vision emulation: the Chrome DevTools command `Emulation.setEmulatedVisionDeficiency` (`achromatopsia`, `deuteranopia`, `protanopia`, `tritanopia`) through a CDP session on Chromium. The loop is in [`proof-oracles.md`](../../../../../snippets/proof-oracles.md) § Accessibility and UI states, V144.

```ts
// §2 / §3 / §8: read the rendered SVG. Recharts, Nivo, Visx, Victory, ECharts' SVG renderer and d3 all draw <text> ticks and
// <rect> / <circle> marks; a canvas renderer has no DOM marks — switch it to its SVG renderer or read its option model.
export const geometry = (page: Page, chart: string) => page.locator(chart).evaluate((root) => {
  const ticks = [...root.querySelectorAll('text')].map((t) => t.textContent?.trim()).filter(Boolean);
  const bars = [...root.querySelectorAll('rect')].map((r) => r.getBoundingClientRect().height).filter((h) => h > 0);
  const dots = [...root.querySelectorAll('circle')].map((c) => Number(c.getAttribute('r')));
  return { ticks, bars, dots };
});
// §6: the Colour-vision emulation loop in proof-oracles.md; the series must stay distinguishable in every screenshot,
// and each series colour clears 3:1 on the plot.
```

Fails first: the lowest tick reads above 0 on bars; bar heights are out of ratio to their values; two circles differ in area by more than in value; the null draws a line or a zero; two series merge in a colour-vision screenshot or one computes below 3:1.
