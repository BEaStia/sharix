---
id: TASK-0009
title: Implement subscriptions and deal commissions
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
article: ../../.articles/0009-monetization.md
---

# TASK-0009: Implement subscriptions and deal commissions

## Goal

Превратить расчётную `platform_commission` в реальную, согласованную модель монетизации.

## Scope

- Зафиксировать тарифы, entitlements и бесплатный уровень.
- Определить событие, базу и подтверждение комиссии со сделки.
- Интегрировать выбранного платёжного провайдера, webhooks, idempotency, возвраты и чеки.
- Добавить billing ledger и административную поддержку.

## Dependencies

[TASK-0006](0006-contract-templates.md), [TASK-0010](0010-product-analytics-pilot.md); до кода требуется продуктовая и юридическая спецификация.

## Acceptance criteria

Тарифные ограничения проверяются server-side; webhook повторяем; комиссия трассируется до подтверждённой сделки; возврат не ломает ledger.

## Verification

Provider sandbox, webhook/request specs, reconciliation scenarios, security review.

## Review and risks

Не начинать интеграцию до определения российской платёжной и фискальной схемы.

## Article

Создать `.articles/0009-monetization.md` перед завершением.

## Handoff

Синхронизировать ROI assumptions с фактическими тарифами.
