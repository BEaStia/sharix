# Current state

- Updated: 2026-07-16
- Goal: сделать существующий Sharix воспроизводимо развиваемым между агентными сессиями.
- Active task: TASK-0024 — Telegram Mini App shell for web game; WIP = 1.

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
- TASK-0017 reviewed на commit `06bf521` и переведён в `ready-for-release`; временная Playwright devDependency удалена перед закрытием.
- TASK-0005 reviewed на commit `f9767943da4e6b49bca0ff37de3e234cc6aa6a28` и переведён в `ready-for-release`.

## In progress

- TASK-0024 в `in-progress`: Telegram Mini App выбран вместо отдельной Telegram Game API реализации, чтобы не дублировать game engine.
- Реализован первый инкремент TASK-0024:
  - `/telegram-mini-app` показывает Inertia/React shell для запуска внутри Telegram;
  - `/telegram-mini-app/session` проверяет Telegram Mini App `initData` и создаёт/находит `Partner` по `telegram_id`;
  - `/game` получает флаги `mini_app` и `initial_join_code`;
  - Telegram `/game` отправляет `web_app`-кнопки, открывающие Mini App с optional `join_code`;
  - URL Mini App вынесен в `TelegramMiniAppUrl`.
- В рамках закрытой TASK-0005 реализовано game-rules conformance:
  - добавлены invariant specs для 12 спецклеток, 5/2/7-минутных лимитов и seed-карточек;
  - убран лишний winner-бонус при переходе раунда, чтобы фишки начислялись ровно за голоса;
  - финальная договорённость переведена на двустороннее подтверждение через `agreement_confirmations`;
  - seed special cards расширены до 12 строк, соответствующих 12 спецклеткам.
- В рамках закрытой TASK-0017 добавлен первый outbox-инкремент для game-room WebSocket broadcasts:
  - `OutboxEvent` хранит durable side effect payload/status/attempts.
  - `OutboxEventProcessorJob` доставляет `game_room.broadcast` в ActionCable и помечает `delivered`/`failed`.
  - `GameRoomBroadcaster` теперь создаёт outbox event и enqueue job вместо прямого broadcast.
- ADR-0003 принят: outbox расширяется инкрементально; Telegram/task workflow вынесены в TASK-0023.
- Вне закрытия TASK-0024 выполнен механический ребрендинг для публикации: прежнее имя проекта во всех регистрах заменено на `Sharix/sharix/SHARIX`, включая app UI, env names, deploy paths, docker/systemd/nginx/ansible имена, docs, задачи, статьи, reviews и локальные ignored artifacts вне `.git`.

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
  - `rtk docker build -t sharix:task-0017 .` — passed.
  - `rtk docker run --rm -e SECRET_KEY_BASE_DUMMY=1 sharix:task-0017 bin/rails runner "puts [GameRoomBroadcaster.name, OutboxEvent.name, OutboxEventProcessorJob.name, GameRoomChannel.name].join(' | ')"` — passed.
- Review TASK-0017: `.reviews/TASK-0017/review-001.md` — passed; открытых P0/P1/P2 нет.
- В ходе TASK-0005:
  - Red-check: targeted specs поймали отсутствие `fully_signed`, двойной winner-бонус и 10 special cards вместо 12.
  - `RAILS_ENV=test rtk bundle exec rails db:migrate` — migrated `20260708000002`.
  - Review remediation закрыла P1/P2 findings: cross-room agreement signing, double-award race, post-sign text mutation, invalid vote 500, pending confirmation visibility, outsider final proposal, and concurrent vote round advancement.
  - `RAILS_ENV=test rtk bundle exec rspec spec/services/game_engine_service_spec.rb spec/requests/web_game_agreements_spec.rb spec/requests/api/v1/game_sessions_spec.rb` — 16 examples, 0 failures.
  - `RAILS_ENV=test rtk bundle exec rspec` — 179 examples, 0 failures.
  - `rtk bundle exec rubocop --cache false` — 181 files, no offenses.
  - `rtk bundle exec brakeman` — only known weak EOLRails warning for Rails 7.2.3, tracked by TASK-0013.
  - `rtk bundle exec vite build` — passed/skipped as up-to-date; production Vite build passed during Docker build.
  - `rtk ruby scripts/check_docs.rb --all` — passed.
  - `rtk docker build -t sharix:task-0005 .` — passed.
  - `rtk docker run --rm -e SECRET_KEY_BASE_DUMMY=1 sharix:task-0005 bin/rails runner "puts [GameEngineService::SPECIAL_CELLS.size, GameEngineService::TIME_LIMITS[:default], Card::SPECIAL_TYPES.include?('team_collab')].join(' | ')"` — `12 | 300 | true`.
- Review TASK-0005: `.reviews/TASK-0005/review-001.md` — final review on `f976794` found no open P0/P1/P2/P3.
- После первого инкремента TASK-0024:
  - `RAILS_ENV=test bundle exec rspec spec/services/telegram_mini_app_authenticator_spec.rb spec/requests/web_telegram_mini_apps_spec.rb spec/services/telegram_bot_service_spec.rb spec/requests/web_games_spec.rb` — 27 examples, 0 failures.
  - `RAILS_ENV=test bundle exec rubocop --cache false app/services/telegram_mini_app_authenticator.rb app/services/telegram_mini_app_url.rb app/controllers/web/telegram_mini_apps_controller.rb app/controllers/web/games_controller.rb app/services/telegram_bot_service.rb spec/services/telegram_mini_app_authenticator_spec.rb spec/requests/web_telegram_mini_apps_spec.rb spec/services/telegram_bot_service_spec.rb` — no offenses.
  - `bundle exec vite build` — passed.
- После ребрендинга Sharix:
  - Strict old-brand text search outside `.git`, `node_modules`, `vendor` and `tmp` — no matches.
  - Strict old-brand filename search — no matches.
  - `rtk ruby scripts/check_docs.rb --all` — passed.
  - `rtk bundle exec rspec spec/scripts/check_docs_spec.rb` — 7 examples, 0 failures.
  - `RAILS_ENV=test rtk bundle exec rspec spec/services/llm/open_ai_compatible_provider_spec.rb spec/services/llm_ideation_service_spec.rb spec/services/telegram_mini_app_authenticator_spec.rb spec/requests/web_games_spec.rb spec/requests/web_telegram_mini_apps_spec.rb` — 27 examples, 0 failures; первый sandbox-прогон был заблокирован TCP к `127.0.0.1:5433`, повтор вне sandbox прошёл.
  - `rtk bundle exec rubocop --cache false app/services/llm/open_ai_compatible_provider.rb app/services/llm_ideation_service.rb app/controllers/inertia_controller.rb config/application.rb config/initializers/active_admin.rb spec/services/llm/open_ai_compatible_provider_spec.rb spec/services/llm_ideation_service_spec.rb spec/services/telegram_mini_app_authenticator_spec.rb spec/requests/web_games_spec.rb` — no offenses.
  - `rtk bundle exec vite build` — passed.

## Constraints and blockers

- Brakeman сообщает weak EOLRails warning для Rails 7.2.3; исправление изолировано в TASK-0013.
- In-app browser QA заблокирован ошибкой sandbox configuration; внешний Playwright fallback выполнен с явного разрешения пользователя.
- Обнаружено и исправлено: `.env` DATABASE_URL ранее переопределял test database; теперь `TEST_DATABASE_URL` явно изолирует `collab_test` и защищён regression spec.
- Outbox пока покрывает только `game_room.broadcast`; Telegram, LLM request metadata и second-brain/task workflow расширение вынесены в TASK-0023.
- TASK-0024 требует реального Telegram smoke после настройки BotFather/Web App URL; локальный браузер не содержит `window.Telegram.WebApp`, для него добавлен fallback screen.

## Exact next action

Продолжить TASK-0024: настроить/проверить Mini App URL в BotFather, пройти реальный Telegram smoke, затем выполнить docs audit, review текущего SHA и закрытие задачи.
