#!/bin/bash

# Full benchmark runner script
set -e

echo "=== Gutenberg Full-Text Search Benchmark ==="
echo "Starting at: $(date)"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Get the project root directory (where venv is located)
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_ROOT"

print_status "Project root: $PROJECT_ROOT"

# Check if we're in the right directory
if [ ! -f "config/database.conf" ]; then
    print_error "config/database.conf not found. Please check project structure."
    exit 1
fi

# Activate virtual environment
if [ -f "venv/bin/activate" ]; then
    source venv/bin/activate
    print_status "Virtual environment activated"
else
    print_error "Virtual environment not found at: $PROJECT_ROOT/venv"
    print_error "Please create it with: python3 -m venv venv"
    exit 1
fi

# Step 1: Database setup
print_status "Step 1: Setting up database..."
if ! sudo -u postgres psql -c "\l" | grep -q gutenberg_search; then
    print_status "Creating database..."
    sudo -u postgres psql -f sql/01_setup_database.sql
else
    print_warning "Database already exists, skipping creation"
fi

# Step 2: Create tables
print_status "Step 2: Creating tables..."
psql -d gutenberg_search -U vano -f sql/02_create_tables.sql

# Step 3: Check if we have data
print_status "Step 3: Checking data..."
BOOK_COUNT=$(psql -d gutenberg_search -U vano -t -c "SELECT COUNT(*) FROM books;" | tr -d ' ')

if [ "$BOOK_COUNT" -eq "0" ]; then
    print_status "No data found, loading books..."
    python scripts/load_data.py
else
    print_warning "Database already contains $BOOK_COUNT books, skipping data load"
fi

# Step 4: Create indexes
print_status "Step 4: Creating indexes..."
psql -d gutenberg_search -U vano -f sql/03_create_indexes.sql

# Step 5: Run benchmark
print_status "Step 5: Running benchmark..."
python scripts/bench.py

# Step 6: Display results
print_status "Step 6: Benchmark complete!"
echo ""
echo "=== Results Summary ==="
if [ -f "results/benchmark_results.md" ]; then
    tail -n +8 results/benchmark_results.md | head -n 20
    echo ""
    echo "Full results available in:"
    echo "  - results/benchmark_results.md"
    echo "  - results/benchmark_results.json"
else
    print_error "Results file not found!"
fi

echo ""
echo "Benchmark finished at: $(date)"