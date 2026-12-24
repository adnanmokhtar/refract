#!/usr/bin/env bash
# vector-index-audit.sh: the candidate lists behind this skill's page. Every line printed is a candidate, not a finding.
# Usage: vector-index-audit.sh [root]    MAX=60 lines shown per group (0 = all) · RUN=<folder outside the repository> to share the inventory
# Output: the inventory's summary, then "== <group>: <count>" and its hits. Exit: 0 every lane ran, 3 a lane printed NOT-RUN, 2 bad root.
HERE="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; LIB="$HERE/../../llm-gateway-audit/scripts"
[ -f "$LIB/ai-lib.sh" ] || { echo 'NOT-RUN (the llm-gateway-audit skill is not installed beside this one): search by hand with the words on the page'; exit 3; }
. "$LIB/ai-lib.sh" vector-index-audit "${1:-.}"

VEC=(); while IFS= read -r f; do VEC+=("$f"); done < <(rg -l --pcre2 '(?i)\bUSING\s+(?:hnsw|ivfflat)\b|\bvector_(?:l2|ip|cosine|l1)_ops\b|\b\w*(?:embedding|vector|vec)\w*["\x27]?\s*(?:<=>|<->|<#>)|\b(?:Pinecone|QdrantClient|AsyncQdrantClient|chromadb|faiss|MilvusClient|lancedb|PGVector\w*|VectorStoreIndex|as_retriever|similarity_search\w*)\b|@pinecone-database/pinecone|@qdrant/js-client|weaviate' -g '!*.{yaml,yml,json}' "${X[@]}" "${TN[@]}" .)
g '§0 files that use a vector store (0 = every class is N/A)'
[ ${#VEC[@]} -gt 0 ] && printf '%s\n' "${VEC[@]}" || VEC=(/dev/null)
g '§1 §2 §3 pgvector: dimensions, index methods, operator classes, distance operators'
r '(?i)\b\w+["\x27]?\s+(?:extensions\.)?(?:vector|halfvec)\(\d{3,5}\)|\b(?:Vector|vector|halfvec)\(\s*["\x27]?\w*["\x27]?\s*,?\s*(?:dimensions|dim)\s*[:=]\s*\d{3,5}|\bUSING\s+(?:hnsw|ivfflat)\b|\bvector_(?:l2|ip|cosine|l1)_ops\b|\b\w*(?:embedding|vector|vec)\w*["\x27]?\s*(?:<=>|<->|<#>)|\bhnsw\.ef_search\b|\bivfflat\.probes\b|\bCREATE\s+EXTENSION\s+(?:IF\s+NOT\s+EXISTS\s+)?["\x27]?vector\b' -g '!*.{yaml,yml,json}' "${X[@]}" "${TN[@]}" .
g '§1 §2 other stores and framework stores'
r '\b(?:Pinecone|QdrantClient|AsyncQdrantClient|weaviate\.(?:connect_to_\w+|Client|WeaviateClient)|chromadb|ChromaClient|faiss\.\w+|MilvusClient|lancedb|knn_vector|dense_vector|PGVector\w*|VectorStoreIndex|as_retriever|similarity_search\w*|max_marginal_relevance_search)\b|@pinecone-database/pinecone|@qdrant/js-client|weaviate-client|@zilliz/milvus' "${X[@]}" "${TN[@]}" .
g '§2 §4 breadth parameters, namespaces, filters, normalising'
r '\b(?:hnsw_config|ef_construct|hnsw_ef|efConstruction|ef_construction|maxConnections|nprobe|nlist|ef_search|efSearch|num_candidates|probes|search_kwargs)\b|\bnamespace\s*[:=]|\.namespace\(|\bquery_filter\b|\bfilter\s*[:=]|\bwhere\s*[:=(]|\bWHERE\b|\bnormaliz\w*|\bl2_normalize\b' "${VEC[@]}"
g '§3 embedding models and calls'
r '\b(?:text-embedding-[\w.-]+|embed-(?:english|multilingual)[\w.-]*|voyage-[\w.-]+|nomic-embed[\w.-]*|bge-[\w.-]+|gemini-embedding-[\w.-]+|all-MiniLM[\w.-]*)\b|\bembeddings\.create\s*\(|\bembedMany\s*\(|\b(?:OpenAI|HuggingFace|Bedrock|Cohere|Voyage)Embeddings\b|\bembed_(?:documents|query)\s*\(' "${X[@]}" "${TN[@]}" .
g '§3 embedding calls in the inventory'
site '$6=="embed"' '$5"\tmodel="$8'
g '§5 writes and deletes in the store files'
r '\b(?:upsert|add_documents|add_texts|delete|deleteMany|delete_points|delete_documents|remove_ids|insert)\w*\s*\(|\bDELETE\s+FROM\b|\bREINDEX\b' "${VEC[@]}"
g '§5 deletes and revokes of the source'
if [ "${VEC[0]}" != /dev/null ]; then r '(?i)\b(?:delete|remove|purge|archive|revoke|unshare)\w*(?:document|doc|file|article|page|attachment|note|chunk)s?\b\s*\(' "${X[@]}" "${TN[@]}" .; fi
g ''
exit $RC
