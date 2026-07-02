---
id: TASK-0014
title: Add Inertia web foundation and shell
status: ready-for-release
phase: publication
priority: P0
owner: project-team
created_at: 2026-07-01
started_at: 2026-07-01
finished_at: 2026-07-02
last_activity_at: 2026-07-02
blocked: false
blocked_reason: null
blocked_since: null
unblock_action: null
article: ../../.articles/0014-inertia-web-foundation.md
---

# TASK-0014: Add Inertia web foundation and shell

## Goal

Поднять Inertia.js как web-layer поверх текущего Rails backend и отдать первый рабочий shell для браузера.

## Scope

- Подключить Ruby- и JS-зависимости для Inertia + React.
- Добавить root template, frontend entrypoint и базовый layout.
- Создать web controller и root route, не ломая API routes.
- Отрисовать первый public shell с навигацией и data-driven content.

## Dependencies

[TASK-0007](../todo/0007-web-mvp.md), [TASK-0012](../todo/0012-resolve-no-code-architecture.md).

## Acceptance criteria

`/` отдаёт Inertia page, JS bundle собирается, и существующие API endpoints продолжают работать.

## Verification

Bundle/build checks and targeted request specs for the root page and app boot.

## Review and risks

Не тащить бизнес-логику в frontend. Не ломать API-only controllers и JWT/webhook flows.

## Article

Создать `.articles/0014-inertia-web-foundation.md` перед завершением.

## Handoff

Передать web shell на TASK-0015 и TASK-0016.
