-- Task 7: Aggregation search with grouping

-- With full-text index
SELECT 'With full-text index' as approach;

EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)
SELECT 
    author,
    COUNT(*) as book_count,
    SUM(ts_rank(search_vector, to_tsquery('english', 'algorithm'))) as total_rank_score
FROM 
    books
WHERE 
    search_vector @@ to_tsquery('english', 'algorithm')
    AND author IS NOT NULL
GROUP BY 
    author
ORDER BY 
    total_rank_score DESC
LIMIT 5;

-- Without full-text index
SELECT 'Without full-text index' as approach;

EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)
SELECT 
    author,
    COUNT(*) as book_count,
    SUM(
        (LENGTH(content) - LENGTH(REPLACE(LOWER(content), 'algorithm', ''))) / LENGTH('algorithm')
    ) as total_occurrences
FROM 
    books
WHERE 
    LOWER(content) LIKE '%algorithm%'
    AND author IS NOT NULL
GROUP BY 
    author
ORDER BY 
    total_occurrences DESC
LIMIT 5;