# Current state

- Updated: 2026-07-01
- Goal: сделать существующий Collabix воспроизводимо развиваемым между агентными сессиями.
- Active task: [TASK-0001 Repository-local second brain](../.tasks/in-progress/0001-second-brain-bootstrap.md); phase `verification`; WIP = 1.

## Completed

- Rails API, доменные модели, сервисы, Telegram-бот, ActiveAdmin, OpenAPI и deploy-конфигурация уже присутствуют в рабочем дереве.
- Codebase-memory index создан в `.codebase-memory/`.
- Структура second brain, Ruby docs auditor, hooks и CI integration реализованы в TASK-0001.
- Исходное продуктовое задание сохранено в [`docs/source/product_brief.md`](../docs/source/product_brief.md).
- Функциональность сверена с требованиями в [`docs/PRODUCT_REQUIREMENTS_AUDIT.md`](../docs/PRODUCT_REQUIREMENTS_AUDIT.md).
- Подтверждённые пробелы разложены в TASK-0003–TASK-0012; WIP не превышен.

## In progress

- Проверка расширенного TASK-0001 и подготовка review нового снимка.

## Verification

- `ruby scripts/check_docs.rb --all` — passed.
- `bundle exec rspec spec/scripts/check_docs_spec.rb` — 6 examples, 0 failures.
- `ruby -c scripts/check_docs.rb` — syntax OK.
- `.pre-commit-config.yaml` и `.github/workflows/ci.yml` — YAML parse passed.
- Полный `bundle exec rspec` — baseline failed before examples: ActiveAdmin/Devise boot error, затем repeated frozen autoload path errors.
- Project RuboCop — baseline failed before inspection: `.rubocop.yml` требует отсутствующий `rubocop-rails-omakase`.

## Constraints and blockers

- Первый baseline commit существует: `c8238a09eb8c3a236ce46afacfc042c813d82612`. Новые требования и backlog пока находятся поверх него и требуют отдельного commit/review.
- Rails boot и RuboCop baseline требуют отдельного [TASK-0002](../.tasks/todo/0002-stabilize-quality-baseline.md); они не вызваны docs-аудитором.

## Exact next action

Проверить docs audit, закоммитить расширение TASK-0001, провести review нового SHA и затем взять TASK-0002.
