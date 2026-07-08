---
id: TASK-0017
title: Build HTML5 game layer with websockets
status: ready-for-release
phase: publication
priority: P0
owner: project-team
created_at: 2026-07-02
started_at: 2026-07-08
finished_at: 2026-07-08
last_activity_at: 2026-07-08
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
- Room size policy: minimum participants, creation presets, and validation messaging for the game room.
- WebSocket transport for game state events.
- Durable outbox for game room broadcast delivery and retry diagnostics.
- Live turn timer and server-driven state resync.
- Realtime collaboration submission, voting, and final agreement flow.
- Moderator-facing controls and reconnect handling.

## Dependencies

[TASK-0005](../ready-for-release/0005-game-rules-conformance.md), [TASK-0008](../todo/0008-chat-and-feedback.md), [TASK-0014](../ready-for-release/0014-inertia-web-foundation.md).

## Acceptance criteria

Игрок может зайти в комнату игры, увидеть актуальное состояние сессии, получить обновления без refresh и довести раунд до голосования.

## Verification

- Browser smoke: `rtk node tmp/collab-task-0017-playwright.mjs` against `http://127.0.0.1:3200` passed on 2026-07-08.
  - Flow: `/game?partner_id=38a5796d-c953-4c9e-a88d-6d059189f144` → create 2-participant room → `/game/:id`.
  - Evidence screenshots: `/private/tmp/collab-task-0017-game-lobby.png`, `/private/tmp/collab-task-0017-game-room.png`.
  - Checked: network status, participants, room state, leaderboard translation, no `0 chips`, no `#undefined`, no raw `local`, no `websocket`/`ActionCable` product copy.
  - Console: one non-blocking favicon 404.
- WebSocket integration tests: `spec/channels/game_room_channel_spec.rb`.
- State-resync request specs: `spec/requests/web_games_spec.rb`.
- Timer assertions: `spec/services/game_engine_service_spec.rb`.
- Container smoke: `rtk docker build -t collabix:task-0017 .` and runtime `rails runner` for `GameRoomBroadcaster`, `OutboxEvent`, `OutboxEventProcessorJob`, `GameRoomChannel` passed.

## Review and risks

Review пройден в `.reviews/TASK-0017/review-001.md`.

Не дублировать game rules на клиенте. Не терять состояние при reconnect. Не смешивать moderator actions и player actions в одном неявном канале.

## Article

Статья создана: `.articles/0017-html5-game-websockets.md`.

## Handoff

Передать live room contract на TASK-0018, TASK-0019 и TASK-0020.
