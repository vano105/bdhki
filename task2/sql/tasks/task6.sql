-- Task 6: Context highlighting search

-- With full-text index and ts_headline
SELECT 'With full-text index and ts_headline' as approach;

EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)
SELECT 
    title,
    author,
    ts_headline(
        'english', 
        content, 
        to_tsquery('english', 'math'),
        'StartSel = <mark>, StopSel = </mark>, MaxWords=50, MinWords=20'
    ) as highlighted_content
FROM 
    books
WHERE 
    search_vector @@ to_tsquery('english', 'math')
LIMIT 10;

-- Without full-text index
SELECT 'Without full-text index' as approach;

EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)
SELECT 
    title,
    author,
    SUBSTRING(
        content FROM 
        GREATEST(1, POSITION('math' IN LOWER(content)) - 50) 
        FOR 100
    ) as context_snippet
FROM 
    books
WHERE 
    LOWER(content) LIKE '%math%'
LIMIT 10;