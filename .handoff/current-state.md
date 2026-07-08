# Current state

- Updated: 2026-07-08
- Goal: сделать существующий Collabix воспроизводимо развиваемым между агентными сессиями.
- Active task: TASK-0017; WIP = 1.

## Completed

- Rails API, доменные модели, сервисы, Telegram-бот, ActiveAdmin, OpenAPI и deploy-конфигурация уже присутствуют в рабочем дереве.
- Codebase-memory index создан в `.codebase-memory/`.
- Структура second brain, Ruby docs auditor, hooks и CI integration реализованы в TASK-0001.
- Исходное продуктовое задание сохранено в [`docs/source/product_brief.md`](../docs/source/product_brief.md).
- Функциональность сверена с требованиями в [`docs/PRODUCT_REQUIREMENTS_AUDIT.md`](../docs/PRODUCT_REQUIREMENTS_AUDIT.md).
- Подтверждённые пробелы разложены в TASK-0003–TASK-0012; WIP не превышен.
- TASK-0001 reviewed на commit `7f7e4ea573cd95e19c6626eaac362ea841ab7f31` и переведён в `ready-for-release`.
- TASK-0002 reviewed на commit `6741a146ca0d431257d99ee82601a0a76ddb00dc` и переведён в `ready-for-release`.
- TASK-0011 reviewed на commit `2d348bcec68a5d6f52a41dcfd6749d60be549d80` и переведён в `ready-for-release`.

## In progress

- TASK-0017 (`.tasks/in-progress/0017-html5-game-with-websockets.md`) активна.
- В рамках TASK-0017 добавлен первый outbox-инкремент для game-room WebSocket broadcasts:
  - `OutboxEvent` хранит durable side effect payload/status/attempts.
  - `OutboxEventProcessorJob` доставляет `game_room.broadcast` в ActionCable и помечает `delivered`/`failed`.
  - `GameRoomBroadcaster` теперь создаёт outbox event и enqueue job вместо прямого broadcast.
- ADR-0003 принят: outbox расширяется инкрементально; Telegram/task workflow вынесены в TASK-0023.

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
- После outbox-инкремента TASK-0017:
  - `RAILS_ENV=test rtk bundle exec rails db:migrate` — passed.
  - `RAILS_ENV=test rtk bundle exec rspec spec/services/game_room_broadcaster_spec.rb spec/jobs/outbox_event_processor_job_spec.rb spec/requests/web_games_spec.rb spec/services/game_engine_service_spec.rb` — 18 examples, 0 failures.
  - `rtk bundle exec rubocop --cache false app/models/outbox_event.rb app/jobs/outbox_event_processor_job.rb app/services/game_room_broadcaster.rb spec/services/game_room_broadcaster_spec.rb spec/jobs/outbox_event_processor_job_spec.rb` — no offenses.
  - `rtk ruby scripts/check_docs.rb --all` — passed.
- После Playwright browser QA TASK-0017:
  - `rtk node tmp/collab-task-0017-playwright.mjs` against `http://127.0.0.1:3200` — passed.
  - Flow created room `http://localhost:3200/game/461cdaaf-07dc-41bd-88c7-defdcc895af7?partner_id=38a5796d-c953-4c9e-a88d-6d059189f144`.
  - Screenshots: `/private/tmp/collab-task-0017-game-lobby.png`, `/private/tmp/collab-task-0017-game-room.png`.
  - Console had one non-blocking `/favicon.ico` 404; no app runtime error.
- Последний DoD-прогон TASK-0017:
  - `RAILS_ENV=test rtk bundle exec rspec` — 165 examples, 0 failures.
  - `rtk bundle exec rubocop --cache false` — 176 files, no offenses.
  - `rtk bundle exec brakeman` — only weak EOLRails warning for Rails 7.2.3, accepted via TASK-0013.
  - `rtk bundle exec vite build` — passed.
  - `rtk ruby scripts/check_docs.rb --all` — passed.
  - `rtk docker build -t collabix:task-0017 .` — passed.
  - `rtk docker run --rm -e SECRET_KEY_BASE_DUMMY=1 collabix:task-0017 bin/rails runner "puts [GameRoomBroadcaster.name, OutboxEvent.name, OutboxEventProcessorJob.name, GameRoomChannel.name].join(' | ')"` — passed.

## Constraints and blockers

- Brakeman сообщает weak EOLRails warning для Rails 7.2.3; исправление изолировано в TASK-0013.
- В рабочем дереве остаются незакоммиченные web/game/localization/LLM изменения других задач; перед следующим commit их нужно разделить по task scope.
- In-app browser QA заблокирован ошибкой sandbox configuration; внешний Playwright fallback выполнен с явного разрешения пользователя.
- Обнаружено и исправлено: `.env` DATABASE_URL ранее переопределял test database; теперь `TEST_DATABASE_URL` явно изолирует `collab_test` и защищён regression spec.
- Outbox пока покрывает только `game_room.broadcast`; Telegram, LLM request metadata и second-brain/task workflow расширение вынесены в TASK-0023.

## Exact next action

Продолжить TASK-0017: выполнить полный DoD/review/article и разделить/зафиксировать dirty web/game/localization diff перед переносом в `ready-for-release`.
Статья TASK-0017 создана: `.articles/0017-html5-game-websockets.md`.
