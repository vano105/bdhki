-- Task 1: Phrase search with different distances

-- With full-text index
SELECT 'With full-text index' as approach;

EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) 
SELECT 
    title,
    author,
    ts_rank(search_vector, query) as rank
FROM 
    books,
    to_tsquery('english', 'run <5> go') as query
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
        100.0 / (ABS(
            POSITION('run' IN LOWER(content)) - 
            POSITION('go' IN LOWER(content))
        ) + 1)
    ) as simple_rank
FROM 
    books
WHERE 
    LOWER(content) LIKE '%run%' 
    AND LOWER(content) LIKE '%go%'
    AND ABS(
        POSITION('run' IN LOWER(content)) - 
        POSITION('go' IN LOWER(content))
    ) < 500
ORDER BY 
    simple_rank DESC
LIMIT 10;