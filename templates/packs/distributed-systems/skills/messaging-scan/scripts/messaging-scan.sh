#!/usr/bin/env bash
# messaging-scan.sh: messages lost, doubled, reordered or stuck (candidates by class)
# Usage: bash messaging-scan.sh [root ...]   from the repository root; default root "."
# Prints hits under one heading per class, then the classes with no hit. A hit is a candidate, not a finding.
# CAP=<n> lines printed per heading (default 40). Exit: 0 ran, 1 a search failed (named), 3 nothing ran.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
if [ $# -gt 0 ]; then ROOTS=("$@"); else ROOTS=(.); fi
for r in "${ROOTS[@]}"; do [ -e "$r" ] || { echo "NOT-RUN: no such root: $r"; exit 3; }; done
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN: ripgrep (rg) is absent. Nothing was searched; search by hand.'; exit 3; }
rg --pcre2-version >/dev/null 2>&1 || { echo 'NOT-RUN: this ripgrep has no PCRE2. Nothing was searched; search by hand.'; exit 3; }
O="$(mktemp -d "${TMPDIR:-/tmp}/messaging-scan.XXXXXX")"
g() { echo "## $1"; echo "## $1" >&2; }
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
scan() {
CODE=(-g '*.{ts,mts,cts,js,mjs,cjs}')
X=(-g '!**/node_modules/**' -g '!**/{dist,build,out,coverage,.next,.nuxt,.output,generated,__generated__}/**'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata}/**'
   -g '!**/*.{spec,test,e2e-spec,fuzz,stories}.*' -g '!**/*.d.ts' -g '!**/*.min.*'
   -g '!**/{migrations,migration,seeders,seeds}/**' -g '!**/{locales,locale,i18n,translations}/**' -g '!**/{docs,ai,.claude}/**')
CFG=(--hidden -g '*.{json,yml,yaml,conf,tf,tfvars,env,properties,toml,ini}' -g '**/Dockerfile*' -g '**/.env*'
     -g '!.git/**' -g '!**/node_modules/**' -g '!**/{package-lock,npm-shrinkwrap,composer}.json' -g '!**/pnpm-lock.yaml' -g '!**/yarn.lock'
     -g '!**/{test,tests,__tests__,e2e,fixtures,__fixtures__,testdata}/**' -g '!**/{docs,ai,.claude}/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#)')
CONS='@Processor\(|\bextends\s+\w*WorkerHost\b|\bnew\s+Worker\(|\beachMessage\b|\beachBatch\b|\b\w*(?:[cC]h|[cC]hannel|[cC]onsumer)\.(?:consume|fetch)\(|\bConsumer\.create\(|\bnew\s+ReceiveMessageCommand\(|\.xreadgroup\(|\.consumers\.get\(|\bfor\s+await\s*\(\s*const\s+\w+\s+of\s+\w*(?:messages|sub|consumer)\w*|@(?:EventPattern|MessagePattern|RabbitSubscribe|SqsMessageHandler)\('
# F1a broker clients and their declared ranges (gate 3); F1b the locked versions; F1c broker images and managed services; F1d brokers reached by URL (external: server defaults UNREAD)
g 'F1a broker clients and their ranges'
rg -n --no-heading --pcre2 '"(?:bullmq|bull|@nestjs/bullmq|@nestjs/bull|bee-queue|kafkajs|@confluentinc/kafka-javascript|node-rdkafka|amqplib|amqp-connection-manager|@golevelup/nestjs-rabbitmq|rascal|@aws-sdk/client-sqs|sqs-consumer|@ssut/nestjs-sqs|nats|@nats-io/[\w-]+|ioredis|redis|@google-cloud/pubsub|@nestjs/microservices|@nestjs/cqrs|bullmq-otel)"\s*:\s*"[^"]+"' -g '**/package.json' -g '!**/node_modules/**' .
g 'F1b locked versions (they win over the range)'
rg -n --no-heading -U --pcre2 '^[ \t]*["\x27]?/?(?:bullmq|bull|kafkajs|@confluentinc/kafka-javascript|amqplib|sqs-consumer|nats|ioredis)@\d[\w.-]*|"node_modules/(?:bullmq|bull|kafkajs|@confluentinc/kafka-javascript|amqplib|sqs-consumer|nats|ioredis)":\s*\{\s*\n\s*"version":\s*"[^"]+"|^"?(?:bullmq|bull|kafkajs|amqplib|sqs-consumer|nats|ioredis)@[^\n]*:\s*\n\s+version:?\s+"?[\d.]+' -g '**/{pnpm-lock.yaml,package-lock.json,yarn.lock}' -g '!**/node_modules/**' .
g 'F1c broker images and managed services'
rg -n --no-heading --pcre2 '\bimage:\s*["\x27]?(?:[\w.-]+/)*(?:redis|valkey|rabbitmq|nats|localstack|elasticmq[\w-]*|cp-kafka|kafka|kafka-native|redpanda)[:@\s"\x27]|^\s*FROM\s+(?:[\w.-]+/)*(?:redis|valkey|rabbitmq|nats)\b|\bresource\s+"(?:aws_elasticache_\w+|aws_msk_cluster|aws_mq_broker|aws_sqs_queue|aws_lambda_event_source_mapping|google_redis_instance|google_pubsub_subscription|digitalocean_database_cluster|azurerm_redis_cache|confluent_kafka_cluster)"|^\s*Type:\s*["\x27]?(?:AWS::SQS::Queue|AWS::Lambda::EventSourceMapping|SQS)\b|\bengine\s*[:=]\s*["\x27]?(?:redis|valkey|kafka|rabbitmq)\b' "${CFG[@]}" . | "${NC[@]}"
g 'F1d brokers reached by URL: their server settings are UNREAD'
rg -n --no-heading --pcre2 '\b(?:REDIS|VALKEY|RABBITMQ|AMQP|KAFKA|NATS|SQS)_(?:URL|URI|HOST|BROKERS?|ENDPOINT)\b|\b(?:rediss|amqps)://|\b[\w.-]+\.(?:cache\.amazonaws\.com|ondigitalocean\.com|redis\.cache\.windows\.net|confluent\.cloud)\b|\bport:\s*2506[01]\b' "${CFG[@]}" -g '!**/package.json' . | "${NC[@]}"
# F2 the inventory: every consumer and producer with the options it resolves to and where each came from (ds-inventory.py); F2a consumer files, F2b producer lines and F2c queue registrations and worker options are its fallback when python3 is absent
g 'F2 inventory: every consumer and producer with the options it really runs with'
DSI="$HERE/ds-inventory.py"; if command -v python3 >/dev/null 2>&1 && [ -f "$DSI" ]; then python3 -B "$DSI" .; else echo 'NOT-RUN: python3 or ds-inventory.py absent: read F2a to F2c by hand' >&2; fi
g 'F2a consumer files'
rg -l --pcre2 "$CONS" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}"
g 'F2b producer lines'
rg -n --no-heading --pcre2 '\b\w*(?:[qQ]ueue|[fF]low[pP]roducer|dlq)\w*\.add(?:Bulk)?\(|\b\w*[pP]roducer\w*\.send(?:Batch)?\(|\.(?:publish|sendToQueue)\(\s*["\x27`\w]|\bnew\s+SendMessage(?:Batch)?Command\(|\.xadd\(|\bjs\.publish\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g 'F2c queue registrations and worker options'
rg -n --no-heading --pcre2 'BullModule\.register(?:Queue|FlowProducer)\w*\(|\bdefaultJobOptions\b|@Processor\(\s*[^)\n]*,\s*\{|\bnew\s+Queue\(\s*[^)\n]*,\s*\{|\bsettings\s*:\s*\{\s*backoffStrategy\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# F3 deployment shape (gate 7): replicas, autoscalers, Jobs/CronJobs, start commands per process type, TZ
g 'F3 replicas, autoscalers, jobs, start commands, TZ'
rg -n --no-heading --pcre2 '^\s*replicas:\s*\d|\bkind:\s*(?:HorizontalPodAutoscaler|ScaledObject|ScaledJob|CronJob|Job)\b|\b(?:min|max)Replicas:\s*\d|^\s*(?:CMD|ENTRYPOINT)\b|^\s*-?\s*(?:command|args):|^\s*ENV\s+TZ\b|^\s*-?\s*name:\s*["\x27]?TZ["\x27]?\s*$|\bTZ=' "${CFG[@]}" . | "${NC[@]}"
# 1a BullMQ processor whose first statement is a call neither awaited nor returned (process or handle; a base class may own process()); 1b Bull done() before awaited work
g '1a the processor'\''s first call is neither awaited nor returned'
rg -n --no-heading -U --pcre2 '(?:\basync\s+(?:process|handle)\s*\([^)]*\)[^{\n]*\{|\bnew\s+Worker\s*\(\s*[^,\n]+,\s*async\s*\(?[^)\n]*\)?\s*=>\s*\{)\s*\n(?:[ \t]*(?:try\s*\{\s*)?\n)*?[ \t]+(?:try\s*\{\s*)?(?!await\b|return\b|const\b|let\b|var\b|if\b|for\b|throw\b|logger\b|this\.logger\b|console\b|super\b)(?:this\.)?[\w$]+(?:\.[\w$]+)*\.[\w$]+\([^\n]*\)\s*;?[ \t]*$' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '\b(?:process|handle|Worker)\s*\('
g '1b Bull done() before awaited work'
rg -n --no-heading -U --pcre2 '\(\s*job\s*,\s*done\s*\)\s*=>\s*\{\s*\n(?:[^\n]*\n){0,6}?[ \t]*done\(\s*\)\s*;?\s*\n(?=(?:[^\n]*\n){0,6}?[^\n]*\bawait\b)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '\bdone\b'
# 1c kafkajs eachMessage body not awaited; 1d resolveOffset before the work; 1e ack-free modes (amqplib noAck, sqs-consumer alwaysAcknowledge, Redis NOACK, JetStream AckNone/AckAll); 1f ack or delete as the first statement (amqplib, an SQS receive loop, JetStream)
g '1c eachMessage body not awaited'
rg -n --no-heading -U --pcre2 '\beachMessage\s*:\s*async\s*\([^)]*\)\s*=>\s*\{\s*\n[ \t]+(?!await\b|return\b|const\b|let\b|var\b|if\b|for\b|try\b|throw\b|logger\b|this\.logger\b|console\b)(?:this\.)?[\w$]+(?:\.[\w$]+)*\.[\w$]+\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '\beachMessage\b'
g '1d resolveOffset before the work'
rg -n --no-heading -U --pcre2 '^[ \t]*resolveOffset\([^\n]*\)\s*;?\s*\n(?:[^\n]*\n){0,3}?[ \t]*await\s+(?!heartbeat\b|commitOffsetsIfNecessary\b)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '\bresolveOffset\('
g '1e ack-free modes'
rg -n --no-heading --pcre2 '\bnoAck\s*:\s*true\b|\balwaysAcknowledge\s*:\s*true\b|["\x27]NOACK["\x27]|\bAckPolicy\.(?:None|All)\b|\back_policy\s*:\s*["\x27]?(?:none|all)\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '1f ack or delete as the first statement'
rg -n --no-heading -U --pcre2 '\.consume\(\s*[^,\n]+,\s*(?:async\s*)?\(?\s*(\w+)\s*\)?\s*=>\s*\{\s*\n\s*(?:this\.)?\w+\.ack\(\s*\1\s*\)|^[ \t]*for\s*\(\s*(?:const|let|var)\s+\w+\s+of\s+[^\n]*Messages[^\n]*\n[^\n]*(?:\bDeleteMessage(?:Batch)?Command\b|\.deleteMessage(?:Batch)?\()|for\s+await\s*\(\s*const\s+(\w+)\s+of\s+[^\n]*\)\s*\{\s*\n\s*\2\.(?:ack|ackAck)\(\)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '\.consume\(|\bfor\b'
# 2a consumer files with no dedupe marker anywhere (perf request-path-scan 24b's list; the input, not the verdict); 2b a reserve or key built on an id the broker changes per delivery or per add
g '2a consumer files with no dedupe word (read each, not a verdict)'
rg -l0 --pcre2 "$CONS" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 '\bidempoten\w*|\bdedup\w*|\bprocessed_(?:messages|events|jobs)\b|\bON\s+CONFLICT\b|\bonConflict\w*\(|\bupsert\w*\(|\binsertOrIgnore\b|\bjobId\s*:|\bclaim\w*\('
g '2b reserve or key on an id that changes per delivery or per add'
rg -l0 --pcre2 "$CONS" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading --pcre2 '(?:\b(?:key|dedupe\w*|idempotency\w*|eventId|event_id|messageId|reserve\w*)\s*[:=]\s*[^\n;]*|\b(?:insert|reserve|claim|setnx|set)\w*\([^\n]*)\b(?:job\.id|msg\.fields\.deliveryTag|deliveryTag|ReceiptHandle|message\.MessageId|m\.MessageId|jid)\b' | "${NC[@]}"
# 2c BullMQ jobId freed on completion, admission-only dedupe, and every removeOn* (read with BQ3/BQ4); 2d sqs-consumer handler that never returns the message (gate on the installed major: ≥ 14, AW4); 2e constant or random SQS group/dedupe ids, JetStream publish with no msgID
g '2c jobId freed on completion, admission-only dedupe, every removeOn*'
rg -n --no-heading --pcre2 '\bjobId\s*:[^\n]*\bremoveOnComplete\s*:\s*true\b|\bremoveOnComplete\s*:\s*true\b[^\n]*\bjobId\s*:|\bdeduplication\s*:\s*\{(?![^}\n]*\bttl\b)[^}\n]*\}|\bremoveOn(?:Complete|Fail)\s*:' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '2d sqs-consumer handler that never returns the message (14 or later)'
rg -n --no-heading -U --pcre2 '\bhandleMessage(?:Batch)?\s*:\s*async\s*\(\s*\w*\s*\)\s*=>\s*\{(?:(?!\breturn\b)[^{}]|\{[^{}]*\})*\}' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '\bhandleMessage'
g '2e constant or random group and dedupe ids, JetStream publish with no msgID'
rg -n --no-heading --pcre2 '\bMessageGroupId\s*:\s*["\x27][^"\x27]*["\x27]|\b(?:MessageGroupId|MessageDeduplicationId)\s*:\s*(?:crypto\.)?(?:randomUUID|uuid\w*|v4|nanoid|ulid|Date\.now|Math\.random)\(|\bjs\.publish\((?![^\n]*\bmsgID\b)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# 3a a catch with no rethrow inside a consumer file (X-SWALLOW; first line of each block); 3b failed set discarded / permanent errors never marked
g '3a catch with no rethrow in a consumer file'
rg -l0 --pcre2 "$CONS" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading -U --pcre2 '\bcatch\s*(?:\(\s*[\w$]+(?:\s*:\s*[\w$<>]+)?\s*\))?\s*\{(?:(?!\bthrow\b|\breturn\s+Promise\.reject\b|\bmoveToFailed\b|\bUnrecoverableError\b|\bnack\b|\bnak\b|\bterm\b|\bdeadLetter\w*|\bdlq\b)[^{}]|\{[^{}]*\})*\}' | rg --pcre2 '\bcatch\b'
g '3b failed set thrown away; permanent errors marked'
rg -n --no-heading --pcre2 '\bremoveOnFail\s*:\s*true\b|\bUnrecoverableError\b|\brestartOnFailure\s*:' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# 3c kafkajs consumer files with no dead-letter path; 3d amqplib nack/reject that requeues (requeue defaults to true, RQ4); 3e SQS whole-batch Promise.all, JetStream bare nak(); 3f SQS batch calls that never read Failed; 3g Redis Streams readers with no reclaim
g '3c kafkajs consumer files with no dead-letter path'
rg -l0 --pcre2 '\beach(?:Message|Batch)\s*:' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 '\b(?:dlq|DLQ|dead[-_.]?letter|deadLetter|\.DLT\b|retry[-_.]topic)'
g '3d nack or reject that requeues'
rg -l0 --pcre2 '\bamqp(?:lib|-connection-manager)?\b|@golevelup/nestjs-rabbitmq|\bcreate(?:Confirm)?Channel\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading --pcre2 '\.nack\(\s*[\w.]+\s*(?:,\s*(?:false|true)\s*)?(?:,\s*true\s*)?\)|\.reject\(\s*[\w.]+\s*(?:,\s*true\s*)?\)|\bnew\s+Nack\(\s*true\s*\)' | "${NC[@]}"
g '3e whole batch in one Promise.all; bare nak()'
rg -n --no-heading --pcre2 'Promise\.(?:all|allSettled)\(\s*(?:[\w$]+\.)?Messages\??\.map\(|\.nak\(\s*\)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '3f SQS batch calls that never read Failed'
rg -l0 --pcre2 '(?:SendMessageBatch|DeleteMessageBatch|ChangeMessageVisibilityBatch|PublishBatch)Command\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 '\.Failed\b|\[["\x27]Failed["\x27]\]'
g '3g Redis Streams readers with no reclaim'
rg -l0 -i --pcre2 '\bxreadgroup\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match -i --pcre2 '\bxautoclaim\b|\bxclaim\b|\bxpending\b'
# 4a a batch handled in parallel, the legacy or a non-murmur2 partitioner; 4b a produce with no key; 4c worker concurrency per queue (read against the handler's write); constant or random FIFO groups are 2e
g '4a batch handled in parallel; a partitioner that differs'
rg -n --no-heading --pcre2 'Promise\.(?:all|allSettled)\(\s*batch\.messages\.map\(|\bLegacyPartitioner\b|["\x27]partitioner["\x27]\s*:' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '4b produce with no key'
rg -n --no-heading -U --pcre2 '\bmessages\s*:\s*\[\s*\{(?![^}]*\bkey\s*:)[^}]*\bvalue\s*:' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '\bmessages\s*:'
g '4c concurrency per queue (against what the handler writes)'
rg -n --no-heading --pcre2 '\bconcurrency\s*:\s*[\w.$]+|\bpartitionsConsumedConcurrently\s*:' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# 5a kafkajs eachBatch with no heartbeat()/isStale() in the file; 5b session/rebalance timeouts set in code
g '5a eachBatch with no heartbeat or isStale'
rg -l0 --pcre2 '\beachBatch\s*:' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 '\bheartbeat\s*\(|\bisStale\s*\('
g '5b session and rebalance timeouts'
rg -n --no-heading --pcre2 '\b(?:sessionTimeout|rebalanceTimeout|maxBytesPerPartition)\s*:|["\x27]max\.poll\.interval\.ms["\x27]\s*:' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# 6a lock/stall settings that shorten or skip the lock; 6b SQS/NATS handlers with a timeout but no heartbeat; 6c per-attempt deadlines (do they abort the work?) and sandboxed processors
g '6a lock or stall settings that shorten or skip the lock'
rg -n --no-heading --pcre2 '\bskip(?:LockRenewal|StalledCheck)\s*:\s*true\b|\bmaxStalledCount\s*:\s*(?:0\b|[2-9]\b|\d{2,})|\blockDuration\s*:\s*[\w.$]+|\bstalledInterval\s*:' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '6b a handler timeout with no heartbeat'
rg -l0 --pcre2 '\bhandleMessageTimeout\s*:|\bterminateVisibilityTimeout\s*:\s*true|\.(?:consume|fetch)\(\s*\{' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 '\bheartbeatInterval\s*:|\.working\(\)|\bInProgress\('
g '6c per-attempt deadlines (do they stop the work?) and sandboxed processors'
rg -l0 --pcre2 "$CONS" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading --pcre2 '\bwithDeadline\(|\bwithTimeout\(|\bPromise\.race\(|\bAbortSignal\.(?:timeout|any)\(|\bnew\s+Worker\(\s*[^,\n]+,\s*(?:path\.\w+\(|[`"\x27][^`"\x27\n]+\.[cm]?[jt]s[`"\x27])|\buseWorkerThreads\s*:' | "${NC[@]}"
# 7a a send or add whose promise is dropped; 7b a channel that publishes with no confirms; 7c persistent:false; 7d an enqueue raced against a timer (does the losing add still land?)
g '7a a send or add whose promise is dropped'
rg -n --no-heading --pcre2 '^[ \t]+(?!return\b|await\b|yield\b)(?:this\.)?[\w$]*(?:[qQ]ueue|[pP]roducer)[\w$]*\.(?:add|addBulk|send|sendBatch)\(|^[ \t]+void\s+(?:this\.)?[\w$]*(?:[qQ]ueue|[pP]roducer)[\w$]*\.(?:add|addBulk|send|sendBatch)\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '7b channel that publishes with no confirms'
rg -l0 --pcre2 '\.(?:publish|sendToQueue)\(\s*["\x27`\w]' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -l0 --pcre2 '\bamqp(?:lib)?\b|\bcreateChannel\(' | xargs -0 -r rg --files-without-match --pcre2 'createConfirmChannel|waitForConfirms|ConfirmChannel'
g '7c not persistent, weak acks'
rg -n --no-heading --pcre2 '\bpersistent\s*:\s*false\b|\bdeliveryMode\s*:\s*1\b|\backs\s*:\s*(?:0|1)\b|\bidempotent\s*:\s*false\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '7d an enqueue raced against a timer'
rg -l0 --pcre2 '\b\w*(?:[qQ]ueue|[pP]roducer)\w*\.(?:add|addBulk|send)\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading --pcre2 '\bPromise\.race\(' | "${NC[@]}"
# 8a Redis maxmemory-policy in config; 8b the policy as claimed in code comments (a pointer, precedent 34); 8c stream trims without ACKED, RabbitMQ TTL/max-length in code (read for a DLX); 8d broker and IaC retention, redrive, delivery-limit, consumer timeout; 8e a RabbitMQ queue's arguments or a policy's definition with a TTL or max-length and no dead-letter exchange in the same object (definitions.json, a values file)
g '8a maxmemory-policy in config'
rg -n --no-heading --pcre2 'maxmemory[-_]policy["\x27]?\s*[:= ]\s*["\x27]?[\w-]+|--maxmemory-policy["\x27]?[\s,]+["\x27]?[\w-]+' "${CFG[@]}" . | "${NC[@]}"
g '8b the policy as a comment claims it (a pointer, not proof)'
rg -n --no-heading --pcre2 'maxmemory[-_]?policy|noeviction' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}"
g '8c stream trims without ACKED; TTL and max-length in code'
rg -n --no-heading -i --pcre2 '\bx(?:add|trim)\b(?![^\n]*["\x27]ACKED["\x27])[^\n]*["\x27](?:MAXLEN|MINID)["\x27]|["\x27]x-message-ttl["\x27]|["\x27]x-max-length(?:-bytes)?["\x27]|\bmessageTtl\s*:|\bexpiration\s*:' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '8d retention, redrive, delivery limit, consumer timeout in config'
rg -n --no-heading --pcre2 '\b(?:redrive_policy|RedrivePolicy|maxReceiveCount|message_retention_seconds|MessageRetentionPeriod|visibility_timeout_seconds|VisibilityTimeout|x-dead-letter-exchange|dead-letter-exchange|x-delivery-limit|delivery-limit|x-single-active-consumer|consumer_timeout|x-consumer-timeout|"message-ttl"|"max-length"|"overflow")\b' "${CFG[@]}" . | "${NC[@]}"
g '8e a queue or policy with a TTL or max-length and no dead-letter exchange'
rg -n --no-heading -U --pcre2 '"(?:arguments|definition)"\s*:\s*\{(?=[^{}]*"(?:x-)?(?:message-ttl|max-length(?:-bytes)?)")(?![^{}]*"(?:x-)?dead-letter-exchange")' "${CFG[@]}" . | "${NC[@]}"
# 9a amqplib consumers with no prefetch (unlimited, RQ4); 9b prefetch(0), XREADGROUP with no COUNT
g '9a amqplib consumers with no prefetch'
rg -l0 --pcre2 '\.consume\(\s*["\x27`\w]' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -l0 --pcre2 '\bamqp(?:lib)?\b|\bcreate(?:Confirm)?Channel\(|\bChannel\b' | xargs -0 -r rg --files-without-match --pcre2 '\.prefetch\(\s*[1-9]|\bprefetch(?:Count)?\s*:\s*[1-9]'
g '9b prefetch(0); XREADGROUP with no COUNT'
rg -n --no-heading -i --pcre2 '\.prefetch\(\s*0\s*\)|\bxreadgroup\b(?![^\n]*(?:["\x27]COUNT["\x27]|\bcount\s*[=:]))' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# 10 broker durability config: Redis persistence, Kafka replication/acks, JetStream sync, dead mirroring policies; then NATS server configs that enable JetStream and never set sync_interval (the default fsyncs about every 2 minutes, NA4)
g '10 broker durability config'
rg -n --no-heading --pcre2 '^\s*appendonly\s+no\b|--appendonly\s+no\b|\bmin\.insync\.replicas\s*[=:]\s*["\x27]?1\b|MIN_INSYNC_REPLICAS["\x27]?\s*[=:]\s*["\x27]?1\b|\bunclean\.leader\.election\.enable\s*[=:]\s*["\x27]?true|UNCLEAN_LEADER_ELECTION_ENABLE\s*[=:]\s*["\x27]?true|\bsync_interval\b|\bha-mode\b' "${CFG[@]}" . | "${NC[@]}"
g '10b JetStream config with no sync_interval'
rg -l0 --pcre2 '^\s*jetstream\s*(?::\s*)?(?:\{|enabled\b|true\b)' "${CFG[@]}" . | xargs -0 -r rg --files-without-match --pcre2 '^\s*sync_interval\b' | sed 's/^/10 no sync_interval (JetStream default, NA4): /'
# 11 version traps (gate on F1): BullMQ ≥ 6 legacy repeat API, ≥ 2 QueueScheduler; the deprecated nats npm package (F1a)
g '11 version traps'
rg -n --no-heading --pcre2 '\bnew\s+QueueScheduler\s*\(|\brepeat\s*:\s*\{|\.(?:getRepeatableJobs|removeRepeatable(?:ByKey)?)\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
}
scan > "$O/hits" 2> "$O/err"
awk -v cap="${CAP:-40}" -v full="$O/hits" '
  function done() { if (h != "" && !n) none = none "\n  " h; if (n > cap) print "   ... " n - cap " more in " full }
  /^## / { done(); h = substr($0, 4); n = 0; next }
  h != "" { if (++n == 1) print "## " h; if (n <= cap) print }
  END { done(); print "searched, no hit:" (none == "" ? " none" : none) }' "$O/hits"
awk '/^## / { h = substr($0, 4); next } NF { if (!(h in s)) print "NOT-RUN: " h ": " $0; s[h] = 1; bad = 1 } END { exit bad }' "$O/err"
