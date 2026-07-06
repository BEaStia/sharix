---
id: TASK-0011
title: Add optional LLM-assisted ideation
status: ready-for-release
phase: publication
priority: P2
owner: project-team
created_at: 2026-07-01
started_at: 2026-07-06
finished_at: 2026-07-06
last_activity_at: 2026-07-06
blocked: false
blocked_reason: null
blocked_since: null
unblock_action: null
article: ../../.articles/0011-llm-assisted-ideation.md
---

# TASK-0011: Add optional LLM-assisted ideation

## Goal

Повысить вариативность гипотез, подсказок, игровых реплик и вопросов, сохранив детерминированный fallback.

## Scope

- Три гипотезы, conversation starters, moderator hints, объяснение match и LLM-режим игровой комнаты.
- Provider abstraction, structured output, timeout, token/daily budget и fallback.
- Consent, минимизация передаваемых данных и metadata-only observability.
- Offline eval для полезности, разнообразия и безопасности.
- Rules-first core: LLM остаётся optional assistant для текста.

## Dependencies

Пользователь явно приоритизировал LLM-режим до TASK-0010. До появления pilot evidence функция остаётся opt-in experiment с детерминированным fallback и отключена по умолчанию.

## Acceptance criteria

Без ключа продукт работает детерминированно; LLM output валидируется схемой; расходы ограничены; eval показывает улучшение относительно шаблонов; LLM-режим можно отключить без потери игрового цикла.

## Verification

- `RAILS_ENV=test bundle exec rspec` — 161 examples, 0 failures.
- `bundle exec rubocop --cache false` — 171 files, no offenses.
- `bundle exec brakeman` — новых application warnings нет; weak EOLRails относится к TASK-0013.
- `bundle exec vite build` — passed.
- Offline eval — baseline 9.03, candidate 17.0, delta 7.97, passed.
- Production image build и runtime smoke — passed.
- Browser QA отложен в TASK-0007 из-за недоступности browser runtime.

## Review and risks

[REVIEW-0011-001](../../.reviews/TASK-0011/review-001.md) passed для `2d348bcec68a5d6f52a41dcfd6749d60be549d80`. Data/cost risk описан в [RISK-0002](../../.risks/0002-llm-quality-cost-and-data.md), граница — в [ADR-0002](../../.decisions/0002-optional-llm-ideation-boundary.md).

## Article

[Статья TASK-0011](../../.articles/0011-llm-assisted-ideation.md).

## Handoff

Проверить реальную полезность на TASK-0010; browser QA consent checkbox включить в TASK-0007.
