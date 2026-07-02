---
id: TASK-0015
title: Build discovery catalog pages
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
article: ../../.articles/0015-web-discovery-pages.md
---

# TASK-0015: Build discovery catalog pages

## Goal

Перенести поиск партнёров в web-слой: каталог, фильтры, карточка партнёра и базовая доступность контактов.

## Scope

- Каталог партнёров с фильтрами.
- Карточка партнёра с услугами, KPI и уровнем.
- Политика раскрытия контактов в web-интерфейсе.
- Базовые responsive states и empty/error views.

## Dependencies

[TASK-0014](../in-progress/0014-inertia-web-foundation.md), [TASK-0003](0003-complete-partner-discovery.md).

## Acceptance criteria

Пользователь находит и открывает партнёра без использования Swagger/ActiveAdmin.

## Verification

Request specs, component/browser smoke, API contract checks.

## Article

Создать `.articles/0015-web-discovery-pages.md` перед завершением.

## Handoff

Передать discovery contract на TASK-0016 и TASK-0004.
