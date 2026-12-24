function ind(s){ match(s,/^ */); return RLENGTH }
function key(s){ sub(/^ *(- *)?/,"",s); sub(/:.*/,"",s); return s }
function items(s,  a,n,i){ sub(/^[^[]*\[/,"",s); sub(/\].*/,"",s); gsub(/[ "']/,"",s); n=split(s,a,","); for(i=1;i<=n;i++) if(a[i]!="") add(a[i]) }
function add(c){ if(lk=="extensions"){ ref["extensions",c]=1; return } ref[(lk=="processors")?"processors":(lk=="receivers"?"receivers|connectors":"exporters|connectors"),c]=1; if(lk=="processors") ord[pl]=ord[pl] (ord[pl]==""?"":",") c }
function flush(  n,a){ if(pl=="") return; n=split(ord[pl],a,","); if(n>0 && ord[pl]~/(^|,)memory_limiter/ && a[1]!~/^memory_limiter/) print F":"pln": pipeline "pl": memory_limiter not first ["ord[pl]"]"; if(n>0 && ord[pl]~/(^|,)batch(\/|,|$)/ && a[n]!~/^batch/) print F":"pln": pipeline "pl": batch not last ["ord[pl]"]"; if(ord[pl]!~/(^|,)memory_limiter/) print F":"pln": pipeline "pl": no memory_limiter (uncapped)"; pl="" }
FNR==NR { if($0 ~ /^ *service: *$/ && base=="") base=ind($0); next }
{ line=$0; sub(/[ \t]+#.*$/,"",line) }
line ~ /^ *(#|$)/ { next }
{ i=ind(line); k=key(line) }
base!="" && i==base { flush(); sect=""; svc=0; pi=-1; if(k ~ /^(receivers|processors|exporters|connectors|extensions)$/){ sect=k; ci=-1 } else if(k=="service") { svc=1; si=-1 }; next }
base!="" && i<base { flush(); sect=""; svc=0; next }
sect!="" { if(ci<0) ci=i; if(i==ci && line ~ /:/) def[sect,k]=FNR; next }
svc { if(si<0) si=i
      if(i==si){ flush(); pi=-1; lk=k; inpipes=(k=="pipelines"); if(k=="extensions" && line ~ /\[/) items(line); next }
      if(inpipes){ if(pi<0) pi=i; if(i==pi){ flush(); pl=k; pln=FNR; next }
                   if(line ~ /^ *(receivers|processors|exporters):/){ lk=k; if(line ~ /\[/) items(line); next }
                   if(line ~ /^ *- /){ c=line; sub(/^ *- */,"",c); gsub(/[ "']/,"",c); add(c) } }
      else if(lk=="extensions" && line ~ /^ *- /){ c=line; sub(/^ *- */,"",c); gsub(/[ "']/,"",c); add(c) } }
END{ flush(); if(base=="") exit
  for(x in def){ split(x,p,SUBSEP); s=p[1]; c=p[2]; used=0
    if(s=="receivers") used=ref["receivers|connectors",c]; else if(s=="exporters") used=ref["exporters|connectors",c]
    else if(s=="processors") used=ref["processors",c]; else if(s=="extensions") used=ref["extensions",c]
    else if(s=="connectors") used=(ref["receivers|connectors",c] && ref["exporters|connectors",c])
    if(!used) print F":"def[x]": "s" "c" defined, not referenced in service" } }
