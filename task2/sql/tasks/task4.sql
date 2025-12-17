-- Task 4: Hierarchical search with boolean operators

-- With full-text index
SELECT 'With full-text index' as approach;

EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)
SELECT 
    title,
    author,
    ts_rank(search_vector, query) as rank
FROM 
    books,
    to_tsquery('english', '(base | network) & !(machine <-> learning)') as query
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
    author
FROM 
    books
WHERE 
    (LOWER(content) LIKE '%base%' OR LOWER(content) LIKE '%network%')
    AND NOT (LOWER(content) LIKE '%machine%' AND LOWER(content) LIKE '%learning%')
LIMIT 10;