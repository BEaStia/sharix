# Current state

- Updated: 2026-07-06
- Goal: сделать существующий Collabix воспроизводимо развиваемым между агентными сессиями.
- Active task: [TASK-0011 Add optional LLM-assisted ideation](../.tasks/in-progress/0011-llm-assisted-ideation.md); phase `verification`; WIP = 1.

## Completed

- Rails API, доменные модели, сервисы, Telegram-бот, ActiveAdmin, OpenAPI и deploy-конфигурация уже присутствуют в рабочем дереве.
- Codebase-memory index создан в `.codebase-memory/`.
- Структура second brain, Ruby docs auditor, hooks и CI integration реализованы в TASK-0001.
- Исходное продуктовое задание сохранено в [`docs/source/product_brief.md`](../docs/source/product_brief.md).
- Функциональность сверена с требованиями в [`docs/PRODUCT_REQUIREMENTS_AUDIT.md`](../docs/PRODUCT_REQUIREMENTS_AUDIT.md).
- Подтверждённые пробелы разложены в TASK-0003–TASK-0012; WIP не превышен.
- TASK-0001 reviewed на commit `7f7e4ea573cd95e19c6626eaac362ea841ab7f31` и переведён в `ready-for-release`.
- TASK-0002 reviewed на commit `6741a146ca0d431257d99ee82601a0a76ddb00dc` и переведён в `ready-for-release`.

## In progress

- TASK-0011: opt-in consent, provider adapter, schema validation, token/timeout limits, room endpoint, observability, offline eval и ADR-0002 реализованы.

## Verification

- `ruby scripts/check_docs.rb --all` — passed.
- `bundle exec rspec spec/scripts/check_docs_spec.rb` — 6 examples, 0 failures.
- `ruby -c scripts/check_docs.rb` — syntax OK.
- `.pre-commit-config.yaml` и `.github/workflows/ci.yml` — YAML parse passed.
- Полный `bundle exec rspec` — baseline failed before examples: ActiveAdmin/Devise boot error, затем repeated frozen autoload path errors.
- Project RuboCop — baseline failed before inspection: `.rubocop.yml` требует отсутствующий `rubocop-rails-omakase`.
- После TASK-0002: no-DB regression suite — 11 examples, 0 failures.
- После TASK-0002: полный RSpec — 151 examples, 0 failures.
- После TASK-0002: RuboCop — 161 files, no offenses; старый debt изолирован в `.rubocop_todo.yml`.
- После TASK-0002: Brakeman mass-assignment finding исправлен; остался weak EOLRails warning, вынесенный в TASK-0013.
- После TASK-0002: production image собран, runtime smoke проверил Ruby 3.4.8 и Vite manifest.
- Docs audit — passed; regression suite аудитора — 7 examples, 0 failures.

## Constraints and blockers

- Brakeman сообщает weak EOLRails warning для Rails 7.2.3; исправление изолировано в TASK-0013.
- В рабочем дереве остаются незакоммиченные web/game/localization/LLM изменения других задач; перед следующим commit их нужно разделить по task scope.
- In-app browser QA заблокирован ошибкой sandbox configuration; Vite build и request specs прошли.
- Обнаружено и исправлено: `.env` DATABASE_URL ранее переопределял test database; теперь `TEST_DATABASE_URL` явно изолирует `collab_test` и защищён regression spec.

## Exact next action

Создать task-scoped commit TASK-0011, провести review SHA и повторить browser QA после восстановления browser runtime.
