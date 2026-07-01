# Current state

- Updated: 2026-07-01
- Goal: сделать существующий Collabix воспроизводимо развиваемым между агентными сессиями.
- Active task: [TASK-0002 Stabilize Rails test and lint baseline](../.tasks/in-progress/0002-stabilize-quality-baseline.md); phase `implementation`; WIP = 1.

## Completed

- Rails API, доменные модели, сервисы, Telegram-бот, ActiveAdmin, OpenAPI и deploy-конфигурация уже присутствуют в рабочем дереве.
- Codebase-memory index создан в `.codebase-memory/`.
- Структура second brain, Ruby docs auditor, hooks и CI integration реализованы в TASK-0001.
- Исходное продуктовое задание сохранено в [`docs/source/product_brief.md`](../docs/source/product_brief.md).
- Функциональность сверена с требованиями в [`docs/PRODUCT_REQUIREMENTS_AUDIT.md`](../docs/PRODUCT_REQUIREMENTS_AUDIT.md).
- Подтверждённые пробелы разложены в TASK-0003–TASK-0012; WIP не превышен.
- TASK-0001 reviewed на commit `7f7e4ea573cd95e19c6626eaac362ea841ab7f31` и переведён в `ready-for-release`.

## In progress

- TASK-0002: Rails/ActiveAdmin boot и RuboCop configuration исправлены; полный suite ожидает PostgreSQL.

## Verification

- `ruby scripts/check_docs.rb --all` — passed.
- `bundle exec rspec spec/scripts/check_docs_spec.rb` — 6 examples, 0 failures.
- `ruby -c scripts/check_docs.rb` — syntax OK.
- `.pre-commit-config.yaml` и `.github/workflows/ci.yml` — YAML parse passed.
- Полный `bundle exec rspec` — baseline failed before examples: ActiveAdmin/Devise boot error, затем repeated frozen autoload path errors.
- Project RuboCop — baseline failed before inspection: `.rubocop.yml` требует отсутствующий `rubocop-rails-omakase`.
- После TASK-0002: no-DB regression suite — 11 examples, 0 failures.
- После TASK-0002: RuboCop — 135 files, no offenses; старый debt изолирован в `.rubocop_todo.yml`.
- После TASK-0002: Brakeman mass-assignment finding исправлен; остался weak EOLRails warning, вынесенный в TASK-0013.

## Constraints and blockers

- Docker daemon не отвечает, локальный PostgreSQL на `5433` не запущен; полный RSpec временно заблокирован инфраструктурой.

## Exact next action

Запустить Docker Desktop и `docker compose -f docker-compose.test.yml up -d`, затем выполнить `RAILS_ENV=test bin/rails db:prepare` и полный RSpec.
