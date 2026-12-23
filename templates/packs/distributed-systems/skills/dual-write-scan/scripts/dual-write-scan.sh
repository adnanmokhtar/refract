#!/usr/bin/env bash
# dual-write-scan.sh: two stores that can disagree after a crash (candidates by class)
# Usage: bash dual-write-scan.sh [root ...]   from the repository root; default root "."
# Prints hits under one heading per class, then the classes with no hit. A hit is a candidate, not a finding.
# CAP=<n> lines printed per heading (default 40). Exit: 0 ran, 1 a search failed (named), 3 nothing ran.
if [ $# -gt 0 ]; then ROOTS=("$@"); else ROOTS=(.); fi
for r in "${ROOTS[@]}"; do [ -e "$r" ] || { echo "NOT-RUN: no such root: $r"; exit 3; }; done
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN: ripgrep (rg) is absent. Nothing was searched; search by hand.'; exit 3; }
rg --pcre2-version >/dev/null 2>&1 || { echo 'NOT-RUN: this ripgrep has no PCRE2. Nothing was searched; search by hand.'; exit 3; }
O="$(mktemp -d "${TMPDIR:-/tmp}/dual-write-scan.XXXXXX")"
g() { echo "## $1"; echo "## $1" >&2; }
scan() {
CODE=(-g '*.{ts,mts,cts,js,mjs,cjs,py,java,kt,go,cs,rb,php}')
XT=(-g '!**/node_modules/**' -g '!**/{dist,build,out,coverage,.next,.nuxt,.output,generated,__generated__,vendor,target,bin,obj}/**'
    -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata}/**'
    -g '!**/*.{spec,test,e2e-spec,fuzz,stories}.*' -g '!**/{test_*,*_test}.{py,go}' -g '!**/*{Test,Tests,IT}.{java,kt,cs}'
    -g '!**/*.d.ts' -g '!**/*.min.*' -g '!**/{docs,ai,.claude}/**')
X=("${XT[@]}" -g '!**/{migrations,migration,seeders,seeds}/**' -g '!**/{locales,locale,i18n,translations}/**')
CFG=(--hidden -g '*.{json,yml,yaml,properties,tf,conf,env}' -g '!.git/**' -g '!**/node_modules/**' -g '!**/{package-lock,npm-shrinkwrap,composer}.json'
     -g '!**/{test,tests,__tests__,e2e,fixtures,__fixtures__,testdata}/**' -g '!**/{docs,ai,.claude}/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#)')
T="$O"
# F1 ORMs, broker clients, outbox frameworks and CDC with their declared versions (gate 3); F1L the locked versions (pnpm, npm, yarn); the lockfile wins over the range
g 'F1 ORMs, broker clients, outbox frameworks, CDC'
rg -n --no-heading --pcre2 '"(?:@mikro-orm/core|typeorm|@prisma/client|drizzle-orm|sequelize|knex|kysely|mongoose|@nestjs/cqrs|pg-transactional-outbox|nestjs-outbox|@event-driven-io/emmett|bullmq|kafkajs|@confluentinc/kafka-javascript|amqplib|@aws-sdk/client-(?:sqs|sns|eventbridge|kinesis)|nats|@nats-io/jetstream|@google-cloud/pubsub|ioredis)"\s*:\s*"[^"]+"' -g '**/package.json' -g '!**/node_modules/**' .
g 'F1L locked versions'
rg -n --no-heading -U --pcre2 '^[ \t]*["\x27]?/?(?:@mikro-orm/core|typeorm|@prisma/client|drizzle-orm|sequelize|knex|kysely|mongoose|@nestjs/cqrs|pg-transactional-outbox|nestjs-outbox|@event-driven-io/emmett|bullmq|kafkajs|@confluentinc/kafka-javascript|amqplib|@aws-sdk/client-(?:sqs|sns|eventbridge|kinesis)|nats|@nats-io/jetstream|@google-cloud/pubsub|ioredis)@\d[\w.-]*|"node_modules/(?:@mikro-orm/core|typeorm|@prisma/client|drizzle-orm|sequelize|knex|kysely|mongoose|@nestjs/cqrs|pg-transactional-outbox|nestjs-outbox|@event-driven-io/emmett|bullmq|kafkajs|@confluentinc/kafka-javascript|amqplib|@aws-sdk/client-(?:sqs|sns|eventbridge|kinesis)|nats|@nats-io/jetstream|@google-cloud/pubsub|ioredis)":\s*\{\s*\n\s*"version":\s*"[^"]+"|^"?(?:@mikro-orm/core|typeorm|@prisma/client|drizzle-orm|sequelize|knex|kysely|mongoose|@nestjs/cqrs|pg-transactional-outbox|nestjs-outbox|@event-driven-io/emmett|bullmq|kafkajs|@confluentinc/kafka-javascript|amqplib|@aws-sdk/client-(?:sqs|sns|eventbridge|kinesis)|nats|@nats-io/jetstream|@google-cloud/pubsub|ioredis)@[^\n]*:\s*\n\s+version:?\s+"?[\d.]+' -g '**/{pnpm-lock.yaml,package-lock.json,yarn.lock}' -g '!**/node_modules/**' .
g 'F1 the same (Python, JVM, .NET, Ruby, PHP)'
rg -n --no-heading -i --pcre2 '\b(?:celery|django|sqlalchemy|spring-modulith-events[\w-]*|eventuate-tram[\w-]*|debezium[\w-]*|masstransit(?:\.entityframeworkcore|\.mongodb)?|wolverinefx[\w.]*|dotnetcore\.cap[\w.]*|nservicebus[\w.]*|good_job|solid_queue|sidekiq|threedotslabs/watermill[\w/-]*)\b' -g '**/{requirements*.txt,pyproject.toml,Pipfile,pom.xml,build.gradle,build.gradle.kts,*.csproj,Directory.Packages.props,Gemfile,composer.json,go.mod}' -g '!**/node_modules/**' .
# F2 THE OUTBOX WRITER, resolved before any § (gate 4). O1 outbox/inbox/processed stores (schemas and migrations included); O2 code that writes an outbox row;
#    O3 the classes in O2's files and what they implement (PORTS; a raw INSERT into an *outbox table with no event column on the line is not a port source), then every field or parameter typed as one (RECV); O4 framework outboxes and after-commit helpers
g 'O1 outbox, inbox and processed-message tables'
rg -n --no-heading --pcre2 '(?i:\btableName\s*:\s*["\x27`][\w.]*(?:outbox|inbox|processed_(?:messages|events))|@(?:Entity|Table)\(\s*(?:name\s*=\s*)?["\x27][\w.]*(?:outbox|inbox)|\bCREATE\s+TABLE\s+(?:IF\s+NOT\s+EXISTS\s+)?["\x60]?[\w.]*(?:outbox|inbox|processed_(?:messages|events))|\bpgTable\(\s*["\x27][\w.]*(?:outbox|inbox)|\bToTable\(\s*"[\w.]*(?:outbox|inbox)|\bdb_table\s*=\s*["\x27][\w.]*(?:outbox|inbox))|^\s*model\s+\w*(?:Outbox|Inbox)\w*\s*\{|\bclass\s+\w*(?:Outbox|Inbox)\w*\s*\(\s*models\.Model\s*\)' "${CODE[@]}" -g '*.{sql,prisma}' "${XT[@]}" "${ROOTS[@]}"
g 'O2 code that writes an outbox row: read it once, does it use the caller'\''s transaction?'
rg -n --no-heading --pcre2 '\bnew\s+\w*Outbox(?:Event|Message|Entry|Record|Row|Item)?\s*\(|\.(?:create|add|add_all|persist|save)\(\s*\[?\s*\w*Outbox(?:Event|Message|Entry|Record|Row|Item)?\s*[,(]|\bOutbox\w*\.(?:objects\.(?:create|bulk_create)|create!?)\(|(?i:\boutbox\w*\.(?:create|createMany|insert|insertOne|add)\(|\binsert\s+into\s+["\x60]?[\w.]*outbox|\.insert\(\s*\w*outbox\w*\s*\))' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" > "$T/ow"; cat "$T/ow"
g 'O2 not a port source: an outbox-named table with no event column'
rg -v -i --pcre2 '\binsert\s+into\s+["\x60]?[\w.]*outbox\w*["\x60]?\s*\((?![^)]*\b(?:payload|event\w*|type|topic|aggregate\w*|message\w*|body|headers|destination)\b)' "$T/ow" > "$T/ow.port"; rg -c -v -F -x -f "$T/ow.port" "$T/ow" >/dev/null && echo "O2 not a port source (an *outbox table inserted with no event column; a dedupe or mail table; read it):" && rg -v -F -x -f "$T/ow.port" "$T/ow"
g 'O3 the outbox port and the fields typed as it'
cut -d: -f1 "$T/ow.port" | sort -u | tr '\n' '\0' | xargs -0 -r rg -o --no-filename --no-line-number --pcre2 -r '$1,$2,$3,$4' '\bclass\s+(\w+)(?:[^{\n]*?\bimplements\s+([\w.]+(?:\s*,\s*[\w.]+)*)|\s*:\s*([\w.]+(?:\s*,\s*[\w.]+)*))?|\bfunc\s+\(\s*\w+\s+\*?(\w+)\s*\)' | tr ', ' '\n\n' | rg --pcre2 '^[A-Z]\w+$' | sort -u > "$T/ports"
PORT_RE=$(paste -sd'|' - < "$T/ports"); echo "O3 ports: ${PORT_RE:-none resolved}"
true > "$T/recv"; [ -n "$PORT_RE" ] && rg -o --no-filename --no-line-number --pcre2 -r '$1$2' "\\b(\\w+)\\s*\\??\\s*:\\s*(?:readonly\\s+)?(?:${PORT_RE})\\b|\\b(?:${PORT_RE})\\s+(\\w+)\\s*[;,)=]" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | rg -v --pcre2 '^(?:useClass|useExisting|useValue|useFactory|provide)$' | sort -u > "$T/recv"
RECV_RE=$(paste -sd'|' - < "$T/recv" 2>/dev/null); echo "O3 receivers: ${RECV_RE:-none}"
g 'O4 framework outboxes and after-commit helpers'
rg -n --no-heading --pcre2 '\b(?:AddEntityFrameworkOutbox|AddMongoDbOutbox|UseBusOutbox|UseInMemoryOutbox|UseDurableOutbox\w*|UseDurableInbox\w*|EnableOutbox)\b|\bBeginTransaction\(\s*_?capPublisher|\bspring\.modulith\.events\.[\w.-]+|@Externalized\b|\bio\.debezium\.transforms\.outbox\.EventRouter\b|\bforwarder\.NewForwarder\b|\bdelay_on_commit\(|\bon_commit\(|\bafter_(?:create_|update_|save_)?commit\b|\bafterCommit\b|\benqueue_after_transaction_commit\b|\bShouldDispatchAfterCommit\b|["\x27]after_commit["\x27]\s*=>' "${CODE[@]}" "${CFG[@]}" "${XT[@]}" "${ROOTS[@]}" | "${NC[@]}"
# O5 the relays: files that read or update the outbox store AND publish; a 1a or 2 hit in one whose write is the mark is §3's (publish, then mark, is precedent 12)
g 'O5 relay files'
rg -l0 --pcre2 '(?i:\b(?:from|update)\s+["\x60]?[\w.]*outbox\w*["\x60]?(?:\s|,|\)|$)|\boutbox\w*\.(?:find\w*|where|select|filter)\()|\.(?:find|findAll|findMany|findOne|count|createQueryBuilder|getRepository|select_for_update)\(\s*\w*Outbox(?:Event|Message|Entry|Record|Row|Item)?\b|\bOutbox\w*\.objects\.(?:filter|select_for_update|all)\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -l --pcre2 '\.(?:publish|send|produce|emit\w*|sendMessage|sendToQueue|xadd|add|addBulk|Publish|Send|PublishAsync|SendAsync|WriteMessages)\(' > "$T/relay"; echo "O5 relays: $(wc -l < "$T/relay" | tr -d ' ')"; cat "$T/relay"
# F3 deployment shape (gate 7): replicas and autoscalers; more than one relay process needs a claim (database §5) or a leader
g 'F3 replicas and autoscalers'
rg -n --no-heading --pcre2 '^\s*replicas:\s*\d|\bkind:\s*(?:HorizontalPodAutoscaler|ScaledObject|CronJob|Job)\b|\b(?:min|max)Replicas:\s*\d|^\s*(?:CMD|ENTRYPOINT)\b' -g '**/Dockerfile*' "${CFG[@]}" . | "${NC[@]}"
# 1a commit, then publish (X-DUALWRITE, await-style: TS/JS, Python async, C#). One line per match; file:write-line:publish call; then split three ways by the publish receiver
g '1a commit then publish: split by whether it goes through the outbox port'
rg -n --no-heading -U -o -r '$1' --pcre2 '^[ \t]*(?:(?:const|let|var)\s+[\w{}\[\], ]+\s*=\s*|[\w.]+\s*=\s*)?await\s+[\w.$]*\.(?:save|saveAndFlush|insert|insertOne|insertMany|create|createMany|update|updateOne|upsert|persist|persistAndFlush|flush|commit|\$transaction|transactional|transaction|execute|SaveChanges(?:Async)?)\((?:[^()]|\((?:[^()]|\([^()]*\))*\))*\)\s*;?[ \t]*\n(?:(?![ \t]*\}[ \t]*\)?;?[ \t]*\n)(?![^\n]*\b(?:function|def|func)\b)(?![^\n]*\basync\s+\w+\s*\()[^\n]*\n){0,3}?[^\n]*\bawait\s+([\w.$]*(?:\.(?:publish|publishAll|emit|send|sendMessage|produce|add|addBulk|sendToQueue|dispatch|Publish|Send|PublishAsync|SendAsync|perform_async|perform_later|delay|apply_async)|new\s+(?:Publish|SendMessage|PutEvents|PutRecord)\w*Command))\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" > "$T/dw"
if [ -n "$RECV_RE" ]; then rg --pcre2 ":[\\w.\$]*\\b(?:${RECV_RE})\\.[\\w\$]+\$" "$T/dw" > "$T/dw.port"; rg -v --pcre2 ":[\\w.\$]*\\b(?:${RECV_RE})\\.[\\w\$]+\$" "$T/dw" > "$T/dw.rest"; else : > "$T/dw.port"; cp "$T/dw" "$T/dw.rest"; fi
rg -i --pcre2 ':[\w.$]*outbox[\w$]*\.[\w$]+$' "$T/dw.rest" > "$T/dw.named"; rg -v -i --pcre2 ':[\w.$]*outbox[\w$]*\.[\w$]+$' "$T/dw.rest" > "$T/dw.cand"
echo "1a $(wc -l < "$T/dw" | tr -d ' ') matches → outbox port $(wc -l < "$T/dw.port" | tr -d ' ') (control, verify the writer once) · in an O5 relay file $(rg -c -F -f "$T/relay" "$T/dw.cand" 2>/dev/null || echo 0) (a mark → §3) · outbox-named, writer unresolved $(wc -l < "$T/dw.named" | tr -d ' ') · candidates $(wc -l < "$T/dw.cand" | tr -d ' ')"; sort "$T/dw.port" | sed -n 1,3p; cat "$T/dw.named" "$T/dw.cand"
# 1b other lanes, write then publish: Java save → template send; Go Commit() → Publish; .NET SaveChanges → Publish/Send (MT-01); Python CEL-04; Ruby SQ-03; PHP LAR-02
g '1b the same (JVM)'
rg -n --no-heading -U --pcre2 '\.save(?:AndFlush|All)?\([^;\n]*\)\s*;[^\n]*\n(?:[^\n]*\n){0,3}?[^\n]*\b\w*(?:[kK]afkaTemplate|[rR]abbitTemplate|[sS]treamBridge|[jJ]msTemplate|[sS]qsTemplate|[sS]nsTemplate)\.(?:send|convertAndSend|sendDefault)\(' -g '*.{java,kt}' "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '\.save'
g '1b the same (Go)'
rg -n --no-heading -U --pcre2 '\b(?:tx|txn)\.Commit\((?:ctx)?\)[^\n]*\n(?:[^\n]*\n){0,4}?[^\n]*\.(?:Publish|Produce|WriteMessages|SendMessage|Send)\(' -g '*.go' "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '\.Commit\('
g '1b the same (.NET)'
rg -n --no-heading -U --pcre2 'SaveChanges(?:Async)?\([^\n]*\n(?:[^\n]*\n){0,3}?[^\n]*\.(?:Publish|Send)(?:Async)?\(' -g '*.cs' "${X[@]}" "${ROOTS[@]}" | rg --pcre2 'SaveChanges'
g '1b the same (Python)'
rg -n --no-heading -U --pcre2 '^[ \t]*(?!with\b)[^\n]*\b(?:objects\.(?:create|update|bulk_create|get_or_create|update_or_create)|\.save)\([^\n]*\n(?:[^\n]*\n){0,3}?[ \t]*(?!transaction\.on_commit)[\w.]+\.(?:delay|apply_async)\(' -g '*.py' "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '\b(?:objects\.|\.save\()'
g '1b the same (Ruby)'
rg -n --no-heading -U --pcre2 '^[ \t]*[^\n]*\.(?:create|update|save|insert_all|upsert_all)!?(?=[\s(])[^\n]*\n(?:[^\n]*\n){0,3}?[ \t]*[\w:]+\.(?:perform_async|perform_in|perform_at|perform_later|perform_bulk)\b' -g '*.rb' "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '\.(?:create|update|save|insert_all|upsert_all)'
g '1b the same (PHP)'
rg -n --no-heading -U --pcre2 '^[ \t]*[^\n]*::(?:create|updateOrCreate|firstOrCreate|insert)\([^\n]*\n(?:[^\n]*\n){0,3}?[ \t]*(?:[\w\\]+::dispatch\(|dispatch\(|Bus::dispatch\()(?![^\n]*afterCommit)' -g '*.php' "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '::'
# 1c in-process buses that look like publishing (OX6); read what each handler does; 1d transaction openers in the files 1a left as candidates (inside the callback → database transaction-scan §1)
g '1c in-process buses that look like publishing'
rg -n --no-heading --pcre2 '\b\w*[eE]ventBus\.publish(?:All)?\(|\bapplicationEventPublisher\.publishEvent\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '1d transaction openers in the candidate files (inside the callback: the database pack owns it)'
cut -d: -f1 "$T/dw.cand" "$T/dw.named" | sort -u | tr '\n' '\0' | xargs -0 -r rg -H -n --no-heading --pcre2 '\b(?:tx|txn|uow|unitOfWork|transaction\w*)\.run\(|\.transactional\(|\$transaction\(|\.transaction\(|\bwithTransaction\(|\btransaction\.atomic\b|@Transactional\b|\bBeginTransaction(?:Async)?\(|\bDB::transaction\(|\.Begin(?:Tx)?\(' | "${NC[@]}"
# 2 publish, then commit (X-PUBTHENCOMMIT); file:publish-line:the write that follows; Go Publish before Commit()
g '2 publish, then commit'
rg -n --no-heading -U -o -r '$1' --pcre2 '^[ \t]*await\s+[\w.$]*(?:\.(?:publish|emit|send|sendMessage|produce|add|addBulk|sendToQueue|dispatch|Publish|Send|PublishAsync|SendAsync|perform_async|perform_later|delay|apply_async)\(|new\s+(?:Publish|SendMessage|PutEvents|PutRecord)\w*Command\()[^\n]*\n(?:(?![ \t]*\}[ \t]*\)?;?[ \t]*\n)(?![^\n]*\b(?:function|def|func)\b)(?![^\n]*\basync\s+\w+\s*\()[^\n]*\n){0,3}?[^\n]*\bawait\s+([\w.$]*\.(?:save|insert|insertOne|insertMany|create|createMany|update|updateOne|upsert|persistAndFlush|flush|commit|\$transaction|transactional|transaction|execute|SaveChanges(?:Async)?))\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | rg -v -i --pcre2 ':\d+:[\w.$]*outbox'
g '2 the same (Go)'
rg -n --no-heading -U --pcre2 '\.(?:Publish|Produce|WriteMessages|SendMessage)\([^\n]*\n(?:[^\n]*\n){0,4}?[^\n]*\b(?:tx|txn)\.Commit\(' -g '*.go' "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '\.(?:Publish|Produce|WriteMessages|SendMessage)\('
# 3 the relay (O5's files). 3a relays with no ORDER BY; 3b parallel publish; 3c a mark before a confirmed publish, or an un-awaited publish then a mark;
#   3d row locks, a claim or a lease around the publish (FOR UPDATE held across I/O → database §1; no SKIP LOCKED → database §5) and extend() results dropped; 3e pruning
g '3a relays that read with no order'
tr '\n' '\0' < "$T/relay" | xargs -0 -r rg --files-without-match --pcre2 '(?i:\border\s+by\b)|\borderBy\b|\border_by\b|\border\s*:|\.OrderBy(?:Descending)?\(|\.order\('
g '3b relay publishes in parallel'
tr '\n' '\0' < "$T/relay" | xargs -0 -r rg -H -n --no-heading --pcre2 'Promise\.(?:all|allSettled)\(\s*[\w.$]*\.map\(|\.parallelStream\(|\basyncio\.gather\(|\bParallel\.ForEach(?:Async)?\(|^\s*go\s+func\b|\bpMap\(' | "${NC[@]}"
g '3c marked before the publish is confirmed, or an un-awaited publish then a mark'
tr '\n' '\0' < "$T/relay" | xargs -0 -r rg -H -n --no-heading -U --pcre2 '(?i:(?:published|processed|sent|dispatched|relayed)_?at)\s*[:=](?!=)(?!\s*(?:null|None|nil)\b)[^\n]*\n(?:[^\n]*\n){0,6}?[^\n]*\b(?:await\s+)?[\w.$]*\.(?:publish|send|produce|emit\w*|sendMessage|sendToQueue|xadd|Publish|Send)\(|^[ \t]+(?!await\b|return\b|yield\b)(?:this\.)?[\w$.]+\.(?:publish|send|produce|emit\w*|sendMessage|sendToQueue|xadd|Publish|Send)\([^\n]*\n(?:[^\n]*\n){0,6}?[^\n]*(?i:(?:published|processed|sent|dispatched|relayed)_?at)\s*[:=](?!=)' | rg --pcre2 '(?i:_?at\s*[:=])|\.(?:publish|send|produce|emit\w*|sendMessage|sendToQueue|xadd|Publish|Send)\('
g '3d row locks, claims and leases around the publish; extend() results dropped'
tr '\n' '\0' < "$T/relay" | xargs -0 -r rg -H -n --no-heading --pcre2 '(?i:\bfor\s+update\b|\bskip\s+locked\b)|\bselect_for_update\(|\bLockMode\.\w+|\blockMode\s*:|\bPESSIMISTIC_WRITE\b|\.forUpdate\(|\.setLock\(|\.extend\(\)\s*;|\bwith\w*(?:Leader|Lock)\w*\(' | "${NC[@]}"
g '3e files that prune the outbox (none: it grows for ever)'
rg -l --pcre2 '(?i:\bdelete\s+from\s+["\x60]?[\w.]*outbox|\boutbox\w*\.(?:delete\w*|destroy|remove)\(|outbox[\w-]*(?:retention|prune|purge|cleanup|sweep))|\.(?:nativeDelete|deleteMany|delete|remove)\(\s*\w*Outbox(?:Event|Message|Entry|Record|Row|Item)?\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}"
# 4 the inbox. 4a Redis SET NX that is not a lock (file:line:key); a reserve in a second store; 4b read-then-write on a dedupe key; 4c a claim or reserve in its own
#   transaction (a forked session, REQUIRES_NEW); 4d retention on the dedupe store (THR-DS-DEDUPE-WINDOW)
g '4a Redis SET NX that is not a lock: a reserve in a second store'
rg -n --no-heading -U -o -r '$1$2' --pcre2 '(?:\.set\(\s*|\bredis\.call\(\s*["\x27]SET["\x27]\s*,\s*)([\w.$]+(?:\([^()\n]*\))?|["\x27`][^"\x27`\n]*["\x27`]|\w+\[\w+\])\s*,[^;]*?["\x27]NX["\x27]|(?:\.setnx\(|\.setIfAbsent\(|\bSetNX\(|\bSetIfNotExists\w*\()\s*([^,\s)]+)' "${CODE[@]}" "${X[@]}" -g '!**/*{lock,leader,throttle,rate-limit,ratelimit}*' "${ROOTS[@]}" | rg -v -i --pcre2 ':\d+:[^\n]*(?:lock|leader|mutex|lease|throttle|cooldown)'
g '4b read, then write, on a dedupe key'
rg -n --no-heading -U --pcre2 '(?i:\b(?:find(?:One|Unique|First)?|exists|count|get|select)\w*\([^\n]*\b(?:processed|inbox|dedup\w*|idempot\w*|event_?id|message_?id)\b[^\n]*\n(?:[^\n]*\n){0,6}?[^\n]*\b(?:insert|create|save|persist|add)\w*\()' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | rg -i --pcre2 '\b(?:find|exists|count|get|select)\w*\('
g '4c a claim or reserve in its own transaction'
rg -l0 -i --pcre2 '\b(?:claim\w*|inbox\w*|processed_(?:messages|events)|dedup\w*|idempot\w*)\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading --pcre2 '\.fork\(\)[^\n]*\.transactional\(|\bREQUIRES_NEW\b|\brequiresNew\b|\bTransactionScopeOption\.RequiresNew\b' | "${NC[@]}"
g '4d how long the dedupe store keeps a row'
rg -n --no-heading -i --pcre2 '(?:inbox|processed_(?:messages|events)|consumer_claims|dedup\w*)[^\n]*(?:ttl|expire|retention|older_?than|interval\s*["\x27]|delete\s+from)|delete\s+from\s+["\x60]?\w*(?:inbox|processed_(?:messages|events)|claims)' "${CODE[@]}" -g '*.sql' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# 5 CDC: connector configs (key, tombstones, snapshot, op on the outbox); consumers of change topics with no null-value branch
g '5a CDC connector config'
rg -n --no-heading --pcre2 '\bconnector\.class\b|\bio\.debezium\.transforms\.outbox\.EventRouter\b|\btable\.field\.event\.key\b|\broute\.tombstone\.on\.empty\.payload\b|\bsnapshot\.mode\b|\btombstones\.on\.delete\b|\btable\.op\.invalid\.behavior\b|\btable\.expand\.json\.payload\b' "${CODE[@]}" "${CFG[@]}" "${XT[@]}" .
g '5b change-topic consumers with no null-value branch'
rg -l0 -i --pcre2 '\bdebezium\b|\bcdc\b|\bdbserver\d*\.|["\x27]outbox\.event\.|\.public\.\w+["\x27]' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 '\bvalue\s*(?:===?|==|is)\s*(?:null|None|nil)\b|!\s*(?:message|msg|record|m)\.value\b|\bvalue\(\)\s*==\s*null\b|(?i:tombstone)'
# 6 gap-blind cursor: a > comparison on an id, a sequence, a position or a timestamp in a file that keeps a cursor between runs (floor, checkpoint, watermark); keyset pagination is not one
g '6 a stored cursor compared with > on an id, sequence or time'
rg -l0 -i --pcre2 '(?<![.\w])(?:floor|checkpoint|watermark|high_?water\w*|next_?floor|last_?(?:event_?id|position|seq\w*|offset|processed\w*|seen_?id)|resume_?(?:from|after|token))\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading --pcre2 '(?i:\bwhere\b[^\n]*\b(?:id|seq\w*|sequence\w*|position|global_?position|offset|created_?at)\s*>\s*(?:\$\d+|\?|:\w+|@\w+|\$\{))|\b(?:id|seq\w*|sequence\w*|position|globalPosition|createdAt|created_at)\s*:\s*\{\s*\$?gte?\s*:|\b(?:id|seq\w*|position)\s*:\s*MoreThan(?:OrEqual)?\(|\b(?:id|seq\w*|position|created_at)__gte?\s*=' | "${NC[@]}"
}
scan > "$O/hits" 2> "$O/err"
awk -v cap="${CAP:-40}" -v full="$O/hits" '
  function done() { if (h != "" && !n) none = none "\n  " h; if (n > cap) print "   ... " n - cap " more in " full }
  /^## / { done(); h = substr($0, 4); n = 0; next }
  h != "" { if (++n == 1) print "## " h; if (n <= cap) print }
  END { done(); print "searched, no hit:" (none == "" ? " none" : none) }' "$O/hits"
awk '/^## / { h = substr($0, 4); next } NF { if (!(h in s)) print "NOT-RUN: " h ": " $0; s[h] = 1; bad = 1 } END { exit bad }' "$O/err"
