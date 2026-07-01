---
id: TASK-0010
title: Prepare analytics and 200-user pilot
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
article: ../../.articles/0010-product-analytics-pilot.md
---

# TASK-0010: Prepare analytics and 200-user pilot

## Goal

Сделать тестирование гипотез на 200+ пользователях измеримым экспериментом.

## Scope

- Определить activation, match-to-contact, quest completion, collaboration started/completed и retention.
- Добавить versioned product events, consent и минимальный dashboard/export.
- Подготовить сегменты малого бизнеса и стартапов, сценарий пилота и feedback survey.
- Калибровать веса совместимости, ROI assumptions и quest quality по данным.

## Dependencies

[TASK-0003](0003-complete-partner-discovery.md), [TASK-0007](0007-web-mvp.md), [TASK-0008](0008-chat-and-feedback.md).

## Acceptance criteria

Для каждого KPI есть определение, источник события и denominator; пилот имеет критерии успеха и решение после эксперимента.

## Verification

Event contract tests, synthetic funnel, privacy review, итоговый pilot report.

## Review and risks

Не подменять 200 регистраций 200 активными участниками; заранее определить выборку и пропуски данных.

## Article

Создать `.articles/0010-product-analytics-pilot.md` перед завершением.

## Handoff

Обновить формулы и radar по результатам пилота.
