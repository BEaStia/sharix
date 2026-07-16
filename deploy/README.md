# Деплой Sharix

Руководство по развертыванию платформы Sharix на VPS сервере.

## Требования

- **VPS**: Ubuntu 22.04+ с минимум 2GB RAM
- **Домен**: clb.igor-pavlov.ru (настроенный на IP сервера)

## Быстрый старт

### 1. Настройка DNS

Добавьте A-запись в DNS вашего домена:

```
clb.igor-pavlov.ru  A  <IP_СЕРВЕРА>
```

### 2. Подключение к серверу

```bash
ssh root@<IP_СЕРВЕРА>
```

### 3. Начальная настройка сервера

```bash
# Скачиваем и запускаем скрипт настройки
curl -sSL https://raw.githubusercontent.com/your-repo/sharix/main/deploy/scripts/setup.sh | bash
```

Или вручную:

```bash
# Обновляем систему
apt update && apt upgrade -y

# Устанавливаем Docker
curl -fsSL https://get.docker.com | bash

# Устанавливаем Docker Compose plugin
apt install -y docker-compose-plugin

# Настраиваем файрвол
ufw allow ssh && ufw allow http && ufw allow https && ufw enable

# Создаем директорию
mkdir -p /opt/sharix
```

### 4. Копируем проект на сервер

**Вариант A: Через Git**

```bash
cd /opt/sharix
git clone https://github.com/your-repo/sharix.git .
```

**Вариант B: Через rsync (с локальной машины)**

```bash
rsync -avz --exclude='node_modules' --exclude='.git' --exclude='tmp' \
  /path/to/sharix/ root@<IP_СЕРВЕРА>:/opt/sharix/
```

### 5. Настраиваем переменные окружения

```bash
cd /opt/sharix/deploy

# Копируем пример
cp .env.production.example .env.production

# Редактируем
nano .env.production
```

**Важные переменные:**

```env
# Генерируем секретный ключ
SECRET_KEY_BASE=$(openssl rand -hex 64)

# Пароль БД
POSTGRES_PASSWORD=your_secure_password_here

# Telegram бот
TELEGRAM_BOT_TOKEN=your_bot_token

# Админка
ADMIN_EMAIL=admin@igor-pavlov.ru
ADMIN_PASSWORD=secure_admin_password
```

### 6. Получаем SSL сертификат

```bash
cd /opt/sharix/deploy
chmod +x scripts/*.sh

# Запускаем получение сертификата
./scripts/ssl-init.sh
```

### 7. Деплоим приложение

```bash
./scripts/deploy.sh
```

### 8. Проверяем работу

```bash
# Статус контейнеров
docker compose ps

# Логи
docker compose logs -f app
```

## Структура файлов

```
deploy/
├── docker-compose.yml      # Docker Compose конфигурация
├── .env.production.example # Пример переменных окружения
├── nginx/
│   ├── nginx.conf          # Главный конфиг Nginx
│   └── sites/
│       ├── sharix.conf   # Конфиг сайта с SSL
│       └── sharix-initial.conf  # Без SSL (для certbot)
├── certbot/
│   ├── conf/               # SSL сертификаты
│   └── www/                # ACME challenge
├── scripts/
│   ├── setup.sh            # Начальная настройка сервера
│   ├── deploy.sh           # Скрипт деплоя
│   ├── ssl-init.sh         # Получение SSL сертификата
│   ├── backup.sh           # Бэкап базы данных
│   └── logs.sh             # Просмотр логов
└── README.md               # Эта документация
```

## Команды управления

### Статус и логи

```bash
cd /opt/sharix/deploy

# Статус всех сервисов
docker compose ps

# Логи приложения
docker compose logs -f app

# Логи всех сервисов
docker compose logs -f

# Или через скрипт
./scripts/logs.sh app
./scripts/logs.sh all
```

### Перезапуск

```bash
# Перезапуск всего
docker compose restart

# Перезапуск конкретного сервиса
docker compose restart app
docker compose restart nginx
```

### Обновление

```bash
cd /opt/sharix

# Получаем новый код
git pull origin main

# Деплоим
cd deploy
./scripts/deploy.sh
```

### Бэкапы

```bash
# Создать бэкап
./scripts/backup.sh

# Восстановить из бэкапа
gunzip -c /opt/sharix/backups/db_backup_xxx.sql.gz | \
  docker compose exec -T db psql -U sharix sharix_production
```

### Rails консоль

```bash
docker compose exec app rails console
```

### Миграции

```bash
docker compose exec app rails db:migrate
```

## Мониторинг

### Health Check

```bash
curl https://clb.igor-pavlov.ru/up
```

### Проверка SSL

```bash
curl -I https://clb.igor-pavlov.ru
```

## Настройка Telegram бота

После деплоя установите webhook:

```bash
curl -X POST "https://api.telegram.org/bot<TOKEN>/setWebhook" \
  -d "url=https://clb.igor-pavlov.ru/api/v1/telegram/webhook"
```

Проверка:

```bash
curl "https://api.telegram.org/bot<TOKEN>/getWebhookInfo"
```

## Автозапуск при перезагрузке сервера

```bash
# Копируем systemd сервис
cp /opt/sharix/deploy/systemd/sharix.service /etc/systemd/system/

# Включаем автозапуск
systemctl daemon-reload
systemctl enable sharix

# Управление
systemctl start sharix
systemctl stop sharix
systemctl status sharix
```

## Автоматические бэкапы (cron)

```bash
# Добавляем в crontab
crontab -e

# Ежедневный бэкап в 3:00
0 3 * * * /opt/sharix/deploy/scripts/backup.sh >> /var/log/sharix-backup.log 2>&1
```

## Обновление SSL сертификата

Сертификаты Let's Encrypt обновляются автоматически через certbot контейнер.

Для ручного обновления:

```bash
docker compose run --rm certbot renew
docker compose restart nginx
```

## Troubleshooting

### Приложение не запускается

```bash
# Проверяем логи
docker compose logs app

# Проверяем подключение к БД
docker compose exec app rails db:version
```

### Ошибки SSL

```bash
# Проверяем сертификаты
ls -la certbot/conf/live/clb.igor-pavlov.ru/

# Пересоздаем сертификат
docker compose run --rm certbot delete --cert-name clb.igor-pavlov.ru
./scripts/ssl-init.sh
```

### База данных не запускается

```bash
# Проверяем логи
docker compose logs db

# Проверяем права
docker compose exec db psql -U sharix -c "SELECT 1"
```

### Нехватка памяти

```bash
# Проверяем память
free -h

# Добавляем swap
fallocate -l 2G /swapfile
chmod 600 /swapfile
mkswap /swapfile
swapon /swapfile
```

## Доступы после деплоя

| Сервис | URL | Логин |
|--------|-----|-------|
| API | https://clb.igor-pavlov.ru/api/v1/ | JWT токен |
| Swagger | https://clb.igor-pavlov.ru/api-docs | - |
| Admin | https://clb.igor-pavlov.ru/admin | admin@igor-pavlov.ru |
| Sidekiq | https://clb.igor-pavlov.ru/sidekiq | SIDEKIQ_USERNAME/PASSWORD |
| Health | https://clb.igor-pavlov.ru/up | - |

---

## Ansible деплой

Все bash-скрипты продублированы в виде Ansible playbooks для автоматизации и идемпотентности.

### Структура

```
deploy/ansible/
├── ansible.cfg                 # Настройки Ansible
├── inventory/
│   └── hosts.yml               # Серверы (укажите IP)
├── group_vars/
│   └── all.yml                 # Переменные (пароли, токены)
├── roles/
│   ├── common/                 # Пакеты, UFW, fail2ban, swap
│   ├── docker/                 # Установка Docker + Compose
│   ├── app/                    # Клонирование, .env, docker compose, миграции
│   ├── ssl/                    # Certbot SSL сертификат
│   └── backup/                 # Cron для бэкапов
├── site.yml                    # Полная установка с нуля
├── setup.yml                   # Только настройка сервера
├── deploy.yml                  # Обновление приложения
├── ssl.yml                     # SSL сертификат
├── backup.yml                  # Настройка бэкапов
├── rollback.yml                # Откат на конкретный коммит
└── telegram.yml                # Настройка webhook Telegram
```

### Быстрый старт

```bash
cd deploy/ansible

# 1. Укажите IP сервера
export SHARIX_SERVER_IP=1.2.3.4

# 2. Укажите секреты
export SHARIX_POSTGRES_PASSWORD=secure_password
export SHARIX_SECRET_KEY_BASE=$(openssl rand -hex 64)
export SHARIX_ADMIN_PASSWORD=admin_password
export SHARIX_SIDEKIQ_PASSWORD=sidekiq_password
export SHARIX_TELEGRAM_TOKEN=your_bot_token

# 3. Полная установка с нуля
ansible-playbook site.yml
```

### Отдельные playbooks

```bash
# Только настройка сервера (пакеты, Docker, firewall)
ansible-playbook setup.yml

# Деплой/обновление приложения
ansible-playbook deploy.yml

# SSL сертификат
ansible-playbook ssl.yml

# Настройка бэкапов
ansible-playbook backup.yml

# Откат на конкретный коммит
ansible-playbook rollback.yml -e "rollback_commit=abc123"

# Настройка Telegram webhook
ansible-playbook telegram.yml
```

### Переменные

Секреты передаются через переменные окружения:

| Env var | Описание |
|---------|----------|
| `SHARIX_SERVER_IP` | IP сервера |
| `SHARIX_POSTGRES_PASSWORD` | Пароль PostgreSQL |
| `SHARIX_SECRET_KEY_BASE` | Rails secret key |
| `SHARIX_MASTER_KEY` | Rails master key (опционально) |
| `SHARIX_TELEGRAM_TOKEN` | Telegram bot token |
| `SHARIX_ADMIN_PASSWORD` | Пароль админки |
| `SHARIX_SIDEKIQ_PASSWORD` | Пароль Sidekiq UI |

Или отредактируйте `group_vars/all.yml` (для Ansible Vault — `ansible-vault encrypt group_vars/all.yml`).

---

## Поддержка

При проблемах проверьте:

1. DNS записи (dig clb.igor-pavlov.ru)
2. Файрвол (ufw status)
3. Docker статус (docker compose ps)
4. Логи (docker compose logs)
