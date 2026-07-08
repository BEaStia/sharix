---
id: TASK-0020
title: Build realtime voting and finalization flow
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
article: ../../.articles/0020-realtime-voting-and-finalization.md
---

# TASK-0020: Build realtime voting and finalization flow

## Goal

Сделать voting и финальное подтверждение коллаборации live-событиями, чтобы круг игры закрывался без ручного refresh и рассинхронизации.

## Scope

- One-vote-per-round UI and server feedback.
- Round winner highlight and chip updates.
- Final round offer/sign-agreement flow.
- Moderator confirmations and resolution states.

## Dependencies

[TASK-0017](../ready-for-release/0017-html5-game-with-websockets.md), [TASK-0019](../ready-for-release/0019-realtime-turns-and-timers.md), [TASK-0005](../ready-for-release/0005-game-rules-conformance.md).

## Acceptance criteria

Игрок видит голосование и итог раунда в realtime, а финальная договорённость подтверждается по правилам backend.

## Verification

Request specs, websocket integration specs, end-to-end round completion smoke.

## Article

Создать `.articles/0020-realtime-voting-and-finalization.md` перед завершением.

## Handoff

Передать final-state contract на TASK-0008 и TASK-0010.
