#!/usr/bin/env bash
# messaging-stacks.sh: queue consumers and producers in JVM, Python, Go, .NET, Ruby, PHP and Pub/Sub code
# Usage: bash messaging-stacks.sh [root ...]   from the repository root; default root "."
# Prints hits under one heading per class, then the classes with no hit. A hit is a candidate, not a finding.
# CAP=<n> lines printed per heading (default 40). Exit: 0 ran, 1 a search failed (named), 3 nothing ran.
if [ $# -gt 0 ]; then ROOTS=("$@"); else ROOTS=(.); fi
for r in "${ROOTS[@]}"; do [ -e "$r" ] || { echo "NOT-RUN: no such root: $r"; exit 3; }; done
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN: ripgrep (rg) is absent. Nothing was searched; search by hand.'; exit 3; }
rg --pcre2-version >/dev/null 2>&1 || { echo 'NOT-RUN: this ripgrep has no PCRE2. Nothing was searched; search by hand.'; exit 3; }
O="$(mktemp -d "${TMPDIR:-/tmp}/messaging-stacks.XXXXXX")"
g() { echo "## $1"; echo "## $1" >&2; }
scan() {
X=(-g '!**/node_modules/**' -g '!**/{dist,build,out,target,bin,obj,vendor,.venv,venv,__pycache__,coverage,generated}/**'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata}/**'
   -g '!**/*{Test,Tests,IT,Spec}.{java,kt,cs}' -g '!**/*_test.go' -g '!**/test_*.py' -g '!**/*_test.py' -g '!**/conftest.py' -g '!**/*_spec.rb'
   -g '!**/{migrations,migration,db/migrate,alembic/versions,seeders,seeds}/**' -g '!**/{docs,ai,.claude}/**')
PY=(-g '*.py'); JV=(-g '*.{java,kt}'); GO=(-g '*.go'); CS=(-g '*.cs'); RB=(-g '*.rb'); PHP=(-g '*.php')
CFG=(--hidden -g '*.{yml,yaml,properties,json,conf,tf,env}' -g '!.git/**' -g '!**/node_modules/**' -g '!**/{test,tests,fixtures,testdata}/**' -g '!**/{package-lock,composer}.json')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#)')
# J1 §1 SK-01 ack before the effect (MANUAL_IMMEDIATE); SK-04 a poll loop handing records to an executor (auto-commit then commits them); tested
g 'J1 §1 JVM: ack before the effect, or a poll loop that hands records to a pool'
rg -n --no-heading -U --pcre2 '@KafkaListener[^\n]*\n(?:\s*@[^\n]*\n)*\s*public\s+[^\n{]*\bAcknowledgment\s+(\w+)[^\n{]*\{\s*\n\s*\1\.acknowledge\(\)' "${JV[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '@KafkaListener'
rg -n --no-heading -U --pcre2 'for\s*\(\s*(?:final\s+)?(?:ConsumerRecord<[^>]*>|var)\s+\w+\s*:\s*[\w.()]+\s*\)\s*\{\s*\n(?:[^\n]*\n){0,5}?[^\n]*(?:\bexecutor\w*\.(?:submit|execute)\(|CompletableFuture\.(?:runAsync|supplyAsync)\()' "${JV[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '\bfor\b'
# J2 §1 RMQ-01 auto-ack (Java client, Spring AMQP); §3 RMQ-03 requeue on reject; tested
g 'J2 §1 §3 JVM RabbitMQ: automatic ack, requeue on reject'
rg -n --no-heading --pcre2 '\bbasicConsume\(\s*[^,]+,\s*true\s*,|AcknowledgeMode\.NONE\b|\bbasic(?:Nack|Reject)\((?:[^()]|\([^()]*\))*,\s*true\s*\)|setDefaultRequeueRejected\(\s*true' "${JV[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g 'J2 the same in config'
rg -n --no-heading --pcre2 'acknowledge[-_]mode\s*[:=]\s*["\x27]?none\b|default[-_]requeue[-_]rejected\s*[:=]\s*["\x27]?true' "${CFG[@]}" . | "${NC[@]}"
# J3 §3 SK-02 an error handler with no recoverer; the repo-level absences (no DeadLetterPublishingRecoverer; a batch listener with no BatchListenerFailedException); tested
g 'J3 §3 Spring Kafka: an error handler with no recoverer'
rg -n --no-heading --pcre2 'new\s+DefaultErrorHandler\(\s*(?:\)|new\s+(?:Fixed|Exponential\w*)BackOff\b)' "${JV[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g 'J3 files with a dead-letter path (control: none listed means none exists)'
rg -l --pcre2 'DeadLetterPublishingRecoverer|ConsumerRecordRecoverer|@DltHandler|AmqpRejectAndDontRequeueException|RejectAndDontRequeueRecoverer|BatchListenerFailedException' "${JV[@]}" "${X[@]}" "${ROOTS[@]}"
# J4 §5 §7 §11 SK-05 config that disables idempotence, weak acks, auto-commit back on, removed EOS names; max.poll.records for the §5 arithmetic; tested
g 'J4 §5 §7 §11 JVM Kafka config: weak acks, idempotence off, auto-commit, removed settings'
rg -n --no-heading --pcre2 '(?i)(?:\backs["\x27]?\s*[:=,]\s*["\x27]?(?:0|1)\b|ACKS_CONFIG\s*,\s*"(?:0|1)"|enable[._-]idempotence["\x27]?\s*[:=,]\s*["\x27]?false|ENABLE_IDEMPOTENCE_CONFIG\s*,\s*(?:false|"false")|MAX_IN_FLIGHT_REQUESTS_PER_CONNECTION\s*,\s*"?(?:[6-9]|\d{2,})|max[._-]in[._-]flight[._-]requests[._-]per[._-]connection["\x27]?\s*[:=]\s*["\x27]?(?:[6-9]|\d{2,})|enable[._-]auto[._-]commit["\x27]?\s*[:=,]\s*["\x27]?true|ENABLE_AUTO_COMMIT_CONFIG\s*,\s*(?:true|"true")|processing[._-]guarantee["\x27]?\s*[:=,]\s*["\x27]?exactly_once(?:_beta)?\b(?!_v2)|\bretries["\x27]?\s*[:=]\s*["\x27]?0\b|max[._-]poll[._-](?:records|interval[._-]ms))' "${JV[@]}" "${CFG[@]}" "${X[@]}" . | "${NC[@]}"
# J5 §4 §7 SK-06 Kafka + DB "transactions", external effects inside Streams, retry topics on an ordered stream; SK-03 a send whose result is dropped; tested
g 'J5 §4 §7 JVM: Kafka plus database "transactions", outside effects inside Streams, unchecked sends'
rg -n --no-heading --pcre2 '\bChainedKafkaTransactionManager\b|\.(?:foreach|peek)\(\s*\([^)]*\)\s*->[^\n]*(?:[rR]estTemplate|[wW]ebClient|[rR]estClient|[rR]epository|jdbcTemplate|httpClient)|@RetryableTopic\b|^[ \t]*(?!return\b)[\w$.]*[kK]afkaTemplate\.send(?:Default)?\([^;]*\)\s*;' "${JV[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# J6 §5 SK-08 manual commits with a bare subscribe (no ConsumerRebalanceListener); untested; read revocation handling
g 'J6 §5 JVM: manual commits and a subscribe with no rebalance listener'
rg -l0 --pcre2 '\bcommit(?:Sync|Async)\(' "${JV[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading --pcre2 '\.subscribe\(\s*(?:List\.of|Arrays\.asList|Collections\.singletonList|Pattern\.compile|\w+)\s*\)\s*;'
# P1 §1 CEL-05 no acks_late anywhere (every task acks on receipt); the file list is empty when the repo never sets it; RMQ-01 pika auto_ack; tested
g 'P1 §1 Celery: files that set acks_late (none listed: every task acks on receipt)'
rg -l --pcre2 '\backs_late\s*=\s*True\b|\btask_acks_late\s*=\s*True\b|\bCELERY_TASK_ACKS_LATE\s*=\s*True\b|\btask_reject_on_worker_lost\b' "${PY[@]}" "${X[@]}" "${ROOTS[@]}"
g 'P1 §1 pika: automatic ack'
rg -n --no-heading --pcre2 '\bauto_ack\s*=\s*True\b|\bno_ack\s*=\s*True\b' "${PY[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# P2 §1 SQS-01 delete before the work in a boto3 receive loop; tested
g 'P2 §1 boto3: delete before the work'
rg -n --no-heading -U --pcre2 '^[ \t]*for\s+\w+\s+in\s+[^\n]*Messages[^\n]*\n[^\n]*\.delete_message(?:_batch)?\(' "${PY[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '\bfor\b'
# P3 §2 §3 CEL-02 unbounded or catch-all autoretry on an effect; §3 pika nack/reject that requeues; tested
g 'P3 §2 §3 Python: endless or catch-all retry, requeue on reject'
rg -n --no-heading --pcre2 '\bmax_retries\s*=\s*None\b|\bautoretry_for\s*=\s*\(\s*Exception\s*,?\s*\)|\bbasic_nack\((?![^)]*requeue\s*=\s*False)[^)]*\)|\bbasic_reject\((?![^)]*requeue\s*=\s*False)[^)]*\)' "${PY[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# P4 §6 CEL-01 an ETA or countdown ≥ 4,000 s (compare with visibility_timeout, CY4); CEL-03 the transport options and broker URL that decide it; tested
g 'P4 §6 Celery: a long countdown or eta against visibility_timeout'
rg -n --no-heading --pcre2 '\bcountdown\s*=\s*(?:[4-9]\d{3}|\d{5,}|[\d_]+\s*\*\s*(?:60\s*\*\s*60|3600|86400))|\beta\s*=|["\x27]visibility_timeout["\x27]\s*:\s*\d+|\bbroker_transport_options\b|\bBROKER_TRANSPORT_OPTIONS\b|\b(?:broker_url|BROKER_URL|CELERY_BROKER_URL)\b' "${PY[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# P5 §1 §4 §7 LRK-01/02 confluent-kafka consumers that keep the auto offset store, producers with idempotence off or a non-murmur2 partitioner; tested
g 'P5 §1 §4 §7 confluent-kafka: offsets stored before the work, idempotence off, a partitioner that differs'
rg -n --no-heading --pcre2 '\bConsumer\(\s*\{(?![^\n]*(?:enable\.auto\.offset\.store["\x27]?\s*:\s*(?:False|false|["\x27]false)|enable\.auto\.commit["\x27]?\s*:\s*(?:False|false|["\x27]false)))|["\x27]enable\.idempotence["\x27]\s*:\s*(?:False|false|["\x27]false)|["\x27]partitioner["\x27]\s*:\s*["\x27](?:consistent_random|consistent|random|fnv1a\w*)["\x27]' "${PY[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# P6 §8 §9 Redis Streams: XREADGROUP with no count, MAXLEN/MINID trims with no ACKED; tested
g 'P6 §8 §9 Redis Streams in Python: no count, a trim that ignores the pending list'
rg -n --no-heading -i --pcre2 '\bxreadgroup\((?![^\n]*\bcount\s*=)|\bx(?:add|trim)\((?![^\n]*ACKED)[^\n]*\b(?:maxlen|minid)\s*=' "${PY[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# P7 §3 an except with no raise in a task or consumer file (X-SWALLOW, Python); untested on this lane's samples; read each
g 'P7 §3 Python: an except with no raise in a consumer (read each)'
rg -l0 --pcre2 '@(?:\w+\.)?(?:shared_task|task)\b|\bbasic_consume\(|\.receive_message\(|\bxreadgroup\(|\bConsumer\(' "${PY[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading -U --pcre2 '^\s*except\b[^\n]*:\s*\n(?:(?!\s*(?:raise|self\.retry|return\s+self\.retry)\b)[^\n]*\n){1,6}?(?=\S|\s*$)' | rg --pcre2 '\bexcept\b'
# G1 §1 GO-01 kafka-go ReadMessage with a GroupID (commits at read) and franz-go GreedyAutoCommit; tested; GO-03 sarama MarkMessage first; untested
g 'G1 §1 Go Kafka: commit at read, greedy commit'
rg -n --no-heading --pcre2 '\.ReadMessage\(\s*ctx\s*\)|\bkgo\.GreedyAutoCommit\(\)' "${GO[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g 'G1 §1 sarama: marked before the work'
rg -n --no-heading -U --pcre2 'for\s+\w+\s*:=\s*range\s+claim\.Messages\(\)\s*\{\s*\n\s*\w+\.MarkMessage\(' "${GO[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '\brange\b'
# G2 §1 NATS-01 ack policy None/All and ack before the work; §3 NATS-02 a bare Nak, NATS-03 consumer configs with no MaxDeliver on the line; §1 §7 NATS-04 core subscribe and JetStream publish with no msg id; tested
g 'G2 §1 §3 NATS in Go: no ack, bare Nak, no MaxDeliver'
rg -n --no-heading --pcre2 '\bAck(?:None|All)Policy\b|\.Nak\(\s*\)|(?:jetstream\.ConsumerConfig|nats\.ConsumerConfig|CreateOrUpdateConsumer|AddConsumer)\b(?![^\n]*\bMaxDeliver\b)|\bnc\.(?:Subscribe|QueueSubscribe)\(|\bjs\.(?:Publish|PublishAsync)\((?![^\n]*(?:WithMsgID|MsgId|Nats-Msg-Id))' "${GO[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g 'G2 §1 NATS in Go: ack before the work'
rg -n --no-heading -U --pcre2 '\bfunc\s*\(\s*(\w+)\s+(?:jetstream\.Msg|\*nats\.Msg)\s*\)\s*\{\s*\n\s*\1\.(?:Ack|AckSync)\(\)' "${GO[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '\bfunc\b'
# G3 §3 GO-02 Watermill handler files with no Retry or PoisonQueue middleware (the router may add them elsewhere: repo-level check); tested
g 'G3 §3 Watermill handlers with no Retry or PoisonQueue'
rg -l0 --pcre2 '\.Add(?:NoPublisher|Consumer)?Handler\(' "${GO[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 'middleware\.(?:Retry|PoisonQueue\w*)|PoisonQueue'
# G4 §6 NATS-05 consumers with no InProgress (compare the handler's run with AckWait 30 s, NA1); untested in Go; read
g 'G4 §6 NATS in Go: no InProgress (compare the run with AckWait)'
rg -l0 --pcre2 '\.(?:Consume|Messages|Fetch)\(' "${GO[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -l0 --pcre2 'jetstream|nats\.' | xargs -0 -r rg --files-without-match --pcre2 'InProgress\('
# G5 §4 GO-04 producers: a kafka-go or sarama message with no Key; a balancer or partitioner that is not murmur2 (GL5; beside a Java or kafkajs producer on the same topic one key lands on two partitions, LD4); kafka-go writer files with no Balancer (the default is round-robin: the key is ignored); tested on ds-defects
g 'G5 §4 Go Kafka: no key, a partitioner that differs'
rg -n --no-heading -U --pcre2 '\bkafka\.Message\{(?![^}]*\bKey\s*:)|&sarama\.ProducerMessage\{(?![^}]*\bKey\s*:)|&?kafka\.(?:CRC32Balancer|Hash|ReferenceHash|RoundRobin|LeastBytes)\{|\bsarama\.New(?:Random|RoundRobin|Hash|ReferenceHash)Partitioner\b' "${GO[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g 'G5 §4 kafka-go writers with no balancer'
rg -l0 --pcre2 '\bkafka\.Writer\{' "${GO[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 '\bBalancer\s*:'
# N1 §1 §4 §7 LRK-01/02 consumers keeping the auto offset store; producers with weak acks, idempotence off or a non-murmur2 partitioner; tested
g 'N1 §1 §4 §7 .NET Kafka: offsets stored before the work, weak acks'
rg -n --no-heading --pcre2 '\bnew\s+ConsumerConfig\b(?![^\n]*(?:EnableAutoOffsetStore\s*=\s*false|EnableAutoCommit\s*=\s*false))|\bEnableIdempotence\s*=\s*false\b|\bAcks\s*=\s*Acks\.(?:None|Leader)\b|\bPartitioner\s*=\s*Partitioner\.(?:ConsistentRandom|Consistent|Random)\b' "${CS[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# N2 §1 §3 MT-02 in-memory outbox, discarded faults, hot immediate retries, receive-and-delete; tested
g 'N2 §1 §3 MassTransit: in-memory outbox, discarded faults, instant retries, receive and delete'
rg -n --no-heading --pcre2 '\bUseInMemory(?:Inbox)?Outbox\b|\bDiscard(?:Faulted|Skipped)Messages\(\)|\br\.Immediate\(\s*(?:[1-9]\d+|int\.MaxValue)\s*\)|\br\.Interval\(\s*int\.MaxValue|\bReceiveMode\s*=\s*ServiceBusReceiveMode\.ReceiveAndDelete\b' "${CS[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# R1 §3 SQ-01 jobs that discard on failure; RAILS-03 retry_on with no attempts (inventory); SQ-01 tested, RAILS-03 untested
g 'R1 §3 Ruby: jobs dropped on failure'
rg -n --no-heading --pcre2 'sidekiq_options\b[^\n]*\b(?:retry:\s*(?:false|0)\b|dead:\s*false\b)|\bretry_on\s+\w+(?![^\n]*attempts:)|\bdiscard_on\b' "${RB[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# R2 §1 SQ-04 OSS Sidekiq with no super_fetch (in-progress jobs lost on a crash); repo-level; both lines empty or the first non-empty decides
g 'R2 §1 Sidekiq edition, and super_fetch'
rg -n --no-heading --pcre2 "gem\s+['\"]sidekiq(?:-pro|-ent)?['\"]" -g '**/Gemfile' .
rg -l --pcre2 'super_fetch!' "${RB[@]}" "${X[@]}" "${ROOTS[@]}"
# R3 §2 RAILS-01 per-job opt-out of after-commit enqueue (the phantom half → database transaction-scan §1); tested
g 'R3 §2 Rails: enqueue before the commit'
rg -n --no-heading --pcre2 'enqueue_after_transaction_commit\s*=\s*(?:false|:never)\b' "${RB[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# H1 §6 LAR-01 timing inventory (compare --timeout and $timeout with retry_after); §1 §3 LAR-03 unlimited tries, afterResponse, in-process drivers, after_commit off; tested
g 'H1 §1 §3 §6 Laravel: timeouts against retry_after, endless tries'
rg -n --no-heading --pcre2 "['\"]retry_after['\"]\s*=>|\bpublic\s+(?:int\s+)?\\\$timeout\s*=\s*\d+|\bqueue:work\b[^\n]*--timeout[= ]\d+|\bRETRY_AFTER\s*=|\bpublic\s+(?:int\s+)?\\\$tries\s*=\s*0\b|->afterResponse\(\)|\bQUEUE_CONNECTION\s*=\s*(?:sync|deferred|background)\b|['\"]after_commit['\"]\s*=>\s*false" "${PHP[@]}" -g '**/.env*' -g '**/Dockerfile*' -g '**/*.{yml,yaml,conf,sh}' "${X[@]}" . | "${NC[@]}"
# S1 §1 GPS-01 an ack as a statement (read its position against the effect); §2 GPS-02 exactly-once settings (pair with ackWithResponse); §3 GPS-03 dead-letter policy and its IAM; §4 GPS-04 ordering keys
g 'S1 §1 §2 Pub/Sub: where the ack sits, exactly-once settings'
rg -n --no-heading --pcre2 '\bmessage\.ack\(\)\s*;?\s*$|enableExactlyOnceDelivery|exactly_once_delivery|enable_exactly_once_delivery|ackWithResponse|ack_with_response|dead_letter_policy|deadLetterPolicy|max_delivery_attempts|maxDeliveryAttempts|gcp-sa-pubsub|orderingKey|ordering_key|messageOrdering|enable_message_ordering|resumePublishing' -g '*.{ts,js,py,go,java,tf}' "${X[@]}" . | "${NC[@]}"
}
scan > "$O/hits" 2> "$O/err"
awk -v cap="${CAP:-40}" -v full="$O/hits" '
  function done() { if (h != "" && !n) none = none "\n  " h; if (n > cap) print "   ... " n - cap " more in " full }
  /^## / { done(); h = substr($0, 4); n = 0; next }
  h != "" { if (++n == 1) print "## " h; if (n <= cap) print }
  END { done(); print "searched, no hit:" (none == "" ? " none" : none) }' "$O/hits"
awk '/^## / { h = substr($0, 4); next } NF { if (!(h in s)) print "NOT-RUN: " h ": " $0; s[h] = 1; bad = 1 } END { exit bad }' "$O/err"
