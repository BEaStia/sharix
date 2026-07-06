---
id: TASK-0003
title: Complete partner discovery and contact-access policy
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
article: ../../.articles/0003-complete-partner-discovery.md
---

# TASK-0003: Complete partner discovery and contact-access policy

## Goal

Довести каталог партнёров до требований поиска по нишам, географии, бюджету, KPI и ценам услуг.

## Scope

- Добавить фильтры по среднему чеку, NPS, циклу сделки и диапазону цен услуг.
- Устранить дубли при joins и определить сортировку/ranking.
- Зафиксировать политику бесплатного доступа к контактам, consent и rate limits.
- Синхронизировать API, serializers и OpenAPI.

## Dependencies

[TASK-0002](../ready-for-release/0002-stabilize-quality-baseline.md), [product brief](../../docs/source/product_brief.md), [audit](../../docs/PRODUCT_REQUIREMENTS_AUDIT.md).

## Acceptance criteria

Request specs доказывают каждый фильтр и их комбинации; контактные данные раскрываются только по утверждённой политике.

## Verification

Targeted request/service specs, OpenAPI validation, полный RSpec.

## Review and risks

Проверить утечку контактов, массовую выгрузку, SQL performance и неоднозначность KPI без данных.

## Article

Создать `.articles/0003-complete-partner-discovery.md` перед завершением.

## Handoff

Передать стабильный search contract web-клиенту и Telegram-боту.
