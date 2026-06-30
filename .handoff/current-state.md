# Current state

- Updated: 2026-06-30
- Goal: сделать существующий Collabix воспроизводимо развиваемым между агентными сессиями.
- Active task: [TASK-0001 Repository-local second brain](../.tasks/in-progress/0001-second-brain-bootstrap.md); phase `verification`; WIP = 1.

## Completed

- Rails API, доменные модели, сервисы, Telegram-бот, ActiveAdmin, OpenAPI и deploy-конфигурация уже присутствуют в рабочем дереве.
- Codebase-memory index создан в `.codebase-memory/`.
- Структура second brain, Ruby docs auditor, hooks и CI integration реализованы в TASK-0001.

## In progress

- Проверка TASK-0001 и подготовка первого review.

## Verification

- `ruby scripts/check_docs.rb --all` — passed.
- `bundle exec rspec spec/scripts/check_docs_spec.rb` — 6 examples, 0 failures.
- `ruby -c scripts/check_docs.rb` — syntax OK.
- `.pre-commit-config.yaml` и `.github/workflows/ci.yml` — YAML parse passed.
- Полный `bundle exec rspec` — baseline failed before examples: ActiveAdmin/Devise boot error, затем repeated frozen autoload path errors.
- Project RuboCop — baseline failed before inspection: `.rubocop.yml` требует отсутствующий `rubocop-rails-omakase`.

## Constraints and blockers

- В ветке `main` пока нет commit. Поэтому независимый review нельзя честно привязать к SHA, а TASK-0001 нельзя перевести в `ready-for-release`.
- Всё рабочее дерево является untracked baseline; изменения second brain нельзя надёжно отделить от исходного scaffold через Git diff.
- Rails boot и RuboCop baseline требуют отдельного [TASK-0002](../.tasks/todo/0002-stabilize-quality-baseline.md); они не вызваны docs-аудитором.

## Exact next action

Создать проверенный baseline commit и провести независимое review TASK-0001 по его SHA; затем взять TASK-0002.
