#!/bin/bash
set -e

# =============================================
# Collabix Deploy Script
# =============================================

DEPLOY_DIR="/opt/collabix"
REPO_URL="https://github.com/your-username/collabix.git"  # Замените на ваш репозиторий

echo "🚀 Начинаем деплой Collabix..."

# Переходим в директорию деплоя
cd $DEPLOY_DIR

# Если репозиторий существует - обновляем, иначе клонируем
if [ -d ".git" ]; then
    echo "📥 Обновляем код..."
    git fetch origin
    git reset --hard origin/main
else
    echo "📦 Клонируем репозиторий..."
    git clone $REPO_URL .
fi

# Переходим в папку deploy
cd deploy

# Проверяем наличие .env.production
if [ ! -f ".env.production" ]; then
    echo "❌ Файл .env.production не найден!"
    echo "   Скопируйте .env.production.example в .env.production и заполните значения"
    exit 1
fi

# Собираем и запускаем контейнеры
echo "🐳 Собираем Docker образы..."
docker compose build --no-cache

echo "🔄 Перезапускаем сервисы..."
docker compose down
docker compose up -d

# Ждем запуска базы данных
echo "⏳ Ждем готовности базы данных..."
sleep 10

# Выполняем миграции
echo "🗄️ Выполняем миграции..."
docker compose exec -T app rails db:migrate

# Seed данных (только если база пустая)
echo "🌱 Проверяем seed данные..."
docker compose exec -T app rails db:seed

# Компилируем Swagger
echo "📚 Компилируем API документацию..."
docker compose exec -T app rails swagger:compile || true

# Очищаем старые образы
echo "🧹 Очищаем старые Docker образы..."
docker image prune -f

echo "✅ Деплой завершен!"
echo ""
echo "📊 Статус сервисов:"
docker compose ps

echo ""
echo "🔗 Ссылки:"
echo "   API:    https://clb.igor-pavlov.ru/api/v1/"
echo "   Swagger: https://clb.igor-pavlov.ru/api-docs"
echo "   Admin:  https://clb.igor-pavlov.ru/admin"
