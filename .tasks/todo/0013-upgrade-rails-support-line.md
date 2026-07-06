---
id: TASK-0013
title: Upgrade Rails before support deadline
status: todo
phase: implementation
priority: P1
owner: project-team
created_at: 2026-07-01
started_at: null
finished_at: null
last_activity_at: 2026-07-01
blocked: false
blocked_reason: null
blocked_since: null
unblock_action: null
article: ../../.articles/0013-upgrade-rails-support-line.md
---

# TASK-0013: Upgrade Rails before support deadline

## Goal

Устранить weak Brakeman warning о завершении поддержки Rails 7.2.3 до указанного сканером срока 2026-08-09.

## Scope

- Проверить актуальную поддерживаемую Rails release line и security advisories.
- Обновить Rails и совместимые зависимости отдельным изменением.
- Выполнить migrations check, полный RSpec, RuboCop, Brakeman и smoke-test.

## Dependencies

[TASK-0002](../ready-for-release/0002-stabilize-quality-baseline.md) предоставляет исполняемый полный suite.

## Acceptance criteria

Brakeman не сообщает EOLRails; приложение загружается; тесты и smoke проходят на новой версии.

## Verification

`bundle exec brakeman`; `bundle exec rspec`; `bundle exec rubocop`; container smoke.

## Review and risks

Не смешивать dependency upgrade с feature-кодом; проверить ActiveAdmin, Devise и Rswag compatibility.

## Article

Создать `.articles/0013-upgrade-rails-support-line.md` перед завершением.

## Handoff

Обновить technology radar и support policy.
