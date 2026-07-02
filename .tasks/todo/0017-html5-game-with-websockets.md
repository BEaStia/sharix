---
id: TASK-0017
title: Build HTML5 game layer with websockets
status: todo
phase: implementation
priority: P0
owner: project-team
created_at: 2026-07-02
started_at: null
finished_at: null
last_activity_at: 2026-07-02
blocked: false
blocked_reason: null
blocked_since: null
unblock_action: null
article: ../../.articles/0017-html5-game-websockets.md
---

# TASK-0017: Build HTML5 game layer with websockets

## Goal

Перенести цифровую игру в browser-native HTML5/realtime слой, чтобы игроки видели live state, таймеры, ходы и голосование без ручного refresh.

## Scope

- Browser game room shell for join/create/watch.
- WebSocket transport for game state events.
- Live turn timer and server-driven state resync.
- Realtime collaboration submission, voting, and final agreement flow.
- Moderator-facing controls and reconnect handling.

## Dependencies

[TASK-0005](0005-game-rules-conformance.md), [TASK-0008](0008-chat-and-feedback.md), [TASK-0014](../ready-for-release/0014-inertia-web-foundation.md).

## Acceptance criteria

Игрок может зайти в комнату игры, увидеть актуальное состояние сессии, получить обновления без refresh и довести раунд до голосования.

## Verification

Browser smoke, websocket integration tests, state-resync request specs, timer assertions.

## Review and risks

Не дублировать game rules на клиенте. Не терять состояние при reconnect. Не смешивать moderator actions и player actions в одном неявном канале.

## Article

Создать `.articles/0017-html5-game-websockets.md` перед завершением.

## Handoff

Передать live room contract на TASK-0018, TASK-0019 и TASK-0020.
