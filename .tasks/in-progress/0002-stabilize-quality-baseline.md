---
id: TASK-0002
title: Stabilize Rails test and lint baseline
status: in-progress
phase: verification
priority: P0
owner: project-team
created_at: 2026-06-30
started_at: 2026-07-01
finished_at: null
last_activity_at: 2026-07-01
blocked: true
blocked_reason: Full RSpec requires PostgreSQL on port 5433; local Docker daemon is not responding
blocked_since: 2026-07-01
unblock_action: Start Docker Desktop, run docker compose -f docker-compose.test.yml up -d, then run db:prepare and full RSpec
article: ../../.articles/0002-stabilize-quality-baseline.md
---

# TASK-0002: Stabilize Rails test and lint baseline

## Goal

Сделать существующие Rails tests и RuboCop воспроизводимо запускаемыми до начала feature-разработки.

## Scope

- Исправить boot error `undefined method 'layout' for ActiveAdmin::Devise::SessionsController`.
- Устранить последующие frozen autoload path errors.
- Согласовать `.rubocop.yml` с зависимостями Gemfile вместо отсутствующего `rubocop-rails-omakase` либо явно добавить нужную зависимость.
- Зафиксировать реальные оставшиеся test/lint failures отдельными задачами.

## Dependencies

[TASK-0001](../ready-for-release/0001-second-brain-bootstrap.md) завершён и reviewed.

## Small steps

1. Воспроизвести Rails boot отдельно.
2. Добавить минимальный regression test или boot check.
3. Исправить ActiveAdmin/Devise integration.
4. Исправить lint configuration.
5. Запустить полный RSpec, RuboCop и Brakeman.

## Acceptance criteria

RSpec загружает все specs без boot errors; RuboCop загружает project config; оставшиеся failures представлены как test failures/offenses, а не ошибки инфраструктуры.

## Verification

- `bundle exec rspec spec/requests/admin_boot_spec.rb spec/controllers/telegram_controller_params_spec.rb spec/scripts/check_docs_spec.rb` — 11 examples, 0 failures.
- `bundle exec rubocop` — 135 files, no offenses; historic debt зафиксирован в `.rubocop_todo.yml`.
- `bundle exec brakeman` — mass-assignment warning исправлен; остаётся weak warning о сроке поддержки Rails 7.2.3.
- Полный `bundle exec rspec` ожидает PostgreSQL на `127.0.0.1:5433`.

## Review and risks

Не смешивать исправление инфраструктуры с изменением бизнес-логики.

## Article

Создать `.articles/0002-stabilize-quality-baseline.md` перед завершением.

## Handoff

После запуска PostgreSQL выполнить `RAILS_ENV=test bin/rails db:prepare`, полный RSpec и container smoke; затем review.
