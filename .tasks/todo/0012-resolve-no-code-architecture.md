---
id: TASK-0012
title: Resolve no-code versus Rails architecture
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
article: ../../.articles/0012-resolve-no-code-architecture.md
---

# TASK-0012: Resolve no-code versus Rails architecture

## Goal

Устранить расхождение между исходным no-code требованием и текущим Rails API.

## Scope

- Сравнить три варианта: Rails + custom frontend; Rails + no-code client; no-code-only MVP.
- Оценить скорость, ownership, стоимость, ограничения игры, Telegram, billing и данных.
- Принять ADR и обновить архитектурные документы.

## Dependencies

[Product brief](../../docs/source/product_brief.md), текущий [architecture](../../docs/ARCHITECTURE.md).

## Acceptance criteria

Принят ADR с decision drivers и последствиями; TASK-0007 получает однозначную технологическую границу.

## Verification

Architecture review и согласование с владельцем продукта.

## Review and risks

Не мигрировать работающий backend только ради формального соответствия слову no-code.

## Article

Создать `.articles/0012-resolve-no-code-architecture.md` перед завершением.

## Handoff

Обновить radar, README и deployment plan.
