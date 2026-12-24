// a11y-probes.ts: the one axe recipe of this repo and the probes axe has no rule for (a11y-scan). Copy it to <testDir>/a11y/, or to a scratch
// folder when the caller may not write. Needs @playwright/test and @axe-core/playwright 4.13 or later.
import { expect, type Locator, type Page } from '@playwright/test';
import AxeBuilder from '@axe-core/playwright';

export const TAGS = ['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa'];   // wcag22aa is what runs target-size
// ONE .options() object. Never chain .withTags() / .options() / .disableRules(): a later call drops the earlier one.
export function axeAt(page: Page, o: { experimental?: boolean; include?: string; off?: Record<string, string> } = {}) {
  let b = new AxeBuilder({ page }).options({
    runOnly: { type: 'tag', values: o.experimental ? [...TAGS, 'experimental'] : TAGS },
    rules: Object.fromEntries(Object.keys(o.off ?? {}).map((id) => [id, { enabled: false }])),   // id → reason, printed in the report
  });
  if (o.include) b = b.include(o.include);
  return b.analyze();
}
export const rows = (r: Awaited<ReturnType<AxeBuilder['analyze']>>) => ({
  axe: r.testEngine.version,
  violations: r.violations.flatMap((v) => v.nodes.map((n) => ({ id: v.id, impact: v.impact, target: n.target.join(' ') }))),
  review: r.incomplete.flatMap((v) => v.nodes.map((n) => ({ id: v.id, target: n.target.join(' '), why: n.any[0]?.data?.messageKey ?? '' }))),
});

// Reach the cell, then PROVE it: the surface marker (never networkidle), and the theme and lang the page actually drew.
export type Cell = { route: string; marker: string; theme: 'light' | 'dark'; width: number; locale?: string };
export async function reach(page: Page, c: Cell, prepare?: (page: Page, c: Cell) => Promise<void>) {
  await page.setViewportSize({ width: c.width, height: 900 });
  await page.emulateMedia({ colorScheme: c.theme });
  await prepare?.(page, c);   // the app's own switches from grep 0d: a storage key via addInitScript, a class, a cookie
  await page.goto(c.route);
  if (/\/(login|sign-?in)\b/.test(new URL(page.url()).pathname)) throw new Error(`RENDER BLOCKED — ${c.route} landed on ${page.url()}`);
  await expect(page.locator(c.marker).first()).toBeVisible();
  const drawn = await page.evaluate(() => { const h = document.documentElement;   // replace with the project's own marker (0d)
    const dark = /\bdark\b/.test(h.className) || h.dataset.theme === 'dark' || (!/\b(dark|light)\b/.test(h.className) && !h.dataset.theme && matchMedia('(prefers-color-scheme: dark)').matches);
    return { theme: dark ? 'dark' : 'light', lang: h.lang }; });
  if (drawn.theme !== c.theme) throw new Error(`THEME NOT APPLIED — asked ${c.theme}, the page drew ${drawn.theme}`);
  if (c.locale && !drawn.lang.startsWith(c.locale)) throw new Error(`LANG NOT APPLIED — asked ${c.locale}, <html lang="${drawn.lang}">`);
}

// §4 — one Tab walk: reachability, focus-visible delta, focus obscured (2.4.11).
export async function tabWalk(page: Page) {
  const n = 2 * (await page.locator('a[href],button,input,select,textarea,[tabindex]:not([tabindex="-1"])').count()) + 5;
  const stops: { id: string; delta: boolean; covered: boolean }[] = [];
  for (let i = 0; i < n; i++) {
    await page.keyboard.press('Tab');
    const s = await page.evaluate(() => {
      const e = document.activeElement as HTMLElement | null;
      if (!e || e === document.body) return null;
      const look = () => ['', '::before', '::after'].map((p) => { const c = getComputedStyle(e, p || null);   // only what is drawn
        const ol = c.outlineStyle === 'none' || parseFloat(c.outlineWidth) === 0 ? 'none' : `${c.outlineStyle} ${c.outlineWidth} ${c.outlineColor} ${c.outlineOffset}`;
        return [ol, c.boxShadow, c.borderTopColor, c.borderTopWidth, c.backgroundColor, c.color, c.textDecorationLine, c.opacity].join('|'); }).join('/');
      const on = look(); e.blur(); const off = look(); e.focus({ preventScroll: true });
      const r = e.getBoundingClientRect();
      const pinned = (x: Element | null) => { for (let p = x; p; p = p.parentElement) if (/fixed|sticky/.test(getComputedStyle(p).position)) return p; return null; };
      const covered = [[0.5, 0.5], [0.1, 0.1], [0.9, 0.1], [0.1, 0.9], [0.9, 0.9]].every(([fx, fy]) => {
        const top = document.elementFromPoint(r.left + r.width * fx, r.top + r.height * fy);
        if (!top || e.contains(top) || top.contains(e)) return false;
        const pin = pinned(top); return !!pin && !pin.contains(e);
      });
      return { id: e.dataset.testid || e.id || `${e.tagName}:${(e.getAttribute('aria-label') ?? e.textContent ?? '').trim().slice(0, 30)}`, delta: on !== off, covered };
    });
    if (s) stops.push(s);
  }
  return stops;   // reachability: expect(stops.map(s => s.id)).toContain(…); a trap: the last 2k ids cycle outside an open modal
}

// §3 non-text contrast. Colours go through a canvas, so oklch() and color-mix() resolve to sRGB.
export const contrastOf = (page: Page, sel: string) => page.evaluate((sel) => {
  const ctx = document.createElement('canvas').getContext('2d', { willReadFrequently: true })!;
  const rgba = (c: string) => { ctx.clearRect(0, 0, 1, 1); ctx.fillStyle = c; ctx.fillRect(0, 0, 1, 1); return [...ctx.getImageData(0, 0, 1, 1).data]; };
  const lum = ([r, g, b]: number[]) => [r, g, b].map((v) => { v /= 255; return v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4; }).reduce((a, v, i) => a + v * [0.2126, 0.7152, 0.0722][i], 0);
  const bg = (e: Element | null): number[] => { for (let p = e; p; p = p.parentElement) { const c = rgba(getComputedStyle(p).backgroundColor); if (c[3] > 0) return c; } return [255, 255, 255, 255]; };
  return [...document.querySelectorAll(sel)].map((e) => {
    const s = getComputedStyle(e); const fg = rgba(s.borderTopWidth !== '0px' && s.borderTopStyle !== 'none' ? s.borderTopColor : s.outlineColor);
    const [a, b] = [lum(fg), lum(bg(e.parentElement))]; return { el: (e as HTMLElement).id || e.tagName, ratio: +((Math.max(a, b) + 0.05) / (Math.min(a, b) + 0.05)).toFixed(2) };
  });
}, sel);

// §5 house target (AA is axe's target-size) and §6 reflow and text spacing.
export const smallTargets = (page: Page, min: number) => page.evaluate((min) =>
  [...document.querySelectorAll('a[href],button,input:not([type=hidden]),select,[role=button],[role=link],[role=checkbox],[role=radio],[role=switch],[role=tab]')]
    .filter((e) => !(e.tagName === 'A' && getComputedStyle(e).display === 'inline'))   // inline text links are excepted
    .map((e) => { const r = e.getBoundingClientRect(); return { el: (e as HTMLElement).id || e.tagName, w: Math.round(r.width), h: Math.round(r.height) }; })
    .filter((x) => x.w > 0 && (x.w < min || x.h < min)), min);
export async function reflow(page: Page) {
  await page.setViewportSize({ width: 320, height: 256 });
  return page.evaluate(() => {
    const allowed = (e: Element) => !!e.closest('table,pre,code,canvas,iframe,[role=grid],[role=table],[data-a11y-2d]') ||
      (() => { for (let p = e.parentElement; p && p !== document.body; p = p.parentElement) { const o = getComputedStyle(p).overflowX; if (/auto|scroll|hidden|clip/.test(o) && p.getBoundingClientRect().right <= 321) return true; } return false; })();
    const over = [...document.querySelectorAll('body *')].filter((e) => e.getBoundingClientRect().right > 321 && (e as HTMLElement).innerText?.trim() && !allowed(e));
    return { scrollWidth: document.documentElement.scrollWidth, over: over.filter((e) => !over.includes(e.parentElement!)).map((e) => (e as HTMLElement).id || e.tagName) };
  });
}
export async function textSpacing(page: Page) {
  const clipped = () => page.evaluate(() => [...document.querySelectorAll('body *')].filter((e) => { const s = getComputedStyle(e);
    return /hidden|clip/.test(s.overflow + s.overflowX + s.overflowY) && (e as HTMLElement).innerText?.trim() && (e.scrollHeight > e.clientHeight + 1 || e.scrollWidth > e.clientWidth + 1); }).map((e) => (e as HTMLElement).id || e.tagName));
  const before = await clipped();
  await page.addStyleTag({ content: '* { line-height: 1.5 !important; letter-spacing: .12em !important; word-spacing: .16em !important } p { margin-bottom: 2em !important }' });
  return (await clipped()).filter((x) => !before.includes(x));   // clipped only because of the 1.4.12 spacing
}

// §2 the surfaces a page opens: menus, dialogs, tabs, comboboxes. Print `interactive surfaces: N found / M opened / K unreachable` for each route.
const TRIGGERS = '[aria-haspopup], [aria-expanded], [aria-controls], [role="tab"], summary, [popovertarget]';
const SURFACES = 'dialog[open], [role="dialog"], [role="alertdialog"], [role="menu"], [role="listbox"], [role="tabpanel"], [popover]:popover-open';
export async function openSurfaces(page: Page, triggers = TRIGGERS) {   // add the project's own menu and dialog wrappers to `triggers`
  const all = await page.locator(triggers).all(); const unreachable: Locator[] = [], opened: object[] = [];
  for (const t of all) {
    await t.click();                                   // then hover(), then focus() + Enter, before calling it unreachable
    const surface = page.locator(SURFACES).filter({ visible: true }).last();   // the newest open surface, not a hidden one
    if (!(await surface.waitFor({ timeout: 2000 }).then(() => true, () => false))) { unreachable.push(t); await page.keyboard.press('Escape'); continue; }
    const id = await surface.getAttribute('id');       // .include() takes a selector, never an element handle
    const r = rows(await axeAt(page, id ? { include: `#${id}` } : {}));
    const focusIn = await surface.evaluate((s) => s.contains(document.activeElement));
    const expanded = await t.getAttribute('aria-expanded');
    await page.keyboard.press('Escape');
    opened.push({ r, focusIn, expanded, focusBack: await t.evaluate((e) => e === document.activeElement) });
  }
  return { found: all.length, opened, unreachable };
}
