---
name: full-text-search
description: "Text search inside the database: a tsvector column with GIN, pg_trgm for contains and typos, MySQL FULLTEXT and its silent limits, and when a separate search engine is worth its price."
kind: ai-pattern
pack: database
---

# Pattern: Full-Text Search

> **Rule:** search over a large text column uses the engine's own search index, kept current by the engine, with results ranked. `LIKE '%term%'` reads every row and cannot rank.

## Postgres

```sql
ALTER TABLE articles ADD COLUMN search tsvector GENERATED ALWAYS AS (
  setweight(to_tsvector('english', coalesce(title,'')), 'A') ||
  setweight(to_tsvector('english', coalesce(body,'')),  'B')) STORED;  -- rewrites the table: migrations.md
CREATE INDEX CONCURRENTLY idx_articles_search ON articles USING GIN (search);
```

- A column filled once by a backfill, with no generated clause and no trigger, never finds new rows: the commonest fault.
- The query names the same language as the index. `simple` for names, codes and languages with no dictionary. User text goes through `websearch_to_tsquery`; `to_tsquery` errors on it.
- **Typos, or a true "contains":** `pg_trgm` with a GIN index serves `ILIKE '%term%'` and similarity. Terms under three letters still scan.

## MySQL (InnoDB)

`MATCH (title, body) AGAINST (:term)`; the column list must equal the `FULLTEXT` index's.

- Words shorter than `innodb_ft_min_token_size` (3) find nothing, silently: "search is broken for two-letter codes".
- Stopwords are dropped. The "50% of rows" rule is MyISAM's, not InnoDB's.
- Boolean mode does not sort by relevance. Languages without spaces need the `ngram` parser.

## When to leave the database

Only for a named need it cannot meet: tuned relevance and synonyms, counts by category over millions, typo-tolerant search as you type at scale, or search load that hurts other work. The price is a second store and a feed that can fall behind. The tenant filter goes beside the match in either.
