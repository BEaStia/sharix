---
id: TASK-0005
title: Close game-rules conformance gaps
status: todo
phase: implementation
priority: P0
owner: project-team
created_at: 2026-07-01
started_at: null
finished_at: null
last_activity_at: 2026-07-01
blocked: false
blocked_reason: null
blocked_since: null
unblock_action: null
article: ../../.articles/0005-game-rules-conformance.md
---

# TASK-0005: Close game-rules conformance gaps

## Goal

Доказать соответствие цифровой игры правилам Виктории Викторовой и закрыть частичные реализации.

## Scope

- Invariant tests: 40 карточек на каждом из четырёх уровней и 12 специальных клеток.
- Серверный deadline хода: пять минут, специальные лимиты две/семь минут.
- Полные workflows для neighbor, moderator choice, team collaboration, wildcard и swap.
- Ровно один голос за чужую идею в круге и корректный переход кругов.
- Зафиксировать продуктово-юридическое решение о подтверждении финальной договорённости и реализовать выбранный вариант; рекомендуемый вариант — раздельное подтверждение сторон.

## Dependencies

[TASK-0002](../ready-for-release/0002-stabilize-quality-baseline.md), [product brief](../../docs/source/product_brief.md).

## Acceptance criteria

Интеграционный сценарий проходит игру от join до финального соглашения; сервер отклоняет просроченный ход, повторный голос и одностороннюю «общую подпись».

## Verification

Model/service/request specs, seed invariant test, state-transition matrix.

## Review and risks

Согласовать с автором игры цифровые трактовки автоматической фишки и специальных клеток.

## Article

Создать `.articles/0005-game-rules-conformance.md` перед завершением.

## Handoff

Передать стабильный game API пользовательскому интерфейсу.
