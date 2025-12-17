#!/bin/bash
# Скрипт для выполнения домашнего задания по индексам

echo "=== Создание базы данных и выполнение ДЗ ==="

# 1. Создаем базу данных (если не существует)
sudo -u postgres psql -c "CREATE DATABASE task5_indexes;" 2>/dev/null || echo "База уже существует"

# 2. Запускаем домашнее задание
echo "=== Запуск домашнего задания ==="
sudo -u postgres psql -d task5_indexes -f main.sql

echo "=== Готово! ==="