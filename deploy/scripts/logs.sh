#!/bin/bash

# =============================================
# Collabix Logs Viewer
# =============================================

cd /opt/collabix/deploy

case "$1" in
    app)
        docker compose logs -f app
        ;;
    sidekiq)
        docker compose logs -f sidekiq
        ;;
    nginx)
        docker compose logs -f nginx
        ;;
    db)
        docker compose logs -f db
        ;;
    all)
        docker compose logs -f
        ;;
    *)
        echo "Использование: $0 {app|sidekiq|nginx|db|all}"
        echo ""
        echo "Примеры:"
        echo "  $0 app      - логи Rails приложения"
        echo "  $0 sidekiq  - логи Sidekiq"
        echo "  $0 nginx    - логи Nginx"
        echo "  $0 db       - логи PostgreSQL"
        echo "  $0 all      - все логи"
        exit 1
        ;;
esac
