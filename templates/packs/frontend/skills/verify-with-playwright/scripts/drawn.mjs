/**
 * What a page draws wrong, measured in the page itself: `await page.evaluate(drawn)` gives one line for each thing cut,
 * sticking out, running past its frame, broken over two lines, or drawn with nothing in it. A line is a place to look at,
 * not a finding: a table that scrolls on a phone may be meant. It judges no colour and no wording.
 */
export function drawn() {
  const wide = document.documentElement.clientWidth;
  const found = { out: new Map(), empty: new Map(), broken: new Map(), past: new Map(), cut: new Map() };
  const words = (el) => (el.getAttribute('aria-label') || el.textContent || el.getAttribute('placeholder') || el.tagName.toLowerCase()).replace(/\s+/g, ' ').trim().slice(0, 70);
  const add = (kind, line) => found[kind].set(line, (found[kind].get(line) ?? 0) + 1);
  const scrolls = (style) => /auto|scroll/.test(style.overflowX);
  const lined = (style) => parseFloat(style.borderTopWidth) > 0 && parseFloat(style.borderLeftWidth) > 0 && style.borderTopStyle !== 'none' && !/, 0\)$|transparent/.test(style.borderTopColor);
  const told = new WeakSet(); // a part of what is told already is not told again
  const styles = new Map();
  const styleOf = (el) => styles.get(el) ?? styles.set(el, getComputedStyle(el)).get(el);

  if (document.documentElement.scrollWidth > wide + 1) add('out', `the whole page scrolls sideways, ${document.documentElement.scrollWidth - wide}px past the screen`);
  for (const el of document.body.querySelectorAll('*')) {
    if (el.closest('svg') !== null && el.tagName !== 'svg') continue;
    const box = el.getBoundingClientRect();
    if (box.width < 3 || box.height < 3 || box.bottom <= -scrollY || box.right <= 0 && box.width < wide || !el.checkVisibility({ opacityProperty: true, visibilityProperty: true })) continue;
    const style = styleOf(el);
    if (/^rect\(0/.test(style.clip) || /^inset\(50/.test(style.clipPath)) continue; // for screen readers alone
    const text = [...el.childNodes].some((n) => n.nodeType === 3 && n.data.trim());

    if (text && /hidden|clip/.test(style.overflowX + style.overflowY) && (el.scrollWidth > el.clientWidth + 1 || el.scrollHeight > el.clientHeight + parseFloat(style.fontSize) / 2)) add('cut', `«${words(el)}»${el.title ? ' (whole in its title)' : ''}`);
    if (scrolls(style) && el.scrollWidth > el.clientWidth + 8) add('past', `${el.scrollWidth - el.clientWidth}px of «${words(el).slice(0, 40)}…» are past its frame, reached by scrolling only`);
    if (lined(style) && box.width > 40 && box.height > 6 && !el.textContent.trim() && !el.matches('input,textarea,select,button,img,iframe,canvas,video,[role],[aria-hidden=true]') && !el.querySelector('input,textarea,select,button,img,svg,iframe,canvas,video,[role]')) add('empty', `a box of ${Math.round(box.width)}×${Math.round(box.height)} after «${words(el.previousElementSibling ?? el.parentElement).slice(0, 40)}»`);

    const figure = el.textContent.replace(/\s+/g, ' ').trim();
    if (figure.length < 46 && /[\d٠-٩]/.test(figure) && figure.replace(/[^\d٠-٩.,٬٫%–-]/g, '').length >= figure.length * 0.4 && [...el.querySelectorAll('*')].every((e) => /^inline/.test(styleOf(e).display))) {
      const range = document.createRange();
      range.selectNodeContents(el);
      const tops = [...range.getClientRects()].filter((r) => r.width > 1).map((r) => r.top + r.height / 2);
      if (tops.length && Math.max(...tops) - Math.min(...tops) > parseFloat(style.fontSize) * 0.9 && !told.has(el.parentElement)) { told.add(el); add('broken', `«${figure}»`); }
    }

    if (!text && !el.matches('button,a,input,select,textarea,img,svg')) continue;
    let { left, right } = box;
    if (text && style.overflowX === 'visible') { // words may leave a box that itself stays in place
      const range = document.createRange();
      range.selectNodeContents(el);
      ({ left, right } = range.getBoundingClientRect());
    }
    for (let up = el.parentElement; ; up = up.parentElement) {
      const held = up && up !== document.body ? up.getBoundingClientRect() : { left: 0, right: wide };
      const over = Math.round(Math.max(held.left - left, right - held.right));
      const its = up && styleOf(up);
      if (!up || up === document.body || lined(its)) {
        if (over > 2 && !told.has(el.parentElement)) add('out', `«${words(el)}» by ${over}px, out of ${up && up !== document.body ? 'its box' : 'the screen'}`);
        if (over > 2) told.add(el);
        break;
      }
      if (/fixed|absolute/.test(styleOf(el).position) || /auto|scroll|hidden|clip/.test(its.overflowX)) break;
    }
  }
  const say = { out: 'sticks out', empty: 'nothing in it', broken: 'broken over two lines', past: 'past its frame', cut: 'cut' };
  return Object.entries(found).flatMap(([kind, lines]) => [...lines].slice(0, 8).map(([line, times]) => `${say[kind]}: ${line}${times > 1 ? ` ×${times}` : ''}`)
    .concat(lines.size > 8 ? [`${say[kind]}: ${lines.size - 8} more`] : []));
}
