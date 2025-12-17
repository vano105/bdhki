#!/bin/bash
# Скрипт для установки зависимостей и запуска Desbordante

echo "=== Установка и запуск Desbordante (Python) ==="

# Проверка наличия Python
if ! command -v python3 &> /dev/null; then
    echo "❌ Python 3 не установлен!"
    echo "Установите Python 3.8 или выше"
    exit 1
fi

echo "✓ Python найден: $(python3 --version)"

# Проверка наличия pip
if ! command -v pip3 &> /dev/null; then
    echo "❌ pip3 не установлен!"
    echo "Установите pip: sudo apt install python3-pip"
    exit 1
fi

echo "✓ pip найден"

# Создание виртуального окружения (опционально, но рекомендуется)
echo ""
read -p "Создать виртуальное окружение? (y/n): " create_venv

if [ "$create_venv" = "y" ] || [ "$create_venv" = "Y" ]; then
    echo "=== Создание виртуального окружения ==="
    python3 -m venv desbordante_env
    source desbordante_env/bin/activate
    echo "✓ Виртуальное окружение создано и активировано"
fi

# Установка зависимостей
echo ""
echo "=== Установка зависимостей ==="
pip3 install --upgrade pip
pip3 install desbordante pandas

# Проверка установки
echo ""
echo "=== Проверка установки ==="
python3 -c "import desbordante; print('✓ Desbordante версия:', desbordante.__version__)"
python3 -c "import pandas; print('✓ Pandas версия:', pandas.__version__)"

# Проверка наличия CSV файлов
echo ""
echo "=== Проверка данных ==="
if [ ! -f "student_conference_polluted.csv" ]; then
    echo "⚠️  Файл student_conference_polluted.csv не найден!"
    echo "Поместите CSV файл в текущую директорию"
    exit 1
fi
echo "✓ student_conference_polluted.csv найден"

# Запуск основного скрипта
echo ""
echo "=== Запуск main.py ==="
python3 main.py

echo ""
echo "=== Готово! ==="

# Инструкции по деактивации venv
if [ "$create_venv" = "y" ] || [ "$create_venv" = "Y" ]; then
    echo ""
    echo "Для деактивации виртуального окружения выполните:"
    echo "  deactivate"
fi