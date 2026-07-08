---
id: TASK-0007
title: Build user-facing web MVP with Inertia
status: todo
phase: implementation
priority: P0
owner: project-team
created_at: 2026-07-01
started_at: 2026-07-02
finished_at: null
last_activity_at: 2026-07-06
blocked: false
blocked_reason: null
blocked_since: null
unblock_action: null
article: ../../.articles/0007-web-mvp.md
---

# TASK-0007: Build user-facing web MVP

## Goal

Сделать существующий Rails backend доступным целевым пользователям через web-слой на Inertia.js, не ломая API, Telegram и ActiveAdmin.

## Scope

- Inertia app shell и общий layout.
- Onboarding/login и профиль бизнеса.
- Каталог, фильтры, карточка партнёра и услуги.
- Совместимость, ROI и объяснение результата.
- Квесты и минимальный интерфейс игры.
- Responsive UX и обработка ошибок API.
- Сохранение API-first контрактов для Telegram и интеграций.

## Dependencies

[TASK-0003](0003-complete-partner-discovery.md), [TASK-0005](../ready-for-release/0005-game-rules-conformance.md), архитектурное решение из [TASK-0012](0012-resolve-no-code-architecture.md).

Подзадачи:
- [TASK-0014](../ready-for-release/0014-inertia-web-foundation.md)
- [TASK-0015](../ready-for-release/0015-web-discovery-pages.md)
- [TASK-0016](../ready-for-release/0016-web-onboarding-and-calculator.md)

## Acceptance criteria

Пользователь проходит ключевой путь регистрации, поиска, расчёта и начала взаимодействия через web-интерфейс без административных инструментов.

## Verification

Component/e2e tests, responsive QA, accessibility smoke, API contract checks. Отдельно проверить opt-in checkbox TASK-0011 на desktop/mobile после восстановления browser runtime.

## Review and risks

Не дублировать расчётные правила на клиенте.

## Article

Создать `.articles/0007-web-mvp.md` перед завершением.

## Handoff

Передать измеримые продуктовые события TASK-0010.
Передать игровую комнату и realtime shell TASK-0017.
