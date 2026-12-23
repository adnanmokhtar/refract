---
name: full-text-search
description: "Pattern: Full-Text Search — the engine's real text-search primitive (tsvector+GIN / MySQL FULLTEXT / external), maintained by trigger or generated column, with ranking — never LIKE '%term%' on a large table."
kind: ai-pattern
pack: database
---

# Pattern: Full-Text Search

> **Rule:** search over a large text column uses the engine's own search index, kept current by the engine, with results ranked. `LIKE '%term%'` reads every row and cannot rank.

Not needed for an exact or starts-with match on a short column (a normal index), for filters by status or date, or for a small table.

## Postgres

```sql
ALTER TABLE articles ADD COLUMN search tsvector GENERATED ALWAYS AS (
  setweight(to_tsvector('english', coalesce(title,'')), 'A') ||
  setweight(to_tsvector('english', coalesce(body,'')),  'B')) STORED;
CREATE INDEX CONCURRENTLY idx_articles_search ON articles USING GIN (search);

SELECT id, ts_rank(search, q) AS rank
FROM articles, websearch_to_tsquery('english', :term) q
WHERE search @@ q ORDER BY rank DESC, id LIMIT 20;
```

- **Kept current:** the generated column cannot go stale. Before version 12, or for several languages, a trigger. A column filled once by a backfill is the commonest fault: new rows are never found. Adding a stored column rewrites the table (`migrations.md`).
- **GIN** nearly always; GiST only for very heavy writes, with numbers.
- The language is part of the index: the query must name the same one. Use `simple` for names, codes and languages with no dictionary.
- Phrase: `phraseto_tsquery`. As you type: `to_tsquery('quic:*')`.
- **Typos, or a true "contains":** `pg_trgm` with a GIN index on the column. It serves `ILIKE '%term%'` and `ORDER BY similarity(…)`. Terms under three letters still scan.

## MySQL (InnoDB)

`FULLTEXT (title, body)` keeps itself current. `MATCH (title, body) AGAINST (:term)` is both filter and score; the column list must equal the index's.

- Words shorter than `innodb_ft_min_token_size` (3) find nothing, silently: "search is broken for two-letter codes".
- Common words are dropped by the stopword list. The "50% of rows" rule is MyISAM's, not InnoDB's.
- Boolean mode does not sort by relevance. Languages without spaces need the `ngram` parser.

SQLite: FTS5 with triggers, `bm25()`. MongoDB: a text index, or Atlas Search.

## When to leave the database

Only for a named need it cannot meet: tuned relevance and synonyms, counts by category over millions, typo-tolerant search as you type at scale, or search load that hurts orders. The price is a second store, a feed that can fall behind, and rebuilds. "It will be faster" is not a need. Nor is "we have no Elasticsearch" a reason to scan 50 million rows.

## Check in review

Leading wildcard on a growing table (`query-shape-scan` §4) · no index for the search expression (`index-coverage-scan` §6) · results with no rank · a search column with no generated clause and no trigger · tenant filter missing beside the match.
