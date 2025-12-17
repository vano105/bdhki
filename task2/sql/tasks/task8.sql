-- Task 8: Multilingual morphological differences

-- With full-text index
SELECT 'With full-text index (English)' as approach;

EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)
SELECT 
    language_code,
    title,
    author,
    ts_rank(search_vector, query) as rank
FROM 
    books,
    to_tsquery('english', 'respect') as query
WHERE 
    search_vector @@ query
    AND language_code = 'en'
ORDER BY 
    rank DESC;

-- Without full-text index
SELECT 'Without full-text index' as approach;

EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)
SELECT 
    language_code,
    title,
    author,
    (LENGTH(content) - LENGTH(REPLACE(LOWER(content), 'respect', ''))) / LENGTH('respect') as occurrence_count
FROM 
    books
WHERE 
    language_code = 'en' 
    AND LOWER(content) LIKE '%respect%'
ORDER BY 
    occurrence_count DESC;