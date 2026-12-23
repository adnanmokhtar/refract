"""divergence.py <jscpd-report.json>: near-miss clone pairs where one copy took a fix the other never got (duplication-scan 1b). Reads git, read-only."""
import json,os,re,subprocess,sys,collections
d=json.load(open(sys.argv[1]))['duplicates']
FIX=re.compile(r'^(?:fix|hotfix|bugfix|revert)\b|\b(?:fixes|closes|resolves)\s+#\d+',re.I)
git=lambda *a: subprocess.run(['git',*a],capture_output=True,text=True).stdout
width=lambda h: len(git('show','--format=','--name-only',h).split())
ROOTS=set(git('rev-list','--max-parents=0','HEAD').split()); RD=git('log','-1','--format=%cs',*sorted(ROOTS)[:1]).strip() if ROOTS else '?'
def hist(f,s,e): return [l.split('\t',2) for l in git('log','--no-patch','--format=%H\t%ct\t%s','-L',f'{s},{e}:{f}').splitlines() if l.count('\t')>=2 and len(l.split('\t')[0])==40]
def only(h,o): born=min(int(c[1]) for c in o); oh={c[0] for c in o}; return [c for c in h if c[0] not in oh and FIX.search(c[2]) and int(c[1])>born]
print('pairs',len(d),dict(collections.Counter(x['kind'] for x in d)),'cross-file',sum(x['firstFile']['name']!=x['secondFile']['name'] for x in d))
n=blind=0
for x in d:
    if x['kind']=='exact': continue
    a,b=[(os.path.normpath(y['name']),y['start'],y['end']) for y in (x['firstFile'],x['secondFile'])]
    ha,hb=hist(*a),hist(*b); n+=1
    if (ha and ha[-1][0] in ROOTS) or (hb and hb[-1][0] in ROOTS): blind+=1
    if not ha or not hb: continue
    fa,fb=only(ha,hb),only(hb,ha)
    if bool(fa)!=bool(fb):
        fx,(p,q)=(fa,(a,b)) if fa else (fb,(b,a)); nar=[c for c in fx if width(c[0])<=30]; c=(nar or fx)[0]
        print(f"{'DIVERGENT?' if nar else 'WIDE?'} {p[0]}:{p[1]}-{p[2]} fixed by {c[0][:9]} \"{c[2][:90]}\"{'' if nar else f' ({width(c[0])} files: a sweep, or the only fix — read it)'} | not in {q[0]}:{q[1]}-{q[2]} (similarity {x.get('similarity')})")
print(f'history-blind {blind}/{n} near-miss pairs (a copy reaching back to the root commit, {RD})')
if n and 2*blind>n: print(f'§1 partial — history-blind {blind}/{n}: 1b cannot see fixes before {RD}; read every near-miss pair side by side (pair diff), never report "0 divergent"')
