-- Task 5: Lexical similarity search

-- With full-text index and synonyms
SELECT 'With full-text index and synonyms' as approach;

EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)
SELECT 
    title,
    author,
    ts_rank(search_vector, query) as rank
FROM 
    books,
    to_tsquery('english', 'philosophy | wisdom | knowledge | understanding') as query
WHERE 
    search_vector @@ query
ORDER BY 
    rank DESC
LIMIT 10;

-- Without full-text index
SELECT 'Without full-text index' as approach;

EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)
SELECT 
    title,
    author,
    (
        CASE WHEN LOWER(content) LIKE '%philosophy%' THEN 1 ELSE 0 END +
        CASE WHEN LOWER(content) LIKE '%wisdom%' THEN 1 ELSE 0 END +
        CASE WHEN LOWER(content) LIKE '%knowledge%' THEN 1 ELSE 0 END +
        CASE WHEN LOWER(content) LIKE '%understanding%' THEN 1 ELSE 0 END
    ) as synonym_count
FROM 
    books
WHERE 
    LOWER(content) LIKE '%philosophy%'
    OR LOWER(content) LIKE '%wisdom%'
    OR LOWER(content) LIKE '%knowledge%'
    OR LOWER(content) LIKE '%understanding%'
ORDER BY 
    synonym_count DESC
LIMIT 10;