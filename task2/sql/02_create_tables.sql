-- Create books table
CREATE TABLE IF NOT EXISTS books (
    id SERIAL PRIMARY KEY,
    gutenberg_id INTEGER UNIQUE,
    title TEXT NOT NULL,
    author TEXT,
    language_code VARCHAR(10),
    content TEXT,
    content_length INTEGER,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    search_vector TSVECTOR GENERATED ALWAYS AS (
        setweight(to_tsvector('english', coalesce(title, '')), 'A') ||
        setweight(to_tsvector('english', coalesce(author, '')), 'B') ||
        setweight(to_tsvector('english', coalesce(content, '')), 'C')
    ) STORED
);

-- Create search statistics table
CREATE TABLE IF NOT EXISTS search_stats (
    id SERIAL PRIMARY KEY,
    task_name VARCHAR(100),
    approach VARCHAR(50),
    execution_time INTERVAL,
    rows_returned INTEGER,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);