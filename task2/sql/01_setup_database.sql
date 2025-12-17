-- Setup Database and User
CREATE DATABASE gutenberg_search;

-- Connect to the new database
\c gutenberg_search;

-- Create extensions
CREATE EXTENSION IF NOT EXISTS pg_trgm;
CREATE EXTENSION IF NOT EXISTS btree_gin;

-- Create user (commented out - usually created externally)
-- CREATE USER gutenberg_user WITH PASSWORD 'your_secure_password_123';
-- GRANT ALL PRIVILEGES ON DATABASE gutenberg_search TO gutenberg_user;