"""pair-routes.py <routes.tsv>: every forward route with no inverse under the same resource.

routes.tsv is METHOD<TAB>path<TAB>site. Prints a count line, then verb<TAB>route<TAB>site rows.
The inverse may live under another prefix: each row is a candidate to read, not a finding.
"""
import re, sys, collections
INV = {'create': 'delete|remove|destroy|archive|cancel|close|deactivate|void|revoke', 'add': 'remove|delete|unlink|detach',
       'invite': 'revoke|cancel|delete|uninvite|remove', 'invites': 'revoke|cancel|delete|uninvite|remove', 'subscribe': 'unsubscribe|cancel',
       'enable': 'disable|deactivate|turn-off', 'connect': 'disconnect|unlink|revoke|remove', 'share': 'unshare|revoke|remove',
       'start': 'stop|cancel|pause|abort|end', 'follow': 'unfollow', 'block': 'unblock', 'pin': 'unpin', 'schedule': 'unschedule|cancel',
       'grant': 'revoke|remove', 'attach': 'detach|remove', 'link': 'unlink|disconnect', 'publish': 'unpublish|archive|withdraw',
       'lock': 'unlock', 'activate': 'deactivate|suspend|disable', 'enroll': 'unenroll|disable|remove', 'archive': 'unarchive|restore',
       'hold': 'release|cancel', 'reserve': 'release|cancel', 'assign': 'unassign|reassign|release', 'suspend': 'resume|reactivate|unsuspend',
       'pause': 'resume|unpause', 'register': 'delete|deactivate|unregister', 'join': 'leave', 'install': 'uninstall|remove'}
DEL_OK = {'create', 'add', 'invite', 'invites', 'connect', 'share', 'link', 'attach', 'register', 'install', 'subscribe', 'enroll'}
P = re.compile(r'^[:{<*]|^\[')
rows = [l.rstrip('\n').split('\t') for l in open(sys.argv[1]) if l.count('\t') >= 1]
rows = [(r[0].upper(), r[1], r[2] if len(r) > 2 else '') for r in rows if r[0].upper() in ('GET', 'POST', 'PUT', 'PATCH', 'DELETE')]
segs = lambda p: [s for s in p.strip('/').split('/') if s and not P.match(s)]
items = {'/'.join(segs('/'.join(p.strip('/').split('/')[:-1]))) for _, p, _ in rows if p.strip('/') and P.match(p.strip('/').split('/')[-1])}
fam = collections.defaultdict(list)
for m, p, s in rows:
    for i in range(1, len(segs(p)) + 1):
        fam['/'.join(segs(p)[:i])].append((m, p))
checked, miss = 0, []
for m, p, site in rows:
    s = segs(p)
    if m != 'POST' or not s: continue
    last = s[-1].lower(); raw = p.rstrip('/').split('/')[-1]
    verb = last if last in INV else ('create' if not P.match(raw) and '/'.join(s) in items else None)
    if not verb: continue
    res = '/'.join(s[:-1]) if last in INV else '/'.join(s); checked += 1
    inv = re.compile(r'(?:^|[-_/])(?:' + INV[verb] + r')(?:$|[-_/])', re.I)
    ok = any(inv.search(segs(q)[-1]) for _, q in fam[res] if segs(q)) or (verb in DEL_OK and any(x == 'DELETE' for x, _ in fam[res]))
    if not ok: miss.append('%s\tPOST %s\t%s' % (verb, p, site))
print('CY-1 forward routes %d · no inverse under the same resource %d' % (checked, len(miss)))
print('\n'.join(miss))
