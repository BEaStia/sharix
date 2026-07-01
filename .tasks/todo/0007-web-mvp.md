---
id: TASK-0007
title: Build user-facing web MVP
status: todo
phase: implementation
priority: P0
owner: project-team
created_at: 2026-07-01
started_at: null
finished_at: null
last_activity_at: 2026-07-01
blocked: false
blocked_reason: null
blocked_since: null
unblock_action: null
article: ../../.articles/0007-web-mvp.md
---

# TASK-0007: Build user-facing web MVP

## Goal

Сделать существующий Rails API доступным целевым пользователям без Swagger и ActiveAdmin.

## Scope

- Onboarding/login и профиль бизнеса.
- Каталог, фильтры, карточка партнёра и услуги.
- Совместимость, ROI и объяснение результата.
- Квесты и минимальный интерфейс игры.
- Responsive UX и обработка ошибок API.

## Dependencies

[TASK-0003](0003-complete-partner-discovery.md), [TASK-0005](0005-game-rules-conformance.md), архитектурное решение из [TASK-0012](0012-resolve-no-code-architecture.md).

## Acceptance criteria

Пользователь проходит ключевой путь регистрации, поиска, расчёта и начала взаимодействия без административных инструментов.

## Verification

Component/e2e tests, responsive QA, accessibility smoke, API contract checks.

## Review and risks

Не дублировать расчётные правила на клиенте.

## Article

Создать `.articles/0007-web-mvp.md` перед завершением.

## Handoff

Передать измеримые продуктовые события TASK-0010.
