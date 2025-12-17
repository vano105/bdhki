#!/bin/bash
# Скрипт настройки и выполнения домашнего задания

echo "=== Создание базы данных и выполнение ДЗ ==="

# 1. Создаем базу данных (если не существует)
sudo -u postgres psql -c "CREATE DATABASE task4_db;" 2>/dev/null || echo "База уже существует или другая ошибка"

# 2. Включаем расширение PostGIS
sudo -u postgres psql -d task4_db -c "CREATE EXTENSION IF NOT EXISTS postgis;"

# 3. Запускаем ДЗ
echo "=== Запуск домашнего задания ==="
sudo -u postgres psql -d task4_db -f main.sql

echo "=== Готово! ==="