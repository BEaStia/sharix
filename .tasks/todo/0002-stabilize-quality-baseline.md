---
id: TASK-0002
title: Stabilize Rails test and lint baseline
status: todo
phase: implementation
priority: P0
owner: project-team
created_at: 2026-06-30
started_at: null
finished_at: null
last_activity_at: 2026-06-30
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

TASK-0001 должен быть reviewed и перемещён в `ready-for-release`.

## Small steps

1. Воспроизвести Rails boot отдельно.
2. Добавить минимальный regression test или boot check.
3. Исправить ActiveAdmin/Devise integration.
4. Исправить lint configuration.
5. Запустить полный RSpec, RuboCop и Brakeman.

## Acceptance criteria

RSpec загружает все specs без boot errors; RuboCop загружает project config; оставшиеся failures представлены как test failures/offenses, а не ошибки инфраструктуры.

## Verification

`bundle exec rspec`; `bin/rubocop`; `bin/brakeman --no-pager`.

## Review and risks

Не смешивать исправление инфраструктуры с изменением бизнес-логики.

## Article

Создать `.articles/0002-stabilize-quality-baseline.md` перед завершением.

## Handoff

Обновить фактический quality baseline и выбрать первый feature task.
