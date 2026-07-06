---
id: TASK-0016
title: Build onboarding and calculator pages
status: ready-for-release
phase: publication
priority: P0
owner: project-team
created_at: 2026-07-01
started_at: 2026-07-02
finished_at: 2026-07-02
last_activity_at: 2026-07-02
blocked: false
blocked_reason: null
blocked_since: null
unblock_action: null
article: ../../.articles/0016-web-onboarding-and-calculator.md
---

# TASK-0016: Build onboarding and calculator pages

## Goal

Сделать web-onboarding и экран расчётов, чтобы пользователь мог зарегистрироваться и быстро оценить совместимость/ROI.

## Scope

- Web onboarding/login flow.
- Web profile form and saved profile state.
- Pages for compatibility and ROI calculator.
- Reuse backend formulas without duplicating business logic in the client.

## Dependencies

[TASK-0014](../ready-for-release/0014-inertia-web-foundation.md), [TASK-0003](../todo/0003-complete-partner-discovery.md), [TASK-0004](../todo/0004-verification-and-moderation.md).

## Acceptance criteria

Новый пользователь может начать onboarding и увидеть расчёт совместимости/ROI в web.

## Verification

Request specs, browser smoke, calculator contract checks.

## Article

Создать `.articles/0016-web-onboarding-and-calculator.md` перед завершением.

## Handoff

Передать onboarding contract на TASK-0009 и TASK-0010.
