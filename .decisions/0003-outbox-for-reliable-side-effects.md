# ADR-0003: Outbox для надёжных side effects

- Date: 2026-07-08
- Status: accepted

## Context

В игре Collabix состояние комнаты меняется в базе, а пользователь ожидает realtime-обновления через WebSocket. Прямой broadcast из сервисного слоя создаёт риск: транзакция уже изменила состояние, но доставка события может не состояться из-за Redis/ActionCable/worker-сбоя. Такой же класс риска есть у Telegram-сообщений, LLM-запросов и будущей автоматизации task workflow.

## Options

1. Оставить прямые вызовы внешних side effects.
2. Добавить универсальный outbox сразу для всех внешних интеграций.
3. Начать с outbox для game-room broadcast и расширять типы событий отдельными задачами.

## Decision

Принят вариант 3. TASK-0017 переводит `GameRoomBroadcaster` на `OutboxEvent` + `OutboxEventProcessorJob`: событие сначала сохраняется в базе, затем доставляется в ActionCable и получает статус `delivered` или `failed`.

Telegram, LLM и second-brain/task workflow не переводятся в этом же изменении, чтобы не смешивать разные delivery-контракты и retry-семантику.

## Consequences

- Realtime game events получают durable audit trail и retry metadata.
- Worker failure больше не теряет сам факт события.
- В БД появляется таблица `outbox_events`; её нужно мониторить по `status`, `available_at`, `attempts_count`.
- Для новых типов side effects нужен явный `event_type` и отдельная ветка delivery в `OutboxEventProcessorJob` либо специализированный dispatcher.

## Links

- TASK-0017: `.tasks/in-progress/0017-html5-game-with-websockets.md`
- Follow-up: `.tasks/todo/0023-expand-outbox-side-effects.md`
