---
id: TASK-0019
title: Build realtime turns and timers
status: ready-for-release
phase: publication
priority: P0
owner: project-team
created_at: 2026-07-02
started_at: 2026-07-02
finished_at: 2026-07-02
last_activity_at: 2026-07-02
blocked: false
blocked_reason: null
blocked_since: null
unblock_action: null
article: ../../.articles/0019-realtime-turns-and-timers.md
---

# TASK-0019: Build realtime turns and timers

## Goal

Показать игрокам live turn progression: чей сейчас ход, сколько осталось времени, когда можно submit и когда раунд переходит дальше.

## Scope

- Server-sent or websocket-delivered turn state.
- 5-minute default turn timer and special cell timer hooks.
- Collaboration submission updates in realtime.
- State change banners for round/phase transitions.

## Dependencies

[TASK-0017](../ready-for-release/0017-html5-game-with-websockets.md), [TASK-0005](../ready-for-release/0005-game-rules-conformance.md).

## Acceptance criteria

Ход и таймер обновляются без reload, а просроченные действия видимо блокируются в UI и на сервере.

## Verification

Timer tests, websocket state assertions, request specs for submit/roll transitions.

## Article

Создать `.articles/0019-realtime-turns-and-timers.md` перед завершением.

## Handoff

Передать turn contract на TASK-0020.
