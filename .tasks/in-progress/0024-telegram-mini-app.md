---
id: TASK-0024
title: Telegram Mini App shell for web game
status: in-progress
phase: implementation
priority: P1
owner: project-team
created_at: 2026-07-08
started_at: 2026-07-08
finished_at: null
last_activity_at: 2026-07-08
blocked: false
blocked_reason: null
blocked_since: null
unblock_action: null
article: ../../.articles/0024-telegram-mini-app.md
---

# TASK-0024: Telegram Mini App shell for web game

## Goal

Открывать текущую web/HTML5-игру Sharix внутри Telegram как Mini App, не дублируя game engine в боте.

## Scope

- Добавить web entrypoint `/telegram-mini-app`.
- Проверять Telegram Mini App `initData` на сервере.
- Находить или создавать `Partner` по Telegram user id.
- Передавать пользователя в существующий `/game` с корректным `partner_id`.
- Обновить Telegram `/game`, чтобы кнопки открывали Mini App.

## Dependencies

- TASK-0017: HTML5 game with WebSockets.
- TASK-0005: game rules conformance.

## Small steps

1. Добавить серверный сервис проверки `initData`.
2. Добавить controller/routes для Mini App с JSON bootstrap endpoint.
3. Добавить Inertia/React страницу Mini App.
4. Обновить Telegram-кнопки игры.
5. Покрыть сервис и request specs.

## Acceptance criteria

- Валидный Telegram `initData` создаёт/находит партнёра и возвращает redirect в `/game`.
- Невалидный `initData` получает 401 без создания партнёра.
- `/game` в Telegram отправляет Mini App button, а не только внешнюю ссылку.
- Основная web-игра продолжает использовать существующие GameSession/GameEngineService.

## Verification

- `RAILS_ENV=test bundle exec rspec spec/services/telegram_mini_app_authenticator_spec.rb spec/requests/web_telegram_mini_apps_spec.rb spec/services/telegram_bot_service_spec.rb spec/requests/web_games_spec.rb` — 27 examples, 0 failures.
- `RAILS_ENV=test bundle exec rubocop --cache false app/services/telegram_mini_app_authenticator.rb app/services/telegram_mini_app_url.rb app/controllers/web/telegram_mini_apps_controller.rb app/controllers/web/games_controller.rb app/services/telegram_bot_service.rb spec/services/telegram_mini_app_authenticator_spec.rb spec/requests/web_telegram_mini_apps_spec.rb spec/services/telegram_bot_service_spec.rb` — no offenses.
- `bundle exec vite build` — passed.
- Первый RSpec в sandbox упал до examples из-за запрета подключения к PostgreSQL `127.0.0.1:5433`; повтор вне sandbox прошёл.

## Review and risks

- Риск: Telegram `initData` зависит от `TELEGRAM_BOT_TOKEN`; без него endpoint должен явно отказывать.
- Риск: локальный браузер не имеет `window.Telegram.WebApp`; для него нужен fallback screen.

## Article

Написать по [`.articles/STYLEGUIDE.md`](../../.articles/STYLEGUIDE.md) до перевода в `ready-for-release`.

## Handoff

- Начато по запросу на Telegram Mini App вместо отдельной Telegram Game API реализации.
- Добавлен `/telegram-mini-app`, JSON bootstrap endpoint `/telegram-mini-app/session`, серверная проверка `initData`, Mini App shell и `web_app`-кнопки в `/game`.
- Задача пока не закрыта: нужен реальный Telegram smoke после настройки BotFather/Web App URL и review текущего SHA.
