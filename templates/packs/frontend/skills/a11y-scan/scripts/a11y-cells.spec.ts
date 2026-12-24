// a11y-cells.spec.ts: one test per cell. Name it to the project's testMatch, put this project's own routes in ROUTES.
import { test, expect } from '@playwright/test';
import { existsSync, readFileSync } from 'node:fs';
import { axeAt, rows, reach } from './a11y-probes';
const ROUTES: [string, string][] = [['/orders', 'h1:has-text("Orders")']];   // THIS project's route table, a surface-unique marker each
const B = 'e2e/a11y/a11y-baseline.json'; const BASELINE = new Set<string>(existsSync(B) ? JSON.parse(readFileSync(B, 'utf8')) : []);
for (const theme of ['light', 'dark'] as const) for (const width of [1280, 375]) for (const [route, marker] of ROUTES)
  test(`a11y ${route} ${theme} ${width}`, async ({ page }, info) => {
    await reach(page, { route, marker, theme, width });
    const r = rows(await axeAt(page));
    await info.attach('axe.json', { body: JSON.stringify({ route, theme, width, ...r }), contentType: 'application/json' });
    const fresh = r.violations.filter((v) => /serious|critical/.test(v.impact ?? '') && !BASELINE.has(`${route}|${theme}|${width}|${v.id}|${v.target}`));
    expect(fresh, 'new serious/critical vs baseline').toEqual([]);
  });
