---
id: TASK-0023
title: Expand outbox to Telegram and task workflow events
status: todo
phase: implementation
priority: P1
owner: project-team
created_at: 2026-07-08
started_at: null
finished_at: null
last_activity_at: 2026-07-08
blocked: false
blocked_reason: null
blocked_since: null
unblock_action: null
article: ../../.articles/0023-expand-outbox-side-effects.md
---

# TASK-0023: Expand outbox to Telegram and task workflow events

## Goal

Расширить outbox за пределы игровых WebSocket-событий: Telegram-уведомления, LLM-request side effects и события локального second-brain/task workflow должны получать durable delivery, retry и диагностику.

## Scope

- Telegram delivery через outbox event type вместо прямых отправок из job/service.
- Task workflow события: task created/moved/completed, review requested, article required, handoff updated.
- LLM-request события без хранения prompt/response content; только metadata и безопасные ссылки.
- Admin/diagnostic query для pending/failed outbox events.

## Dependencies

[ADR-0003](../../.decisions/0003-outbox-for-reliable-side-effects.md), [TASK-0017](../ready-for-release/0017-html5-game-with-websockets.md).

## Acceptance criteria

Критичные внешние side effects можно повторить после сбоя без потери факта события, а failed/pending events видны для диагностики.

## Verification

Request/job specs для Telegram и task events; regression specs на отсутствие content leak для LLM metadata; docs audit.

## Review and risks

Не хранить секреты, контакты сверх необходимого и LLM prompt/response content в outbox payload. Для каждого event type определить идемпотентность доставки.

## Article

Создать `.articles/0023-expand-outbox-side-effects.md` при завершении задачи.
