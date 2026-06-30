# Collabix Deploy Makefile
# Используйте: make <команда>

.PHONY: help setup deploy ssl logs backup restore console migrate seed status restart stop clean

help: ## Показать справку
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-15s\033[0m %s\n", $$1, $$2}'

setup: ## Начальная настройка сервера
	./scripts/setup.sh

deploy: ## Деплой приложения
	./scripts/deploy.sh

ssl: ## Получить SSL сертификат
	./scripts/ssl-init.sh

logs: ## Показать логи (make logs s=app)
	@if [ -z "$(s)" ]; then \
		docker compose logs -f; \
	else \
		docker compose logs -f $(s); \
	fi

logs-app: ## Логи приложения
	docker compose logs -f app

logs-nginx: ## Логи nginx
	docker compose logs -f nginx

backup: ## Создать бэкап БД
	./scripts/backup.sh

restore: ## Восстановить из бэкапа (make restore f=backup.sql.gz)
	@if [ -z "$(f)" ]; then \
		echo "Укажите файл: make restore f=backup.sql.gz"; \
	else \
		gunzip -c $(f) | docker compose exec -T db psql -U collabix collabix_production; \
	fi

console: ## Rails консоль
	docker compose exec app rails console

migrate: ## Запустить миграции
	docker compose exec app rails db:migrate

seed: ## Запустить seeds
	docker compose exec app rails db:seed

status: ## Статус контейнеров
	docker compose ps

restart: ## Перезапустить все сервисы
	docker compose restart

restart-app: ## Перезапустить приложение
	docker compose restart app sidekiq

stop: ## Остановить все сервисы
	docker compose down

start: ## Запустить все сервисы
	docker compose up -d

rebuild: ## Пересобрать и перезапустить
	docker compose build --no-cache app
	docker compose up -d app sidekiq

clean: ## Очистить неиспользуемые Docker ресурсы
	docker system prune -f
	docker image prune -f

shell: ## Зайти в контейнер приложения
	docker compose exec app bash

db-shell: ## Зайти в PostgreSQL
	docker compose exec db psql -U collabix collabix_production

nginx-reload: ## Перезагрузить конфиг nginx
	docker compose exec nginx nginx -s reload

ssl-renew: ## Обновить SSL сертификат
	docker compose run --rm certbot renew
	docker compose restart nginx

health: ## Проверить health endpoint
	curl -s https://clb.igor-pavlov.ru/up || curl -s http://localhost:3000/up
