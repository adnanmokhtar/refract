#!/usr/bin/env node
// screen-numbers.mjs: the numbers of references/screen-standard.md, read from a rendered screen.
//   node screen-numbers.mjs <url|file> [--row=<css>] [--mark=<css>] [--acts="<css>;<css>"] [--palette=<file>]
//        [--size=390x844] [--wait=800] [--text=130] [--rows-min=7] [--bars-max=30] [--json]
// --acts are the presses of the round, in order. --palette is any file that holds the allowed #hex values.
// Needs Playwright in the project (or NODE_PATH); CHROME=<path> picks the browser. Exit 0 held, 1 a bar missed, 2 could not run.
// It measures; whether the screen is good is read from the picture.
import { createRequire } from 'node:module';
import { existsSync, readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

const args = process.argv.slice(2);
const opt = (k, d) => args.find((a) => a.startsWith(`--${k}=`))?.slice(k.length + 3) ?? d;
const target = args.find((a) => !a.startsWith('--'));
const stop = (why) => { console.error(`screen-numbers: ${why}`); process.exit(2); };
if (!target) stop('no url or file given');

let chromium;
for (const name of ['playwright', '@playwright/test', 'playwright-core']) {
  try { ({ chromium } = createRequire(resolve('package.json'))(name)); break; } catch { /* the next name */ }
}
if (!chromium) stop('Playwright is not installed here');

const [width, height] = opt('size', '390x844').split('x').map(Number);
const bare = target.split(/[?#]/)[0];
const url = existsSync(bare) ? pathToFileURL(resolve(bare)).href + target.slice(bare.length) : target;
const palette = opt('palette') ? [...new Set((readFileSync(opt('palette'), 'utf8').match(/#[0-9a-f]{6}\b/gi) ?? []).map((h) => h.toLowerCase()))] : null;

const browser = await chromium.launch({ executablePath: process.env.CHROME || undefined }).catch((e) => stop(e.message.split('\n')[0]));
const page = await browser.newPage({ viewport: { width, height }, hasTouch: true });
await page.goto(url).catch((e) => stop(e.message.split('\n')[0]));
await page.waitForTimeout(Number(opt('wait', 800)));
if (opt('text')) await page.evaluate((k) => { const all = [...document.body.querySelectorAll('*')].map((e) => [e, parseFloat(getComputedStyle(e).fontSize)]); for (const [e, px] of all) e.style.fontSize = `${px * k}px`; }, Number(opt('text')) / 100);

const m = await page.evaluate(({ row, mark, acts, palette }) => {
  const W = innerWidth, H = innerHeight;
  const box = (e) => e.getBoundingClientRect();
  const on = (r) => r.width > 0 && r.height > 0 && r.bottom > 0 && r.top < H && r.right > 0 && r.left < W;
  const ctx = Object.assign(document.createElement('canvas'), { width: 1, height: 1 }).getContext('2d', { willReadFrequently: true });
  const rgba = (c) => { ctx.clearRect(0, 0, 1, 1); ctx.fillStyle = c; ctx.fillRect(0, 0, 1, 1); const d = ctx.getImageData(0, 0, 1, 1).data; return [d[0], d[1], d[2], d[3] / 255]; };
  const over = (a, b) => [0, 1, 2].map((i) => a[i] * a[3] + b[i] * (1 - a[3])).concat(1);
  const hex = (c) => '#' + c.slice(0, 3).map((v) => Math.round(v).toString(16).padStart(2, '0')).join('');
  const lum = (c) => { const f = c.slice(0, 3).map((v) => { v /= 255; return v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4; }); return 0.2126 * f[0] + 0.7152 * f[1] + 0.0722 * f[2]; };
  const ratio = (a, b) => { const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p); return (x + 0.05) / (y + 0.05); };
  const ground = (e) => { const stack = []; for (let n = e; n; n = n.parentElement) { const s = getComputedStyle(n); if (s.backgroundImage !== 'none') return null; const c = rgba(s.backgroundColor); if (c[3]) stack.push(c); if (c[3] === 1) break; } return stack.reduceRight((b, c) => over(c, b), [255, 255, 255, 1]); };
  const seen = (e) => { const r = box(e); if (!on(r) || getComputedStyle(e).visibility === 'hidden') return false; for (let n = e; n; n = n.parentElement) if (+getComputedStyle(n).opacity < 0.1) return false; const x = Math.min(W - 1, Math.max(0, r.x + r.width / 2)), y = Math.min(H - 1, Math.max(0, r.y + r.height / 2)); const t = document.elementFromPoint(x, y); return !!t && (e === t || e.contains(t) || t.contains(e) || t.parentElement === e.parentElement || !!t.closest('button,a')?.parentElement?.contains(e)); };
  const say = (e) => (e.getAttribute('aria-label') || e.textContent || e.placeholder || e.tagName).replace(/\s+/g, ' ').trim().slice(0, 40);

  const text = [], walk = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
  while (walk.nextNode()) { const e = walk.currentNode.parentElement; if (walk.currentNode.textContent.trim() && !/^(SCRIPT|STYLE|NOSCRIPT)$/.test(e.tagName) && seen(e) && !e.closest('[aria-hidden=true]')) text.push(e); }
  const sizes = new Map(), weights = new Set(), low = [], tiny = [], cut = [], off = new Map(), blind = [];
  const check = (c, e) => { if (palette && !palette.includes(c)) off.set(c, say(e)); };
  for (const e of new Set(text)) {
    const s = getComputedStyle(e), px = parseFloat(s.fontSize), g = ground(e);
    sizes.set(px, (sizes.get(px) ?? 0) + 1); weights.add(s.fontWeight); check(hex(rgba(s.color)), e);
    if (px < 12) tiny.push(`${say(e)} ${px}`);
    if (s.textOverflow === 'ellipsis' && e.scrollWidth > e.clientWidth + 1) cut.push(say(e));
    if (!g) { blind.push(say(e)); continue; }
    const disabled = e.closest('[disabled],[aria-disabled=true]'), need = px >= 24 || (px >= 18.66 && +s.fontWeight >= 700) ? 3 : 4.5, r = ratio(over(rgba(s.color), g), g);
    if (!disabled) low.push([+r.toFixed(2), need, say(e)]);
  }
  const radii = new Set();
  for (const e of document.body.querySelectorAll('*')) { const r = box(e); if (!on(r)) continue; const s = getComputedStyle(e), c = rgba(s.backgroundColor); if (c[3] === 1 && seen(e)) check(hex(c), e); if ((c[3] || parseFloat(s.borderTopWidth)) && parseFloat(s.borderTopLeftRadius) && seen(e)) radii.add(s.borderTopLeftRadius); }
  const press = [...document.querySelectorAll('button,a[href],input,select,textarea,[role=button],[role=tab],[role=radio],[role=menuitem]')].filter((e) => seen(e) && !e.closest('[aria-hidden=true]'));
  const small = press.map((e) => { const r = box(e), a = getComputedStyle(e, '::after'), grow = a.content !== 'none' && a.position === 'absolute'; return [grow ? Math.max(r.width, parseFloat(a.width) || 0) : r.width, grow ? Math.max(r.height, parseFloat(a.height) || 0) : r.height, say(e)]; }).filter((t) => t[0] < 43.5 || t[1] < 43.5).map((t) => `${t[2]} ${Math.round(t[0])}×${Math.round(t[1])}`);

  const out = { sizes: [...sizes.keys()].sort((a, b) => a - b), weights: [...weights].sort(), radii: [...radii], lowest: low.sort((a, b) => a[0] - b[0])[0] ?? null, low: low.filter((l) => l[0] < l[1]), tiny, cut, off: [...off], blind: blind.length, small, press: press.length, sideways: document.documentElement.scrollWidth - W };
  if (row) {
    const rows = [...document.querySelectorAll(row)].filter((e) => on(box(e)));
    let top = 0, bottom = H;
    if (rows[0]) { for (let n = rows[0].parentElement; n && n !== document.documentElement; n = n.parentElement) { if (/auto|scroll/.test(getComputedStyle(n).overflowY) && n.scrollHeight > n.clientHeight) { const r = box(n); top = Math.max(top, r.top); bottom = Math.min(bottom, r.bottom); break; } } }
    for (const e of document.body.querySelectorAll('*')) { const p = getComputedStyle(e).position; if (p !== 'fixed' && p !== 'sticky') continue; const r = box(e); if (!on(r) || r.width < W * 0.8 || r.height > H * 0.5 || getComputedStyle(e).visibility === 'hidden') continue; if (r.top <= top + 1) top = Math.max(top, r.bottom); else if (r.bottom >= bottom - 1) bottom = Math.min(bottom, r.top); }
    const whole = rows.filter((e) => box(e).top >= top - 1 && box(e).bottom <= bottom + 1 && seen(e));
    out.rows = { whole: whole.length, height: whole.length ? Math.round(whole.reduce((s, e) => s + box(e).height, 0) / whole.length) : 0, bars: Math.round(100 - ((bottom - top) / H) * 100) };
  }
  if (mark) out.mark = [...document.querySelectorAll(mark)].some((e) => on(box(e)));
  if (acts) { let was; out.acts = acts.map((sel) => { const e = [...document.querySelectorAll(sel)].find((x) => on(box(x))); if (!e) return { sel, here: false }; const r = box(e), at = [r.x + r.width / 2, r.y + r.height / 2], far = was ? Math.round(Math.hypot(at[0] - was[0], at[1] - was[1])) : 0; was = at; return { sel, here: true, down: Math.round((at[1] / H) * 100), far }; }); }
  return out;
}, { row: opt('row'), mark: opt('mark'), acts: opt('acts')?.split(';'), palette });
await browser.close();

const res = [], add = (area, what, got, ok) => res.push({ area, what, got, ok });
add('Look', 'text sizes, 5 at most', m.sizes.join(' '), m.sizes.length <= 5);
add('Look', 'weights, 3 at most', m.weights.join(' '), m.weights.length <= 3);
add('Look', 'corner radii, 3 at most', m.radii.join(' ') || 'none', m.radii.length <= 3);
if (opt('mark')) add('Brand', 'the mark is on the screen', m.mark ? 'yes' : 'no', m.mark);
if (palette) add('Brand', 'colours outside the table', m.off.map(([c, e]) => `${c} (${e})`).join(', ') || 'none', !m.off.length);
if (m.rows && !m.rows.height) add('Data', `a whole row matching ${opt('row')}`, 'none on this screen', false);
else if (m.rows) {
  add('Data', `whole rows, ${opt('rows-min', 7)} at least`, `${m.rows.whole}, ${m.rows.height} high`, m.rows.whole >= Number(opt('rows-min', 7)));
  add('Data', `fixed bars, ${opt('bars-max', 30)} % at most`, `${m.rows.bars} %`, m.rows.bars <= Number(opt('bars-max', 30)));
}
for (const a of m.acts ?? []) add('Reach', `${a.sel} in the lower half`, a.here ? `${a.down} % down, ${a.far} px from the last` : 'not on the screen', a.here && a.down >= 50);
add('Reach', 'targets under 44', m.small.join(', ') || `none of ${m.press}`, !m.small.length);
add('Access', 'lowest text contrast', m.lowest ? `${m.lowest[0]} (${m.lowest[2]})` : 'no text', !m.low.length);
add('Access', 'text under 12', m.tiny.join(', ') || 'none', !m.tiny.length);
add('Access', 'text cut short', m.cut.join(', ') || 'none', !m.cut.length);
add('Access', 'wider than the screen', `${Math.max(0, m.sideways)} px`, m.sideways <= 0);
if (m.blind) add('Access', 'text over a picture or gradient: read it by eye', String(m.blind), true);

if (args.includes('--json')) console.log(JSON.stringify({ size: `${width}x${height}`, results: res }, null, 2));
else for (const r of res) console.log(`${r.ok ? 'held  ' : 'MISSED'}  ${r.area.padEnd(7)} ${r.what}: ${r.got}`);
process.exit(res.every((r) => r.ok) ? 0 : 1);
