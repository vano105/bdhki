-- ДОМАШНЕЕ ЗАДАНИЕ: Регулярные выражения в PostgreSQL

-- ================================================================================
-- ЗАДАЧА 1: Проверка формата телефона +7(XXX)XXX-XX-XX
-- ================================================================================

WITH phones AS (
  SELECT '+7(999)123-45-67' AS phone_number
  UNION ALL
  SELECT '8(999)123-45-67' AS phone_number
  UNION ALL
  SELECT '+7(999)1234567' AS phone_number
  UNION ALL
  SELECT '+7(123)456-78-90' AS phone_number
  UNION ALL
  SELECT '387-92-76' AS phone_number
)

SELECT
  phone_number,
  phone_number ~ '^\+7\(\d{3}\)\d{3}-\d{2}-\d{2}$' AS is_valid,
  phone_number ~ '\d{3}-\d{2}-\d{2}$' AS is_valid
FROM phones;

-- Паттерн: ^\+7\(\d{3}\)\d{3}-\d{2}-\d{2}$
-- ^ и $ - якоря начала/конца, \+7 - буквальный +7, \d{3} - 3 цифры


-- ================================================================================
-- ЗАДАЧА 2: Поиск всех email-адресов в тексте
-- ================================================================================

WITH documents AS (
  SELECT 1 AS id, 'Мой email: Test.User@example.com. Пишите!' AS content
  UNION ALL
  SELECT 2 AS id, 'Контакты: info@company.org и SUPPORT@DOMAIN.NET.' AS content
  UNION ALL
  SELECT 3 AS id, 'Здесь нет email адресов.' AS content
  UNION ALL
  SELECT 4 AS id, 'myemail@test.com' AS content
)

SELECT
  id,
  regexp_matches(content, '\b[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Za-z]{2,}\b', 'gi') AS email
FROM documents;

-- Паттерн: \b[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Za-z]{2,}\b
-- Флаги: g - все совпадения, i - игнорировать регистр


-- ================================================================================
-- ЗАДАЧА 3: Извлечение всех хештегов из текста
-- ================================================================================

WITH posts AS (
  SELECT 'Отличный день! #погода #солнце' AS post_text
  UNION ALL
  SELECT 'Изучаю #PostgreSQL и #SQL. Очень интересно!' AS post_text
)

SELECT
  regexp_matches(post_text, '#\w+', 'g') AS hashtag
FROM posts;

-- Паттерн: #\w+ где \w - буквы, цифры, подчеркивание


-- ================================================================================
-- ЗАДАЧА 4: Замена формата дат DD.MM.YYYY на YYYY-MM-DD
-- ================================================================================

WITH logs AS (
  SELECT 'Событие произошло 25.09.2025, следующее запланировано на 31.12.2025.' AS log_entry
)

SELECT
  log_entry AS original_text,
  regexp_replace(log_entry, '(\d{2})\.(\d{2})\.(\d{4})', '\3-\2-\1', 'g') AS converted_text
FROM logs;

-- Паттерн: (\d{2})\.(\d{2})\.(\d{4}) - три группы (день, месяц, год)
-- Замена: \3-\2-\1 - переставляем группы (год-месяц-день)


-- ================================================================================
-- ЗАДАЧА 5: Поиск строки с символом % с помощью LIKE
-- ================================================================================

WITH products AS (
  SELECT 'Скидка 15%' AS name
  UNION ALL
  SELECT '100% хлопок' AS name
  UNION ALL
  SELECT 'Обычный товар' AS name
)

SELECT
  name
FROM products
WHERE name LIKE '%\%%' ESCAPE '\';

-- Шаблон: %\%% где \% - экранированный символ %, ESCAPE '\' - указывает символ экранирования


-- ================================================================================
-- ДОПОЛНИТЕЛЬНЫЕ ПРИМЕРЫ
-- ================================================================================

-- Валидация ИНН и СНИЛС
WITH test_data AS (
  SELECT 'ИНН: 7707083893' AS text
  UNION ALL
  SELECT 'СНИЛС: 123-456-789 01' AS text
)
SELECT
  text,
  text ~ '\d{10}' AS has_inn_format,
  text ~ '\d{3}-\d{3}-\d{3} \d{2}' AS has_snils_format
FROM test_data;

-- Извлечение чисел
SELECT regexp_matches('Цена: 1234.56 руб., скидка: 15%', '\d+\.?\d*', 'g') AS numbers;

-- Удаление HTML-тегов
SELECT regexp_replace('<p>Привет, <b>мир</b>!</p>', '<[^>]+>', '', 'g') AS clean_text;

-- Разделение ФИО
SELECT
  (regexp_match('Иванов Иван Иванович', '(\S+)\s+(\S+)\s+(\S+)'))[1] AS surname,
  (regexp_match('Иванов Иван Иванович', '(\S+)\s+(\S+)\s+(\S+)'))[2] AS name,
  (regexp_match('Иванов Иван Иванович', '(\S+)\s+(\S+)\s+(\S+)'))[3] AS patronymic;