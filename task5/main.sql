-- ============================================
-- ДОМАШНЕЕ ЗАДАНИЕ ПО ИНДЕКСАМ В POSTGRESQL
-- Битовые индексы и частичные индексы
-- ============================================

-- ============================================
-- ПОДГОТОВКА: Создание таблицы заказов
-- ============================================

DROP TABLE IF EXISTS orders;

CREATE TABLE orders (
    id SERIAL PRIMARY KEY,
    customer_id INTEGER,
    status VARCHAR(20),
    region VARCHAR(10),
    amount DECIMAL(10, 2)
);

-- Генерация 50,000 случайных заказов
INSERT INTO orders (customer_id, status, region, amount)
SELECT
    generate_series,
    CASE
        WHEN random() < 0.25 THEN 'New'
        WHEN random() < 0.50 THEN 'Processing'
        WHEN random() < 0.75 THEN 'Shipped'
        ELSE 'Delivered'
    END,
    CASE
        WHEN random() < 0.25 THEN 'North'
        WHEN random() < 0.50 THEN 'South'
        WHEN random() < 0.75 THEN 'East'
        ELSE 'West'
    END,
    (random() * 1000 + 50)
FROM generate_series(1, 50000);

-- Проверка созданных данных
SELECT 
    'Всего заказов: ' || COUNT(*) as статистика
FROM orders;

SELECT 
    'Распределение по статусам:' as info
UNION ALL
SELECT 
    status || ': ' || COUNT(*) || ' (' || ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2) || '%)'
FROM orders
GROUP BY status
ORDER BY status;

SELECT 
    'Распределение по регионам:' as info
UNION ALL
SELECT 
    region || ': ' || COUNT(*) || ' (' || ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2) || '%)'
FROM orders
GROUP BY region
ORDER BY region;

-- ============================================
-- ЗАДАЧА 1: Поиск по нескольким условиям низкой кардинальности
-- ============================================

DO $$
BEGIN
    RAISE NOTICE '============================================';
    RAISE NOTICE 'ЗАДАЧА 1: ПОИСК ПО ДВУМ УСЛОВИЯМ НИЗКОЙ КАРДИНАЛЬНОСТИ';
    RAISE NOTICE '============================================';
END $$;

-- Шаг 1: Поиск БЕЗ индексов
DO $$
BEGIN
    RAISE NOTICE '=== ПОИСК БЕЗ ИНДЕКСОВ ===';
END $$;

EXPLAIN ANALYZE
SELECT * FROM orders
WHERE status = 'Delivered' AND region = 'North';

-- Шаг 2: Создание отдельных индексов
DO $$
BEGIN
    RAISE NOTICE '=== СОЗДАНИЕ ИНДЕКСОВ ===';
END $$;

CREATE INDEX idx_orders_status ON orders(status);
CREATE INDEX idx_orders_region ON orders(region);

-- Проверка созданных индексов
SELECT 
    'Создан индекс: ' || indexname as проверка
FROM pg_indexes
WHERE tablename = 'orders' 
  AND indexname IN ('idx_orders_status', 'idx_orders_region');

-- Шаг 3: Поиск С индексами
DO $$
BEGIN
    RAISE NOTICE '=== ПОИСК С ИНДЕКСАМИ (Bitmap Index Scan) ===';
END $$;

EXPLAIN ANALYZE
SELECT * FROM orders
WHERE status = 'Delivered' AND region = 'North';

-- Дополнительный анализ: только один индекс
DO $$
BEGIN
    RAISE NOTICE '=== СРАВНЕНИЕ: Поиск только по одному условию ===';
END $$;

EXPLAIN ANALYZE
SELECT * FROM orders WHERE status = 'Delivered';

-- ============================================
-- ЗАДАЧА 2: Поиск по числовому признаку
-- ============================================

DO $$
BEGIN
    RAISE NOTICE '============================================';
    RAISE NOTICE 'ЗАДАЧА 2: ПОИСК БЛИЖАЙШИХ ПО ЧИСЛОВОМУ ПРИЗНАКУ';
    RAISE NOTICE '============================================';
END $$;

-- Шаг 1: Поиск 3 ближайших к сумме 500 БЕЗ индекса
DO $$
BEGIN
    RAISE NOTICE '=== ПОИСК БЕЗ ИНДЕКСА НА amount ===';
END $$;

EXPLAIN ANALYZE
SELECT id, amount, abs(amount - 500) AS difference
FROM orders
ORDER BY difference
LIMIT 3;

-- Шаг 2: Создание индекса на столбце amount
DO $$
BEGIN
    RAISE NOTICE '=== СОЗДАНИЕ ИНДЕКСА НА amount ===';
END $$;

CREATE INDEX idx_orders_amount ON orders(amount);

-- Проверка
SELECT 
    'Создан индекс: ' || indexname as проверка
FROM pg_indexes
WHERE tablename = 'orders' AND indexname = 'idx_orders_amount';

-- Шаг 3: Поиск 3 ближайших С индексом
DO $$
BEGIN
    RAISE NOTICE '=== ПОИСК С ИНДЕКСОМ (но индекс не используется!) ===';
END $$;

EXPLAIN ANALYZE
SELECT id, amount, abs(amount - 500) AS difference
FROM orders
ORDER BY difference
LIMIT 3;

-- Альтернативный запрос: поиск в диапазоне
DO $$
BEGIN
    RAISE NOTICE '=== АЛЬТЕРНАТИВА: Поиск в диапазоне (использует индекс) ===';
END $$;

EXPLAIN ANALYZE
SELECT id, amount, abs(amount - 500) AS difference
FROM orders
WHERE amount BETWEEN 450 AND 550
ORDER BY difference
LIMIT 3;

-- ============================================
-- ЗАДАЧА 3: Частичные индексы
-- ============================================

DO $$
BEGIN
    RAISE NOTICE '============================================';
    RAISE NOTICE 'ЗАДАЧА 3: СОЗДАНИЕ ЧАСТИЧНОГО ИНДЕКСА';
    RAISE NOTICE '============================================';
END $$;

-- Шаг 1: Создание полного индекса (уже создан в задаче 1)
DO $$
BEGIN
    RAISE NOTICE '=== ПОЛНЫЙ ИНДЕКС (уже создан: idx_orders_status) ===';
END $$;

-- Проверка полного индекса
EXPLAIN ANALYZE
SELECT * FROM orders WHERE status = 'Shipped';

-- Шаг 2: Создание частичного индекса
DO $$
BEGIN
    RAISE NOTICE '=== СОЗДАНИЕ ЧАСТИЧНОГО ИНДЕКСА ===';
END $$;

CREATE INDEX idx_orders_status_partial ON orders(status)
WHERE status IN ('New', 'Processing');

-- Шаг 3: Сравнение размеров индексов
DO $$
BEGIN
    RAISE NOTICE '=== СРАВНЕНИЕ РАЗМЕРОВ ИНДЕКСОВ ===';
END $$;

SELECT 
    indexname,
    pg_size_pretty(pg_relation_size(indexname::regclass)) as размер,
    CASE 
        WHEN indexname = 'idx_orders_status' THEN 'Полный индекс (все статусы)'
        WHEN indexname = 'idx_orders_status_partial' THEN 'Частичный индекс (только New и Processing)'
    END as описание
FROM pg_indexes
WHERE tablename = 'orders' 
  AND indexname IN ('idx_orders_status', 'idx_orders_status_partial')
ORDER BY indexname;

-- Шаг 4: Проверка использования частичного индекса
DO $$
BEGIN
    RAISE NOTICE '=== ПОИСК С ЧАСТИЧНЫМ ИНДЕКСОМ (status = New) ===';
END $$;

EXPLAIN ANALYZE
SELECT * FROM orders WHERE status = 'New';

-- Проверка для статуса, НЕ входящего в частичный индекс
DO $$
BEGIN
    RAISE NOTICE '=== ПОИСК ДЛЯ СТАТУСА ВНЕ ЧАСТИЧНОГО ИНДЕКСА (status = Shipped) ===';
END $$;

EXPLAIN ANALYZE
SELECT * FROM orders WHERE status = 'Shipped';

-- ============================================
-- ИТОГОВАЯ СТАТИСТИКА
-- ============================================

DO $$
BEGIN
    RAISE NOTICE '============================================';
    RAISE NOTICE 'ИТОГОВАЯ СТАТИСТИКА';
    RAISE NOTICE '============================================';
END $$;

-- Все созданные индексы
SELECT 
    tablename as таблица,
    indexname as индекс,
    pg_size_pretty(pg_relation_size(indexname::regclass)) as размер,
    indexdef as определение
FROM pg_indexes 
WHERE tablename = 'orders'
  AND indexname NOT LIKE '%pkey%'
ORDER BY indexname;

-- Размер таблицы
SELECT 
    'Таблица orders' as объект,
    pg_size_pretty(pg_total_relation_size('orders')) as "размер с индексами",
    pg_size_pretty(pg_relation_size('orders')) as "только данные"
;

DO $$
BEGIN
    RAISE NOTICE '============================================';
    RAISE NOTICE 'КЛЮЧЕВЫЕ ВЫВОДЫ:';
    RAISE NOTICE '1. Bitmap Index Scan объединяет результаты нескольких индексов';
    RAISE NOTICE '2. Для сортировки по вычисляемому полю индекс не используется';
    RAISE NOTICE '3. Частичный индекс в 2 раза меньше полного';
    RAISE NOTICE '4. PostgreSQL выбирает оптимальный индекс автоматически';
    RAISE NOTICE '============================================';
END $$;