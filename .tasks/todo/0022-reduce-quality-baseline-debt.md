---
id: TASK-0022
title: Reduce RuboCop and warning baseline debt
status: todo
phase: implementation
priority: P2
owner: project-team
created_at: 2026-07-06
started_at: null
finished_at: null
last_activity_at: 2026-07-06
blocked: false
blocked_reason: null
blocked_since: null
unblock_action: null
article: ../../.articles/0022-reduce-quality-baseline-debt.md
---

# TASK-0022: Reduce RuboCop and warning baseline debt

## Goal

Постепенно убрать исключения из `.rubocop_todo.yml` и предупреждения полного RSpec, не смешивая механический cleanup с продуктовой логикой.

## Scope

- Исправить web/game offenses, добавленные после исходного TASK-0002 baseline.
- Убрать duplicate hash keys из Telegram bot specs.
- Заменить deprecated HTTP status matcher и pluralize fixture paths.
- Снижать глобальные Metrics limits только вместе с локальными исправлениями.

## Dependencies

[TASK-0002](../ready-for-release/0002-stabilize-quality-baseline.md) предоставляет исполняемый baseline.

## Acceptance criteria

Полный RSpec не печатает известные warnings, а RuboCop проходит с меньшим набором исключений и без ослабления новых правил.

## Verification

Full RSpec, RuboCop, docs audit и сравнение `.rubocop_todo.yml` до/после.

## Article

Создать `.articles/0022-reduce-quality-baseline-debt.md` перед завершением.

## Handoff

Не включать сюда обновление Rails из TASK-0013 или изменение поведения web/game.
