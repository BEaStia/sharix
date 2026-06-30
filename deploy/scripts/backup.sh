#!/bin/bash
set -e

# =============================================
# Collabix Database Backup Script
# =============================================

BACKUP_DIR="/opt/collabix/backups"
DATE=$(date +%Y%m%d_%H%M%S)
RETENTION_DAYS=7

echo "💾 Создаем бэкап базы данных..."

# Создаем директорию для бэкапов
mkdir -p $BACKUP_DIR

cd /opt/collabix/deploy

# Создаем дамп базы данных
docker compose exec -T db pg_dump -U collabix collabix_production | gzip > "$BACKUP_DIR/db_backup_$DATE.sql.gz"

echo "✅ Бэкап создан: $BACKUP_DIR/db_backup_$DATE.sql.gz"

# Удаляем старые бэкапы
echo "🧹 Удаляем бэкапы старше $RETENTION_DAYS дней..."
find $BACKUP_DIR -name "db_backup_*.sql.gz" -mtime +$RETENTION_DAYS -delete

# Показываем список бэкапов
echo ""
echo "📋 Текущие бэкапы:"
ls -lh $BACKUP_DIR/*.sql.gz 2>/dev/null || echo "   Нет бэкапов"

echo ""
echo "💡 Для восстановления используйте:"
echo "   gunzip -c backup.sql.gz | docker compose exec -T db psql -U collabix collabix_production"
