"""graph.py <work-dir>: layer edges, reach-ins, cycles, fan-in, stability and size from the import graphs architectural-diagnosis.sh left there (classes 1 to 4). RULES overrides the layer rules."""
import json,glob,os,re,sys,collections as C
D=sys.argv[1]; E=set(); VAL=set(); FB=set(); lane=[]; pc=lambda v,q: sorted(v)[int(q*(len(v)-1))] if v else 0
TEST=re.compile(r'(^|/)(test|tests|__tests__|spec|e2e|__mocks__|mocks|fixtures|testdata|stories|migrations|seeds|generated|scripts|docs|ai|node_modules|vendor|dist|build)/|\.(spec|test|e2e-spec|stories|test-data|fixtures?|d)\.|(^|/)(test_[^/]*|[^/]*_test)\.\w+$')
for p in sorted(glob.glob(D+'/dc.*.json')):
    r=open(p[:-4]+'root').read().strip(); J=lambda s: os.path.normpath(os.path.join(r,s)); lane.append('dependency-cruiser '+r)
    for m in json.load(open(p))['modules']:
        for d in m['dependencies']:
            if d.get('couldNotResolve') or d.get('coreModule') or 'node_modules' in d['resolved']: continue
            e=(J(m['source']),J(d['resolved'])); E.add(e); VAL.update([e] if 'type-only' not in d['dependencyTypes'] else [])   # type-only only if EVERY entry is (trap 4)
done={a.split('/src/')[0] for a,_ in E}
if os.path.exists(D+'/graph.json'):
    g=json.load(open(D+'/graph.json')); lane.append('refract graph ('+g['gates']['code']['detail']+')')
    GA=[x for x in g['edges'] if x['from'].split('/src/')[0] not in done]; GV={(x['from'],x['to']) for x in GA if not x.get('label')}   # label '' = value edge
    E|={(x['from'],x['to']) for x in GA}; VAL|=GV; FB|=GV
if os.path.exists(D+'/go.txt'):
    mp=open('go.mod').read().split()[1]; lane.append('go list'); G0={(a,b) for l in open(D+'/go.txt') for a,*bs in [l.split()] for b in bs if b.startswith(mp)}; E|=G0; VAL|=G0
NS=re.compile(r'\.(?:json|ya?ml|ttf|otf|woff2?|eot|css|scss|sass|less|svg|png|jpe?g|gif|webp|ico|md|mdx|txt|html|wasm|mp[34]|webm)$')   # assets and data files are not modules (§4 read 15 of 113 as fonts and i18n json)
E={e for e in E if not TEST.search(e[0]) and not TEST.search(e[1]) and not NS.search(e[0]) and not NS.search(e[1]) and e[0]!=e[1]}; V=E&VAL
cat=sorted({t.strip('/') for l in (open('ai/modules.md') if os.path.exists('ai/modules.md') else []) if l.startswith('|') for t in re.findall(r'`([\w@.\-/]+)`','|'.join(l.split('|')[1:3])) if '/' in t},key=len,reverse=True)
KEYS={'modules','features','domains','contexts','slices','internal','pkg','packages','apps','libs','services','src'}
def mod(f):   # the ai/modules.md catalog wins; else the deepest <container>/<name> segment
    for c in cat:
        i=('/'+f+'/').find('/'+c+'/')
        if i>=0: return f[:i+len(c)]
    s=f.split('/'); ix=[i for i,x in enumerate(s[:-1]) if x in KEYS]
    return '/'.join(s[:ix[-1]+(2 if ix[-1]+2<len(s) else 1)]) if ix else s[0]
HEX={'interface':'interface','presentation':'interface','controllers':'interface','application':'application','domain':'domain','infrastructure':'infrastructure','adapters':'infrastructure'}; FSD=['app','pages','widgets','features','entities','shared']
def lay(f):
    s=f.split('/'); h=[HEX[x] for x in s if x in HEX]; i=s.index('src')+1 if 'src' in s else 0
    return h[0] if h else (s[i] if 0<i<len(s)-1 and s[i] in FSD else '-')
R=os.environ.get('RULES') or ';'.join(['domain:application,interface,infrastructure','application:interface,infrastructure','interface:infrastructure']+[f'{a}:'+','.join(FSD[:i]) for i,a in enumerate(FSD) if i])
RU={(a,b) for r in R.split(';') for a,bs in [r.split(':')] for b in bs.split(',')}
F=sorted({x for e in E for x in e}); fi=C.defaultdict(set); fo=C.Counter(); M={f:mod(f) for f in F}
for a,b in E: fi[b].add(M[a]); fo[a]+=1
loc={f:sum(1 for _ in open(f,errors='ignore')) for f in F if os.path.isfile(f)}
print('lanes:',' · '.join(lane) or 'none — graph blocked'); print(f'files {len(F)} · edges {len(E)} ({len(E-V)} type-only) · modules {len(set(M.values()))} · layer rules: {"RULES" if "RULES" in os.environ else "default — the declared architecture wins"}')
json.dump([{'from':a,'to':b,'layer_from':lay(a),'layer_to':lay(b)} for a,b in sorted(E)],open(os.environ.get('OUT',D)+'/_dep-graph.json','w'))
print('§0 layer matrix:',dict(C.Counter((lay(a),lay(b)) for a,b in V if '-' not in (lay(a),lay(b)))))
bad=[(a,b) for a,b in V if (lay(a),lay(b)) in RU]; print(f'§1 forbidden-layer edges {len(bad)}'); [print('  ',a,'->',b) for a,b in bad[:10]]
PUB=re.compile(r'(^|/)(index|__init__|mod|api|public|contracts?|ports?)\.\w+$'); KER={'shared','common','core','kernel','lib','libs','utils','types','config','src'}
ri=C.Counter((M[a],M[b]) for a,b in V if M[a]!=M[b] and M[b].split('/')[-1] not in KER and M[a].split('/')[-1]!='src' and not M[a].startswith(M[b]+'/') and not PUB.search(b) and b.count('/')>M[b].count('/')+1)
print(f'§1 cross-module reach-ins {sum(ri.values())} across {len(ri)} module pairs'); [print(f'   {n:4d} {a} -> {b}') for (a,b),n in ri.most_common(8)]
cy=[]   # dependency-cruiser's own no-circular rows (value edges only), merged into groups
for p in glob.glob(D+'/dc.*.json'):
    r=open(p[:-4]+'root').read().strip()
    for x in json.load(open(p))['summary']['violations']:
        if x['rule']['name']=='no-circular': cy.append({os.path.normpath(os.path.join(r,y if isinstance(y,str) else y['name'])) for y in [x['from']]+x['cycle']})
grp=[]
for c in cy: hit=[g for g in grp if g&c]; grp=[g for g in grp if not g&c]+[set().union(c,*hit)]
BL=[open(r).read().strip() for r in glob.glob(D+'/dc.*.root') if not os.path.exists(r[:-4]+'json')]   # a root whose dependency-cruiser run failed or was not installed
FB={e for e in FB if e in E}; adj=C.defaultdict(list); [adj[a].append(b) for a,b in FB]; ix={}; low={}; st=[]; on=set(); scc=[]; k=0
for v0 in list(adj):   # iterative Tarjan over the fallback graph: SCCs are cycle CANDIDATES (no type-only flag, trap 5)
    if v0 in ix: continue
    work=[(v0,0)]
    while work:
        v,i=work.pop()
        if i==0: ix[v]=low[v]=k; k+=1; st.append(v); on.add(v)
        if i<len(adj[v]):
            work.append((v,i+1)); w=adj[v][i]
            if w not in ix: work.append((w,0))
            elif w in on: low[v]=min(low[v],ix[w])
            continue
        for w in adj[v]:
            if w in on: low[v]=min(low[v],low[w])
        if low[v]==ix[v]:
            c=set()
            while True:
                x=st.pop(); on.discard(x); c.add(x)
                if x==v: break
            if len(c)>1: scc.append(c)
if BL: print(f'§2 blocked (dependency-cruiser did not run in {", ".join(BL)} — see the "graph blocked" or "graph NOT-RUN" line above; never "0 cycles" there)')
if glob.glob(D+'/dc.*.json'): print(f'§2 runtime cycles {len(grp)} (dependency-cruiser, {len(cy)} reported paths, value edges only)'); [print(f'   {len(g)} files / {len({M[x] for x in g if x in M})} modules:',' '.join(sorted(g)[:4])) for g in sorted(grp,key=len,reverse=True)[:5]]
elif not FB and not BL: print('§2 blocked (no lane computed cycles: no dependency-cruiser run, no Refract graph; Go package cycles do not compile)')
if FB: print(f'§2 value cycles from the Refract graph {len(scc)} (type-only and import()-only erased per statement; resolved edges only — read each, trap 5)'); [print(f'   {len(c)} files:',' '.join(sorted(c)[:4])) for c in sorted(scc,key=len,reverse=True)[:5]]
Ca=C.defaultdict(set); Ce=C.defaultdict(set); MS=set(M.values()); root=lambda m: m.split('/')[-1]=='src' or '/' not in m
for a,b in V:
    if M[a]!=M[b]: Ce[M[a]].add(M[b]); Ca[M[b]].add(M[a])
I={m:len(Ce[m])/((len(Ca[m])+len(Ce[m])) or 1) for m in MS}
sdp=sorted({(a,b) for a in MS for b in Ce[a] if not root(a) and not root(b) and len(Ca[a])>=2 and I[a]+0.25<I[b]},key=lambda e:I[e[0]]-I[e[1]])
v=[len(fi[f]) for f in F]; c99=pc(v,.99); print(f'§3 fan-in (importing modules) p50 {pc(v,.5)} p90 {pc(v,.9)} p99 {c99} max {max(v or [0])} · above p99:'); [print(f'   {len(fi[f]):4d} {f}') for f in sorted(F,key=lambda f:-len(fi[f]))[:6] if len(fi[f])>c99]
print(f'§3 SDP edges (stable module -> markedly less stable) {len(sdp)}'); [print(f'   {a} (I {I[a]:.2f}) -> {b} (I {I[b]:.2f})') for a,b in sdp[:5]]
CR=re.compile(r'(^|/)(main|index|app|server|wire|Program|Startup)\.\w+$|\.module\.\w+$|(^|/)(entities|providers|routes?|registry)\.\w+$')
f99,l99=pc([fo[f] for f in F],.99),pc(list(loc.values()),.99); print(f'§4 fan-out p99 {f99} · LOC p99 {l99} · above either (composition roots tagged, § 57):')
[print(f'   out {fo[f]:4d} loc {loc.get(f,0):5d}{"  [composition root?]" if CR.search(f) else ""} {f}') for f in sorted(F,key=lambda f:-(fo[f]/max(f99,1)+loc.get(f,0)/max(l99,1)))[:8] if fo[f]>f99 or loc.get(f,0)>l99]
