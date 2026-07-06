---
id: TASK-0011
title: Add optional LLM-assisted ideation
status: in-progress
phase: verification
priority: P2
owner: project-team
created_at: 2026-07-01
started_at: 2026-07-06
finished_at: null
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

- Зафиксировать use cases: три гипотезы, conversation starters, moderator hints, объяснение match, LLM-режим для игровой комнаты.
- Выбрать provider abstraction, structured output, timeout, budget и fallback.
- Минимизировать передаваемые персональные данные; добавить consent и observability без raw secrets.
- Создать eval dataset и критерии полезности/разнообразия/безопасности.
- Описать переключатель: core game остаётся rules-first, LLM включается как optional assistant для подсказок и текста.

## Dependencies

Пользователь явно приоритизировал LLM-режим до TASK-0010. До появления pilot evidence функция остаётся opt-in experiment с детерминированным fallback и отключена по умолчанию.

## Acceptance criteria

Без ключа продукт работает детерминированно; LLM output валидируется схемой; расходы ограничены; eval показывает улучшение относительно шаблонов; LLM-режим можно отключить без потери игрового цикла.

## Verification

- `RAILS_ENV=test bundle exec rspec` — 161 examples, 0 failures; test DB isolation и дневной request budget проверяются regression specs.
- `bundle exec rubocop --cache false` — 171 files, no offenses.
- `bundle exec brakeman` — новых application warnings нет; weak EOLRails относится к TASK-0013.
- `bundle exec vite build` — passed.
- `ruby scripts/evaluate_llm_ideation.rb` — baseline 9.03, candidate 17.0, delta 7.97, passed.
- Production image `collabix:task-0011` собран; runtime smoke загрузил `Llm::OpenAiCompatibleProvider`.
- Browser QA не выполнен: in-app browser runtime вернул sandbox configuration error; требуется повтор после восстановления инструмента.

## Review and risks

LLM не рассчитывает ROI, не верифицирует бизнес и не принимает moderation/payment decisions.

## Article

Создать `.articles/0011-llm-assisted-ideation.md` перед завершением.

## Handoff

Зафиксировать task-scoped commit, провести review SHA и повторить browser QA при доступном runtime.
