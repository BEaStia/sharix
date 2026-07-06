---
id: TASK-0002
title: Stabilize Rails test and lint baseline
status: ready-for-release
phase: publication
priority: P0
owner: project-team
created_at: 2026-06-30
started_at: 2026-07-01
finished_at: 2026-07-06
last_activity_at: 2026-07-06
blocked: false
blocked_reason: null
blocked_since: null
unblock_action: null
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
- `RAILS_ENV=test bundle exec rspec` — 151 examples, 0 failures.
- `bundle exec rubocop --cache false` — 161 files, no offenses; historic debt зафиксирован в `.rubocop_todo.yml`.
- `bundle exec brakeman` — application warnings отсутствуют; остаётся weak warning о сроке поддержки Rails 7.2.3.
- `ruby scripts/check_docs.rb --all` — passed; `spec/scripts/check_docs_spec.rb` — 7 examples, 0 failures.
- Production Docker image собран; runtime smoke подтвердил Ruby 3.4.8 и Vite manifest.

## Review and risks

[REVIEW-0002-001](../../.reviews/TASK-0002/review-001.md) passed для commit `6741a146ca0d431257d99ee82601a0a76ddb00dc`. Rails EOL вынесен в TASK-0013, lint/warning debt — в TASK-0022.

## Article

[Статья TASK-0002](../../.articles/0002-stabilize-quality-baseline.md).

## Handoff

Baseline готов для последующих feature-задач; новые exclusions не добавлять без отдельной задачи или review finding.
