---
id: TASK-0018
title: Build game room and join flow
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
article: ../../.articles/0018-game-room-and-join-flow.md
---

# TASK-0018: Build game room and join flow

## Goal

Сделать browser room как основную точку входа в игру: create/join/watch, список участников, join code и стартовое состояние.

## Scope

- Public room page for game session.
- Join/create entry points from the web layer.
- Participant list, moderator badge, and room metadata.
- Basic watch-only fallback for guests.

## Dependencies

[TASK-0017](../ready-for-release/0017-html5-game-with-websockets.md), [TASK-0005](../ready-for-release/0005-game-rules-conformance.md).

## Acceptance criteria

Пользователь может создать или открыть игровую комнату и увидеть живой список участников и join code.

## Verification

Request specs, browser smoke, room-state serialization checks.

## Article

Создать `.articles/0018-game-room-and-join-flow.md` перед завершением.

## Handoff

Передать room contract на TASK-0019.
