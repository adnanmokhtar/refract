function ind(s){ match(s,/^ */); return RLENGTH }
on && $0 !~ /^ *$/ && ind($0) <= ki { on=0 }
on { if(di<0 && $0 !~ /^ *$/) di=ind($0); print substr($0, di+1); next }
$0 ~ "^ *" K ": *[|>][-+]? *$" { on=1; ki=ind($0); di=-1 }
