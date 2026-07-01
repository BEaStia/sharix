---
id: TASK-0011
title: Add optional LLM-assisted ideation
status: todo
phase: implementation
priority: P2
owner: project-team
created_at: 2026-07-01
started_at: null
finished_at: null
last_activity_at: 2026-07-01
blocked: false
blocked_reason: null
blocked_since: null
unblock_action: null
article: ../../.articles/0011-llm-assisted-ideation.md
---

# TASK-0011: Add optional LLM-assisted ideation

## Goal

Повысить вариативность гипотез, подсказок и вопросов, сохранив детерминированный fallback.

## Scope

- Зафиксировать use cases: три гипотезы, conversation starters, moderator hints, объяснение match.
- Выбрать provider abstraction, structured output, timeout, budget и fallback.
- Минимизировать передаваемые персональные данные; добавить consent и observability без raw secrets.
- Создать eval dataset и критерии полезности/разнообразия/безопасности.

## Dependencies

[TASK-0010](0010-product-analytics-pilot.md) либо отдельное доказательство, что статических шаблонов недостаточно.

## Acceptance criteria

Без ключа продукт работает детерминированно; LLM output валидируется схемой; расходы ограничены; eval показывает улучшение относительно шаблонов.

## Verification

Contract/unit tests с fake provider, fallback tests, offline eval, red-team cases.

## Review and risks

LLM не рассчитывает ROI, не верифицирует бизнес и не принимает moderation/payment decisions.

## Article

Создать `.articles/0011-llm-assisted-ideation.md` перед завершением.

## Handoff

Обновить radar и ADR после выбора provider/data policy.
