#!/usr/bin/env python3
"""
Benchmarking script for full-text search tasks
"""

import psycopg2
import json
import time
import os
import sys
from datetime import datetime
from configparser import ConfigParser
from pathlib import Path

class BenchmarkRunner:
    def __init__(self, db_config):
        self.db_config = db_config
        self.results = []
        self.conn = None
        
    def connect(self):
        """Connect to database"""
        try:
            self.conn = psycopg2.connect(**self.db_config)
            return True
        except Exception as e:
            print(f"Connection error: {e}")
            return False
    
    def execute_task(self, task_file, task_name):
        """Execute a single task and measure performance"""
        if not self.conn:
            print("No database connection")
            return
        
        try:
            with open(task_file, 'r') as f:
                sql_content = f.read()
            
            # Split SQL by approach markers
            approaches = []
            current_approach = None
            current_sql = []
            
            for line in sql_content.split('\n'):
                if line.startswith('-- With') or line.startswith('-- Without'):
                    if current_approach and current_sql:
                        approaches.append((current_approach, '\n'.join(current_sql)))
                    current_approach = line.replace('-- ', '').strip()
                    current_sql = []
                else:
                    current_sql.append(line)
            
            if current_approach and current_sql:
                approaches.append((current_approach, '\n'.join(current_sql)))
            
            task_results = []
            
            for approach_name, approach_sql in approaches:
                if not approach_sql.strip():
                    continue
                    
                print(f"  Running: {approach_name}")
                
                start_time = time.time()
                
                with self.conn.cursor() as cursor:
                    try:
                        cursor.execute(approach_sql)
                        
                        # Try to get execution plan if it's an EXPLAIN query
                        if approach_sql.strip().upper().startswith('EXPLAIN'):
                            result = cursor.fetchall()
                            execution_time = self._extract_execution_time(result)
                            rows_returned = 0
                        else:
                            result = cursor.fetchall()
                            rows_returned = len(result)
                            execution_time = time.time() - start_time
                        
                        task_results.append({
                            'approach': approach_name,
                            'execution_time': execution_time,
                            'rows_returned': rows_returned,
                            'query_plan': result if 'EXPLAIN' in approach_sql else None
                        })
                        
                        print(f"    Time: {execution_time:.3f}s, Rows: {rows_returned}")
                        
                    except Exception as e:
                        print(f"    Error: {e}")
                        task_results.append({
                            'approach': approach_name,
                            'execution_time': None,
                            'rows_returned': 0,
                            'error': str(e)
                        })
                
                self.conn.commit()
            
            self.results.append({
                'task_name': task_name,
                'task_file': task_file,
                'approaches': task_results,
                'timestamp': datetime.now().isoformat()
            })
            
        except Exception as e:
            print(f"Error processing task {task_name}: {e}")
    
    def _extract_execution_time(self, explain_result):
        """Extract execution time from EXPLAIN ANALYZE result"""
        try:
            if explain_result and len(explain_result) > 0:
                # The result is in JSON format
                plan_json = json.loads(explain_result[0][0])
                execution_time = float(plan_json[0]['Plan']['Actual Total Time'])
                return execution_time
        except:
            pass
        return 0
        
    def generate_report(self):
        """Generate benchmark report"""
        # Преобразуем все объекты Path в строки для сериализации
        serializable_results = []
        for task in self.results:
            serializable_task = {
                'task_name': task['task_name'],
                'task_file': str(task['task_file']),  # Преобразуем Path в строку
                'approaches': [],
                'timestamp': task['timestamp']
            }
        
            for approach in task['approaches']:
                serializable_approach = {
                    'approach': approach['approach'],
                    'execution_time': approach['execution_time'],
                    'rows_returned': approach['rows_returned']
                }
                # Добавляем error только если он есть
                if 'error' in approach:
                    serializable_approach['error'] = approach['error']
                serializable_task['approaches'].append(serializable_approach)
        
            serializable_results.append(serializable_task)
    
        report = {
            'benchmark_date': datetime.now().isoformat(),
            'database_config': {k: v for k, v in self.db_config.items() if k != 'password'},
            'results': serializable_results
        }
    
        # Save JSON report
        os.makedirs('../results', exist_ok=True)
        with open('../results/benchmark_results.json', 'w') as f:
            json.dump(report, f, indent=2, default=str)  # Добавляем default=str для обработки несериализуемых объектов
    
        # Generate markdown report
        self._generate_markdown_report(report)
    
        return report

    def _generate_markdown_report(self, report):
        """Generate markdown format report"""
        md_content = f"""# Full-Text Search Benchmark Results

**Date**: {report['benchmark_date']}  
**Database**: {report['database_config']['dbname']}  
**Host**: {report['database_config']['host']}

## Results Summary

| Task | Approach | Execution Time (s) | Rows Returned |
|------|----------|-------------------|---------------|
"""
        
        for task in report['results']:
            for approach in task['approaches']:
                time_str = f"{approach['execution_time']:.3f}" if approach['execution_time'] else 'ERROR'
                md_content += f"| {task['task_name']} | {approach['approach']} | {time_str} | {approach['rows_returned']} |\n"
        
        md_content += "\n## Detailed Results\n"
        
        for task in report['results']:
            md_content += f"\n### {task['task_name']}\n"
            
            for approach in task['approaches']:
                md_content += f"\n**{approach['approach']}**\n"
                if approach.get('error'):
                    md_content += f"- Error: {approach['error']}\n"
                else:
                    md_content += f"- Execution Time: {approach['execution_time']:.3f}s\n"
                    md_content += f"- Rows Returned: {approach['rows_returned']}\n"
        
        with open('results/benchmark_results.md', 'w') as f:
            f.write(md_content)
    
    def close(self):
        """Close database connection"""
        if self.conn:
            self.conn.close()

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

def main():
    """Main benchmarking function"""
    print("=== Full-Text Search Benchmark ===")
    
    # Load configuration
    db_config = load_config()
    
    # Create benchmark runner
    runner = BenchmarkRunner(db_config)
    
    if not runner.connect():
        print("Failed to connect to database")
        sys.exit(1)
    
    try:
        # Get all task files
        task_files = list(Path('sql/tasks').glob('task*.sql'))
        task_files.sort()
        
        print(f"Found {len(task_files)} task files")
        
        # Run each task
        for task_file in task_files:
            task_name = task_file.stem.replace('_', ' ').title()
            print(f"\nRunning: {task_name}")
            runner.execute_task(task_file, task_name)
        
        # Generate report
        print("\nGenerating benchmark report...")
        report = runner.generate_report()
        
        print(f"\n=== Benchmark Complete ===")
        print(f"Results saved to:")
        print(f"  - results/benchmark_results.json")
        print(f"  - results/benchmark_results.md")
        
        # Print summary
        total_tasks = len(report['results'])
        successful_tasks = sum(1 for task in report['results'] 
                             if all('error' not in approach for approach in task['approaches']))
        
        print(f"Tasks: {successful_tasks}/{total_tasks} completed successfully")
        
    finally:
        runner.close()

if __name__ == "__main__":
    main()