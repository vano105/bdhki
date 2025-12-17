-- ============================================
-- ДОМАШНЕЕ ЗАДАНИЕ ПО ПРОСТРАНСТВЕННЫМ ИНДЕКСАМ
-- ============================================

-- Проверяем наличие расширения PostGIS
CREATE EXTENSION IF NOT EXISTS postgis;

-- ============================================
-- ЧАСТЬ 1: Поиск кафе в прямоугольнике
-- ============================================

-- 1. Создание таблицы кафе
DROP TABLE IF EXISTS cafes CASCADE;
CREATE TABLE cafes (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100),
    geom GEOMETRY(Point, 4326)
);

-- 2. Генерация 50,000 случайных кафе в пределах Москвы
INSERT INTO cafes (name, geom)
SELECT
    'Кафе_' || generate_series,
    ST_SetSRID(ST_MakePoint(
        37.3 + random() * 0.6,  -- долгота: 37.3–37.9
        55.6 + random() * 0.4   -- широта: 55.6–56.0
    ), 4326)
FROM generate_series(1, 50000);

-- Выводим количество созданных записей
SELECT 'Создано кафе: ' || COUNT(*) || ' записей' FROM cafes;

-- 3. Поиск без индекса (запоминаем время выполнения)
DO $$
BEGIN
    RAISE NOTICE '=== ПОИСК БЕЗ ИНДЕКСА ===';
END $$;

EXPLAIN ANALYZE
SELECT * FROM cafes
WHERE geom && ST_MakeEnvelope(37.5, 55.6, 37.7, 55.8, 4326);

-- 4. Создание GiST-индекса на таблице cafes
DO $$
BEGIN
    RAISE NOTICE '=== СОЗДАНИЕ GIST-ИНДЕКСА ===';
END $$;

CREATE INDEX cafes_geom_gist_idx ON cafes USING GIST(geom);

-- Проверяем создание индекса
SELECT 'Индекс создан: ' || indexname as проверка_индекса
FROM pg_indexes
WHERE tablename = 'cafes' AND indexdef LIKE '%geom%';

-- 5. Поиск с индексом
DO $$
BEGIN
    RAISE NOTICE '=== ПОИСК С ИНДЕКСОМ ===';
END $$;

EXPLAIN ANALYZE
SELECT * FROM cafes
WHERE geom && ST_MakeEnvelope(37.5, 55.6, 37.7, 55.8, 4326);

-- ============================================
-- ЧАСТЬ 2: Поиск ближайших объектов (KNN)
-- ============================================

DO $$
BEGIN
    RAISE NOTICE '=== ЧАСТЬ 2: ПОИСК БЛИЖАЙШИХ ОБЪЕКТОВ (KNN) ===';
END $$;

-- 1. Проверка данных
SELECT 'Всего кафе в таблице: ' || COUNT(*) as проверка_данных FROM cafes;

-- 2. KNN-запрос для поиска 3 ближайших кафе к точке
DO $$
BEGIN
    RAISE NOTICE '=== KNN-ПОИСК 3 БЛИЖАЙШИХ КАФЕ ===';
END $$;

EXPLAIN ANALYZE
SELECT 
    name,
    ST_Distance(geom, ST_SetSRID(ST_MakePoint(37.617, 55.751), 4326)) as distance_метры,
    ST_AsText(geom) as координаты
FROM cafes
ORDER BY geom <-> ST_SetSRID(ST_MakePoint(37.617, 55.751), 4326)
LIMIT 3;

-- ============================================
-- ЧАСТЬ 3: Частичные индексы для зданий
-- ============================================

DO $$
BEGIN
    RAISE NOTICE '=== ЧАСТЬ 3: ЧАСТИЧНЫЕ ИНДЕКСЫ ДЛЯ ЗДАНИЙ ===';
END $$;

-- 1. Создание таблицы зданий
DROP TABLE IF EXISTS buildings CASCADE;
CREATE TABLE buildings (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100),
    is_historic BOOLEAN,
    geom GEOMETRY(Polygon, 4326)
);

-- 2. Генерация 20,000 зданий (10% исторических)
INSERT INTO buildings (name, is_historic, geom)
SELECT
    'Здание_' || generate_series,
    (random() < 0.1),  -- 10% зданий исторические
    ST_SetSRID(ST_Buffer(
        ST_MakePoint(
            37.3 + random() * 0.6,  -- случайное положение
            55.6 + random() * 0.4
        ),
        0.0005 + random() * 0.001   -- случайный размер
    ), 4326)
FROM generate_series(1, 20000);

-- Проверяем распределение зданий
SELECT 
    'Исторических зданий: ' || COUNT(*) FILTER (WHERE is_historic = true) ||
    ', обычных: ' || COUNT(*) FILTER (WHERE is_historic = false) as статистика
FROM buildings;

-- 3. Создание полного пространственного индекса
DO $$
BEGIN
    RAISE NOTICE '=== СОЗДАНИЕ ПОЛНОГО ИНДЕКСА ДЛЯ ЗДАНИЙ ===';
END $$;

CREATE INDEX buildings_geom_gist_idx ON buildings USING GIST(geom);

-- 4. Создание частичного пространственного индекса
DO $$
BEGIN
    RAISE NOTICE '=== СОЗДАНИЕ ЧАСТИЧНОГО ИНДЕКСА (ТОЛЬКО ИСТОРИЧЕСКИЕ) ===';
END $$;

CREATE INDEX buildings_historic_geom_gist_idx ON buildings USING GIST(geom)
WHERE is_historic = true;

-- 5. Сравнение размеров индексов
DO $$
BEGIN
    RAISE NOTICE '=== СРАВНЕНИЕ РАЗМЕРОВ ИНДЕКСОВ ===';
END $$;

SELECT 
    'Полный индекс: ' || pg_size_pretty(pg_relation_size('buildings_geom_gist_idx')) as размер_индекса
UNION ALL
SELECT 
    'Частичный индекс: ' || pg_size_pretty(pg_relation_size('buildings_historic_geom_gist_idx')) as размер_индекса;

-- 6. Поиск исторических зданий в центре
DO $$
BEGIN
    RAISE NOTICE '=== ПОИСК ИСТОРИЧЕСКИХ ЗДАНИЙ В ЦЕНТРЕ ===';
END $$;

EXPLAIN ANALYZE
SELECT * FROM buildings
WHERE is_historic = true
  AND geom && ST_MakeEnvelope(37.5, 55.6, 37.7, 55.8, 4326);

-- ============================================
-- ИТОГОВАЯ СТАТИСТИКА
-- ============================================

DO $$
BEGIN
    RAISE NOTICE '======================================';
    RAISE NOTICE 'ИТОГОВАЯ СТАТИСТИКА';
    RAISE NOTICE '======================================';
    RAISE NOTICE '1. Таблица cafes: 50,000 записей';
    RAISE NOTICE '2. Таблица buildings: 20,000 записей';
    RAISE NOTICE '3. Созданы индексы:';
    RAISE NOTICE '   - GiST-индекс на cafes.geom';
    RAISE NOTICE '   - Полный GiST-индекс на buildings.geom';
    RAISE NOTICE '   - Частичный GiST-индекс на buildings.geom (только исторические)';
    RAISE NOTICE '4. Протестированы:';
    RAISE NOTICE '   - Поиск в прямоугольнике (с индексом и без)';
    RAISE NOTICE '   - KNN-поиск ближайших объектов';
    RAISE NOTICE '   - Частичные индексы';
    RAISE NOTICE '======================================';
END $$;

-- Выводим информацию обо всех созданных индексах
SELECT 
    tablename as таблица,
    indexname as индекс,
    pg_size_pretty(pg_relation_size(indexname::regclass)) as размер
FROM pg_indexes 
WHERE tablename IN ('cafes', 'buildings')
ORDER BY tablename, indexname;