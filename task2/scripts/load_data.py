#!/usr/bin/env python3
"""
Data loading script for Gutenberg Project books
"""

import psycopg2
import requests
import re
import sys
import os
from typing import Optional, List, Tuple
import time
from configparser import ConfigParser

def load_config():
    """Load database configuration"""
    config = ConfigParser()
    config.read('config/database.conf')
    
    return {
        'dbname': config.get('database', 'name'),
        'user': config.get('database', 'user'),
        'password': config.get('database', 'password'),
        'host': config.get('database', 'host'),
        'port': config.get('database', 'port')
    }

def clean_gutenberg_text(content: str) -> str:
    """Clean Gutenberg text from headers and footers"""
    # Remove headers
    start_patterns = [
        r"\*\*\* START OF (THIS|THE) PROJECT GUTENBERG EBOOK.*?\*\*\*",
        r"\*\*\* START OF THIS PROJECT GUTENBERG EBOOK.*?\*\*\*",
        r"Project Gutenberg.*?EBook",
    ]
    
    for pattern in start_patterns:
        match = re.search(pattern, content, re.IGNORECASE | re.DOTALL)
        if match:
            content = content[match.end():]
            break
    
    # Remove footers
    end_patterns = [
        r"\*\*\* END OF (THIS|THE) PROJECT GUTENBERG EBOOK.*?\*\*\*",
        r"\*\*\* END OF THIS PROJECT GUTENBERG EBOOK.*?\*\*\*",
        r"End of (the )?Project Gutenberg",
    ]
    
    for pattern in end_patterns:
        match = re.search(pattern, content, re.IGNORECASE | re.DOTALL)
        if match:
            content = content[:match.start()]
            break
    
    return content.strip()

def download_gutenberg_book(gutenberg_id: int) -> Optional[str]:
    """Download book from Project Gutenberg"""
    urls = [
        f"https://www.gutenberg.org/files/{gutenberg_id}/{gutenberg_id}-0.txt",
        f"https://www.gutenberg.org/files/{gutenberg_id}/{gutenberg_id}.txt",
        f"https://www.gutenberg.org/cache/epub/{gutenberg_id}/pg{gutenberg_id}.txt",
    ]
    
    for url in urls:
        try:
            print(f"Trying URL: {url}")
            response = requests.get(url, timeout=30)
            response.raise_for_status()
            return response.text
        except requests.RequestException:
            continue
    
    print(f"Failed to download book {gutenberg_id}")
    return None

def insert_book(conn, gutenberg_id: int, title: str, author: str, language_code: str = 'en') -> bool:
    """Insert a book into the database"""
    content = download_gutenberg_book(gutenberg_id)
    if not content:
        return False
    
    cleaned_content = clean_gutenberg_text(content)
    
    if not cleaned_content or len(cleaned_content) < 1000:
        print(f"Book {gutenberg_id} content too short or empty after cleaning")
        return False
    
    try:
        with conn.cursor() as cursor:
            cursor.execute(
                """
                INSERT INTO books (gutenberg_id, title, author, language_code, content, content_length)
                VALUES (%s, %s, %s, %s, %s, %s)
                ON CONFLICT (gutenberg_id) DO NOTHING
                """,
                (gutenberg_id, title, author, language_code, cleaned_content, len(cleaned_content))
            )
        conn.commit()
        print(f"✓ Added: {title} by {author} (ID: {gutenberg_id})")
        return True
    except Exception as e:
        print(f"✗ Error inserting book {title}: {e}")
        conn.rollback()
        return False

def get_test_books() -> List[Tuple[int, str, str, str]]:
    """Get list of test books from config"""
    config = ConfigParser()
    config.read('config/database.conf')
    
    book_ids = [int(id.strip()) for id in config.get('books', 'test_books').split(',')]
    
    # Predefined book metadata
    book_metadata = {
        1342: ("Pride and Prejudice", "Jane Austen", "en"),
        84: ("Frankenstein", "Mary Shelley", "en"),
        11: ("Alice's Adventures in Wonderland", "Lewis Carroll", "en"),
        2701: ("Moby Dick", "Herman Melville", "en"),
        98: ("A Tale of Two Cities", "Charles Dickens", "en"),
        1661: ("The Adventures of Sherlock Holmes", "Arthur Conan Doyle", "en"),
        74: ("The Adventures of Tom Sawyer", "Mark Twain", "en"),
        76: ("Adventures of Huckleberry Finn", "Mark Twain", "en"),
        1080: ("A Modest Proposal", "Jonathan Swift", "en"),  # ИСПРАВЛЕНО: добавлена открывающая скобка
        43: ("The Strange Case of Dr. Jekyll and Mr. Hyde", "Robert Louis Stevenson", "en"),
    }
    
    return [(book_id, *book_metadata.get(book_id, (f"Book {book_id}", "Unknown Author", "en"))) 
            for book_id in book_ids]

def main():
    """Main function to load books into database"""
    conn = None  # Инициализируем переменную conn
    try:
        db_config = load_config()
        print("Database configuration loaded successfully")
        print(f"Connecting to: {db_config['dbname']} as {db_config['user']}")
        
        conn = psycopg2.connect(**db_config)
        print("Connected to database successfully")
        
        test_books = get_test_books()
        total_books = len(test_books)
        successful_books = 0
        
        print(f"Loading {total_books} books...")
        
        for i, book_data in enumerate(test_books, 1):
            gutenberg_id, title, author, language = book_data
            print(f"\n[{i}/{total_books}] Processing: {title}")
            
            if insert_book(conn, gutenberg_id, title, author, language):
                successful_books += 1
            
            # Small delay to be respectful to the server
            time.sleep(1)
        
        print(f"\n=== Summary ===")
        print(f"Successfully loaded: {successful_books}/{total_books} books")
        
        # Show database statistics
        with conn.cursor() as cursor:
            cursor.execute("SELECT COUNT(*) as total_books FROM books")
            total_in_db = cursor.fetchone()[0]
            print(f"Total books in database: {total_in_db}")
            
            cursor.execute("""
                SELECT 
                    pg_size_pretty(pg_total_relation_size('books')) as total_size,
                    pg_size_pretty(pg_relation_size('books')) as table_size,
                    pg_size_pretty(pg_indexes_size('books')) as index_size
            """)
            sizes = cursor.fetchone()
            print(f"Database sizes - Total: {sizes[0]}, Table: {sizes[1]}, Indexes: {sizes[2]}")
            
    except Exception as e:
        print(f"Database connection error: {e}")
        sys.exit(1)
    finally:
        if conn:
            conn.close()

if __name__ == "__main__":
    main()