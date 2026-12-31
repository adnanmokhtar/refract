#!/usr/bin/env node
/**
 * A browser that stays open between commands, so a tester can look, act on what it saw, and look again.
 *
 *   node play.mjs start [--out=<folder>] [--minutes=<n>] [--as=<module>] &    # leave it in the background
 *   node play.mjs open <name> <url> [--storage=<state.json>] [--width=390] [--height=844] [--lang=ar]
 *   node play.mjs do <name> '<javascript with page, context, all, expect>'
 *   node play.mjs look <name>            # the whole page as its reader hears it, and a picture
 *   node play.mjs log                    # every act so far, to run again
 *   node play.mjs close
 *
 * `open` twice with two names is two people, or one person's two tabs with `--with=<name>`. `do` prints what the act
 * changed on the page (lines gone and lines come), the writes it sent, the requests that failed and the page's own
 * errors, what the page draws wrong (`DRAWN`: cut, out of its box, broken over two lines, an empty box; `drawn.mjs`), and keeps a picture. `all.<name>` is the other people's pages, for two acts at one moment:
 *   do sara 'await Promise.all([page.getByRole("button",{name:"Save"}).click(), all.omar.getByRole("button",{name:"Save"}).click()])'
 *
 * --as names a module of the project whose `open({ browser, name, who, path, width, height, lang })` gives back a
 * signed-in page; then it is `open <name> <who> <path>`. The project says where it is: `play` in .claude/testing.json.
 *
 * Every act is a line of play.log.mjs beside the pictures: a finding is told with the lines that make it happen again.
 * It listens on this machine alone, takes only calls that hold the key it wrote for its owner, and ends by itself.
 */
import { createHash, randomBytes } from 'node:crypto';
import { appendFileSync, existsSync, mkdirSync, readFileSync, unlinkSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { createRequire } from 'node:module';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';
import { drawn } from './drawn.mjs';

const [, , verb, ...rest] = process.argv;
const flags = Object.fromEntries(rest.filter((a) => /^--[a-z]+=/.test(a)).map((a) => [a.slice(2, a.indexOf('=')), a.slice(a.indexOf('=') + 1)]));
const words = rest.filter((a) => !/^--[a-z]+=/.test(a));
const FILE = join(tmpdir(), `play-${createHash('sha1').update(process.cwd()).digest('hex').slice(0, 12)}.json`);
const MOST = 60; // lines of a page's change that are told; the picture has the rest

const settings = () => {
  const file = resolve('.claude/testing.json');
  return existsSync(file) ? JSON.parse(readFileSync(file, 'utf8')) : {};
};

/** Playwright as the project has it: from here, from the folder its walk lives in, or from its `--as` module's. */
function playwright(module) {
  const from = [resolve('package.json'), ...(module ? [resolve(module)] : [])];
  for (const start of from) for (const name of ['@playwright/test', 'playwright', 'playwright-core']) {
    try {
      const found = createRequire(start)(name);
      if (found.chromium) return found;
    } catch { /* the next place */ }
  }
  throw new Error('no Playwright in this project: use the verify-with-playwright tools instead');
}

async function start() {
  const module = flags.as ?? settings().play;
  const { chromium, expect } = playwright(module);
  const project = module ? await import(pathToFileURL(resolve(module)).href) : null;
  const out = resolve(flags.out ?? join(tmpdir(), 'play'));
  mkdirSync(out, { recursive: true });
  const log = join(out, 'play.log.mjs');
  const browser = await chromium.launch();
  const people = new Map();
  const began = Date.now();
  let shots = 0;

  const seen = async (page) => (await page.locator('body').ariaSnapshot({ timeout: 5000 }).catch(() => '')).split('\n').filter((l) => !/^\s*- \/url:/.test(l));
  const quiet = async (page) => {
    await page.waitForLoadState('networkidle', { timeout: 4000 }).catch(() => {});
    await page.waitForTimeout(150);
  };
  const picture = async (page, name) => {
    const file = `play-${String((shots += 1)).padStart(3, '0')}-${name}.png`;
    return page.screenshot({ path: join(out, file) }).then(() => file, () => 'no picture');
  };
  const watch = (name, page) => {
    const one = { page, writes: [], faults: [], says: [], last: [], looks: [], at: '' };
    page.on('request', (r) => ['GET', 'HEAD', 'OPTIONS'].includes(r.method()) || one.writes.push(`${r.method()} ${new URL(r.url()).pathname} ${(r.postData() ?? '').slice(0, 300)}`));
    page.on('response', (r) => r.status() < 400 || one.faults.push(`${r.status()} ${r.request().method()} ${r.url()}`));
    page.on('console', (m) => m.type() !== 'error' || one.faults.push(m.text().slice(0, 200)));
    page.on('pageerror', (e) => one.faults.push(`page error: ${e.message.slice(0, 200)}`));
    page.on('dialog', (d) => { one.says.push(`${d.type()}: ${d.message()}`); d.accept().catch(() => {}); });
    people.set(name, one);
    return one;
  };
  const tell = async (name, one, whole) => {
    await quiet(one.page);
    const now = await seen(one.page);
    const before = new Set(one.last);
    const after = new Set(now);
    const moved = one.at !== new URL(one.page.url()).pathname; // another page: what the old one held is no news
    one.at = new URL(one.page.url()).pathname;
    const gone = whole || moved ? [] : one.last.filter((l) => l.trim() && !after.has(l)).map((l) => `- ${l}`);
    const come = whole ? now : now.filter((l) => l.trim() && !before.has(l)).map((l) => `+ ${l}`);
    const lines = [...come, ...gone];
    const most = whole ? 200 : MOST;
    one.last = now;
    const looks = await one.page.evaluate(drawn).catch(() => []); // told once, until it changes
    const odd = looks.filter((l) => whole || moved || !one.looks.includes(l));
    one.looks = looks;
    const said = [
      `at ${one.page.url()}`,
      ...(lines.length ? lines.slice(0, most) : ['nothing on the page changed']),
      ...(lines.length > most ? [`… ${lines.length - most} more lines: the picture has them`] : []),
      ...one.says.splice(0).map((l) => `dialog ${l}`),
      ...one.writes.splice(0).map((l) => `sent ${l}`),
      ...one.faults.splice(0).map((l) => `FAULT ${l}`),
      ...odd.map((l) => `DRAWN ${l}`),
      `picture ${join(out, await picture(one.page, name))} · ${Math.round((Date.now() - began) / 1000)}s since the start`,
    ];
    return said.join('\n');
  };

  const acts = {
    async open([name, ...where], given) {
      const size = { width: Number(given.width ?? 1440), height: Number(given.height ?? 900) };
      const other = given.with && people.get(given.with);
      let page;
      if (other) {
        page = await other.page.context().newPage();
        await page.goto(new URL(where[0] ?? other.page.url(), other.page.url()).href);
      } else if (project) {
        page = await project.open({ browser, name, who: where[0], path: where[1] ?? '/', lang: given.lang, ...size });
      } else {
        const context = await browser.newContext({ viewport: size, ...(given.lang ? { locale: given.lang } : {}), ...(given.storage ? { storageState: given.storage } : {}) });
        page = await context.newPage();
        await page.goto(where[0]);
      }
      page.setDefaultTimeout(5000);
      return tell(name, watch(name, page), true);
    },
    async do([name, code]) {
      const one = people.get(name);
      if (!one) throw new Error(`nobody called ${name} is open: ${[...people.keys()].join(', ') || 'open one first'}`);
      const all = Object.fromEntries([...people].map(([who, { page }]) => [who, page]));
      const act = new (Object.getPrototypeOf(async () => {}).constructor)('page', 'context', 'all', 'expect', /^\s*(return|await|const|let|for|if)\b|;/.test(code) ? code : `return (${code})`);
      const gave = await act(one.page, one.page.context(), all, expect).then(
        (value) => (value === undefined ? '' : `gave ${JSON.stringify(value)?.slice(0, 1500)}\n`),
        (error) => `COULD NOT: ${error.message.split('\n').slice(0, 4).join(' ')}\n`,
      );
      return gave + (await tell(name, one, false));
    },
    async look([name]) {
      const one = people.get(name);
      if (!one) throw new Error(`nobody called ${name} is open`);
      return tell(name, one, true);
    },
    async log() {
      return existsSync(log) ? readFileSync(log, 'utf8') : 'nothing done yet';
    },
  };

  const key = randomBytes(16).toString('hex');
  const end = async () => {
    if (existsSync(FILE)) unlinkSync(FILE);
    await browser.close().catch(() => {});
    process.exit(0);
  };
  let turn = Promise.resolve(); // one act at a time, in the order they came
  const server = createServer((request, answer) => {
    let body = '';
    request.on('data', (part) => (body += part));
    request.on('end', () => {
      if (request.headers['x-play-key'] !== key) return answer.writeHead(403).end();
      const call = JSON.parse(body);
      if (call.verb === 'close') { answer.end('closed'); return void end(); }
      turn = turn.then(async () => {
        if (call.verb !== 'log') appendFileSync(log, `// ${new Date().toISOString().slice(11, 19)}\n// play ${call.verb} ${call.words[0] ?? ''}\n${call.words.slice(1).join(' ')}\n`);
        const said = await acts[call.verb](call.words, call.flags).catch((error) => `COULD NOT: ${error.message.split('\n')[0]}`);
        answer.end(said);
      });
    });
  });
  server.listen(0, '127.0.0.1', () => {
    writeFileSync(FILE, JSON.stringify({ port: server.address().port, key, pid: process.pid, out }), { mode: 0o600 });
    console.log(`play: ready, pictures and play.log.mjs in ${out}`);
  });
  setTimeout(end, Number(flags.minutes ?? 45) * 60_000).unref();
  process.on('SIGTERM', end).on('SIGINT', end);
}

async function send() {
  for (let i = 0; i < 40 && !existsSync(FILE); i += 1) await new Promise((done) => setTimeout(done, 500));
  if (!existsSync(FILE)) throw new Error('nothing is open here: `node play.mjs start &` from this folder first');
  const { port, key } = JSON.parse(readFileSync(FILE, 'utf8'));
  const answer = await fetch(`http://127.0.0.1:${port}`, { method: 'POST', headers: { 'x-play-key': key }, body: JSON.stringify({ verb, words, flags }) })
    .catch(() => { unlinkSync(FILE); throw new Error('it is no longer running: start it again'); });
  const said = await answer.text();
  console.log(said);
  if (/^COULD NOT/m.test(said)) process.exitCode = 1;
}

if (verb === 'start') await start();
else if (['open', 'do', 'look', 'log', 'close'].includes(verb)) await send().catch((error) => { console.error(`play: ${error.message}`); process.exit(2); });
else { console.error('play.mjs start | open <name> <url> | do <name> <javascript> | look <name> | log | close'); process.exit(2); }
