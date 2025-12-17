-- Task 3: Field priorities with weights

-- With full-text index and custom weights
SELECT 'With full-text index and custom weights' as approach;

EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)
SELECT 
    title,
    author,
    ts_rank('{0.8, 0.6, 0.4, 0.2}', search_vector, query) as custom_rank,
    ts_rank(search_vector, query) as default_rank
FROM 
    books,
    to_tsquery('english', 'revolution') as query
WHERE 
    search_vector @@ query
ORDER BY 
    custom_rank DESC
LIMIT 10;

-- Without full-text index
SELECT 'Without full-text index' as approach;

EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)
SELECT 
    title,
    author,
    CASE 
        WHEN LOWER(title) LIKE '%revolution%' THEN 3
        WHEN LOWER(author) LIKE '%revolution%' THEN 2
        WHEN LOWER(content) LIKE '%revolution%' THEN 1
        ELSE 0
    END as priority_score
FROM 
    books
WHERE 
    LOWER(title) LIKE '%revolution%'
    OR LOWER(author) LIKE '%revolution%'
    OR LOWER(content) LIKE '%revolution%'
ORDER BY 
    priority_score DESC
LIMIT 10;