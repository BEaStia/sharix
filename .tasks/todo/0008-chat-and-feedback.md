---
id: TASK-0008
title: Add collaboration discussion and feedback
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
article: ../../.articles/0008-chat-and-feedback.md
---

# TASK-0008: Add collaboration discussion and feedback

## Goal

Дать игрокам и модератору обсуждать идеи и оставлять структурированную обратную связь.

## Scope

- Выбрать: внутренний чат, Telegram deep-link/thread или гибрид.
- Сообщения/комментарии в контексте коллаборации и игрового хода.
- Модераторские подсказки и post-round feedback.
- Удаление, жалобы, retention и уведомления.

## Dependencies

[TASK-0004](0004-verification-and-moderation.md), [TASK-0005](../ready-for-release/0005-game-rules-conformance.md).

## Acceptance criteria

Участники и модератор обмениваются сообщениями только в разрешённом контексте; жалоба проходит moderation workflow.

## Verification

Authorization/request/job specs и UX smoke test.

## Review and risks

Проверить spam, harassment, утечки контактов и сроки хранения.

## Article

Создать `.articles/0008-chat-and-feedback.md` перед завершением.

## Handoff

Передать feedback events аналитике и LLM-контексту только после consent review.
