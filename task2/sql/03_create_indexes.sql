-- GIN index for full-text search
CREATE INDEX IF NOT EXISTS books_search_idx ON books USING GIN (search_vector);

-- Additional indexes for optimization
CREATE INDEX IF NOT EXISTS books_gutenberg_id_idx ON books(gutenberg_id);
CREATE INDEX IF NOT EXISTS books_language_code_idx ON books(language_code);
CREATE INDEX IF NOT EXISTS books_author_idx ON books(author);
CREATE INDEX IF NOT EXISTS books_title_idx ON books(title);
CREATE INDEX IF NOT EXISTS books_content_length_idx ON books(content_length);

-- Trigram indexes for LIKE queries
CREATE INDEX IF NOT EXISTS books_content_trgm_idx ON books USING GIN (content gin_trgm_ops);
CREATE INDEX IF NOT EXISTS books_title_trgm_idx ON books USING GIN (title gin_trgm_ops);
CREATE INDEX IF NOT EXISTS books_author_trgm_idx ON books USING GIN (author gin_trgm_ops);