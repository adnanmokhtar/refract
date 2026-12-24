#!/usr/bin/env bash
# event-contract-scan.sh: event contracts, event stores and projections
# Usage: bash event-contract-scan.sh [root ...]   from the repository root; default root "."
# Prints hits under one heading per class, then the classes with no hit. A hit is a candidate, not a finding.
# Env: CONTRACT_BASE=<directory that mirrors the repository's paths>, else the merge-base with BASE_BRANCH (origin/main).
# CAP=<n> lines printed per heading (default 40). Exit: 0 ran, 1 a search failed (named), 3 nothing ran.
if [ $# -gt 0 ]; then ROOTS=("$@"); else ROOTS=(.); fi
for r in "${ROOTS[@]}"; do [ -e "$r" ] || { echo "NOT-RUN: no such root: $r"; exit 3; }; done
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN: ripgrep (rg) is absent. Nothing was searched; search by hand.'; exit 3; }
rg --pcre2-version >/dev/null 2>&1 || { echo 'NOT-RUN: this ripgrep has no PCRE2. Nothing was searched; search by hand.'; exit 3; }
O="$(mktemp -d "${TMPDIR:-/tmp}/event-contract-scan.XXXXXX")"
g() { echo "## $1"; echo "## $1" >&2; }
scan() {
export LC_ALL=C   # the roots given hold server and client code; in a monorepo name the apps. Schema, migration and CI greps always search .
CODE=(-g '*.{ts,mts,cts,tsx,js,mjs,cjs,jsx,py,java,kt,go,cs,rb,php}')
XT=(-g '!**/node_modules/**' -g '!**/{dist,build,out,coverage,.next,.nuxt,.output,generated,__generated__,vendor,target,bin,obj}/**'
    -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata}/**'
    -g '!**/*.{spec,test,e2e-spec,fuzz,stories}.*' -g '!**/{test_*,*_test}.{py,go}' -g '!**/*{Test,Tests,IT}.{java,kt,cs}'
    -g '!**/*.d.ts' -g '!**/*.min.*' -g '!**/{docs,ai,.claude,.refract-fixture}/**')
X=("${XT[@]}" -g '!**/{migrations,migration,seeders,seeds}/**' -g '!**/{locales,locale,i18n,translations}/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#)')
T="$O"
CONS='@Processor\(|\bextends\s+\w*WorkerHost\b|\bnew\s+Worker\(|\beachMessage\b|\beachBatch\b|\.subscribe\(|\.consume\(|@(?:EventPattern|MessagePattern|OnEvent|EventsHandler|SqsMessageHandler|RabbitSubscribe)\(|@(?:KafkaListener|RabbitListener|SqsListener|JmsListener|StreamListener)\b|\bIConsumer<|@(?:shared_task|app\.task)\b|\bhandleMessage\b|\bon_message\b|\bConsumer\(|\bmessage_handler\b'
# F1 schema, contract and event-store libraries with their declared versions (gate 3: SZ1-SZ7, EV1-EV3 are read at these); F1L the locked versions (pnpm, npm, yarn); the lockfile wins over the range
g 'F1 schema, contract and event-store libraries'
rg -n --no-heading --pcre2 '"(?:@bufbuild/[\w-]+|protobufjs|google-protobuf|@grpc/proto-loader|avsc|@kafkajs/confluent-schema-registry|@confluentinc/schemaregistry|@asyncapi/[\w-]+|json-schema-diff|ajv|zod|valibot|class-validator|@sinclair/typebox|@pact-foundation/[\w-]+|@kurrent/kurrentdb-client|@eventstore/db-client|@event-driven-io/emmett[\w-]*|@nestjs/cqrs|@nestjs/microservices)"\s*:\s*"[^"]+"' -g '**/package.json' -g '!**/node_modules/**' .
g 'F1L locked versions'
rg -n --no-heading -U --pcre2 '^[ \t]*["\x27]?/?(?:@bufbuild/[\w-]+|protobufjs|google-protobuf|@grpc/proto-loader|avsc|@kafkajs/confluent-schema-registry|@confluentinc/schemaregistry|@asyncapi/[\w-]+|json-schema-diff|ajv|zod|valibot|class-validator|@sinclair/typebox|@pact-foundation/[\w-]+|@kurrent/kurrentdb-client|@eventstore/db-client|@event-driven-io/emmett[\w-]*|@nestjs/cqrs|@nestjs/microservices)@\d[\w.-]*|"node_modules/(?:@bufbuild/[\w-]+|protobufjs|google-protobuf|@grpc/proto-loader|avsc|@kafkajs/confluent-schema-registry|@confluentinc/schemaregistry|@asyncapi/[\w-]+|json-schema-diff|ajv|zod|valibot|class-validator|@sinclair/typebox|@pact-foundation/[\w-]+|@kurrent/kurrentdb-client|@eventstore/db-client|@event-driven-io/emmett[\w-]*|@nestjs/cqrs|@nestjs/microservices)":\s*\{\s*\n\s*"version":\s*"[^"]+"|^"?(?:@bufbuild/[\w-]+|protobufjs|google-protobuf|@grpc/proto-loader|avsc|@kafkajs/confluent-schema-registry|@confluentinc/schemaregistry|@asyncapi/[\w-]+|json-schema-diff|ajv|zod|valibot|class-validator|@sinclair/typebox|@pact-foundation/[\w-]+|@kurrent/kurrentdb-client|@eventstore/db-client|@event-driven-io/emmett[\w-]*|@nestjs/cqrs|@nestjs/microservices)@[^\n]*:\s*\n\s+version:?\s+"?[\d.]+' -g '**/{pnpm-lock.yaml,package-lock.json,yarn.lock}' -g '!**/node_modules/**' .
g 'F1c libraries of other stacks (then run event-contract-stacks.sh)'
rg -n --no-heading -i --pcre2 '\b(?:Marten|KurrentDB\.Client|EventStore\.Client[\w.]*|Confluent\.SchemaRegistry[\w.]*|PactNet|axon[\w-]*|kafka-avro-serializer|kafka-protobuf-serializer|kafka-json-schema-serializer|kafka-schema-registry-maven-plugin|spring-cloud-contract[\w-]*|au\.com\.dius\.pact[\w.:-]*|jackson-databind|eventsourcing|kurrentdbclient|esdbclient|pydantic|pact-python|fastavro|confluent-kafka)\b' -g '**/{requirements*.txt,pyproject.toml,Pipfile,pom.xml,build.gradle,build.gradle.kts,*.csproj,Directory.Packages.props,go.mod,Gemfile,composer.json}' -g '!**/node_modules/**' .
# F2 the contract inventory. S1 proto/Avro files; S2 AsyncAPI documents; S3 JSON Schemas (json-schema.org $schema only; tool configs point at schemastore);
#    S4 OpenAPI documents with webhooks; S5 buf breaking config and registry compatibility settings; S6 the CONTRACT GATE in CI (a compatibility tool or Pact verify/can-i-deploy)
g 'F2 the contracts: schemas, registry mode, the gate in CI'
rg --files -g '*.{proto,avsc,avdl}' "${XT[@]}" . | sort > "$T/s1"; echo "S1 proto/avro $(wc -l < "$T/s1" | tr -d ' ')"; head -20 "$T/s1"
rg -l --pcre2 '^\s*["\x27]?asyncapi["\x27]?\s*:\s*["\x27]?[23]\.' -g '*.{yml,yaml,json}' "${XT[@]}" . | sort > "$T/s2"; echo "S2 asyncapi $(wc -l < "$T/s2" | tr -d ' ')"; head -20 "$T/s2"
rg -l --pcre2 '"\$schema"\s*:\s*"https?://json-schema\.org/' -g '*.json' "${XT[@]}" . | sort > "$T/s3"; echo "S3 json-schema $(wc -l < "$T/s3" | tr -d ' ')"; head -20 "$T/s3"
rg -l --pcre2 '^webhooks:|"webhooks"\s*:\s*\{' -g '*.{yml,yaml,json}' "${XT[@]}" . | sort > "$T/s4"; echo "S4 openapi-webhooks $(wc -l < "$T/s4" | tr -d ' ')"; head -20 "$T/s4"
rg -n --no-heading -i --pcre2 '^\s*breaking:|\b(?:schema\.)?compatibility(?:[._]?level)?\b["\x27]?\s*[:=]\s*["\x27]?(?:BACKWARD|FORWARD|FULL|NONE)(?:_TRANSITIVE)?\b|\bauto[._]?register[._]?schemas\b|\buse[._]?latest[._]?version\b' --hidden -g '**/buf.yaml' -g '*.{yml,yaml,json,properties,conf,env,ts,js,java,kt,cs,py}' -g '!.git/**' -g '!**/node_modules/**' -g '!**/package-lock.json' "${XT[@]}" . | "${NC[@]}"
rg -n --no-heading --pcre2 '\bbuf\s+breaking\b|\basyncapi\s+diff\b|\bjson-schema-diff\b|\boasdiff\s+breaking\b|\bcan-i-deploy\b|\btest-compatibility\b|\bMessageProviderPact\b|\bpact(?:-provider)?[\w-]*\s+verify\b' --hidden -g '**/.github/**' -g '**/.gitlab-ci.yml' -g '**/{Makefile,Jenkinsfile,azure-pipelines.yml,bitbucket-pipelines.yml,package.json}' -g '**/.circleci/**' -g '!**/node_modules/**' .
# 2a a message body parsed straight into an object (a parse wrapped in a schema call is excluded by the lookbehind); 2b the 2a files with no schema or validator call at all; 2c 2a lines in a consumer file
g '2a a message parsed straight into an object, and the files with no schema call'
rg -n --no-heading --pcre2 '(?<![\w.]\()\bJSON\.parse\(\s*(?:\w+(?:\?|!)?\.)*(?:value|content|body|data|Body|payload|message|msg)\b|(?<![\w.]\()\bjson\.loads\(\s*(?:\w+\.)?(?:value|body|data|payload|message|msg|raw)\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" > "$T/p2"
echo "2a $(wc -l < "$T/p2" | tr -d ' ') parses"; cut -d: -f1 "$T/p2" | sort -u | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 '(?<!\bJSON)\.(?:parse|safeParse|parseAsync|safeParseAsync|validate\w*|decode|assert\w*|check)\(|\bplainToInstance\(|\bvalidate(?:OrReject|Sync)?\(|\bmodel_validate(?:_json)?\(|\bparse_obj\(|\bTypeAdapter\(|\bajv\b|\bValue\.Check\(|\bis\w+Event\(' > "$T/p2b"; echo "2b files with no validator: $(wc -l < "$T/p2b" | tr -d ' ')"; cat "$T/p2b"
cut -d: -f1 "$T/p2" | sort -u | tr '\n' '\0' | xargs -0 -r rg -l --pcre2 "$CONS" > "$T/p2c"; echo "2c in a consumer file: $(rg -c -F -f "$T/p2c" "$T/p2" 2>/dev/null || echo 0)"; rg -F -f "$T/p2c" "$T/p2" 2>/dev/null
# 3a a switch or guard that throws on an unknown type; 3b strict readers in code, and additionalProperties:false in schema documents and consumer files only (inbound or outbound is the read, precedent 28);
#    3c tolerance markers that clear 3b; 3d Avro enums with no default (a new symbol breaks old readers, SZ2)
g '3a a throw on an unknown type'
rg -n --no-heading --pcre2 'default:\s*(?:return\s+)?assertNever\(|default:\s*throw\s+new\s+\w*Error\(\s*[\x60"\x27](?:Unknown|Unhandled|Unexpected|Unsupported)\s+(?:event|message|type)|const\s+_\w*\s*:\s*never\s*=|\bcase\s+_\s*:\s*raise\b|\bassert_never\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '3b strict readers in code'
rg -n --no-heading --pcre2 '\.strict\(\)|\bextra\s*=\s*["\x27]forbid["\x27]|\bExtra\.forbid\b|UnmappedMemberHandling\.Disallow\b|=\s*new\s+ObjectMapper\(\)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '3b closed schemas in documents and consumers'
{ cat "$T/s2" "$T/s3"; rg -l --pcre2 "$CONS" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}"; } | sort -u | tr '\n' '\0' | xargs -0 -r rg -H -n --no-heading --pcre2 '["\x27]?additionalProperties["\x27]?\s*:\s*false'
g '3c tolerance settings (control)'
rg -n --no-heading --pcre2 'FAIL_ON_UNKNOWN_PROPERTIES\s*,\s*false|\bignoreUnknown\s*=\s*true|\.passthrough\(\)|\.catchall\(|\bextra\s*=\s*["\x27](?:ignore|allow)["\x27]|READ_UNKNOWN_ENUM_VALUES_(?:USING_DEFAULT_VALUE|AS_NULL)|@JsonEnumDefaultValue' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '3d Avro enums with no default'
rg -n --no-heading -U -o -r '$1' --pcre2 '"type"\s*:\s*"enum"\s*,\s*"name"\s*:\s*"(\w+)"(?:(?!"default")[^}])*\}' -g '*.avsc' "${XT[@]}" .
# 5a one topic or queue name spelled as a literal in 2+ files, and near-twins (orders.placed / order.placed); 5b names produced but never consumed here, and the reverse;
#    5c one *Event/*Message/*Payload type declared in 2+ services; 5d version fields and upcasters (their absence in a store whose events changed shape is the read)
rg -o --no-heading --no-line-number --pcre2 '\b(?:topic|topics|queue|queueName|routingKey|routing_key|exchange)\s*[:=]\s*\[?\s*["\x27]\K[\w.:/-]{3,}(?=["\x27])|@(?:EventPattern|MessagePattern|OnEvent|Processor|KafkaListener|RabbitListener|SqsListener)\(\s*(?:topics\s*=\s*)?["\x27]\K[\w.:/-]{3,}(?=["\x27])|\.(?:emit|publish|subscribe|send|add)\(\s*["\x27]\K[\w-]+(?:[.:/][\w-]+)+(?=["\x27])' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" > "$T/n5"
g '5a one name spelled in several files, and near twins'
awk '{i=index($0,":"); print substr($0,i+1)"\t"substr($0,1,i-1)}' "$T/n5" | sort -u | awk -F'\t' '{n[$1]++; f[$1]=f[$1]" "$2} END {for (k in n) if (n[k]>1) print "5a " n[k] " files  " k " :" f[k]}' | sort -k2,2nr | head -40
awk '{print substr($0,index($0,":")+1)}' "$T/n5" | sort -u | awk '{k=tolower($0); gsub(/[._:\/-]/,"",k); sub(/s$/,"",k); g=k; gsub(/s/,"",g); if (seen[g] && seen[g]!=$0) print "5a near-twin  " seen[g] "  " $0; else seen[g]=$0}'
rg -o --no-filename --no-line-number --pcre2 '\b(?:subscribe|consume)\(\s*\{?\s*(?:topics?|queue|subject)\s*:\s*\[?\s*["\x27]\K[\w.:/-]+|@(?:EventPattern|MessagePattern|OnEvent|KafkaListener|RabbitListener|SqsListener)\(\s*(?:topics\s*=\s*)?["\x27]\K[\w.:/-]+|\bnew\s+Worker\(\s*["\x27]\K[\w.:/-]+|@Processor\(\s*["\x27]\K[\w.:/-]+' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | sort -u > "$T/sub"
rg -o --no-filename --no-line-number --pcre2 '\b(?:send|sendMessage|publish|produce|emit)\(\s*(?:\{\s*(?:topic|queue|subject|exchange|channel)\s*:\s*)?["\x27]\K[\w-]+(?:[.:/][\w-]+)+|\bnew\s+Queue\(\s*["\x27]\K[\w.:/-]+|\bregisterQueue\(\s*\{\s*name\s*:\s*["\x27]\K[\w.:/-]+' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | sort -u > "$T/pub"
g '5b produced and never consumed here, and the reverse'
echo "5b produced, never consumed here: $(comm -23 "$T/pub" "$T/sub" | tr '\n' ' ')"; echo "5b consumed, never produced here: $(comm -13 "$T/pub" "$T/sub" | tr '\n' ' ')"
g '5c one event type declared in several services'
rg -o -n --no-heading --pcre2 '(?:\binterface|\btype|\bclass|\brecord|^\s*message)\s+\K\w+(?:Event|Message|Payload)\b(?=\s*(?:[{=(<:]|extends|implements|$))' "${CODE[@]}" -g '*.proto' "${X[@]}" "${ROOTS[@]}" | awk -F: '{split($1,d,"/"); print $NF"\t"d[2]"/"d[3]"\t"$1}' | sort -u | awk -F'\t' '{if (!((($1) SUBSEP $2) in seen)) {seen[$1,$2]=1; n[$1]++}; f[$1]=f[$1]" "$3} END {for (k in n) if (n[k]>1) print "5c " n[k] " services  " k " :" f[k]}' | sort -k2,2nr | head -30
g '5d version fields per file'
rg -c --pcre2 '\b(?:schemaVersion|schema_version|eventVersion|event_version|payloadVersion|dataschema|specversion)\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | head -20; cat "$T/s1" "$T/s2" "$T/s3" | tr '\n' '\0' | xargs -0 -r rg -c --pcre2 '\b(?:schemaVersion|schema_version|eventVersion|event_version|version)\b'
g '5d upcasters'
rg -n --no-heading --pcre2 '\b(?:\w*Upcaster|SingleEventUpcaster|EventUpcaster|upcast\w*|Upcast<|registerUpcaster|eventUpcasters)\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | head -20
# ES evidence (§6-§9 read it): an event-store client call or an aggregate base (es0); an event table carrying a stream id and a version (es7)
rg -l0 --pcre2 '\.appendToStream\(|\bAppendToStreamAsync\(|\bappend_to_stream\(|\.Events\.(?:Append|StartStream|FetchForWriting|AggregateStreamAsync)\b|\bextends\s+\w*Aggregate\w*\b|\bAggregateRoot\b|@Aggregate\b|@EventSourcingHandler\b|\bloadFromHistory\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" > "$T/es0"
rg -l0 -i --pcre2 'create\s+table\s+(?:if\s+not\s+exists\s+)?["\x60\w.]*event' -g '*.sql' "${XT[@]}" . | xargs -0 -r rg -l0 -i --pcre2 '\b(?:stream|aggregate)_?id\b' | xargs -0 -r rg -l0 -i --pcre2 '\b(?:version|seq\w*|revision)\b' > "$T/es7"
g 'F3 event store evidence: zero means sections 6 to 9 do not apply'
echo "ES evidence: $(tr -cd '\0' < "$T/es0" | wc -c | tr -d ' ') store/aggregate files, $(tr -cd '\0' < "$T/es7" | wc -c | tr -d ' ') event tables"
# 6a a Node append with no expected version (EV1: the default is ANY); Marten, KurrentDB .NET/Python → stacks.md
g '6a an append with no expected version'
rg -n --no-heading --pcre2 '\.appendToStream\(\s*[^,]+,\s*[^,{}]+(?:\([^()]*\))?\s*\)\s*;|\.appendToStream\([^\n]*\b(?:streamState|expectedRevision)\s*:\s*ANY\b|\bappendToStream\([^\n]*\bexpectedStreamVersion\s*:\s*undefined\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# 7a es7 tables lacking UNIQUE/PK(stream, version); 7b a later unique index that clears 7a; 7c Prisma models and ORM entities with a stream id and no composite unique
g '7a event tables with no unique stream and version'
xargs -0 -r rg --files-without-match -i --pcre2 '(?:unique|primary\s+key)\s*\(\s*["\x60\w]*(?:stream|aggregate)\w*["\x60]?\s*,\s*["\x60\w]*(?:version|seq|sequence|revision|position)' < "$T/es7"
g '7b a later unique index (control)'
rg -n --no-heading -i --pcre2 'create\s+unique\s+index[^\n]*\bon\s+["\x60\w.]*event\w*["\x60]?\s*\([^)]*(?:stream|aggregate)\w*[^)]*(?:version|seq|revision|position)' -g '*.{sql,ts,js,py}' "${XT[@]}" .
g '7c models with a stream id and no composite unique'
rg -n --no-heading -U --pcre2 '^\s*model\s+\w*Event\w*\s*\{(?=[^}]*\b(?:streamId|stream_id|aggregateId|aggregate_id)\b)(?:(?!@@(?:unique|id)\(\s*\[\s*\w*(?:stream|aggregate)\w*\s*,)[^}])*\}' -g '*.prisma' "${XT[@]}" . | rg --pcre2 '^\S+:\d+:\s*model\b'
rg -l0 --pcre2 '\bclass\s+\w*Event\w*\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -l0 --pcre2 '@Entity\b|@Table\b|\bmodels\.Model\b|\bpgTable\(|\b__tablename__\b' | xargs -0 -r rg -l0 --pcre2 '\b(?:streamId|stream_id|aggregateId|aggregate_id)\b' | xargs -0 -r rg --files-without-match --pcre2 '@Unique\(|@Index\([^)]*unique|unique_together|UniqueConstraint\(|@@unique|\bunique\(\s*\[|\.unique\(\)'
# 8a projection files (an event-handler registration, a projection class, a projector or read-model file name) that increment, save a checkpoint, or insert with no conflict guard
g '8a projections that add, save a checkpoint or insert with no guard'
rg -l0 --pcre2 '@(?:EventsHandler|EventHandler|OnEvent|Projection)\b|\bclass\s+\w*(?:Projection|Projector|ReadModel)\w*|\b(?:project|when|on)\w*\s*\(\s*\w+\s*:\s*\w+Event\b' "${CODE[@]}" "${X[@]}" -g '!**/*.{tsx,jsx,vue,svelte}' "${ROOTS[@]}" > "$T/proj0"; rg --files -0 -g '**/*{projector,read-model,readmodel,read_model}*.{ts,mts,js,mjs,py,java,kt,go,cs,rb,php}' "${X[@]}" "${ROOTS[@]}" >> "$T/proj0"
tr '\0' '\n' < "$T/proj0" | sort -u | tr '\n' '\0' | xargs -0 -r rg -H -n --no-heading --pcre2 '(?i:\bset\s+\w+\s*=\s*\w+\s*[+-]\s*(?:\d|\$|:|\?))|\$inc\b|\.increment\(|\bcheckpoints?\w*\.(?:save|set|update|store|upsert|commit)\(|\bsave\w*Checkpoint\(|(?i:insert\s+into\s+\w+(?![^\n]*on\s+conflict))' | "${NC[@]}"
# 9a apply/when/evolve bodies in aggregate files that do I/O, the body ending at the method's own closing line (read: rebuild must be pure); 9b snapshot code (saveSnapshot, OrderSnapshots, order_snapshots) in a file that names an aggregate or a stream id, with no version; 9c an async projection daemon (replicas → performance §20); 9d events ordered by a timestamp (→ coordination-scan §9)
g '9a I/O inside apply, when or evolve'
rg -l0 --pcre2 '\bextends\s+\w*Aggregate\w*\b|\bAggregateRoot\b|@Aggregate\b|@EventSourcingHandler\b|\bloadFromHistory\(|\bevolve\s*[(=:]|\bclass\s+\w+Aggregate\b|\bdef\s+(?:apply|when|mutate)\s*\(\s*self\s*,\s*\w*event' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading -U -o -r '$2' --pcre2 '^([ \t]*)(?:(?:public|private|protected|override)\s+)*(?:async\s+)?(?:def\s+)?((?:apply|when|evolve|mutate|on[A-Z])\w*)\s*\([^)]*\)\s*(?::\s*[\w<>\[\]]+\s*)?[{:](?:(?!\1(?:\}|def\s|async\s+def\s))[^\n]*\n){0,12}?(?!\1(?:\}|def\s|async\s+def\s))[^\n]*(?:\bawait\s|\bfetch\(|\.send\w*\(|\.publish\(|\.emit\(|\bqueue\w*\.add\(|\bhttp\w*\.|\bmailer\b|\bemail\w*\.|\bsms\w*\.)' | "${NC[@]}"
g '9b snapshots with no version'
[ -s "$T/es0" ] && rg -l0 -i --pcre2 'snapshot\w*\s*(?:=|\(|:)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -l0 -i --pcre2 '\baggregate\w*|\bstream_?id\b|\bloadFromHistory\b|\bAggregateStream\w*' | xargs -0 -r rg --files-without-match -i --pcre2 '\bsnapshot_?(?:schema_?)?version\b|\bschemaVersion\b|\bstreamVersion\b|\bsnapshot\w*\.version\b|\bversion\s*[:=]'
g '9c an async projection daemon'
[ -s "$T/es0" ] && rg -n --no-heading --pcre2 '\bDaemonMode\.(?:Solo|HotCold)\b|\bAddAsyncDaemon\(|\bstartProjectionDaemon\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '9d events ordered by a timestamp'
rg -c -i --pcre2 'from\s+["\x60\w.]*events?\b[^\n]*order\s+by\s+(?:\w+\.)?(?:created_at|occurred_at|timestamp|ts|recorded_at)\b(?![^\n]*,\s*(?:id|version|position|seq))' "${CODE[@]}" -g '*.sql' "${X[@]}" "${ROOTS[@]}"
# 10 only where an async read model exists: 10a a command dispatched, then a redirect, in one file; 10b a client mutation, then navigation; 10c position or version waits that clear it
g '10 a command, then a screen that reads a projection'
rg -l0 --pcre2 '\bclass\s+\w*(?:Projector|ReadModel|EventProjection|StreamProjection)\w*' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" > "$T/projR"; rg --files -0 -g '**/*{projector,read-model,readmodel,read_model}*.{ts,mts,js,mjs,py,java,kt,go,cs,rb,php}' "${X[@]}" "${ROOTS[@]}" >> "$T/projR"
if [ -s "$T/projR" ] || [ -s "$T/es0" ]; then
  rg -l0 --pcre2 '\bcommandBus\.execute\(|\bCommandBus\b|\bmediator\.Send\(|\b_mediator\.Send\(|\bsender\.Send\(|\bdispatch\(\s*new\s+\w+Command\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading --pcre2 '\bres\.redirect\(|\breply\.redirect\(|@Redirect\(|\bRedirect(?:ToAction|ToRoute)?\(|\bredirect\(|\bHttpStatus\.SEE_OTHER\b|\b303\b' | "${NC[@]}"
  rg -n --no-heading -U --pcre2 '\b(?:await\s+[\w.]*(?:mutateAsync|post|create\w*|submit\w*)\(|method:\s*["\x27]POST["\x27])[^\n]*\n(?:[^\n]*\n){0,6}?[^\n]*\b(?:navigate|router\.(?:push|replace)|redirect|goto)\(' -g '*.{ts,tsx,js,jsx,vue,svelte}' "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '\b(?:navigate|router\.(?:push|replace)|redirect|goto)\('
  rg -n --no-heading --pcre2 '\b(?:waitFor(?:Position|Version|Projection|Checkpoint)\w*|minPosition|expectedVersion|atLeastVersion|consistencyToken|readYourWrites|WaitForNonStaleProjectionData\w*|waitForNonStale\w*)\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | head -10
else echo "10 N/A (no projection or read-model class and no event store)"; fi
printf '{"analyticsEnabled":"false","infoMessageShown":"true","userID":"none"}' > "$T/aa.json"   # the AsyncAPI CLI reports usage to a remote endpoint unless told not to
CB="${CONTRACT_BASE:-}"; BB="${BASE_BRANCH:-origin/main}"; B="$T/base"; mkdir -p "$B"; MB=""
cat "$T/s1" "$T/s2" "$T/s3" "$T/s4" | sed 's|^\./||' | sort -u > "$T/heads"
g '1 and 4 against a base: the schema tools, then changed lines with a unit, scale or rounding'
if [ -n "$CB" ]; then if [ -d "$CB" ]; then B="${CB%/}"; echo "BASE contract-base $B"; else B=""; echo "BASE NOT-RUN (contract-base $CB is not a directory)"; fi
elif MB=$(git merge-base HEAD "$BB" 2>/dev/null); then echo "BASE $BB @ $MB"
  { cat "$T/heads"; cut -d: -f1 "$T/n5" | sed 's|^\./||'; git diff --relative --name-only --diff-filter=D "$MB" -- '*.proto' '*.avsc' '*.avdl' '*.json' '*.yaml' '*.yml'; git ls-tree -r --name-only "$MB" -- . | rg --pcre2 '\.(?:proto|avsc|avdl)$'; } | sort -u > "$T/bl"
  while read -r p; do git cat-file -e "$MB:./$p" 2>/dev/null || continue; mkdir -p "$B/$(dirname "$p")"; git show "$MB:./$p" > "$B/$p"; done < "$T/bl"
else B=""; echo "BASE NOT-RUN (no merge-base with $BB: a shallow clone or no such branch; set CONTRACT_BASE=<dir>)"; fi
v() { if [ "$3" = 0 ]; then echo "1t $1 $2 PASS"; elif [ "$3" = "$4" ] && rg -q --pcre2 "$5" "$T/o"; then echo "1t $1 $2 BREAKING"; rg -v --pcre2 '^(?:WARNING|FATAL)\b|^\s*$' "$T/o" | head -6; else echo "1t $1 $2 NOT-RUN (exit $3: $(rg -m1 -v --pcre2 '^(?:WARNING|FATAL)\b|^\s*$' "$T/o"))"; fi; }
if [ -n "$B" ]; then
  { rg --files -g '*.{proto,avsc,avdl}' "$B"; rg -l --pcre2 '^\s*["\x27]?asyncapi["\x27]?\s*:|"\$schema"\s*:\s*"https?://json-schema\.org/|^webhooks:' -g '*.{json,yml,yaml}' "$B"; } | sed "s|^$B/||" | sort -u | while read -r p; do [ -e "$p" ] || echo "1d deleted since base: $p (a removed schema breaks every consumer still subscribed)"; done
  BUF=$(command -v buf || ls ./node_modules/.bin/buf 2>/dev/null); JSD=$(command -v json-schema-diff || ls ./node_modules/.bin/json-schema-diff 2>/dev/null)
  AAPI=$(command -v asyncapi || ls ./node_modules/.bin/asyncapi 2>/dev/null); OAS=$(command -v oasdiff); AVSC=$(node -e 'require.resolve("avsc")' 2>/dev/null && echo yes)
  # 1a protobuf (SZ1): one run per module root (a buf.yaml directory, else the protos' common directory); exit 0 clean · 100 breaking · anything else NOT-RUN
  MODS=$(rg --files -g '**/buf.yaml' "${XT[@]}" . | sed 's|/buf.yaml$||'); [ -z "$MODS" ] && MODS=$(rg --pcre2 '\.proto$' "$T/s1" | sed 's|/[^/]*$||' | awk 'NR==1{p=$0} {while (index($0"/", p"/")!=1) sub(/\/[^\/]*$/,"",p)} END{print p}')
  for m in $MODS; do [ -d "$B/$m" ] || { echo "1t buf $m NOT-RUN (no base copy)"; continue; }
    if [ -z "$BUF" ]; then echo "1t buf $m blocked (lane not installed: buf@1.73.0; npm i -D @bufbuild/buf)"; continue; fi
    "$BUF" breaking "$m" --against "$B/$m" > "$T/o" 2>&1; e=$?
    rg -o -r '$1' --pcre2 'Previously present file "([^"]+)" was deleted' "$T/o" | while read -r f; do [ -e "$m/$f" ] && echo "1t buf $m NOT-RUN (roots misaligned: $f exists in head; a missing subdir= or a different module root)"; done
    v buf "$m" "$e" 100 '^\S+:\d+:\d+:'; done
  # 1b JSON Schema (SZ5): backward = old events read with the new schema; forward = new events read by old readers. enum, const, pattern, format, if/then/else are NOT compared by json-schema-diff 1.0.0
  for f in $(cat "$T/s3"); do f=${f#./}; [ -f "$B/$f" ] || continue; if [ -z "$JSD" ]; then echo "1t json-schema-diff $f blocked (lane not installed: json-schema-diff@1.0.0)"; continue; fi
    rg -q --pcre2 '"\$schema"\s*:\s*"https?://json-schema\.org/draft/20(?:19-09|20-12)/' "$f" "$B/$f" && { echo "1t json-schema-diff $f NOT-RUN (a 2019-09/2020-12 \$schema: json-schema-diff 1.0.0 cannot load its meta-schema, SZ9; read the diff of required, properties and additionalProperties)"; continue; }
    "$JSD" "$B/$f" "$f" > "$T/o" 2>&1; v json-schema-diff "$f(backward)" $? 1 '^Breaking changes found'
    "$JSD" "$f" "$B/$f" > "$T/o" 2>&1; v json-schema-diff "$f(forward)" $? 1 '^Breaking changes found'
    rg -q --pcre2 '"(?:enum|const|pattern|format|if|patternProperties|dependencies)"\s*:' "$f" "$B/$f" && echo "1t json-schema-diff $f PARTIAL (enum/const/pattern/format/if not compared; read their diff)"; done
  # 1c AsyncAPI (SZ4): -t breaking classifies channels and operations; payload schema changes are 'unclassified' and never fail it; count them and compare the payloads (1b) or read
  for f in $(cat "$T/s2"); do f=${f#./}; [ -f "$B/$f" ] || continue; if [ -z "$AAPI" ]; then echo "1t asyncapi $f blocked (lane not installed: @asyncapi/cli@6.2.1)"; continue; fi
    CI=true ASYNCAPI_METRICS_CONFIG_PATH="$T/aa.json" "$AAPI" diff "$B/$f" "$f" -t breaking -f json > "$T/o" 2>&1; e=$?; n=$(rg -c --pcre2 '"path":' "$T/o")
    if [ "$e" = 1 ] && [ -n "$n" ] && [ "$n" = "$(rg -c --pcre2 '"path":\s*"/info/version"' "$T/o")" ]; then echo "1t asyncapi $f VERSION-BUMP (the only 'breaking' change is /info/version, SZ10; no channel or operation broke; the payload verdict is the unclassified count)"; else v asyncapi "$f" "$e" 1 'DiffBreakingChangeError'; fi
    CI=true ASYNCAPI_METRICS_CONFIG_PATH="$T/aa.json" "$AAPI" diff "$B/$f" "$f" -t unclassified -f json > "$T/o" 2>&1; echo "1t asyncapi $f payload changes unclassified: $(rg -c --pcre2 '"path":\s*"[^"]*/payload' "$T/o" || echo 0)"; done
  # 1d OpenAPI webhooks (SZ7): oasdiff reads a webhook body as a request, so a property the receivers read can be removed at WARN; fail on WARN and read the direction
  for f in $(cat "$T/s4"); do f=${f#./}; [ -f "$B/$f" ] || continue; if [ -z "$OAS" ]; then echo "1t oasdiff $f blocked (lane not installed: oasdiff@1.33.0; brew or the GitHub release, never npm)"; continue; fi
    "$OAS" breaking "$B/$f" "$f" --fail-on WARN > "$T/o" 2>&1; v oasdiff "$f" $? 1 '^\d+ changes: '; done
  # 1e Avro (SZ2): the avsc resolver both ways; exit 0 compatible · 3 incompatible · 2 a schema that did not parse
  for f in $(rg --pcre2 '\.avsc$' "$T/s1"); do f=${f#./}; [ -f "$B/$f" ] || continue; if [ -z "$AVSC" ]; then echo "1t avsc $f blocked (lane not installed: avsc@5.7.9)"; continue; fi
    for d in "$B/$f $f backward" "$f $B/$f forward"; do set -- $d
      node -e 'const a=require("avsc"),fs=require("fs");let w,r;try{w=a.Type.forSchema(JSON.parse(fs.readFileSync(process.argv[1],"utf8")));r=a.Type.forSchema(JSON.parse(fs.readFileSync(process.argv[2],"utf8")))}catch(e){console.log("PARSE "+e.message);process.exit(2)}try{r.createResolver(w);process.exit(0)}catch(e){console.log("INCOMPATIBLE "+e.message);process.exit(3)}' "$1" "$2" > "$T/o" 2>&1; v avsc "$f($3)" $? 3 '^INCOMPATIBLE'; done; done
  # 4 semantic drift (read-only): changed lines in event schemas and in files that name a topic (5a's files) carrying a unit factor, a rounding call or a unit-suffixed field
  { cut -d: -f1 "$T/n5" | sed 's|^\./||'; cat "$T/heads"; } | sort -u | while read -r p; do [ -f "$B/$p" ] && [ -f "$p" ] && diff -U0 "$B/$p" "$p" | sed "s|^|$p:|"; done > "$T/d4"
  rg --no-heading --no-line-number --pcre2 '^[^:]+:[+-](?![+-]{2})[^\n]*(?:[*/]\s*(?:100|1000|1e3|1e6|60|3600|86400)\b|\bMath\.(?:round|floor|ceil)\(|\btoFixed\(|\b\w+(?:Ms|Millis|Sec|Secs|Seconds|Cents|Minor|Major|Units)\b\s*["\x27]?\s*[:=?(]|"(?:description|format|x-unit|unit)"\s*:|\b(?:nullable|optional)\b)' "$T/d4" | head -40
fi
}
scan > "$O/hits" 2> "$O/err"
awk -v cap="${CAP:-40}" -v full="$O/hits" '
  function done() { if (h != "" && !n) none = none "\n  " h; if (n > cap) print "   ... " n - cap " more in " full }
  /^## / { done(); h = substr($0, 4); n = 0; next }
  h != "" { if (++n == 1) print "## " h; if (n <= cap) print }
  END { done(); print "searched, no hit:" (none == "" ? " none" : none) }' "$O/hits"
awk '/^## / { h = substr($0, 4); next } NF { if (!(h in s)) print "NOT-RUN: " h ": " $0; s[h] = 1; bad = 1 } END { exit bad }' "$O/err"
