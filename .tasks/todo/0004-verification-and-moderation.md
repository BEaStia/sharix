---
id: TASK-0004
title: Add business verification and moderation workflow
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
article: ../../.articles/0004-verification-and-moderation.md
---

# TASK-0004: Add business verification and moderation workflow

## Goal

Отделить заполненный Telegram-профиль от реально проверенного бизнеса и создать минимальный trust-and-safety контур.

## Scope

- Ввести статусы `profile_completed`, `contact_confirmed`, `business_checked`, `moderator_approved`, `rejected`, `suspended`.
- Подтверждать email/телефон и валидировать формат ИНН.
- Добавить очередь review в ActiveAdmin, причины решения и audit trail.
- Добавить жалобы, suspension/ban и апелляцию.

## Dependencies

[TASK-0002](../ready-for-release/0002-stabilize-quality-baseline.md), [product brief](../../docs/source/product_brief.md).
До реализации заказчик должен подтвердить границу между самоанкетой, ручной модерацией и внешней проверкой бизнеса.

## Acceptance criteria

Опрос не выставляет `verified: true` сам по себе; модератор видит доказательства и историю решений; suspended partner не участвует в выдаче и квестах.

## Verification

Model/request/admin specs, authorization checks, abuse scenarios.

## Review and risks

Не заявлять внешнюю проверку ИНН без реального источника. Не хранить лишние персональные данные.

## Article

Создать `.articles/0004-verification-and-moderation.md` перед завершением.

## Handoff

Обновить политику раскрытия контактов и onboarding copy.
