#!/bin/bash
set -e

# =============================================
# Collabix Initial Server Setup
# Запускать на чистом сервере Ubuntu 22.04+
# =============================================

echo "🔧 Начинаем настройку сервера для Collabix..."

# Обновляем систему
echo "📦 Обновляем систему..."
apt update && apt upgrade -y

# Устанавливаем необходимые пакеты
echo "📦 Устанавливаем базовые пакеты..."
apt install -y \
    curl \
    git \
    htop \
    ufw \
    fail2ban \
    ca-certificates \
    gnupg \
    lsb-release

# Устанавливаем Docker
echo "🐳 Устанавливаем Docker..."
if ! command -v docker &> /dev/null; then
    curl -fsSL https://get.docker.com -o get-docker.sh
    sh get-docker.sh
    rm get-docker.sh
    
    # Добавляем текущего пользователя в группу docker
    usermod -aG docker $USER
fi

# Устанавливаем Docker Compose
echo "🐳 Проверяем Docker Compose..."
docker compose version || {
    echo "Docker Compose plugin не найден, устанавливаем..."
    apt install -y docker-compose-plugin
}

# Настраиваем файрвол
echo "🔒 Настраиваем файрвол..."
ufw default deny incoming
ufw default allow outgoing
ufw allow ssh
ufw allow http
ufw allow https
ufw --force enable

# Настраиваем fail2ban
echo "🛡️ Настраиваем fail2ban..."
systemctl enable fail2ban
systemctl start fail2ban

# Создаем директорию для приложения
echo "📁 Создаем директории..."
mkdir -p /opt/collabix
mkdir -p /opt/collabix/deploy/certbot/conf
mkdir -p /opt/collabix/deploy/certbot/www

# Настраиваем swap (если мало RAM)
echo "💾 Проверяем swap..."
if [ ! -f /swapfile ]; then
    fallocate -l 2G /swapfile
    chmod 600 /swapfile
    mkswap /swapfile
    swapon /swapfile
    echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi

echo ""
echo "✅ Базовая настройка сервера завершена!"
echo ""
echo "📋 Следующие шаги:"
echo "   1. Настройте DNS запись для clb.igor-pavlov.ru -> IP сервера"
echo "   2. Скопируйте код в /opt/collabix"
echo "   3. Настройте .env.production"
echo "   4. Получите SSL сертификат (см. scripts/ssl-init.sh)"
echo "   5. Запустите деплой (./scripts/deploy.sh)"
