"""new-clones.py <jscpd-report.json> <changed-files.txt>: the clones a change added, and how many of their ends it touched (duplication-scan 3)."""
import json,os,sys
ch={l.strip() for l in open(sys.argv[2])}; new=[x for x in json.load(open(sys.argv[1]))['duplicates'] if x.get('isNew')]
ends=lambda x: sum(os.path.normpath(x[k]['name']) in ch for k in ('firstFile','secondFile'))
print('new clones',len(new),'both ends in diff',sum(ends(x)==2 for x in new),'one end',sum(ends(x)==1 for x in new),'neither',sum(ends(x)==0 for x in new))
for x in new: print('NEW', x['tokens'], f"{os.path.normpath(x['firstFile']['name'])}:{x['firstFile']['start']}", f"{os.path.normpath(x['secondFile']['name'])}:{x['secondFile']['start']}")
