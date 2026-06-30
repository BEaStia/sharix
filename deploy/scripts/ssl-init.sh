#!/bin/bash
set -e

# =============================================
# SSL Certificate Setup with Let's Encrypt
# =============================================

DOMAIN="clb.igor-pavlov.ru"
EMAIL="admin@igor-pavlov.ru"  # Замените на ваш email

echo "🔐 Получаем SSL сертификат для $DOMAIN..."

cd /opt/collabix/deploy

# Используем начальную конфигурацию nginx без SSL
echo "📝 Настраиваем nginx без SSL..."
cp nginx/sites/collabix-initial.conf nginx/sites/collabix.conf

# Запускаем nginx
echo "🚀 Запускаем nginx..."
docker compose up -d nginx

# Ждем запуска
sleep 5

# Получаем сертификат
echo "📜 Запрашиваем сертификат..."
docker compose run --rm certbot certonly \
    --webroot \
    --webroot-path=/var/www/certbot \
    --email $EMAIL \
    --agree-tos \
    --no-eff-email \
    -d $DOMAIN

# Проверяем успешность
if [ -f "certbot/conf/live/$DOMAIN/fullchain.pem" ]; then
    echo "✅ Сертификат получен успешно!"
    
    # Восстанавливаем полную конфигурацию с SSL
    echo "🔄 Включаем SSL конфигурацию..."
    cat > nginx/sites/collabix.conf << 'NGINX_CONF'
# Upstream для Rails приложения
upstream rails_app {
    server app:3000;
    keepalive 32;
}

# Редирект HTTP -> HTTPS
server {
    listen 80;
    listen [::]:80;
    server_name clb.igor-pavlov.ru;

    location /.well-known/acme-challenge/ {
        root /var/www/certbot;
    }

    location / {
        return 301 https://$host$request_uri;
    }
}

# HTTPS сервер
server {
    listen 443 ssl http2;
    listen [::]:443 ssl http2;
    server_name clb.igor-pavlov.ru;

    ssl_certificate /etc/letsencrypt/live/clb.igor-pavlov.ru/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/clb.igor-pavlov.ru/privkey.pem;
    
    ssl_session_timeout 1d;
    ssl_session_cache shared:SSL:50m;
    ssl_session_tickets off;
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384;
    ssl_prefer_server_ciphers off;

    add_header Strict-Transport-Security "max-age=63072000" always;

    client_max_body_size 10M;

    location /up {
        proxy_pass http://rails_app;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }

    location /api/ {
        limit_req zone=api burst=20 nodelay;
        proxy_pass http://rails_app;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_set_header Connection "";
    }

    location /api-docs {
        proxy_pass http://rails_app;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }

    location /admin {
        proxy_pass http://rails_app;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }

    location /sidekiq {
        proxy_pass http://rails_app;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }

    location /assets {
        proxy_pass http://rails_app;
        expires 1d;
        add_header Cache-Control "public, immutable";
    }

    location / {
        proxy_pass http://rails_app;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
NGINX_CONF

    # Перезапускаем nginx
    docker compose restart nginx
    
    echo ""
    echo "🎉 SSL настроен! Сайт доступен по https://$DOMAIN"
else
    echo "❌ Ошибка получения сертификата"
    exit 1
fi
