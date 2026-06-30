#!/bin/bash
set -e

# =============================================
# Collabix Quick Deploy
# Один скрипт для полного деплоя с нуля
# =============================================

SERVER_IP="${1:-93.152.217.88}"
DOMAIN="clb.igor-pavlov.ru"

echo "🚀 Collabix Quick Deploy"
echo "========================"
echo "Server: $SERVER_IP"
echo "Domain: $DOMAIN"
echo ""

# Проверяем что мы на сервере
if [ "$(hostname -I | awk '{print $1}')" != "$SERVER_IP" ]; then
    echo "⚠️  Этот скрипт нужно запускать на сервере $SERVER_IP"
    echo ""
    echo "Подключитесь к серверу:"
    echo "  ssh root@$SERVER_IP"
    echo ""
    echo "Затем запустите:"
    echo "  curl -sSL https://raw.githubusercontent.com/your-repo/collabix/main/deploy/scripts/quick-deploy.sh | bash"
    exit 1
fi

echo "📦 Шаг 1: Обновление системы..."
apt update && apt upgrade -y

echo "🐳 Шаг 2: Установка Docker..."
if ! command -v docker &> /dev/null; then
    curl -fsSL https://get.docker.com | bash
fi
apt install -y docker-compose-plugin git

echo "🔒 Шаг 3: Настройка файрвола..."
ufw --force reset
ufw default deny incoming
ufw default allow outgoing
ufw allow ssh
ufw allow http
ufw allow https
ufw --force enable

echo "📁 Шаг 4: Подготовка директорий..."
mkdir -p /opt/collabix
cd /opt/collabix

echo "📥 Шаг 5: Клонирование репозитория..."
if [ -d ".git" ]; then
    git pull origin main
else
    git clone https://github.com/your-username/collabix.git .
fi

echo "⚙️ Шаг 6: Настройка окружения..."
cd deploy

if [ ! -f ".env.production" ]; then
    cp .env.production.example .env.production
    
    # Генерируем секреты
    SECRET_KEY=$(openssl rand -hex 64)
    DB_PASSWORD=$(openssl rand -base64 32 | tr -d '/+=')
    
    sed -i "s/your_secret_key_base_here_generate_with_rails_secret/$SECRET_KEY/" .env.production
    sed -i "s/your_secure_password_here/$DB_PASSWORD/g" .env.production
    
    echo ""
    echo "⚠️  ВАЖНО: Отредактируйте .env.production"
    echo "   Добавьте TELEGRAM_BOT_TOKEN и другие настройки"
    echo ""
    read -p "Нажмите Enter после редактирования .env.production..." 
fi

echo "🔐 Шаг 7: Получение SSL сертификата..."
chmod +x scripts/*.sh

# Временная конфигурация без SSL
cp nginx/sites/collabix-initial.conf nginx/sites/collabix.conf

# Запускаем сервисы
docker compose up -d db redis
sleep 10
docker compose up -d app nginx

# Ждем запуска
sleep 5

# Получаем сертификат
docker compose run --rm certbot certonly \
    --webroot \
    --webroot-path=/var/www/certbot \
    --email admin@$DOMAIN \
    --agree-tos \
    --no-eff-email \
    -d $DOMAIN \
    -d www.$DOMAIN \
    -d api.$DOMAIN

# Включаем полную конфигурацию
cp nginx/sites/collabix.conf.ssl nginx/sites/collabix.conf 2>/dev/null || true

echo "🗄️ Шаг 8: Настройка базы данных..."
docker compose restart nginx
docker compose exec -T app rails db:prepare
docker compose exec -T app rails db:seed

# Запускаем sidekiq
docker compose up -d sidekiq

echo ""
echo "✅ Деплой завершен!"
echo ""
echo "🔗 Ваши ссылки:"
echo "   🌐 Сайт:    https://$DOMAIN"
echo "   📚 API:     https://$DOMAIN/api/v1/"
echo "   📖 Swagger: https://$DOMAIN/api-docs"
echo "   👤 Admin:   https://$DOMAIN/admin"
echo ""
echo "📊 Статус сервисов:"
docker compose ps
