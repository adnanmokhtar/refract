# Vector stores: where each setting lives

Name a setting in its store's own word, or the fix cannot be found. Defaults change by version: read the installed one.

| Store | Index is defined in | Recall against speed | Filter | Delete and rebuild |
|---|---|---|---|---|
| **pgvector** | a migration: `USING hnsw` or `ivfflat (col vector_<metric>_ops)`; column `vector(N)`, `halfvec(N)` | `hnsw.ef_search`, `ivfflat.probes`, per session or transaction; `hnsw.iterative_scan` from 0.8 | `WHERE`, applied after the index scan unless the scan is iterative or the table is partitioned | row delete, then `REINDEX CONCURRENTLY` |
| **Pinecone** | the create call or console; namespaces | managed | inside the search | per namespace |
| **Qdrant** | collection `hnsw_config` (`m`, `ef_construct`); payload indexes | `hnsw_ef` | aware of the filter, when the field has a payload index | point delete; optimizer |
| **Weaviate** | collection schema: `efConstruction`, `maxConnections` | `ef` | `where` | object delete |
| **Chroma** | `create_collection`: space and HNSW settings | `ef_search` | `where` on metadata | `delete` |
| **Milvus** | index params: `IVF*`, `HNSW`, `DISKANN`, `nlist` | `nprobe`, `ef` | expression | delete, then compaction |
| **OpenSearch, Elasticsearch** | mapping `knn_vector` or `dense_vector` | `ef_search`, `num_candidates` | inside the kNN clause; a filter outside it runs after | document delete; merge |
| **FAISS, LanceDB** | built in code: `IndexFlat*`, `IVF*`, `HNSW*`, `*PQ` | `nprobe`, `efSearch` | FAISS: usually the caller, afterwards | you own it all |
| **LangChain, LlamaIndex** | the store they wrap | `search_kwargs` | the wrapper's `filter` | the wrapper's `delete` |

**Read-only look at a live pgvector** (only on a database the user names, never write):

```sql
SELECT extversion FROM pg_extension WHERE extname = 'vector';
SELECT tablename, indexname, indexdef FROM pg_indexes WHERE indexdef ~* 'hnsw|ivfflat';
SELECT relname, reltuples::bigint FROM pg_class WHERE relname = '<chunks table>';
SELECT vector_dims(<col>), count(*) FROM <chunks table> TABLESAMPLE SYSTEM (1) GROUP BY 1;
```
