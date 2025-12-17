-- Task 2: Morphological variations and synonyms

-- With full-text index
SELECT 'With full-text index' as approach;

EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)
SELECT 
    title,
    author,
    ts_rank(search_vector, query) as rank
FROM 
    books,
    to_tsquery('english', 'compute | calculation | algorithm') as query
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
        CASE 
            WHEN LOWER(content) LIKE '%compute%' THEN 1 ELSE 0 END +
        CASE WHEN LOWER(content) LIKE '%computes%' THEN 1 ELSE 0 END +
        CASE WHEN LOWER(content) LIKE '%computed%' THEN 1 ELSE 0 END +
        CASE WHEN LOWER(content) LIKE '%computing%' THEN 1 ELSE 0 END +
        CASE WHEN LOWER(content) LIKE '%calculation%' THEN 1 ELSE 0 END +
        CASE WHEN LOWER(content) LIKE '%calculations%' THEN 1 ELSE 0 END +
        CASE WHEN LOWER(content) LIKE '%algorithm%' THEN 1 ELSE 0 END +
        CASE WHEN LOWER(content) LIKE '%algorithms%' THEN 1 ELSE 0 END
    ) as match_count
FROM 
    books
WHERE 
    LOWER(content) LIKE '%compute%'
    OR LOWER(content) LIKE '%computes%'
    OR LOWER(content) LIKE '%computed%'
    OR LOWER(content) LIKE '%computing%'
    OR LOWER(content) LIKE '%calculation%'
    OR LOWER(content) LIKE '%calculations%'
    OR LOWER(content) LIKE '%algorithm%'
    OR LOWER(content) LIKE '%algorithms%'
ORDER BY 
    match_count DESC
LIMIT 10;