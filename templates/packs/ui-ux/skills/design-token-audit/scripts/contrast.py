#!/usr/bin/env python3
"""contrast.py — text and background token pairs under 4.5:1, computed in EVERY theme (WCAG 1.4.3).

A pair that passes in light says nothing about dark. This script resolves the tokens with token-map.py, pairs them,
and prints the pairs that fail. A row is a candidate: open the site, check that the two really meet and that the text
is not large (3:1), disabled or decoration.

Usage:  python3 -I contrast.py <root> [--all]      (--all also prints the pairs that pass)
        python3 -I contrast.py --pair <fg> <bg>    one ratio, any CSS colour
Pairs:  same     both colours on one element or in one CSS rule
        on       a text colour used somewhere, against each surface token (background, surface, card, popover …)
        named    X-foreground on X, on-X on X
Exit:   0 no failing pair · 1 at least one · 2 usage, or no colour token found (NOT-RUN)
"""
import importlib.util
import os
import re
import sys

spec = importlib.util.spec_from_file_location('token_map', os.path.join(os.path.dirname(os.path.abspath(__file__)), 'token-map.py'))
tm = importlib.util.module_from_spec(spec)
sys.dont_write_bytecode = True
spec.loader.exec_module(tm)

UI = ('.tsx', '.jsx', '.vue', '.svelte', '.astro', '.html', '.css', '.scss', '.ts', '.js')
TEST = re.compile(r'(?:^|/)(?:tests?|__tests__|e2e|mocks?|fixtures?|stories)/|\.(?:test|spec|stories|story)\.')
SURFACE = re.compile(r'(?:^|-)(?:bg|background|surface|canvas|page|card|popover|panel|base|paper)(?:-|$)')
NOT_TEXT = re.compile(r'disabled|placeholder-shown|border|ring|shadow|overlay|scrim|chart|series')
UTIL = re.compile(r'((?:[\w-]+(?:\[[^\]\s]*\])?:)*)(text|bg)-(?:\((--[\w-]+)\)|\[var\((--[\w-]+)\)\]|([a-z][\w-]*))(?:/(\d+))?(?![\w-])')
STR = re.compile(r'"[^"\n]{0,1200}"|\'[^\'\n]{0,1200}\'|`[^`]{0,1200}`')
RULE = re.compile(r'\{([^{}]*)\}')


def rgba(v):
    h = tm.parse_color(v) if v else None
    if not h:
        return None
    return [int(h[i:i + 2], 16) for i in (1, 3, 5)] + [int(h[7:9], 16) / 255.0 if len(h) == 9 else 1.0]


def over(top, under):
    a = top[3]
    return [t * a + u * (1 - a) for t, u in zip(top[:3], under[:3])] + [1.0]


def lum(c):
    x = [v / 255.0 for v in c[:3]]
    x = [v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in x]
    return 0.2126 * x[0] + 0.7152 * x[1] + 0.0722 * x[2]


def ratio(fg, bg):
    a, b = sorted((lum(over(fg, bg)), lum(bg)), reverse=True)
    return (a + 0.05) / (b + 0.05)


def main(argv):
    if len(argv) == 3 and argv[0] == '--pair':
        f, b = rgba(argv[1]), rgba(argv[2])
        if not f or not b:
            sys.stderr.write('contrast: not a colour\n'); return 2
        r = ratio(f, b)
        print('%.2f:1 · text %s · large text and control edges %s' % (r, 'pass' if r >= 4.5 else 'FAIL', 'pass' if r >= 3 else 'FAIL'))
        return 0 if r >= 4.5 else 1
    show_all = '--all' in argv
    argv = [a for a in argv if a != '--all']
    if len(argv) != 1 or not os.path.isdir(argv[0]):
        sys.stderr.write(__doc__); return 2
    root = argv[0]
    rows, _, themes = tm.build_map(root)
    pkgs = tm.package_dirs(root)
    coloured = {t.name for t in rows if rgba(t.value)}
    rows = [t for t in rows if t.name in coloured]   # a theme whose value cannot be computed stays, so it is not read as light
    if not rows:
        print('NOT-RUN: no colour token found; compute the raw pairs with --pair'); return 2
    scopes = {}

    def table(rp):
        pk = tm.pkg_of(rp, pkgs)
        if pk not in scopes:
            names = {}
            for t in tm.rows_for(rows, pk)[0]:
                names.setdefault(t.name, {})[t.theme] = t
            scopes[pk] = names
        return scopes[pk]

    def find(names, util, var, word):
        if var:
            return var if var in names else None
        for n in ('--color-%s-%s' % (util, word), '--color-' + word, '--' + word, 'theme.colors.' + word, 'colors.' + word, 'color-' + word):
            if n in names:
                return n
        dotted = word.replace('-', '.')
        for n in names:
            if n.endswith('colors.' + dotted) or n.endswith('colors.' + dotted + '.DEFAULT'):
                return n
        return None

    def base_of(names, n):
        m = re.fullmatch(r'(.*?)-(?:foreground|contrast|content)', n) or re.fullmatch(r'((?:--)?(?:color-)?)on-(.+)', n)
        base = ''.join(m.groups()) if m else None
        return base if base in names and not re.search(r'(?:^|-)(?:muted|card|popover|background|surface)$', base) else None

    pairs = {}

    def add(names, fg, bg, how, site, only=None, fa=1.0, ba=1.0):
        if fg and bg and fg != bg:
            key = (fg, bg, only, fa, ba, id(names))
            old = pairs.get(key)
            if not old or (old[0] == 'on' and how != 'on'):
                pairs[key] = (how, site, names)

    for p, rp in tm.walk(root):
        if not rp.lower().endswith(UI) or TEST.search(rp):
            continue
        src, names = tm.read(p), table(rp)
        grounds = [n for n in names if SURFACE.search(n.lower()) and not re.search(r'foreground|text|-on-|ring|border', n.lower())]
        spots = []
        for m in STR.finditer(src):
            t = m.group(0)
            if t[0] == '`':            # each branch of `a ${on ? 'b' : 'c'}` is its own class list
                hole = re.compile(r'\$\{[^{}]*\}')
                spots += [(m.start() + h.start(), q, True) for h in hole.finditer(t) for q in re.findall(r'"[^"]*"|\'[^\']*\'', h.group(0))]
                t = hole.sub(' ', t)
            spots.append((m.start(), t, True))
        spots += [(m.start(), m.group(1), False) for m in RULE.finditer(src) if 'color' in m.group(1)]
        for at, text, util in spots:
            fgs, bgs = [], []
            if util:
                for v, u, a, b, w, al in UTIL.findall(text):
                    if re.search(r'disabled|placeholder|print|before|after', v):
                        continue
                    n = find(names, u, a or b, w)
                    if n:
                        (fgs if u == 'text' else bgs).append((n, 'dark' if 'dark:' in v else None, int(al) / 100.0 if al else 1.0))
            else:
                for prop, var in re.findall(r'(?<![\w-])(color|background(?:-color)?)\s*:\s*var\(\s*(--[\w-]+)\s*\)\s*(?:;|$|!)', text):
                    if var in names:
                        (fgs if prop == 'color' else bgs).append((var, None, 1.0))
            site = '%s:%d' % (rp, src.count('\n', 0, at) + 1)
            for fg, fo, fa in fgs:
                if NOT_TEXT.search(fg.lower()):
                    continue
                for bg, bo, ba in bgs:
                    add(names, fg, bg, 'same', site, fo or bo, fa, ba)
                if not bgs and not base_of(names, fg):
                    for bg in grounds:
                        add(names, fg, bg, 'on', site, fo, fa)
    for names in scopes.values():
        for n in names:
            m = re.fullmatch(r'(.*?)-(?:foreground|contrast|content)', n) or re.fullmatch(r'((?:--)?(?:color-)?)on-(.+)', n)
            base = m and ''.join(m.groups())
            if base in names:
                add(names, n, base, 'named', names[n][themes[0]].source if themes[0] in names[n] else '-')
    out, seen, unseen = [], set(), 0
    for (fg, bg, only, fa, ba, _), (how, site, names) in pairs.items():
        for th in themes:
            if only and th != only:
                continue
            f, b = names[fg].get(th) or names[fg].get('light'), names[bg].get(th) or names[bg].get('light')
            if not f or not b:
                continue
            fc, bc = rgba(f.value), rgba(b.value)
            if fc and bc:
                fc[3] *= fa; bc[3] *= ba
            if not fc or not bc or bc[3] < 0.999:
                unseen += how != 'on'   # a see-through or mixed colour needs the render
                continue
            r = ratio(fc, bc)
            if (r < 4.5 or show_all) and (th, fg, bg, fa) not in seen:
                seen.add((th, fg, bg, fa))
                out.append((how == 'on', r, th, fg + ('/%d' % (fa * 100) if fa < 1 else ''), bg, how, site, f.source, b.source))
    out.sort()
    print('contrast: %d pairs · themes %s · %d row(s)%s' % (len(pairs), ', '.join(themes), len(out), '' if show_all else ' under 4.5:1'))
    if unseen:
        print('%d same or named pair(s) use a see-through or mixed colour in a theme: NOT-RUN here, measure the render' % unseen)
    for _, r, th, fg, bg, how, site, fs, bs in out:
        print('%.2f:1  [%s]  %s on %s  (%s)  %s  · tokens %s, %s%s' % (r, th, fg, bg, how, site, fs, bs, '' if r >= 3 else '  · under 3:1 too'))
    return 1 if any(o[1] < 4.5 for o in out) else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
