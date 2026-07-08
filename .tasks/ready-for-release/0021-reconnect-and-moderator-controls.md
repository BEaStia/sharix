---
id: TASK-0021
title: Build reconnect and moderator controls
status: ready-for-release
phase: publication
priority: P1
owner: project-team
created_at: 2026-07-02
started_at: 2026-07-02
finished_at: 2026-07-02
last_activity_at: 2026-07-02
blocked: false
blocked_reason: null
blocked_since: null
unblock_action: null
article: ../../.articles/0021-reconnect-and-moderator-controls.md
---

# TASK-0021: Build reconnect and moderator controls

## Goal

Зафиксировать надежность realtime игры: восстановление состояния после reconnect, moderator actions и fail-safe поведение при потере socket-сессии.

## Scope

- Reconnect/resync flow for returning players.
- Moderator controls for kick/ban/force-advance states.
- Presence indicators and disconnected banners.
- Recovery fallback to REST state if websocket drops.

## Dependencies

[TASK-0017](../ready-for-release/0017-html5-game-with-websockets.md), [TASK-0018](../ready-for-release/0018-game-room-and-join-flow.md), [TASK-0019](../ready-for-release/0019-realtime-turns-and-timers.md), [TASK-0020](../ready-for-release/0020-realtime-voting-and-finalization.md).

## Acceptance criteria

Пользователь, потерявший соединение, возвращается в ту же комнату и получает актуальный state без ручной синхронизации; модератор управляет аварийными сценариями.

## Verification

Reconnect simulation, socket disconnect tests, moderator authorization specs.

## Article

Создать `.articles/0021-reconnect-and-moderator-controls.md` перед завершением.

## Handoff

Передать operations contract на TASK-0004 и TASK-0008.
