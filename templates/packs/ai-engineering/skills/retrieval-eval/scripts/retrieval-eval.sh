#!/usr/bin/env bash
# retrieval-eval.sh: the candidate lists behind this skill's page. Every line printed is a candidate, not a finding.
# Usage: retrieval-eval.sh [root]    MAX=60 lines shown per group (0 = all) · RUN=<folder outside the repository> to share the inventory
# Output: the inventory's summary, then "== <group>: <count>" and its hits. Exit: 0 every lane ran, 3 a lane printed NOT-RUN, 2 bad root.
HERE="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; LIB="$HERE/../../llm-gateway-audit/scripts"
[ -f "$LIB/ai-lib.sh" ] || { echo 'NOT-RUN (the llm-gateway-audit skill is not installed beside this one): search by hand with the words on the page'; exit 3; }
. "$LIB/ai-lib.sh" retrieval-eval "${1:-.}"

RET=(); while IFS= read -r f; do RET+=("$f"); done < <(rg -l --pcre2 '(?i)\b\w*(?:embedding|vector|vec)\w*["\x27]?\s*(?:<=>|<->|<#>)|\b(?:Pinecone|QdrantClient|AsyncQdrantClient|chromadb|faiss|MilvusClient|lancedb|PGVector\w*|VectorStoreIndex|as_retriever|similarity_search\w*|max_marginal_relevance_search|BM25\w*|ts_rank\w*|websearch_to_tsquery|plainto_tsquery)\b|@pinecone-database/pinecone|@qdrant/js-client|weaviate' -g '!*.{yaml,yml,json}' "${X[@]}" "${TN[@]}" .)
g '§0 files that search an index (0 = no retrieval, every class is N/A)'
[ ${#RET[@]} -gt 0 ] && printf '%s\n' "${RET[@]}" || RET=(/dev/null)
g '§1 datasets and eval configs'
awk -F'\t' 'NR>1 && ($3=="dataset" || $3=="config")' "$EVALS"
g '§1 labelled retrieval sets by file name'
rg --files -g '*{qrels,gold,golden,retrieval}*.{jsonl,json,csv,tsv,yaml,yml}' "${X[@]}" .
g '§1 §2 §3 recall, precision and gold ids'
r '(?i)\brecall@\d+|\brecall_at_k\b|\bcontext_(?:recall|precision)\b|\bhit_rate\b|\bmrr\b|\bndcg\b|\bgold_(?:chunk|doc)_?ids?\b|\brelevant_(?:ids|docs|chunks)\b' -g '*.{py,ts,js,yaml,yml,json,toml}' "${X[@]}" .
g '§5 empty result and score threshold, in the retriever files'
r '\b(?:chunks|docs|documents|results|matches|hits|contexts?|passages|nodes)\w*\.length\s*===?\s*0|\bif\s+not\s+(?:chunks|docs|documents|results|matches|hits|contexts?|passages|nodes)\b|\blen\(\s*(?:chunks|docs|documents|results|matches|hits|contexts?|passages|nodes)\s*\)\s*==\s*0|\b(?:score_threshold|similarity_threshold|minScore|min_score|similarity_cutoff|relevance_threshold)\b|\bSimilarityPostprocessor\b' "${RET[@]}"
g '§R filters per retriever file'
rg -c --with-filename --pcre2 '\bnamespace\s*[:=]|\.namespace\(|\bquery_filter\b|\bfilter\s*[:=]|\bWHERE\b' "${RET[@]}"
g ''
exit $RC
